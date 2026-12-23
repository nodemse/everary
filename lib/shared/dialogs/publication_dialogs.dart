import 'package:everary/features/study/collections_page.dart';
import 'dart:convert';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:pdfrx/pdfrx.dart' as pdfrx;
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:everary/core/constants/constants.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';
import 'package:everary/features/pdf/pages/pdf_viewer_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Lien de téléchargement d'un document jw.org.
/// - PDF : conservé dans la base des PDF (hors catégorie) et ouvert directement dans [PdfViewerPage],
///   sans dialogue ; une fois téléchargé, il s'ouvre ensuite sans réseau.
/// - Autre format : dialogue de téléchargement.
Future<void> showDocumentDialog(BuildContext context, String? pub, String? docId, String? track, String? issue, String langwritten, String? fileformat) async {
  if (isPdfDownloadFormat(fileformat)) {
    await _openPdfDocument(context, pub, docId, track, issue, langwritten);
    return;
  }

  if(await hasInternetConnection(context: context)) {
    final int? documentId = docId != null ? int.tryParse(docId) : null;
    final int? trackDocument = track != null ? int.tryParse(track) : null;
    final int? issueDocument = issue != null ? int.tryParse(issue) : null;
    final document = await JwApi.fetchDocument(keySymbol: pub, documentId: documentId, track: trackDocument, issueTagNumber: issueDocument, langSymbol: langwritten, fileFormat: fileformat);

    if(document != null) {
      _showFilesDownloadDialog(context, document, langwritten);
    }
  }
}

Future<String?> _showFilesDownloadDialog(BuildContext context, dynamic document, String langwritten) async {
  return showAppDialog<String>(
    context: context,
    useHorizontalPadding: true,
    titleText: document['Title'],
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Afficher les informations importantes ici
        Text(i18n().publication_filename(document['FileName'])),
        Text(i18n().publication_filesize(formatFileSize(document['FileSize']))),
        Text(i18n().publication_fileformat(document['FileFormat'])),
      ],
    ),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase),
      AppDialogButton(
          label: i18n().label_downloaded_uppercase,
          closeDialog: false,
          onPressed: (context) async {
            if(await hasInternetConnection(context: context, type: 'download')) {
              await _downloadAndOpenFile(document['FileUrl']);
            }
          })
      ]
  );
}

/// Télécharge [fileUrl] dans [directory] et décompresse le fichier s'il a été servi en gzip.
Future<File> _downloadUngzipped(String fileUrl, Directory directory) async {
  if (!await directory.exists()) await directory.create(recursive: true);

  // Télécharger le fichier (downloader natif)
  final file = File(await JwApi.downloadFileToDirectory(fileUrl, directory.path));

  // Le client de téléchargement n'applique pas le Content-Encoding : si le CDN a servi le fichier
  // en gzip (octets 1f 8b), on le décompresse, sinon le lecteur PDF le déclare « endommagé ».
  final raf = await file.open();
  final magic = await raf.read(2);
  await raf.close();
  if (magic.length == 2 && magic[0] == 0x1f && magic[1] == 0x8b) {
    await file.writeAsBytes(gzip.decode(await file.readAsBytes()), flush: true);
  }
  return file;
}

