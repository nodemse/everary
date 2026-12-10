import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/data/jwpub/jwpub_import.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/features/pdf/pages/pdf_viewer_page.dart';
import 'package:everary/features/pdf/widgets/pdf_language_picker_dialog.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Importe un PDF comme une publication :
/// demande la catégorie / sous-catégorie (et la langue si non détectable), l'enregistre puis l'ouvre.
///
/// [originalName] : nom d'origine (pour un content:// Android, [file] est une copie en cache).
Future<void> importPdfFile(
  File file, {
  String? originalName,
  PublicationCategory? defaultCategory,
  int? defaultYear,
  BuildContext? callerContext,
}) async {
  final BuildContext? context = (callerContext != null && callerContext.mounted)
      ? callerContext
      : GlobalKeyService.mainPageKey.currentState?.getCurrentState().context;
  if (context == null) {
    AppLogger.logger.w('Import PDF : aucun contexte disponible');
    return;
  }

  final name = originalName ?? file.path;
  final parsed = PdfPublication.parseFileName(name);

  // Si le nom de fichier ne correspond pas au format attendu, on génère un symbole
  // et on demandera la langue à l'utilisateur
  final String keySymbol;
  final MepsLanguage? detectedLanguage;

  if (parsed != null) {
    keySymbol = parsed.keySymbol;
    detectedLanguage = parsed.language;
  } else {
    // Générer un symbole unique à partir du nom de fichier
    final baseName = p.basenameWithoutExtension(name);
    // Nettoyer le nom pour en faire un symbole valide
    keySymbol = baseName
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '')
        .toLowerCase();
    detectedLanguage = null; // La langue sera demandée
  }

  final existing = detectedLanguage != null
      ? await PdfPublicationsDatabase().getBySymbol(keySymbol, detectedLanguage)
      : null;
  final info = await extractPdfInfo(file);
  if (!context.mounted) return;

  final choice = await _showPdfImportDialog(
    context,
    keySymbol,
    detectedLanguage,
    existing,
    pdfTitle: info.title ?? p.basenameWithoutExtension(name),
    defaultCategory: defaultCategory,
    // Année lue dans le PDF (« S-236-F 3/23 » -> 2023), sinon celle de la page
    defaultYear: info.year ?? defaultYear,
    requireLanguage: detectedLanguage == null,
  );
  if (choice == null) return;

  try {
    final pdf = await PdfPublicationsDatabase().importPdf(
      source: file,
      keySymbol: keySymbol,
      language: choice.language,
      categoryId: choice.category.id,
      attributeId: choice.attribute.id,
      year: choice.year,
      title: choice.title,
    );

    // Fait apparaître la catégorie dans la bibliothèque si elle n'y était pas
    await CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);

    if (pdf != null) showPage(PdfViewerPage(pdf: pdf));
  } catch (e, s) {
    AppLogger.logger.e('Import PDF impossible', error: e, stackTrace: s);
    showBottomMessage(i18n().pdf_import_error);
  }
}

typedef _PdfImportChoice = ({String title, PublicationCategory category, PublicationAttribute attribute, int year, MepsLanguage language});

