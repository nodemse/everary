
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/bookmark.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

String getArticleClass(Publication publication, Document document, {MepsLanguage? language}) {
  final isBible = document.isBibleChapter();
  final type = isBible ? 'bible' : 'document';
  final keySymbol = publication.keySymbol;
  final docClass = document.classType;
  final docId = document.documentId;
  final scriptName = publication.mepsLanguage.script.internalName;
  final languageSymbol = language?.symbol ?? publication.mepsLanguage.symbol;
  final direction = language?.isRtl ?? publication.mepsLanguage.isRtl ? 'rtl' : 'ltr';

  String showRuby = '';
  if(document.hasPronunciationGuide) {
    final languageCode =
        language?.primaryIetfCode ?? publication.mepsLanguage.primaryIetfCode ?? '';
    if (languageCode == 'ja' && WebViewSettingsService().isFuriganaActive) {
      showRuby = 'showRuby';
    }
    else if (languageCode.contains('cmn') && WebViewSettingsService().isPinyinActive) {
      showRuby = 'showRuby';
    }
    else if (WebViewSettingsService().isYaleActive) {
      showRuby = 'showRuby';
    }
  }

  String classString = [
    type,
    'jwac',
    'pub-$keySymbol',
    'docClass-$docClass',
    'docId-$docId',
    'ms-$scriptName',
    'ml-$languageSymbol',
    'dir-$direction',
    'layout-reading',
    'layout-sidebar',
    showRuby
  ].join(' ');

  return classString;
}

Future<double?> showFontSizeDialog(BuildContext context, WebviewPlusController? controller) async {
  double fontSize = WebViewSettingsService().fontSize;

  return showAppDialog<double>(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().action_text_settings,
    content: StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(JwIcons.text_size_small),
                Icon(JwIcons.text_size_large),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                valueIndicatorShape: const RectangularSliderValueIndicatorShape(),
                valueIndicatorColor: jwAccentFill(context),
                valueIndicatorTextStyle: const TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                ),
              ),
              child: Slider(
                padding: EdgeInsets.zero,
                value: fontSize,
                min: 10.0,
                max: 45.0,
                divisions: 30,
                label: "${fontSize.toInt()} px",
                onChanged: (value) {
                  setState(() {
                    fontSize = value;
                  });
              
                  // Mise à jour en temps réel dans la WebView
                  controller?.evaluateJavascript("changeFontSize('$fontSize');");
                  WebViewSettingsService().updateFontSize(fontSize);
                  AppSharedPreferences().setFontSize(fontSize);
                },
              ),
            ),
          ],
        );
      },
    ),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_done_uppercase,
        closeDialog: true
      ),
    ],
  );
}

Future<String?> showHtmlDialog(BuildContext context, String html) async {
  final TextEditingController htmlController = TextEditingController(text: html);

  return showAppDialog<String>(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().html_editor_title,
    content: TextField(
      controller: htmlController,
      maxLines: null,
      expands: true,
      keyboardType: TextInputType.multiline,
      textAlignVertical: TextAlignVertical.top,
      decoration: InputDecoration(
        border: InputBorder.none,
        labelText: i18n().html_editor_placeholder,
      ),
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_copy_uppercase,
        closeDialog: false,
        onPressed: (context) {
          Clipboard.setData(ClipboardData(text: htmlController.text));
        },
      ),
      AppDialogButton(
        label: i18n().action_close_upper,
        closeDialog: true,
      ),
    ],
  );
}

