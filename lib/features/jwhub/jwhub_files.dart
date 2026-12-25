import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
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

/// Fenêtre « Télécharger » de JW Documents : un onglet par format, la publication
/// entière puis les articles un par un.
void showJwDownloadDialog(BuildContext context, List<String> urls, {required String title, required int categoryId, int attributeId = 0, String code = '', String pageUrl = ''}) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => _JwDownloadDialog(
      files: groupJwFiles(urls),
      title: title,
      code: code,
      categoryId: categoryId,
      onPick: (url, name, entire) async {
        Navigator.of(dialogContext).pop();
        await downloadAndOpenJwFile(context, url, title: name, categoryId: categoryId, attributeId: attributeId, pageUrl: entire ? pageUrl : '');
      },
    ),
  );
}

class _JwDownloadDialog extends StatelessWidget {
  final List<JwFile> files;
  final String title;
  final String code;
  final int categoryId;
  final void Function(String url, String name, bool entire) onPick;

  const _JwDownloadDialog({required this.files, required this.title, required this.code, required this.categoryId, required this.onPick});

  static const List<String> _order = ['JWPUB', 'PDF', 'DOCX', 'RTF', 'EPUB', 'VIDÉO', 'AUDIO'];

  static String _format(JwFile file) {
    if (file.video) return 'VIDÉO';
    final extension = p.extension(jwFileName(file.url)).replaceFirst('.', '').toUpperCase();
    return extension == 'MP3' ? 'AUDIO' : extension;
  }

  static String _size(int bytes) => bytes >= 1048576 ? '${(bytes / 1048576).round()} MB' : '${(bytes / 1024).ceil()} KB';

  static String _normalize(String value) => value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ').replaceAll('’', "'");

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? AppColors.white : AppColors.black;
    final Color greyColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final Color linkColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    final formats = {for (final file in files) _format(file)}.toList()
      ..sort((a, b) => (_order.indexOf(a) + 100 * (_order.contains(a) ? 0 : 1)).compareTo(_order.indexOf(b) + 100 * (_order.contains(b) ? 0 : 1)));
    PublicationCategory.initialize();
    final category = PublicationCategory.all.firstWhereOrNull((c) => c.id == categoryId);

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s15, bottom: AppSpacing.s8),
          child: Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
        );

    Widget row(JwFile file, bool entire) {
      final info = JwDocsData.fileInfo[file.url];
      // Pour une vidéo, le libellé n'est que la résolution
      final String name = file.video || info == null || info.label.isEmpty ? (file.video ? file.name : jwFileName(file.url)) : info.label;
      return Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.only(start: AppSpacing.s12),
          title: Text(name, style: TextStyle(fontSize: 15, color: textColor)),
          subtitle: info == null || info.size == 0 ? null : Text(_size(info.size), style: TextStyle(fontSize: 12, color: greyColor)),
          trailing: Icon(JwIcons.cloud_arrow_down, color: textColor),
          onTap: () => onPick(file.url, file.video ? title : (info?.label.isNotEmpty == true ? info!.label : title), entire),
        ),
      );
    }

    Widget tab(String format) {
      final all = [for (final file in files) if (_format(file) == format) file];
      bool isEntire(JwFile file) => all.length == 1 || _normalize(JwDocsData.fileInfo[file.url]?.label ?? '') == _normalize(title);
      final entire = all.where(isEntire).toList();
      final articles = all.where((file) => !isEntire(file)).toList();
      return ListView(
        children: [
          if (entire.isNotEmpty) ...[heading('Publication entière'), for (final file in entire) row(file, true)],
          if (articles.isNotEmpty) ...[heading('Articles individuels'), for (final file in articles) row(file, false)],
        ],
      );
    }

    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.s20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 870),
        child: DefaultTabController(
          length: formats.length,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(i18n().action_download, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor))),
                    IconButton(icon: const Icon(JwIcons.x), onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
                const SizedBox(height: AppSpacing.s15),
                Row(
                  children: [
                    CoverPlaceholder(icon: category?.icon ?? JwIcons.publications_pile, width: 64, height: 64),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (category != null) Text(category.getName(), style: TextStyle(fontSize: 13, color: greyColor)),
                          Text(title, style: TextStyle(fontSize: 17, color: linkColor)),
                          if (code.isNotEmpty) Text(code, style: TextStyle(fontSize: 12, color: greyColor)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s15),
                TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [for (final format in formats) Tab(text: format)]),
                Expanded(child: TabBarView(children: [for (final format in formats) tab(format)])),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Publication JWPUB déjà téléchargée depuis la page [pageUrl], ou null.
Publication? downloadedJwPublication(String pageUrl) {
  final saved = AppSharedPreferences().sharedPreferences.getStringList('jwdocs_pub_$pageUrl');
  if (saved == null) return null;
  return PublicationRepository()
      .getAllDownloadedPublications()
      .firstWhereOrNull((pub) => pub.keySymbol == saved[0] && '${pub.issueTagNumber}' == saved[1] && '${pub.mepsLanguage.languageId}' == saved[2]);
}

/// Les titres de section de JW Documents (« Responsable de circonscription »...)
/// reprennent les noms des attributs de publication. Sinon : [fallback].
Future<int> jwAttributeId(String section, int fallback) async {
  String normalize(String value) => value.trim().toLowerCase().replaceAll('’', "'");
  final wanted = normalize(section);
  if (wanted.isEmpty) return fallback;
  PublicationAttribute.initialize();
  for (final attribute in PublicationAttribute.all) {
    // docs.jw.org est chargé en français
    if (normalize(await attribute.getNameAsync(const Locale('fr'))) == wanted) return attribute.id;
  }
  return fallback;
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
Future<void> downloadAndOpenJwFile(BuildContext context, String url, {required String title, required int categoryId, int attributeId = 0, String pageUrl = ''}) async {
  final File? file = await _download(context, url);
  if (file == null || !context.mounted) return;

  final name = p.basename(file.path);
  switch (p.extension(name).toLowerCase()) {
    case '.pdf':
      await _savePdf(file, title: title, categoryId: categoryId, attributeId: attributeId);
    case '.jwpub':
      await _openJwpub(context, file, pageUrl);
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
Future<void> _savePdf(File file, {required String title, required int categoryId, required int attributeId}) async {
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
      attributeId: attributeId,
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

Future<void> _openJwpub(BuildContext context, File file, String pageUrl) async {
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
  // Publication entière d'une page : la page ouvrira désormais directement cette publication
  if (pageUrl.isNotEmpty) {
    await AppSharedPreferences().sharedPreferences.setStringList('jwdocs_pub_$pageUrl', [publication.keySymbol, '${publication.issueTagNumber}', '${publication.mepsLanguage.languageId}']);
  }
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