/// Renvoie le PDF jw.org d'un lien de téléchargement, en le téléchargeant si besoin (null en cas d'échec).
/// Le fichier est conservé dans [PdfPublicationsDatabase] SANS catégorie
/// ([PdfPublication.noCategoryId]) : absent de la bibliothèque, mais réutilisé à l'ouverture suivante
/// (même document + même langue), sans réseau.
Future<PdfPublication?> _getOrDownloadPdf(BuildContext context, String? pub, String? docId, String? track, String? issue, String langwritten) async {
  try {
    final language = MepsLanguages.fromSymbol(langwritten) ?? EverarySettings().libraryLanguage.value;
    final db = PdfPublicationsDatabase();

    // Symbole stable déduit du lien (pub / numéro / document / piste) : permet de retrouver le fichier déjà téléchargé
    final String keySymbol = [
      'dl',
      if (pub != null && pub.isNotEmpty) pub,
      if (issue != null && issue.isNotEmpty && issue != '0') issue,
      if (docId != null && docId.isNotEmpty) docId,
      if (track != null && track.isNotEmpty && track != '0') track,
    ].join('_');

    final existing = await db.getBySymbol(keySymbol, language);
    if (existing != null && await existing.file.exists()) {
      // Titre illisible enregistré par une ancienne version (glyphes de partition…) : on le recalcule
      if (!_isReadableTitle(existing.title)) {
        final info = await extractPdfInfo(existing.file);
        final String? fixed = info.title;
        if (fixed != null && _isReadableTitle(fixed)) {
          await db.database.update('PdfPublication', {'Title': fixed}, where: 'Id = ?', whereArgs: [existing.id]);
          return await db.getBySymbol(keySymbol, language) ?? existing;
        }
      }
      return existing;
    }

    if (!context.mounted || !await hasInternetConnection(context: context, type: 'download')) return null;

    final document = await JwApi.fetchDocument(
      keySymbol: pub,
      documentId: docId != null ? int.tryParse(docId) : null,
      track: track != null ? int.tryParse(track) : null,
      issueTagNumber: issue != null ? int.tryParse(issue) : null,
      langSymbol: language.symbol,
      fileFormat: 'PDF',
    );
    if (document == null) {
      showBottomMessage(i18n().pdf_import_error);
      return null;
    }

    // Fichier temporaire : la copie définitive est faite par la base
    final file = await _downloadUngzipped(
      document['FileUrl'],
      Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}everary_pdf_download'),
    );

    try {
      final info = await extractPdfInfo(file);
      final String title = (info.title != null && _isReadableTitle(info.title!))
          ? info.title!
          : '${document['Title'] ?? ''}'.isNotEmpty ? document['Title'] : keySymbol;

      final pdf = await db.importPdf(
        source: file,
        keySymbol: keySymbol,
        language: language,
        categoryId: PdfPublication.noCategoryId,
        attributeId: 0,
        year: info.year ?? DateTime.now().year,
        title: title,
      );
      return pdf;
    } finally {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  } catch (e, s) {
    AppLogger.logger.e('Erreur lors du téléchargement ou de l\'ouverture du PDF', error: e, stackTrace: s);
    showBottomMessage(i18n().pdf_import_error);
    return null;
  }
}

/// Un titre est lisible s'il contient au moins 2 lettres, aucun caractère de contrôle et pas de « | »
/// (un « | » trahit un titre qui a avalé l'en-tête « CHANSON | PARTITION SIMPLIFIÉE »).
bool _isReadableTitle(String title) =>
    RegExp(r'\p{L}.*\p{L}', unicode: true).hasMatch(title) &&
    !title.contains('|') &&
    !title.runes.any((c) => c < 32);

/// Ouvre dans [PdfViewerPage] (en grand) le PDF d'un lien de téléchargement jw.org
/// (`https://…/GETPUBMEDIALINKS?docid=…&track=…&langwritten=…` ou `webpubdl://?…`).
Future<void> openPdfDocumentFromLink(BuildContext context, String href, String defaultLangwritten) async {
  final uri = Uri.tryParse(href);
  if (uri == null) return;
  final params = uri.queryParameters;
  await _openPdfDocument(
    context,
    params['pub']?.toLowerCase(),
    params['docid'],
    params['track'],
    params['issue'],
    params['langwritten'] ?? defaultLangwritten,
  );
}

/// Ouvre un PDF jw.org directement dans [PdfViewerPage].
Future<void> _openPdfDocument(BuildContext context, String? pub, String? docId, String? track, String? issue, String langwritten) async {
  final pdf = await _getOrDownloadPdf(context, pub, docId, track, issue, langwritten);
  if (pdf != null) showPage(PdfViewerPage(pdf: pdf));
}

/// true si le lien de téléchargement vise un PDF (format par défaut).
bool isPdfDownloadFormat(String? fileformat) => (fileformat ?? 'PDF').toUpperCase() == 'PDF';