void showAudioPopupMenu(BuildContext context, Publication publication, Document document, int audioIndex) async {
  // Définition d'un décalage vertical
  const double verticalOffset = 50.0;

  // 1. Calcul de la position du menu
  final RenderBox button = context.findRenderObject() as RenderBox;

  // Point supérieur gauche décalé de 50 pixels vers le bas
  final Offset topLeft = button.localToGlobal(Offset.zero).translate(0.0, verticalOffset);

  // Point inférieur droit décalé de 50 pixels vers le bas
  final Offset bottomRight = button.localToGlobal(button.size.bottomRight(Offset.zero)).translate(0.0, verticalOffset);

  // Création du RelativeRect avec les points décalés
  final RelativeRect position = RelativeRect.fromRect(
    Rect.fromPoints(
      topLeft,
      bottomRight,
    ),
    Offset.zero & MediaQuery.of(context).size,
  );

  // 2. Affichage du menu et attente du choix de l'utilisateur
  // Nous utilisons String comme type de retour pour le showMenu.
  final String? result = await showMenu<String>(
    context: context,
    position: position,
    items: <PopupMenuEntry<String>>[
      // Écouter l'audio
      AppPopupMenuItem<String>(
        value: 'listen', // Utilisation de la constante String
        child: ListTile(
          dense: true,
          leading: Icon(JwIcons.play, color: Theme.of(context).primaryColor),
          title: Text(i18n().action_play_audio),
        ),
      ),
      // Télécharger l'audio
      AppPopupMenuItem<String>(
        value: 'download', // Utilisation de la constante String
        child: ListTile(
          dense: true,
          leading: Icon(publication.audiosNotifier.value.elementAt(audioIndex).isDownloadedNotifier.value ? JwIcons.trash : JwIcons.cloud_arrow_down, color: Theme.of(context).primaryColor),
          title: Text(publication.audiosNotifier.value.elementAt(audioIndex).isDownloadedNotifier.value ? i18n().action_delete_audio : i18n().action_download_audio),
        ),
      ),
    ],
  );

  // 3. Gestion du résultat
  if (result != null) {
    switch (result) {
      case 'listen':
        showAudioPlayerPublicationLink(context, publication, audioIndex);
        break;

      case 'download':
        if(publication.audiosNotifier.value.elementAt(audioIndex).isDownloadedNotifier.value) {
          publication.audiosNotifier.value.elementAt(audioIndex).remove(context);
        }
        else {
          publication.audiosNotifier.value.elementAt(audioIndex).download(context);
        }
        break;

      default:
        return;
    }
  }
}

/// Marque-page sur N'IMPORTE QUEL document connu par son id MEPS, la clé de sa publication et sa langue :
/// même s'il n'existe ni dans le catalogue, ni dans les collections de publications (document d'une
/// publication non téléchargée, actualité...). Un marque-page ne dépend que de la clé de la publication,
/// de son numéro et de la langue : à défaut de publication connue, on en crée une minimale.
Future<Bookmark?> showBookmarkDialogForDocument(
  BuildContext context, {
  required int mepsDocumentId,
  required String keySymbol,
  required int mepsLanguageId,
  int issueTagNumber = 0,
  String? title,
  String? snippet,
}) async {
  Publication? publication;
  try {
    // Catalogue + collections (le dépôt de publications est consulté en premier par searchPub).
    publication = await CatalogDatabase().searchPub(keySymbol, issueTagNumber, mepsLanguageId);
  } catch (_) {}

  publication ??= Publication(
    id: 0,
    mepsLanguage: MepsLanguages.fromId(mepsLanguageId) ?? EverarySettings().libraryLanguage.value,
    category: PublicationCategory.all.first,
    attributes: [],
    title: title ?? '',
    shortTitle: title ?? '',
    keySymbol: keySymbol,
    issueTagNumber: issueTagNumber,
  );

  if (!context.mounted) return null;

  return showBookmarkDialog(
    context,
    publication,
    mepsDocumentId: mepsDocumentId,
    title: title,
    snippet: snippet ?? '',
    blockType: 0,
    blockIdentifier: null,
  );
}

