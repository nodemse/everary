import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/media_collections_database.dart';
import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/data/jwpub/jwpub_import.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/features/video/pages/video_player_page.dart';
import 'package:everary/features/jwhub/jwhub_file_groups.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/features/pdf/pages/pdf_viewer_page.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/media_import_service.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/confirm_dialog.dart';
import 'package:everary/shared/dialogs/messages.dart';

String jwFileName(String url) => Uri.parse(url).pathSegments.last;

/// « Vidéo 720p », « PDF », « JWPUB »...
String jwFileLabel(String url) {
  final name = jwFileName(url);
  final extension = p.extension(name).toLowerCase();
  if (jwVideoExtensions.contains(extension)) {
    final resolution = RegExp(r'_r(\d+)P\.', caseSensitive: false).firstMatch(name)?.group(1);
    return resolution == null ? 'Vidéo' : 'Vidéo ${resolution}p';
  }
  return extension == '.mp3' ? 'Audio' : extension.replaceFirst('.', '').toUpperCase();
}

IconData jwFileIcon(String url) {
  final extension = p.extension(jwFileName(url)).toLowerCase();
  if (jwVideoExtensions.contains(extension)) return JwIcons.video;
  return extension == '.pdf' ? JwIcons.document_pdf : JwIcons.document;
}

/// Choix du fichier à télécharger (une seule entrée par vidéo, quelle que soit la résolution).
void showJwDownloadDialog(BuildContext context, List<String> urls, {required String title, required int categoryId}) {
  showAppDialog<void>(
    context: context,
    titleText: i18n().action_download,
    content: Builder(
      builder: (dialogContext) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final file in groupJwFiles(urls))
              Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: Icon(jwFileIcon(file.url), color: Theme.of(context).primaryColor),
                  title: Text(file.video ? i18n().label_video : jwFileLabel(file.url)),
                  subtitle: Text(file.video ? file.name : jwFileName(file.url)),
                  trailing: const Icon(JwIcons.cloud_arrow_down),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    downloadAndOpenJwFile(context, file.url, title: title, categoryId: categoryId);
                  },
                ),
              ),
          ],
        ),
      ),
    ),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );
}

bool isJwVideo(String url) => jwVideoExtensions.contains(p.extension(jwFileName(url)).toLowerCase());

/// Lit la vidéo en ligne, à la résolution de ce fichier, sans la télécharger.
Future<void> playJwVideo(BuildContext context, String url, {required String title}) async {
  if (!await hasInternetConnection(context: context, type: 'stream')) return;
  final label = RegExp(r'_r(\d+P)\.', caseSensitive: false).firstMatch(jwFileName(url))?.group(1)?.toLowerCase() ?? '720p';
  showPage(VideoPlayerPage(
    media: Video(title: title, naturalKey: jwFileName(url), fileUrl: url),
    onlineVideo: [
      {'mimetype': 'video/mp4', 'label': label, 'progressiveDownloadURL': url, 'title': title},
    ],
    recordHistory: false,
  ));
}

/// Télécharge un fichier de JW Documents puis l'ouvre dans l'application.
/// Un PDF est rangé directement dans la catégorie [categoryId], sous le titre [title].
Future<void> downloadAndOpenJwFile(BuildContext context, String url, {required String title, required int categoryId}) async {
  final File? file = await _download(context, url);
  if (file == null || !context.mounted) return;

  final name = p.basename(file.path);
  switch (p.extension(name).toLowerCase()) {
    case '.pdf':
      await _savePdf(file, title: title, categoryId: categoryId);
    case '.jwpub':
      await _openJwpub(context, file);
    case '.mp4' || '.m4v' || '.3gp' || '.mp3':
      await _openMedia(context, file);
    default:
      // Word, RTF... : l'application ne sait pas les lire
      await OpenFile.open(file.path);
  }
}

Future<File?> _download(BuildContext context, String url) async {
  final directory = await getTemporaryDirectory();
  final file = File(p.join(directory.path, jwFileName(url)));
  final progress = ValueNotifier<double?>(null);
  final cancel = CancelToken();
  if (!context.mounted) return null;

  final navigator = Navigator.of(context, rootNavigator: true);
  bool dialogOpen = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      title: Text(jwFileName(url)),
      content: ValueListenableBuilder<double?>(
        valueListenable: progress,
        builder: (_, value, _) => LinearProgressIndicator(value: value),
      ),
      actions: [
        TextButton(onPressed: cancel.cancel, child: Text(i18n().action_cancel_uppercase)),
      ],
    ),
  ).then((_) => dialogOpen = false);

  try {
    // Lien signé : aucun cookie n'est nécessaire
    await Dio().download(url, file.path, cancelToken: cancel, onReceiveProgress: (received, total) {
      if (total > 0) progress.value = received / total;
    });
    return file;
  } catch (e) {
    debugPrint('JW Documents : téléchargement impossible ($e)');
    // Les liens expirent : revenir en arrière et rouvrir la page en donne de nouveaux
    if (!cancel.isCancelled) showBottomMessage('Téléchargement impossible. Rouvrez la page puis réessayez.');
    return null;
  } finally {
    if (dialogOpen) navigator.pop();
  }
}

/// Enregistre le PDF dans la bibliothèque sans rien demander, puis l'ouvre.
Future<void> _savePdf(File file, {required String title, required int categoryId}) async {
  final parsed = PdfPublication.parseFileName(file.path);
  final String keySymbol = parsed?.keySymbol ??
      p.basenameWithoutExtension(file.path).replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_').toLowerCase();
  // docs.jw.org est chargé en français
  final language = parsed?.language ?? MepsLanguages.fromSymbol('F') ?? EverarySettings().libraryLanguage.value;

  try {
    final info = await extractPdfInfo(file);
    final pdf = await PdfPublicationsDatabase().importPdf(
      source: file,
      keySymbol: keySymbol,
      language: language,
      categoryId: categoryId,
      attributeId: PublicationAttribute.all.first.id,
      year: info.year ?? DateTime.now().year,
      title: title,
    );
    await file.delete();
    await CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);
    if (pdf != null) showPage(PdfViewerPage(pdf: pdf));
  } catch (e) {
    debugPrint('JW Documents : PDF non enregistré ($e)');
    showBottomMessage(i18n().pdf_import_error);
  }
}

Future<void> _openJwpub(BuildContext context, File file) async {
  final publication = await jwpubUnzip(
    await file.readAsBytes(),
    onUnofficialSignature: (result) => showJwpubUnofficialSignatureDialog(context, result: result),
  );
  await file.delete();
  if (publication == null) {
    showBottomMessage(i18n().message_file_import_fail);
    return;
  }
  CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);
  showPage(PublicationMenuPage(publication: publication));
}

/// Ajoute la vidéo ou l'audio à la médiathèque puis le lit.
Future<void> _openMedia(BuildContext context, File file) async {
  final name = p.basename(file.path);
  final service = MediaImportService();
  await service.importFiles([ImportSource(file: file, isTemp: true)], context: context);
  // La liste se vide quand l'import est terminé et sa fenêtre fermée
  while (service.items.isNotEmpty) {
    await Future.delayed(const Duration(milliseconds: 300));
  }

  final database = MediaCollectionsDatabase();
  final Media? media = <Media>[...database.videos, ...database.audios]
      .where((m) => m.filePath != null && p.basename(m.filePath!) == name)
      .firstOrNull;
  if (media != null && context.mounted) await media.showPlayer(context);
}