/// Données du dialogue « extrait » pour un lien de téléchargement PDF : le PDF est téléchargé et conservé
/// (voir [_getOrDownloadPdf]) puis chaque page est rendue en image PNG (data URL) pour être affichée
/// dans le dialogue de la WebView.
/// Renvoie { title, pages: [data:image/png;base64,...], pageCount } ou null si le PDF est introuvable.
/// Au plus [maxPages] pages sont rendues, à [pageWidth] pixels de large.
Future<Map<String, dynamic>?> fetchPdfDialogData(
  BuildContext context,
  String? pub,
  String? docId,
  String? track,
  String? issue,
  String langwritten, {
  int maxPages = 40,
  double pageWidth = 1000,
}) async {
  final pdf = await _getOrDownloadPdf(context, pub, docId, track, issue, langwritten);
  if (pdf == null) return null;

  pdfrx.PdfDocument? document;
  try {
    await pdfrx.pdfrxFlutterInitialize();
    document = await pdfrx.PdfDocument.openFile(pdf.file.path);

    final pages = <String>[];
    for (final page in document.pages.take(maxPages)) {
      final double scale = pageWidth / page.width;
      final image = await page.render(fullWidth: pageWidth, fullHeight: page.height * scale);
      if (image == null) continue;
      try {
        // Encodage PNG hors du thread UI
        final png = await compute(_encodePng, (image.pixels, image.width, image.height));
        pages.add('data:image/png;base64,${base64Encode(png)}');
      } finally {
        image.dispose();
      }
    }

    return {
      'title': pdf.title,
      'pages': pages,
      'pageCount': document.pages.length,
    };
  } catch (e, s) {
    AppLogger.logger.e('Rendu du PDF dans le dialogue impossible', error: e, stackTrace: s);
    return null;
  } finally {
    await document?.dispose();
  }
}

/// BGRA8888 -> PNG (exécuté dans un isolate via [compute]).
Uint8List _encodePng((Uint8List, int, int) raw) {
  final image = img.Image.fromBytes(
    width: raw.$2,
    height: raw.$3,
    bytes: raw.$1.buffer,
    order: img.ChannelOrder.bgra,
    numChannels: 4,
  );
  return Uint8List.fromList(img.encodePng(image));
}

/// Fichier qui n'est pas un PDF : enregistré dans le dossier Téléchargements puis ouvert.
Future<void> _downloadAndOpenFile(String fileUrl) async {
  try {
    final Directory downloadDir;
    if (Platform.isAndroid) {
      // getExternalStorageDirectory() n'existe que sur Android
      downloadDir = await getExternalStorageDirectory() ?? Directory('/storage/emulated/0/Download');
    } else {
      downloadDir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    }

    final file = await _downloadUngzipped(fileUrl, downloadDir);
    OpenFile.open(file.path);
  }
  catch (e) {
    AppLogger.logger.e('Erreur lors du téléchargement ou de l\'ouverture du fichier', error: e);
  }
}