Future<Bookmark?> showBookmarkDialog(BuildContext context, Publication publication, {WebviewPlusController? webViewController, int? mepsDocumentId, int? bookNumber, int? chapterNumber, String? title, String? snippet, int? blockType, int? blockIdentifier}) async {
  publication.documentsManager ??= DocumentsManager(publication: publication);

  // Initialise uniquement les signets si la publication n'est pas téléchargée
  bool isDownloaded = publication.isDownloadedNotifier.value;
  await publication.documentsManager!.initializeDatabaseAndData(
    fromMenu: !isDownloaded,
  );

  List<Bookmark> bookmarks = publication.documentsManager?.bookmarks ?? [];

  bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

  const List<Color> lightBookmarkColors = [
    AppColors.bookmarkLight0,
    AppColors.bookmarkLight1,
    AppColors.bookmarkLight2,
    AppColors.bookmarkLight3,
    AppColors.bookmarkLight4,
    AppColors.bookmarkLight5,
    AppColors.bookmarkLight6,
    AppColors.bookmarkLight7,
    AppColors.bookmarkLight8,
    AppColors.bookmarkLight9,
  ];

  const List<Color> darkBookmarkColors = [
    AppColors.bookmarkDark0,
    AppColors.bookmarkDark1,
    AppColors.bookmarkDark2,
    AppColors.bookmarkDark3,
    AppColors.bookmarkDark4,
    AppColors.bookmarkDark5,
    AppColors.bookmarkDark6,
    AppColors.bookmarkDark7,
    AppColors.bookmarkDark8,
    AppColors.bookmarkDark9,
  ];

  // Publication lue en ligne (rien de téléchargé) : le titre court peut être vide -> on retombe sur le titre
  // complet, le symbole, puis le titre du document ouvert.
  // Article en ligne (jw.org) : sa « publication » n'est qu'un symbole, le titre de l'article est bien plus parlant.
  final bool isWebArticle = publication.id == -1 || publication.category.type == 'Web';
  final String bookmarkPublicationTitle = [
    if (isWebArticle) title ?? '',
    publication.getShortTitle(),
    publication.getTitle(),
    if (!isWebArticle) title ?? '',
    publication.keySymbol,
  ].map((t) => t.trim()).firstWhere((t) => t.isNotEmpty, orElse: () => '');

  return await showAppDialog<Bookmark?>(
    context: context,
    titleText: '${i18n().action_bookmarks} - $bookmarkPublicationTitle',
    content: StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) {
        Future<Bookmark?> saveOrUpdateBookmark(int index, {Bookmark? existingBookmark}) async {
          Bookmark? result;
          if (bookNumber != null && chapterNumber != null) {
            result = existingBookmark == null
                ? await UserdataDatabase().addBookmark(publication, null, bookNumber, chapterNumber, title!, snippet!, index, blockType!, blockIdentifier)
                : await UserdataDatabase().updateBookmark(publication, index, null, bookNumber, chapterNumber, title!, snippet!, blockType!, blockIdentifier);
          } else if (mepsDocumentId != null) {
            result = existingBookmark == null
                ? await UserdataDatabase().addBookmark(publication, mepsDocumentId, null, null, title!, snippet!, index, blockType!, blockIdentifier)
                : await UserdataDatabase().updateBookmark(publication, index, mepsDocumentId, null, null, title!, snippet!, blockType!, blockIdentifier);
          }

          if (result != null) {
            setState(() {
              if (existingBookmark != null) bookmarks.remove(existingBookmark);
              bookmarks.add(result!);
            });

            if (publication.documentsManager != null) {
              if (existingBookmark != null) publication.documentsManager!.removeBookmark(existingBookmark);
              publication.documentsManager!.addBookmark(result);
            }

            if (webViewController != null) {
              if (existingBookmark != null) {
                webViewController.evaluateJavascript('removeBookmark(null, ${existingBookmark.blockIdentifier}, ${existingBookmark.slot})');
              }
              webViewController.evaluateJavascript('addBookmark(null, null, ${result.blockType}, ${result.blockIdentifier}, ${result.slot})');
            }
          }
          return result;
        }

        final dividerColor = isDarkMode ? AppColors.black : AppColors.greyF1F1F1;

        // Utilisation d'un LayoutBuilder pour adapter la hauteur max en fonction de la taille réelle de la fenêtre
        return LayoutBuilder(
          builder: (context, constraints) {
            // On calcule l'espace disponible en soustrayant une marge pour le titre et les boutons du dialogue
            double maxHeight = MediaQuery.of(context).size.height - 220;
            if (maxHeight < 150) maxHeight = 150; // Sécurité pour les tout petits écrans

            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: 10,
                itemBuilder: (context, index) {
                  int bookmarkNumber = index + 1;
                  Bookmark? bookmark = bookmarks.firstWhereOrNull((b) => b.slot == index);

                  return Column(
                    children: [
                      if (bookmarkNumber == 1) Divider(height: 1, color: dividerColor),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () async {
                            if (bookmark != null) {
                              Navigator.pop(context, bookmark);
                            } else {
                              await saveOrUpdateBookmark(index);
                            }
                          },
                          child: Padding(
                            // start/end : les marges suivent le sens de lecture (RTL inclus)
                            padding: const EdgeInsetsDirectional.only(start: AppSpacing.s20, end: AppSpacing.s5),
                            child: SizedBox(
                              height: 53,
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 25,
                                    child: Center(
                                      child: Transform.scale(
                                        scaleX: 0.8,
                                        child: Icon(
                                          JwIcons.bookmark__fill,
                                          size: 25,
                                          color: isDarkMode
                                              ? darkBookmarkColors[index]
                                              : lightBookmarkColors[index],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.s20),
                                  if (bookmark != null)
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            bookmark.title,
                                            style: TextStyle(
                                              color: isDarkMode ? AppColors.white : AppColors.black,
                                              fontSize: 17,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (bookmark.snippet.isNotEmpty)
                                            Text(
                                              bookmark.snippet,
                                              style: TextStyle(
                                                color: Theme.of(context).brightness == Brightness.dark
                                                    ? AppColors.greyC0C0C0
                                                    : AppColors.grey5B5B5B,
                                                fontSize: 14,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                        ],
                                      ),
                                    ),
                                  if (bookmark != null)
                                    PopupMenuButton(
                                      useRootNavigator: true,
                                      icon: Icon(
                                        JwIcons.three_dots_horizontal,
                                        color: jwIconColor(context, AppColors.grey9D9D9D),
                                      ),
                                      itemBuilder: (context) {
                                        return [
                                          AppPopupMenuItem(
                                            onTap: () async {
                                              await saveOrUpdateBookmark(index, existingBookmark: bookmark);
                                            },
                                            child: ListTile(
                                              dense: true,
                                              leading: Icon(JwIcons.bookmark_stack_arrow, color: Theme.of(context).primaryColor),
                                              title: Text(i18n().action_replace),
                                            ),
                                          ),
                                          AppPopupMenuItem(
                                            onTap: () async {
                                              bool deleted = await UserdataDatabase().removeBookmark(publication, bookmark);
                                              if (deleted) {
                                                setState(() {
                                                  bookmarks.remove(bookmark);
                                                });
                                                if (webViewController != null) {
                                                  webViewController.evaluateJavascript('removeBookmark(null, ${bookmark.blockIdentifier}, ${bookmark.slot})');
                                                }
                                                if (publication.documentsManager != null) {
                                                  publication.documentsManager!.removeBookmark(bookmark);
                                                }
                                              }
                                            },
                                            child: ListTile(
                                              dense: true,
                                              leading: Icon(JwIcons.trash, color: Theme.of(context).primaryColor),
                                              title: Text(i18n().action_delete),
                                            ),
                                          ),
                                        ];
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (index < 10) Divider(height: 1, color: dividerColor),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    ),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_done_uppercase,
        closeDialog: true,
      ),
    ],
  );
}