Future<_PdfImportChoice?> _showPdfImportDialog(
  BuildContext context,
  String keySymbol,
  MepsLanguage? language,
  PdfPublication? existing, {
  String? pdfTitle,
  PublicationCategory? defaultCategory,
  int? defaultYear,
  bool requireLanguage = false,
}) {
  // La catégorie « Assemblées » est construite à part (jours d'assemblée) : on ne la propose pas.
  final categories = PublicationCategory.all.where((c) => c.type != 'Convention').toList();
  final attributes = PublicationAttribute.all;

  final titleController = TextEditingController(text: pdfTitle ?? existing?.title ?? keySymbol);
  final yearController = TextEditingController(text: '${defaultYear ?? existing?.year ?? DateTime.now().year}');
  PublicationCategory category = (defaultCategory != null && categories.contains(defaultCategory) ? defaultCategory : null) ??
      existing?.category ??
      categories.firstWhere((c) => c.type == 'Book', orElse: () => categories.first);
  PublicationAttribute attribute = existing?.attribute ?? attributes.first;
  // Import depuis une page de catégorie : le PDF va directement dans cette catégorie
  final bool lockCategory = defaultCategory != null && categories.contains(defaultCategory);

  // Langue sélectionnée : détectée depuis le nom ou la langue de la bibliothèque par défaut
  MepsLanguage selectedLanguage = language ?? existing?.mepsLanguage ?? EverarySettings().libraryLanguage.value;

  String attributeLabel(PublicationAttribute a) => a.id == 0 ? i18n().pdf_import_subcategory_none : a.getName();

  return showAppDialog<_PdfImportChoice>(
    context: context,
    titleText: existing == null ? i18n().pdf_import_title : i18n().pdf_import_replace_title,
    content: StatefulBuilder(
      builder: (context, setState) {
        Future<void> openLanguagePicker() async {
          final result = await showPdfLanguagePickerDialog(context, initialLanguage: selectedLanguage);
          if (result != null) {
            setState(() => selectedLanguage = result);
          }
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('$keySymbol · ${selectedLanguage.vernacularName ?? selectedLanguage.symbol}'),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                decoration: InputDecoration(labelText: i18n().pdf_import_label_title),
              ),
              const SizedBox(height: 12),
              // Choix de la langue si non détectée
              if (requireLanguage) ...[
                InkWell(
                  onTap: openLanguagePicker,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: i18n().pdf_import_label_language,
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                    ),
                    child: Text(
                      selectedLanguage.vernacularName ?? selectedLanguage.symbol,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (lockCategory)
                InputDecorator(
                  decoration: InputDecoration(labelText: i18n().pdf_import_label_category),
                  child: Row(children: [
                    Icon(category.icon, size: 20),
                    const SizedBox(width: 10),
                    Flexible(child: Text(category.getName(), overflow: TextOverflow.ellipsis)),
                  ]),
                )
              else
              DropdownButtonFormField<PublicationCategory>(
                initialValue: category,
                isExpanded: true,
                decoration: InputDecoration(labelText: i18n().pdf_import_label_category),
                items: [
                  for (final c in categories)
                    DropdownMenuItem(
                      value: c,
                      child: Row(children: [
                        Icon(c.icon, size: 20),
                        const SizedBox(width: 10),
                        Flexible(child: Text(c.getName(), overflow: TextOverflow.ellipsis)),
                      ]),
                    ),
                ],
                onChanged: (c) => setState(() => category = c ?? category),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PublicationAttribute>(
                initialValue: attribute,
                isExpanded: true,
                decoration: InputDecoration(labelText: i18n().pdf_import_label_subcategory),
                items: [
                  for (final a in attributes)
                    DropdownMenuItem(value: a, child: Text(attributeLabel(a), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (a) => setState(() => attribute = a ?? attribute),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: yearController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: i18n().pdf_import_label_year,
                  helperText: category.hasYears ? i18n().pdf_import_year_helper : null,
                ),
              ),
            ],
          ),
        );
      },
    ),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase),
      AppDialogButton(
        label: i18n().label_import_uppercase,
        isPrimary: true,
        closeDialog: false,
        onPressed: (dialogContext) {
          final title = titleController.text.trim();
          final year = int.tryParse(yearController.text.trim()) ?? DateTime.now().year;
          Navigator.of(dialogContext).pop<_PdfImportChoice>((
            title: title.isEmpty ? keySymbol : title,
            category: category,
            attribute: attribute,
            year: year,
            language: selectedLanguage,
          ));
        },
      ),
    ],
  );
}