/// Affiche le dialogue pour personnaliser et réordonner les versions de la Bible.
/// Affiche le dialogue pour personnaliser et réordonner les versions de la Bible.
Future<bool> showCustomizeVersesDialog(BuildContext context) async {
  List<Publication> allBibles = PublicationRepository().getAllBibles();
  List<Publication> initialOrderedBibles = PublicationRepository().getOrderBibles();

  final List<String> initialKeys = initialOrderedBibles.map((p) => p.getKey()).toList();
  final bool initialVersesInParallel = WebViewSettingsService().versesInParallel;
  final isDarkMode = Theme.of(context).brightness == Brightness.dark;

  // Vrai si le code IETF (ex. "fr", "zh-hans") correspond à la langue de l'appareil
  final deviceLang = ui.PlatformDispatcher.instance.locale.languageCode.toLowerCase();
  bool isDeviceLanguage(String? ietf) =>
      ietf != null && ietf.toLowerCase().split(RegExp(r'[-_]')).first == deviceLang;

  List<Publication> currentOrderedBibles = List.from(initialOrderedBibles);
  bool versesInParallel = initialVersesInParallel;

  final result = await showAppDialog<Map<String, dynamic>>(
    context: context,
    titleText: i18n().label_icon_parallel_translations,
    maxWidth: 400,
    content: StatefulBuilder(
      builder: (context, setState) {
        Set<String> orderedBibleCodes = currentOrderedBibles.map((p) => p.getKey()).toSet();

        List<Publication> otherBibles = allBibles
            .where((p) => !orderedBibleCodes.contains(p.getKey()))
            .toList()
          ..sort((a, b) {
            // Les bibles dans la langue de l'appareil en premier
            final aDevice = isDeviceLanguage(a.mepsLanguage.primaryIetfCode);
            final bDevice = isDeviceLanguage(b.mepsLanguage.primaryIetfCode);
            if (aDevice != bDevice) return aDevice ? -1 : 1;

            int langCompare = a.mepsLanguage.symbol.compareTo(b.mepsLanguage.symbol);
            if (langCompare != 0) return langCompare;
            return a.shortTitle.compareTo(b.shortTitle);
          });

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: CustomScrollView(
                shrinkWrap: true,
                slivers: [
                  // Section 1: Explication
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(25, 10, 25, 10),
                      child: Text(
                        i18n().messages_help_download_bibles,
                        style: const TextStyle(fontSize: 15, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  
                  // Section 1.2: Toggle versets côté à côté (Enveloppé dans Material)
                  SliverToBoxAdapter(
                    child: Material(
                      color: Colors.transparent,
                      child: SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
                        title: Text(
                          i18n().label_verses_side_by_side,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                        subtitle: Text(
                          i18n().message_verses_side_by_side,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
                          ),
                        ),
                        value: versesInParallel,
                        onChanged: (bool value) {
                          setState(() {
                            WebViewSettingsService().updateVersesInParallel(value);
                            versesInParallel = value;
                          });
                        },
                      ),
                    ),
                  ),

                  // Section 2: Liste réordonnable des bibles actives
                  SliverReorderableList(
                    itemCount: currentOrderedBibles.length,
                    onReorder: (int oldIndex, int newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) newIndex -= 1;
                        final Publication item = currentOrderedBibles.removeAt(oldIndex);
                        currentOrderedBibles.insert(newIndex, item);
                      });
                    },
                    itemBuilder: (context, index) {
                      final bible = currentOrderedBibles[index];
                      final bool isLastBible = currentOrderedBibles.length == 1;

                      return Material(
                        key: ValueKey(bible.getKey()),
                        color: Colors.transparent,
                        child: ReorderableDelayedDragStartListener(
                          index: index,
                          child: Column(
                            children: [
                              ListTile(
                                dense: true,
                                visualDensity: const VisualDensity(vertical: -2),
                                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
                                leading: GestureDetector(
                                  onTap: isLastBible ? null : () {
                                    setState(() {
                                      currentOrderedBibles.removeWhere((p) => p.getKey() == bible.getKey());
                                    });
                                  },
                                  child: CircleAvatar(
                                    radius: 13,
                                    backgroundColor: isLastBible ? Colors.grey[300] : Colors.red,
                                    child: const Icon(Icons.remove, color: AppColors.white, size: 19),
                                  ),
                                ),
                                title: Text(
                                  bible.mepsLanguage.vernacularName ?? bible.mepsLanguage.englishName ?? '',
                                  style: TextStyle(fontSize: 15, color: isDarkMode ? AppColors.white : AppColors.black),
                                ),
                                subtitle: Text(
                                  bible.shortTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
                                  ),
                                ),
                                trailing: ReorderableDragStartListener(
                                  index: index,
                                  child: Icon(
                                    Icons.drag_handle,
                                    size: 22,
                                    color: isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
                                  ),
                                ),
                              ),
                              Divider(color: isDarkMode ? AppColors.black : AppColors.greyF1F1F1, height: 1),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  // Section 3: Autres bibles disponibles
                  if (otherBibles.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20, vertical: AppSpacing.s10),
                            child: Text(
                              i18n().label_not_included_uppercase,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.greyC0C0C0,
                              ),
                            ),
                          ),
                          Divider(color: isDarkMode ? AppColors.black : AppColors.greyF1F1F1, height: 1),
                        ],
                      ),
                    ),

                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final bible = otherBibles[index];
                          return Material(
                            color: Colors.transparent,
                            child: Column(
                              children: [
                                ListTile(
                                  dense: true,
                                  visualDensity: VisualDensity.compact,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
                                  leading: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        currentOrderedBibles.add(bible);
                                      });
                                    },
                                    child: const CircleAvatar(
                                      radius: 13,
                                      backgroundColor: Colors.green,
                                      child: Icon(JwIcons.plus, color: AppColors.white, size: 19),
                                    ),
                                  ),
                                  title: Text(
                                    bible.mepsLanguage.vernacularName ?? bible.mepsLanguage.englishName ?? '',
                                    style: TextStyle(fontSize: 15, color: isDarkMode ? AppColors.white : AppColors.black),
                                  ),
                                  subtitle: Text(
                                    bible.shortTitle,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
                                    ),
                                  ),
                                ),
                                Divider(color: isDarkMode ? AppColors.black : AppColors.greyF1F1F1, height: 1),
                              ],
                            ),
                          );
                        },
                        childCount: otherBibles.length,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_done_uppercase,
        closeDialog: false,
        onPressed: (buildContext) {
          Navigator.of(buildContext).pop({
            'bibles': currentOrderedBibles,
            'versesInParallel': versesInParallel,
          });
        },
      ),
    ],
  );

  // --- LOGIQUE DE RETOUR RESTÉE INTACTE ---
  if (result != null) {
    final List<Publication> finalBibles = result['bibles'];
    final bool finalVersesInParallel = result['versesInParallel'];
    
    WebViewSettingsService().updateBiblesSet(finalBibles);
    
    final resultKeys = finalBibles.map((p) => p.getKey()).toList();
    bool hasChanges = false;

    if (initialKeys.length != resultKeys.length) {
      hasChanges = true;
    } 
    else {
      for (int i = 0; i < initialKeys.length; i++) {
        if (initialKeys[i] != resultKeys[i]) {
          hasChanges = true;
          break;
        }
      }
    }

    if(initialVersesInParallel != finalVersesInParallel) {
      hasChanges = true;
    }

    return hasChanges;
  }
  return false;
}

// Remplacez votre fonction _showActionSheet par celle-ci
///
/// [imagePath] : chemin local, `file://` ou URL `http(s)` (téléchargée à la demande pour
/// enregistrer / partager / ajouter à une playlist). [globalCoordinates] : true quand
/// [clientX]/[clientY] sont déjà des coordonnées d'écran (cas des widgets Flutter).
/// [extraItems] : entrées supplémentaires affichées en haut du menu (ex. « Ouvrir la référence »).
void showFloatingMenuAtPosition(
  BuildContext context,
  String imagePath,
  double clientX,
  double clientY, {
  bool globalCoordinates = false,
  List<({String label, IconData icon, VoidCallback onTap})>? extraItems,
}) {
  final String cleanPath = imagePath.startsWith('file://')
        ? Uri.parse(imagePath).toFilePath()
        : imagePath;

  // 1. Récupérer la taille de l'écran et la position du WebView
  // Le contexte peut appartenir à un sliver (grille, liste...) : pas de RenderBox, donc pas de décalage
  // (les coordonnées reçues sont alors déjà globales).
  final RenderObject? renderObject = context.findRenderObject();
  final Offset webViewPosition = (!globalCoordinates && renderObject is RenderBox)
      ? renderObject.localToGlobal(Offset.zero)
      : Offset.zero;

  // 2. Calculer la position globale du clic
  // Coordonnée X globale : Position du WebView + X dans le WebView
  final double globalX = webViewPosition.dx + clientX;
  // Coordonnée Y globale : Position du WebView + Y dans le WebView
  final double globalY = webViewPosition.dy + clientY;

  // 3. Définir la zone du PopUp Menu (RelativeRect)
  // Nous définissons la position de départ (top-left corner) du menu.
  final RelativeRect position = RelativeRect.fromLTRB(
    globalX, // Position de départ X
    globalY, // Position de départ Y
    MediaQuery.of(context).size.width - globalX, // Marge droite (le reste de l'écran)
    MediaQuery.of(context).size.height - globalY, // Marge bas (le reste de l'écran)
  );

  // 4. Créer les éléments de menu (comme dans l'exemple précédent)
  final List<PopupMenuEntry<String>> items = <PopupMenuEntry<String>>[
    for (int i = 0; i < (extraItems?.length ?? 0); i++)
      AppPopupMenuItem<String>(
        value: 'extra_$i',
        child: ListTile(
          dense: true,
          leading: Icon(extraItems![i].icon, color: Theme.of(context).primaryColor),
          title: Text(extraItems[i].label),
        ),
      ),
    AppPopupMenuItem<String>(
      value: 'save',
      child: ListTile(
        dense: true,
        leading: Icon(JwIcons.cloud_arrow_down, color: Theme.of(context).primaryColor),
        title: Text(i18n().action_save_image),
      ),
    ),
    AppPopupMenuItem<String>(
      value: 'share',
      child: ListTile(
        dense: true,
        leading: Icon(JwIcons.share, color: Theme.of(context).primaryColor),
        title: Text(i18n().action_share_image),
      ),
    ),
    AppPopupMenuItem<String>(
      value: 'playlist',
      child: ListTile(
        dense: true,
        leading: Icon(JwIcons.list_play, color: Theme.of(context).primaryColor),
        title: Text(i18n().action_add_to_playlist),
      ),
    ),
  ];

  // 5. Afficher le menu
  showMenu<String>(
    context: context,
    position: position,
    items: items,
    elevation: 8.0,
    useRootNavigator: true,
  ).then((String? value) async {
    if (value == null) return;
    // Entrée supplémentaire : pas besoin de l'image
    if (value.startsWith('extra_')) {
      extraItems?[int.parse(value.substring(6))].onTap();
      return;
    }
    // URL : on télécharge d'abord l'image (nom d'origine conservé)
    final String? localPath = await _resolveLocalImage(cleanPath);
    if (localPath == null) {
      showBottomMessage(i18n().error_generic);
      return;
    }
    if (value == 'save') {
      _saveImage(localPath);
    }
    else if (value == 'share') {
      _shareImage(localPath);
    }
    else if (value == 'playlist') {
      if (context.mounted) showAddItemToPlaylistDialog(context, localPath);
    }
  });
}