/// Titre et année d'un PDF. Ne bloque jamais l'import : (null, null) en cas d'erreur ou après 15 s.
Future<({String? title, int? year})> extractPdfInfo(File file) async {
  PdfDocument? document;
  try {
    // Obligatoire avant d'utiliser l'API pdfrx hors widget (sinon l'ouverture peut ne jamais aboutir)
    await pdfrxFlutterInitialize();
    document = await PdfDocument.openFile(file.path).timeout(const Duration(seconds: 15));
    if (document.pages.isEmpty) return (title: null, year: null);

    // 1) Partition / fiche JW : la ligne qui suit l'en-tête « CHANSON | PARTITION SIMPLIFIÉE » ;
    // 2) sinon le plus gros texte de la page.
    final String? title = await _extractTitleAfterHeader(document.pages.first).timeout(const Duration(seconds: 10)) ??
        await _extractMainTitle(document.pages.first).timeout(const Duration(seconds: 10));
    int? year;
    try {
      year = await _extractYear(document.pages.last).timeout(const Duration(seconds: 10));
      if (year == null && document.pages.length > 1) {
        year = await _extractYear(document.pages.first).timeout(const Duration(seconds: 10));
      }
    } catch (_) {}
    return (title: title, year: year);
  } catch (e) {
    AppLogger.logger.w('Informations du PDF illisibles : $e');
    return (title: null, year: null);
  } finally {
    await document?.dispose();
  }
}

/// Année de la dernière ligne datée, au format JW « S-236-F 3/23 » (mois/année sur 2 chiffres) -> 2023.
Future<int?> _extractYear(PdfPage page) async {
  final text = await page.loadText();
  final lines = (text?.fullText ?? '').split(RegExp(r'[\r\n]+')).map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
  final date = RegExp(r'(?:^|[^0-9/])(1[0-2]|0?[1-9])/([0-9]{2}|[0-9]{4})[ ]*$');
  for (final line in lines.reversed) {
    final m = date.firstMatch(line);
    if (m == null) continue;
    final raw = int.parse(m.group(2)!);
    return raw < 100 ? 2000 + raw : raw;
  }
  return null;
}

/// Titre des partitions JW : la première ligne lisible située après l'en-tête de type
/// « CHANSON | PARTITION SIMPLIFIÉE » (ligne contenant « | »). null si aucun en-tête de ce genre.
Future<String?> _extractTitleAfterHeader(PdfPage page) async {
  final text = await page.loadText();
  final lines = (text?.fullText ?? '').split(RegExp(r'[\r\n]+'));

  String clean(String raw) => String.fromCharCodes(
        raw.runes.where((c) => c >= 32 && !(c >= 0xE000 && c <= 0xF8FF) && c != 0xFFFD),
      ).replaceAll(RegExp(r'\s+'), ' ').trim();

  final headerIndex = lines.indexWhere((l) => clean(l).contains('|'));
  if (headerIndex < 0) return null;

  final twoLetters = RegExp(r'\p{L}.*\p{L}', unicode: true);
  for (final raw in lines.skip(headerIndex + 1)) {
    final line = clean(raw);
    if (line.isEmpty) continue;
    // Premier texte réel après l'en-tête = titre (on ignore les lignes sans lettres)
    if (twoLetters.hasMatch(line) && !line.contains('|')) {
      return line.length > 150 ? '${line.substring(0, 150).trim()}…' : line;
    }
  }
  return null;
}