/// Chemin local d'une image : tel quel si c'est déjà un fichier, sinon téléchargement dans le
/// dossier temporaire (en gardant le nom du fichier distant).
Future<String?> _resolveLocalImage(String source) async {
  if (!source.startsWith('http')) return source;
  try {
    final Uri uri = Uri.parse(source);
    final String name = uri.pathSegments.isNotEmpty && uri.pathSegments.last.isNotEmpty
        ? Uri.decodeComponent(uri.pathSegments.last)
        : 'image.jpg';
    final Directory dir = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}everary_images');
    await dir.create(recursive: true);
    final File file = File('${dir.path}${Platform.pathSeparator}$name');
    if (!file.existsSync()) {
      if (isNetworkBlockedByOfflineMode) return null; // mode hors ligne
      final response = await http.get(uri);
      if (response.statusCode != 200) return null;
      await file.writeAsBytes(response.bodyBytes);
    }
    return file.path;
  } catch (_) {
    return null;
  }
}

// NOTE: L'enregistrement nécessite des packages comme `http` et `image_downloader`
Future<void> _saveImage(String imagePath) async {
  await Gal.putImage(imagePath, album: '${Constants.appName} Images');
  showBottomMessage('Image enregistrée dans l\'album ${Constants.appName} Images.');
}

// Le partage de l'URL est simple avec `share_plus`
void _shareImage(String imagePath) async {
  try {
    // Partage directement l'URL de l'image.
    // Sous Windows, le partage exige un chemin absolu aux séparateurs « \ » homogènes
    // (le chemin construit avec « / » faisait échouer la fenêtre de partage).
    String normalized = File(imagePath).absolute.path;

    // Extension → type MIME (la fenêtre de partage Windows en a besoin pour proposer des cibles)
    final String ext = normalized.split('.').last.toLowerCase();
    final String mime = switch (ext) {
      'png' => 'image/png',
      'gif' => 'image/gif',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    if (Platform.isWindows) {
      // Copie temporaire dans un dossier court (évite les chemins à rallonge), en gardant le nom d'origine
      final String originalName = normalized.split(RegExp(r'[/\\]')).last;
      final Directory shareDir = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}everary_share');
      await shareDir.create(recursive: true);
      final File copy = File('${shareDir.path}${Platform.pathSeparator}$originalName');
      await File(normalized).copy(copy.path);
      normalized = copy.path;
    }

    await SharePlus.instance.share(
        ShareParams(
          title: "Partage de l'image",
          // La miniature d'aperçu n'est pas gérée sous Windows
          previewThumbnail: Platform.isWindows ? null : XFile(normalized),
          files: [XFile(normalized, mimeType: mime)],
        )
    );
  } catch (e) {
    print('Erreur lors du partage : $e');
  }
}