/// Titre principal du PDF : le texte écrit le plus gros sur la première page
/// (les PDF n'ont pas toujours de titre dans leurs métadonnées). null si introuvable.
Future<String?> _extractMainTitle(PdfPage page) async {
  {
    final text = await page.loadStructuredText();
    if (text.fragments.isEmpty) return null;

    // Hauteur moyenne des caractères de chaque fragment (= taille de police)
    double heightOf(PdfPageTextFragment f) {
      double sum = 0;
      int n = 0;
      for (int i = f.index; i < f.end && i < text.charRects.length; i++) {
        final h = text.charRects[i].height.abs();
        if (h > 0) { sum += h; n++; }
      }
      return n == 0 ? 0 : sum / n;
    }

    // Texte lisible d'un fragment : sans caractères de contrôle ni zone d'usage privé (E000–F8FF).
    // Les partitions utilisent une police musicale dont les glyphes sont ce genre de caractères,
    // souvent plus gros que le vrai titre : on les ignore.
    String readable(PdfPageTextFragment f) {
      final raw = text.fullText.substring(f.index, f.end);
      return String.fromCharCodes(raw.runes.where((c) => c >= 32 && !(c >= 0xE000 && c <= 0xF8FF) && c != 0xFFFD));
    }

    final hasLetters = RegExp(r'\p{L}', unicode: true);
    final sized = [
      for (final f in text.fragments)
        if (hasLetters.hasMatch(readable(f))) (fragment: f, height: heightOf(f)),
    ];
    if (sized.isEmpty) return null;

    final double maxHeight = sized.map((e) => e.height).reduce((a, b) => a > b ? a : b);
    if (maxHeight <= 0) return null;

    // Tous les fragments de (presque) la plus grande taille, dans l'ordre de lecture
    final buffer = StringBuffer();
    for (final e in sized) {
      if (e.height < maxHeight * 0.85) continue;
      buffer.write(readable(e.fragment));
      buffer.write(' ');
    }
    final title = buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (title.isEmpty) return null;
    return title.length > 150 ? '${title.substring(0, 150).trim()}…' : title;
  }
}

/// Choisit un ou plusieurs fichiers (.jwpub ou .pdf) et les importe.
/// Pour un PDF, [category] / [year] (page en cours) sont proposés par défaut.
Future<void> importPublicationFiles(BuildContext context, {PublicationCategory? category, int? year, Future<void> Function()? onImported}) async {
  final files = await FilePicker.pickFiles(type: FileType.any);
  if (files.isEmpty || !context.mounted) return;

  final jwpubs = <PlatformFile>[];
  for (final f in files) {
    final path = f.path;
    if (path == null) {
      AppLogger.logger.w('Import : fichier sans chemin (${f.name})');
      continue;
    }
    // Extension lue sur le NOM d'origine : sur Android, la copie en cache peut avoir un autre nom
    final ext = p.extension(f.name.isNotEmpty ? f.name : path).toLowerCase();
    if (ext == '.pdf') {
      try {
        await importPdfFile(File(path), originalName: f.name, defaultCategory: category, defaultYear: year, callerContext: context);
      } catch (e, s) {
        AppLogger.logger.e('Import PDF impossible', error: e, stackTrace: s);
        showBottomMessage(i18n().pdf_import_error);
      }
    } else if (ext == '.jwpub') {
      jwpubs.add(f);
    } else if (context.mounted) {
      showInvalidExtensionDialog(context, filePath: path, expectedExtensions: const ['jwpub', 'pdf']);
    }
  }

  if (jwpubs.isNotEmpty && context.mounted) {
    await importJwpubPlatformFiles(context, jwpubs, onImported ?? () async {});
  }
  await onImported?.call();
}

/// Partage le fichier PDF (menu système « Partager »).
Future<void> sharePdfPublication(BuildContext context, PdfPublication pdf) async {
  if (!await pdf.file.exists()) {
    showBottomMessage(i18n().pdf_file_not_found);
    return;
  }
  final box = context.mounted ? context.findRenderObject() as RenderBox? : null;
  await SharePlus.instance.share(ShareParams(
    files: [XFile(pdf.file.path, mimeType: 'application/pdf', name: '${pdf.keySymbol}_${pdf.mepsLanguage.symbol}.pdf')],
    subject: pdf.title,
    sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}

/// Supprime un PDF importé, après confirmation.
Future<void> deletePdfPublication(BuildContext context, PdfPublication pdf) async {
  final confirm = await showAppDialog<bool>(
    context: context,
    titleText: i18n().pdf_delete_title,
    contentText: i18n().pdf_delete_confirm(pdf.title),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
      AppDialogButton(label: i18n().action_delete_uppercase, result: true, isPrimary: true),
    ],
  );
  if (confirm != true) return;

  await PdfPublicationsDatabase().delete(pdf);
  await CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);
}