/// Résout le média vidéo depuis le lien `data-video` (même logique que le handler 'onVideoClick').
Future<Media?> resolveVideoFromLink(String link, String defaultLangSymbol) async {
  final uri = Uri.parse(link);
  final String? pub = uri.queryParameters['pub']?.toLowerCase();
  final int? issue = int.tryParse(uri.queryParameters['issue'] ?? '');
  final int? docId = int.tryParse(uri.queryParameters['docid'] ?? '');
  final int? track = int.tryParse(uri.queryParameters['track'] ?? '');
  final String langwritten = uri.queryParameters['langwritten'] ?? uri.queryParameters['wtlocale'] ?? defaultLangSymbol;
  final int? langId = int.tryParse(uri.queryParameters['langId'] ?? '');

  // Lien jw.org sans pub/issue/docid : pas de média local identifiable
  if (pub == null && issue == null && docId == null) return null;

  final Media? media = await MediatorDatabase().getMediaItem(
    keySymbol: pub,
    track: track,
    documentId: docId,
    issueTagNumber: issue,
    mepsLanguage: langId ?? langwritten,
    isVideo: true,
  );
  if (media != null) return media;

  return await JwApi.getVideoFromPub(pub: pub, issue: issue, docId: docId, track: track, langId: langId ?? 0);
}

/// Appui long sur une vidéo dans le WebView : popup menu proposant de la télécharger.
Future<void> showVideoFloatingMenuAtPosition(BuildContext context, String link, String defaultLangSymbol, double clientX, double clientY) async {
  final Media? resolved = await resolveVideoFromLink(link, defaultLangSymbol);
  if (resolved is! Video || !context.mounted) return;
  final Video video = resolved;

  final RenderBox renderBox = context.findRenderObject() as RenderBox;
  final Offset webViewPosition = renderBox.localToGlobal(Offset.zero);
  final double globalX = webViewPosition.dx + clientX;
  final double globalY = webViewPosition.dy + clientY;

  final RelativeRect position = RelativeRect.fromLTRB(
    globalX,
    globalY,
    MediaQuery.of(context).size.width - globalX,
    MediaQuery.of(context).size.height - globalY,
  );

  // Même contenu que le menu « ... » d'une vidéo dans showMediaDialog.
  // tapPosition : le menu des résolutions s'ouvre là où on a appuyé (et plus en haut à gauche).
  final Offset tapPosition = Offset(globalX, globalY);

  final List<PopupMenuEntry<dynamic>> items = <PopupMenuEntry<dynamic>>[
    getMediaShareItem(context, video),
    if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, video),
    getMediaAddPlaylistItem(context, video),
    getVideoLanguagesItem(context, video),
    getMediaFavoriteItem(video),
    getMediaCollectionItem(video),
    if (!video.isDownloadingNotifier.value) getVideoDownloadItem(context, video, tapPosition: tapPosition),
    getShowSubtitlesItem(context, video),
    getCopySubtitlesItem(context, video),
  ];

  await showMenu<dynamic>(
    context: context,
    position: position,
    items: items,
    elevation: 8.0,
    useRootNavigator: true,
  );
}

void showMediaDialog(BuildContext context, List<Media> items) {
  final symbolPriority = {'sjjm': 1, 'sjjc': 2, 'pksjj': 3};

  final sortedItems = items.toList()
    ..sort((a, b) => (symbolPriority[a.keySymbol] ?? 99)
        .compareTo(symbolPriority[b.keySymbol] ?? 99));

  final audios = sortedItems.whereType<Audio>().toList();
  final videos = sortedItems.whereType<Video>().toList();

  showAppDialog(
    context: context,
    content: Builder(
      builder: (dialogContext) {
        // CORRECTION : On enveloppe le tout dans un widget Material 
        // pour que les ListTile puissent peindre leurs effets d'encre et leur fond.
        return Material(
          color: Colors.transparent, // Garde la couleur de fond du dialogue d'origine
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (audios.isNotEmpty) ...[
                  buildSectionHeader(dialogContext, i18n().pub_type_audio_programs),
                  ...audios.map((audio) => buildMediaTile(dialogContext, audio)),
                ],
                if (videos.isNotEmpty) ...[
                  buildSectionHeader(dialogContext, i18n().label_videos),
                  ...videos.map((video) => buildMediaTile(dialogContext, video)),
                ],
                // Astuce de diagnostic : Si les listes sont vides, on affiche un message pour comprendre
                if (audios.isEmpty && videos.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      "Aucun média disponible",
                      style: TextStyle(color: Theme.of(dialogContext).colorScheme.onSurface),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
    ],
  );
}

// Widget pour les titres de section (Gris clair)
Widget buildSectionHeader(BuildContext context, String title) {
  bool isDark = Theme.of(context).brightness == Brightness.dark;
  return Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(vertical: AppSpacing.s4, horizontal: AppSpacing.s16),
    color: isDark ? AppColors.grey282828 : AppColors.greyD8D8D8,
    child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppColors.white : AppColors.black)),
  );
}

// Widget pour chaque ligne de média
// Widget pour chaque ligne de média
Widget buildMediaTile(BuildContext context, Media media) {
  final imageUrl = media.images?.squareImageUrl ?? media.images?.squareFullSizeImageUrl;

  // CORRECTION : On enveloppe le ListTile dans un Material pour isoler ses effets d'encre
  return Material(
    color: Colors.transparent, // Transparent pour laisser voir le fond du dialogue
    child: ListTile(
      leading: SizedBox(
        width: 50,
        height: 50,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // L'image mise en cache
            ClipRRect(
              borderRadius: BorderRadius.zero, // Rectangle strict comme demandé
              child: ImageCachedWidget(
                imageUrl: imageUrl,
                // On utilise l'icône correspondante si l'image charge mal
                icon: media is Video ? JwIcons.video : JwIcons.headphones__simple,
                height: 50,
                width: 50,
              ),
            ),
            // L'icône de téléchargement superposée au centre (style JW Library)
            Icon(
              JwIcons.cloud_arrow_down, 
              color: AppColors.white.withValues(alpha: 0.9),
              size: 24,
            ),
          ],
        ),
      ),
      title: Text(
        media.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 14),
      ),
      subtitle: Text(formatDuration(media.duration)),
      trailing: RepaintBoundary(
        child: PopupMenuButton(
          useRootNavigator: true,
          popUpAnimationStyle: AnimationStyle.lerp(
            const AnimationStyle(curve: Curves.ease),
            const AnimationStyle(curve: Curves.ease),
            0.5,
          ),
          icon: Icon(JwIcons.three_dots_horizontal, color:  jwIconColor(context, AppColors.grey9D9D9D)),
          itemBuilder: (context) => media is Audio
              ? [
            getMediaShareItem(context, media),
            if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, media),
            getMediaAddPlaylistItem(context, media),
            getAudioLanguagesItem(context, media),
            getMediaFavoriteItem(media),
            getMediaCollectionItem(media),
            if (media.isDownloadedNotifier.value && !media.isDownloadingNotifier.value) getAudioDownloadItem(context, media),
            getAudioLyricsItem(context, media),
            getCopyLyricsItem(media)
          ] : media is Video ? [
            getMediaShareItem(context, media),
            if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, media),
            getMediaAddPlaylistItem(context, media),
            getVideoLanguagesItem(context, media),
            getMediaFavoriteItem(media),
            getMediaCollectionItem(media),
            if (!media.isDownloadingNotifier.value) getVideoDownloadItem(context, media),
            getShowSubtitlesItem(context, media),
            getCopySubtitlesItem(context, media),
          ]
              : [],
        ),
      ),
      onTap: () {
        Navigator.pop(context);
        if (media is Video) {
          media.showPlayer(context);
        } 
        else {
          media.showPlayer(context);
        }
      },
    ),
  );
}