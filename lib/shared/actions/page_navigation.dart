import 'package:everary/features/personal/pages/edit_me_page.dart';
import 'dart:async';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/notes/pages/notes_categories_page.dart';
import 'package:everary/features/workship/pages/brothers_and_sisters_page.dart';
import 'package:everary/features/predication/pages/visits_page.dart';
import 'package:everary/features/predication/pages/visits_detail_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart';
import 'package:everary/features/predication/pages/territory_map_page.dart';
import 'package:everary/features/predication/pages/territory_detail_page.dart';
import 'package:everary/features/predication/pages/presentations_page.dart';
import 'package:everary/features/predication/pages/predication_stats_page.dart';
import 'package:everary/features/predication/pages/person_detail_page.dart';
import 'package:everary/features/predication/pages/monthly_report_page.dart';
import 'package:everary/features/predication/pages/letter_editor_page.dart';
import 'package:everary/features/predication/pages/letter_and_qr_page.dart';
import 'package:everary/features/predication/pages/bible_study_page.dart';
import 'package:everary/features/predication/pages/bible_study_detail_page.dart';
import 'package:everary/features/predication/pages/agenda_page.dart';
import 'package:everary/shared/widgets/lock_gate.dart';
import 'package:everary/shared/services/bars_scroll.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/models/media/video.dart' as v;
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/databases/pub_collections_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/features/audio/pages/fullscreen_audio_page.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/data/online/jworg_service.dart';
import 'package:everary/features/bible/pages/bible_chapter_page.dart';
import 'package:everary/features/bible/pages/online_bible_book_page.dart';
import 'package:everary/features/daily_text/controllers/dated_text_manager.dart';
import 'package:everary/features/daily_text/pages/daily_text_page.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/document/pages/document_page.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/document/pages/sign_language_document_page.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/playlists/pages/playlist_player_page.dart';
import 'package:everary/features/publication/controllers/words_suggestions_controller.dart';
import 'package:everary/features/video/pages/video_player_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/download_dialogs.dart';

/// Récupère la publication depuis la base locale ou le catalogue
Future<Publication?> getPublication(int mepsDocId, int mepsLanguageId) async {
  Publication? publication = await PubCollectionsDatabase()
      .getDocumentFromAvailable(mepsDocId, mepsLanguageId);
  publication ??= await CatalogDatabase().searchPubFromMepsDocumentId(
    mepsDocId,
    mepsLanguageId,
  );
  return publication;
}

Future<void> showDocumentPage(
  BuildContext context,
  int mepsDocId,
  int mepsLanguageId, {
  int? startParagraphId,
  int? endParagraphId,
  String? textTag,
  List<String>? wordsSelected,
  bool launchInWeb = true,
  /// Titre initial à afficher (ex. titre de l'extrait) en attendant le chargement.
  String? title,
  /// Sous-titre initial à afficher (ex. titre de la publication de l'extrait).
  String? subtitle,
}) async {
  Publication? publication = await getPublication(mepsDocId, mepsLanguageId);

  if (publication != null) {
    if (publication.isDownloadedNotifier.value) {
      await showPageDocument(
        publication,
        mepsDocId,
        startParagraphId: startParagraphId,
        endParagraphId: endParagraphId,
        textTag: textTag,
        wordsSelected: wordsSelected,
        title: title,
        subtitle: subtitle,
      );
      return;
    } else {
      // Pas téléchargée : lecture directe en ligne (le téléchargement se fait avec le nuage)
      // La vérification de connexion est faite par showPageOnlineDocument
      await _prepareOnlineDocumentsManager(publication);
      await showPageDocument(
        publication,
        mepsDocId,
        startParagraphId: startParagraphId,
        endParagraphId: endParagraphId,
        textTag: textTag,
        wordsSelected: wordsSelected,
        title: title,
        subtitle: subtitle,
      );
      return;
    }
  } else {
    final language = MepsLanguages.fromId(mepsLanguageId);
    if (language != null && await hasInternetConnection(context: context)) {
      // Hors bibliothèque (article jw.org, publication non listée) : lu en ligne dans l'application
      final webPublication = await _createWebPublication(language, subtitle ?? 'web');
      await showPageOnlineDocument(
        webPublication,
        mepsDocId,
        startParagraphId: startParagraphId,
        endParagraphId: endParagraphId,
        textTag: textTag,
        wordsSelected: wordsSelected,
        title: title,
        subtitle: subtitle,
      );
    } else if (context.mounted) {
      showImportPublication(context, '', 0, mepsLanguageId);
    }
  }
}

Future<void> showBibleBookView(
  BuildContext context,
  String keySymbol,
  int mepsLanguageId,
  int bookNumber,
) async {
  Publication? bible = await PubCollectionsDatabase().getBibleBookFromAvailable(
    bookNumber,
    keySymbol,
    mepsLanguageId,
  );

  if (bible != null) {
    if (bible.isDownloadedNotifier.value) {
      await showPage(BibleChapterPage(bible: bible, book: bookNumber));
    } else {
      // Pas téléchargée : lecture directe en ligne (le téléchargement se fait avec le nuage)
      if (!await hasInternetConnection(context: context) || !context.mounted) {
        return;
      }
      final data = await ensureOnlinePublication(bible);
      if (data != null) {
        await showPage(
          OnlineBibleBookPage(
            bible: bible,
            book: bookNumber,
            bookName: data.bookNames[bookNumber] ?? '',
          ),
        );
      }
    }
  } else {
    if (await hasInternetConnection(context: context, type: 'download')) {
      bible = await CatalogDatabase().searchPubFromBookNumber(
        bookNumber,
        keySymbol,
        mepsLanguageId,
      );
      if (bible != null) {
        await showDownloadPublicationDialog(
          context,
          bible,
          bookNumber: bookNumber,
        );
      }
    }
  }
}

Future<void> showChapterView(
  BuildContext context,
  String keySymbol,
  int mepsLanguageId,
  int bookNumber,
  int chapterNumber, {
  int? lastBookNumber,
  int? lastChapterNumber,
  firstVerseNumber,
  int? lastVerseNumber,
  List<String>? wordsSelected,
  bool forceSignLanguageVideo = false,
}) async {
  Publication? bible = await PubCollectionsDatabase().getBibleBookFromAvailable(
    bookNumber,
    keySymbol,
    mepsLanguageId,
  );

  if (bible != null) {
    if (bible.isDownloadedNotifier.value) {
      await showPageBibleChapter(
        bible,
        bookNumber,
        chapterNumber,
        lastBookNumber: lastBookNumber,
        lastChapterNumber: lastChapterNumber,
        firstVerse: firstVerseNumber,
        lastVerse: lastVerseNumber,
        wordsSelected: wordsSelected,
        forceSignLanguageVideo: forceSignLanguageVideo,
      );
    } else {
      // Pas téléchargée : lecture directe en ligne (le téléchargement se fait avec le nuage)
      if (!await hasInternetConnection(context: context) || !context.mounted) {
        return;
      }
      if (await ensureOnlinePublication(bible) != null) {
        await showPageBibleChapter(
          bible,
          bookNumber,
          chapterNumber,
          lastBookNumber: lastBookNumber,
          lastChapterNumber: lastChapterNumber,
          firstVerse: firstVerseNumber,
          lastVerse: lastVerseNumber,
          wordsSelected: wordsSelected,
          forceSignLanguageVideo: forceSignLanguageVideo,
        );
      }
    }
  } else {
    if (await hasInternetConnection(context: context) && context.mounted) {
      bible = await CatalogDatabase().searchPubFromBookNumber(
        bookNumber,
        keySymbol,
        mepsLanguageId,
      );
      if (bible == null) {
        PublicationCategory.initialize();
        PublicationAttribute.initialize();
        bible = Publication(
          id: -1,
          mepsLanguage:
              MepsLanguages.fromId(mepsLanguageId) ??
              EverarySettings().latestLanguage.value,
          category: PublicationCategory.all.firstWhere(
            (category) => category.type == 'Bible',
          ),
          attributes: const [],
          title: keySymbol,
          symbol: keySymbol,
          keySymbol: keySymbol,
        );
      }
      if (await ensureOnlinePublication(bible) != null) {
        await showPageBibleChapter(
          bible,
          bookNumber,
          chapterNumber,
          lastBookNumber: lastBookNumber,
          lastChapterNumber: lastChapterNumber,
          firstVerse: firstVerseNumber,
          lastVerse: lastVerseNumber,
          wordsSelected: wordsSelected,
          forceSignLanguageVideo: forceSignLanguageVideo,
        );
      }
    }
  }
}

Future<void> showDailyText(
  BuildContext context,
  int start,
  int end,
  String keySymbol,
  int mepsLanguageId,
) async {
  Publication? dailyText = await PubCollectionsDatabase()
      .getDatedTextFromAvailable(start, end, keySymbol, mepsLanguageId);
  DateTime date = DateTime.parse(start.toString());
  if (dailyText != null) {
    if (dailyText.isDownloadedNotifier.value) {
      await showPageDailyText(dailyText, date: date);
    } else {
      if (await hasInternetConnection(context: context, type: 'download')) {
        await showDownloadPublicationDialog(context, dailyText, date: date);
      }
    }
  } else {
    if (await hasInternetConnection(context: context, type: 'download')) {
      dailyText = await CatalogDatabase().searchPubFromDatedText(
        start,
        keySymbol,
        mepsLanguageId,
      );
      if (dailyText != null) {
        await showDownloadPublicationDialog(context, dailyText, date: date);
      } else {
        String? symbol = MepsLanguages.fromId(mepsLanguageId)?.symbol;
        String uri = JwOrgUri.dailyText(
          wtlocale: symbol ?? '',
          date: start.toString(),
        ).toString();

        await launchUrl(Uri.parse(uri));
      }
    }
  }
}

/// Ouvre un élément des Nouveautés jw.org (même comportement que l'article de la Home) :
///  - numéro de revue / publication complète (« PublicationIssue ») : si elle est dans le catalogue,
///    on ouvre son menu (qui propose le téléchargement) ;
///  - sinon, document : voir [showArticleOrDocument] (ouvert si on l'a, téléchargeable, ou en ligne).
Future<void> showWhatsNewItem(BuildContext context, WhatsNewItem item) async {
  await showArticleOrDocument(
    context,
    title: item.title,
    link: item.link,
    mepsDocumentId: item.mepsDocumentId,
    // Le catalogue travaille avec l'id de langue MEPS : conversion du symbole stocké (ContentMap).
    mepsLanguageId:
        MepsLanguages.fromSymbol(item.languageSymbol)?.languageId ??
        EverarySettings().latestLanguage.value.languageId,
    type: item.type,
    keySymbol: item.keySymbol,
    issueTagNumber: item.issueTagNumber,
    hasVideo: item.hasVideo,
  );
}

/// Ouvre un article en ligne : priorité WOL, repli jw.org.
/// Utilisé par [showArticleOrDocument] pour le bouton "Voir en ligne" et le fallback.
Future<void> _showArticleOnlineWolFirst({
  required String title,
  required String link,
  required int? mepsDocumentId,
  required MepsLanguage language,
  String? keySymbol,
  int? issueTagNumber,
  String? type,
  String? publicationTitle,
  bool hasVideo = false,
}) async {
  debugPrint('🔵 [_showArticleOnlineWolFirst] title: $title');
  debugPrint('🔵 [_showArticleOnlineWolFirst] mepsDocumentId: $mepsDocumentId, language: ${language.symbol}');
  debugPrint('🔵 [_showArticleOnlineWolFirst] type: $type, keySymbol: $keySymbol');

  // Les actualités (NewsArticlePage) ne sont que sur jw.org.
  // Les vidéos d'une page n'existent que sur jw.org : WOL n'en affiche pas.
  if (type == 'NewsArticlePage' || hasVideo) {
    debugPrint('🟡 [_showArticleOnlineWolFirst] → jw.org');
    await showPageArticle(title, link, language: language, useBreadcrumbSubtitle: true);
    return;
  }

  // Numéro / publication entière hors catalogue (ex. Tour de Garde pas encore sur WOL) : on ouvre
  // son MENU. Le sommaire vient de WOL, ou de jw.org si WOL ne le connaît pas (loadPublicationMenu).
  if ((type == 'PublicationIssue' || type == 'Publication') &&
      keySymbol != null &&
      keySymbol.isNotEmpty) {
    PublicationCategory.initialize();
    PublicationAttribute.initialize();
    final menuPublication = Publication(
      id: -1,
      mepsLanguage: language,
      category: PublicationCategory.all.firstWhere((c) => c.type == 'Web'),
      attributes: const [],
      title: title,
      issueTagNumber: issueTagNumber ?? 0,
      symbol: keySymbol,
      keySymbol: keySymbol,
    );
    if (type == 'PublicationIssue') {
      // Numéro de revue : toujours le menu, jamais un document.
      await showOnlinePublicationMenu(menuPublication);
      return;
    }
    final data = await ensureOnlinePublication(menuPublication);
    if (data != null &&
        (data.docPaths.isNotEmpty ||
            data.bookNames.isNotEmpty ||
            data.tabs.length > 1)) {
      await showOnlinePublicationMenu(menuPublication);
      return;
    }
    // Aucun menu trouvé : repli sur la page jw.org ci-dessous.
  }

  // Contenu de publication : on essaie d'abord WOL (comme showWhatsNewOnlineItem).
  if (mepsDocumentId != null && mepsDocumentId != 0) {
    try {
      debugPrint('🟢 [_showArticleOnlineWolFirst] Trying WOL for docId $mepsDocumentId...');
      PublicationCategory.initialize();
      PublicationAttribute.initialize();
      final onlinePublication = Publication(
        id: -1,
        mepsLanguage: language,
        category: PublicationCategory.all.firstWhere((c) => c.type == 'Web'),
        attributes: const [],
        title: keySymbol ?? 'web',
        issueTagNumber: issueTagNumber ?? 0,
        symbol: keySymbol ?? 'web',
        keySymbol: keySymbol ?? 'web',
        isSingleDocument: type == 'PublicationArticle',
      );
      onlinePublication.documentsManager = DocumentsManager(
        publication: onlinePublication,
        online: true,
      );
      await onlinePublication.documentsManager!.initializeOnline(const [], const {});
      debugPrint('🟢 [_showArticleOnlineWolFirst] DocumentsManager initialized, calling showPageOnlineDocument...');

      await showPageOnlineDocument(
        onlinePublication,
        mepsDocumentId,
        title: title,
        subtitle: publicationTitle ?? onlinePublication.getTitle(),
      );
      debugPrint('🟢 [_showArticleOnlineWolFirst] WOL SUCCESS');
      return;
    } catch (e, stackTrace) {
      debugPrint('🔴 [_showArticleOnlineWolFirst] WOL FAILED for $mepsDocumentId: $e');
      debugPrint('🔴 [_showArticleOnlineWolFirst] Stack: $stackTrace');
    }
  } else {
    debugPrint('🟡 [_showArticleOnlineWolFirst] No mepsDocumentId → skipping WOL');
  }

  // Repli sur jw.org (scraping de la page).
  debugPrint('🟡 [_showArticleOnlineWolFirst] Fallback to jw.org: $link');
  await showPageArticle(title, link, language: language, publicationTitle: publicationTitle);
}

/// Ouvre un document de la page d'accueil dans le lecteur de documents.
Future<void> showArticleOrDocument(
  BuildContext context, {
  required String title,
  required String link,
  int? mepsDocumentId,
  int? mepsLanguageId,
  // Type de document (« PublicationArticle », « PublicationIssue », « NewsArticlePage »...), clé et
  // numéro de la publication : permettent de retrouver un numéro de revue entier dans le catalogue.
  String? type,
  String? keySymbol,
  int? issueTagNumber,
  bool hasVideo = false,
}) async {
  // « PublicationIssue » (numéro) ou « Publication » (publication classique, sans numéro) : pas de
  // document précis, c'est la publication entière → on la cherche dans le catalogue (clé + numéro
  // + langue), puis même logique que pour un article.
  if ((type == 'PublicationIssue' || type == 'Publication') &&
      keySymbol != null &&
      keySymbol.isNotEmpty &&
      mepsLanguageId != null) {
    try {
      // « Publication » : clé + langue seulement. « PublicationIssue » : clé + numéro + langue.
      // (le catalogue utilise l'id de langue MEPS, voir MepsLanguages)
      // Numéro au format du catalogue (20260100 pour un mois) : 0 ou absent = pas de numéro.
      final int? issue = (issueTagNumber == null || issueTagNumber == 0)
          ? null
          : issueTagNumber;
      final Publication? pub = type == 'Publication'
          ? await CatalogDatabase().searchPublicationByKeySymbol(
              keySymbol,
              mepsLanguageId,
            )
          : (issue == null
                ? null
                : await CatalogDatabase().searchPub(
                    keySymbol,
                    issue,
                    mepsLanguageId,
                  ));

      if (pub != null && context.mounted) {
        await showCatalogPublication(context, pub, title: title, link: link);
        return;
      }
    } catch (e) {
      debugPrint(
        'Ouverture de la publication $keySymbol $issueTagNumber impossible : $e',
      );
    }
    // Hors catalogue : ouverture en ligne (plus bas).
  } else if (mepsDocumentId != null && mepsLanguageId != null) {
    try {
      // 1. Le document est-il dans le catalogue ? (met aussi à jour lastModified
      //    → hasUpdateNotifier sur l'instance partagée de la publication)
      final Publication? catalogPub = await CatalogDatabase()
          .searchPubFromMepsDocumentId(mepsDocumentId, mepsLanguageId);

      // 2. Est-elle téléchargée ?
      Publication? publication;
      if (catalogPub != null) {
        publication = catalogPub.isDownloadedNotifier.value
            ? catalogPub
            : await PubCollectionsDatabase().getDocumentFromAvailable(
                mepsDocumentId,
                mepsLanguageId,
              );
      }

      if (catalogPub != null &&
          (publication == null || !publication.isDownloadedNotifier.value)) {
        if (!context.mounted) return;
        final String? choice = await showAppDialog<String>(
          context: context,
          titleText: catalogPub.getTitle(),
          contentText: 'Téléchargez cette publication pour la lire hors ligne.',
          buttonAxisAlignment: MainAxisAlignment.end,
          buttons: [
            AppDialogButton(label: 'VOIR EN LIGNE', result: 'online'),
            AppDialogButton(
              label: i18n().action_download.toUpperCase(),
              result: 'download',
            ),
          ],
        );
        if (choice == null || !context.mounted) return;

        if (choice == 'online') {
          if (await hasInternetConnection(context: context)) {
            // Priorité WOL (comme showWhatsNewOnlineItem), repli jw.org.
            await _showArticleOnlineWolFirst(
              title: title,
              link: link,
              mepsDocumentId: mepsDocumentId,
              language: catalogPub.mepsLanguage,
              keySymbol: keySymbol,
              issueTagNumber: issueTagNumber,
              type: type,
              hasVideo: hasVideo,
              publicationTitle: catalogPub.getTitle(),
            );
          }
        } else {
          await showDownloadProgressDialog(
            context,
            catalogPub,
            openOnSuccess: true,
            mepsDocId: mepsDocumentId,
          );
        }
        return;
      }

      if (publication != null && publication.isDownloadedNotifier.value) {
        if (publication.hasUpdateNotifier.value && context.mounted) {
          final String? choice = await showAppDialog<String>(
            context: context,
            titleText: publication.getTitle(),
            contentText:
                'Mettez à jour cette publication pour visionner cet article.',
            buttonAxisAlignment: MainAxisAlignment.end,
            buttons: [
              AppDialogButton(label: 'VOIR EN LIGNE', result: 'online'),
              AppDialogButton(
                label: i18n().action_update.toUpperCase(),
                result: 'update',
              ),
            ],
          );

          if (choice == null || !context.mounted) {
            return; // dialog fermé : on ne fait rien
          }

          if (choice == 'online') {
            if (await hasInternetConnection(context: context)) {
              // Priorité WOL (comme showWhatsNewOnlineItem), repli jw.org.
              await _showArticleOnlineWolFirst(
                title: title,
                link: link,
                mepsDocumentId: mepsDocumentId,
                language: publication.mepsLanguage,
                keySymbol: keySymbol,
                issueTagNumber: issueTagNumber,
                type: type,
              hasVideo: hasVideo,
                publicationTitle: publication.getTitle(),
              );
            }
            return;
          }

          // 'update' : dialog de progression ; le document s'ouvre à la fin
          // seulement si la mise à jour a réussi.
          await showDownloadProgressDialog(
            context,
            publication,
            openOnSuccess: true,
            isUpdate: true,
            mepsDocId: mepsDocumentId,
          );
          return;
        }

        await showPageDocument(publication, mepsDocumentId);
        return;
      }
    } catch (e) {
      debugPrint('Ouverture du document $mepsDocumentId impossible : $e');
    }
  }

  // Hors catalogue ou publication non téléchargée : ouverture en ligne.
  if (!context.mounted) return;
  if (!await hasInternetConnection(context: context)) return;

  final language = MepsLanguages.fromId(mepsLanguageId) ?? EverarySettings().latestLanguage.value;

  await _showArticleOnlineWolFirst(
    title: title,
    link: link,
    mepsDocumentId: mepsDocumentId,
    language: language,
    keySymbol: keySymbol,
    issueTagNumber: issueTagNumber,
    type: type,
              hasVideo: hasVideo,
  );
}

/// Publication entière trouvée dans le catalogue (numéro de revue...) :
///  - téléchargée et à jour → on ouvre son menu ;
///  - téléchargée avec mise à jour, ou pas téléchargée → « Voir en ligne » / « Mettre à jour » ou « Télécharger ».
Future<void> showCatalogPublication(
  BuildContext context,
  Publication pub, {
  required String title,
  required String link,
}) async {
  final bool downloaded = pub.isDownloadedNotifier.value;
  final bool hasUpdate = downloaded && pub.hasUpdateNotifier.value;

  if (downloaded && !hasUpdate) {
    await pub.showMenu(context);
    return;
  }

  // Pas téléchargée : on la lit directement en ligne dans son menu (téléchargement = bouton nuage)
  if (!downloaded) {
    // La vérification de connexion est faite par showOnlinePublicationMenu
    await showOnlinePublicationMenu(pub);
    return;
  }

  // Téléchargée avec une mise à jour disponible : « Voir en ligne » ou « Mettre à jour »
  final String? choice = await showAppDialog<String>(
    context: context,
    titleText: pub.getTitle(),
    contentText: 'Une mise à jour de cette publication est disponible.',
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(label: 'VOIR EN LIGNE', result: 'online'),
      AppDialogButton(
        label: i18n().action_update.toUpperCase(),
        result: 'download',
      ),
    ],
  );

  if (choice == null || !context.mounted) {
    return; // dialog fermé : on ne fait rien
  }

  if (choice == 'online') {
    if (await hasInternetConnection(context: context)) {
      await showPageArticle(
        title,
        link,
        language: pub.mepsLanguage,
        publicationTitle: pub.getTitle(),
      );
    }
    return;
  }

  await showDownloadProgressDialog(
    context,
    pub,
    openOnSuccess: true,
    isUpdate: true,
  );
}

/// Publication provisoire « Web » avec son DocumentsManager en ligne : support commun des
/// articles jw.org et des alertes d'information affichés dans DocumentPage.
Future<Publication> _createWebPublication(MepsLanguage language, String title) async {
  PublicationCategory.initialize();
  PublicationAttribute.initialize();
  final webCategory = PublicationCategory.all.firstWhere(
    (category) => category.type == 'Web',
  );
  final publication = Publication(
    id: -1,
    mepsLanguage: language,
    category: webCategory,
    attributes: const [],
    title: title,
    issueTagNumber: 0,
    symbol: 'web',
    keySymbol: 'web',
    isSingleDocument: true,
  );
  final documentsManager = DocumentsManager(
    publication: publication,
    online: true,
  );
  publication.documentsManager = documentsManager;
  await documentsManager.initializeOnline(const [], const {});
  return publication;
}

/// Page des alertes d'information (HTML + liens adaptés) dans la langue [language].
/// Sans [alerts], elles sont téléchargées.
Future<WolPage> loadAlertsPage(MepsLanguage language, {List<dynamic>? alerts}) async {
  final items = alerts ?? await JwApi.fetchAlerts(language.symbol);
  // Endpoints de l'API biblique de jw.org : permettent d'afficher les versets sans Bible téléchargée
  final ietf = language.primaryIetfCode ?? 'en';
  final bibleHtmlApis = await JwOrgClient(language.symbol).loadBibleHtmlApis(Uri.parse('https://www.jw.org/$ietf/'));
  return JwOrgClient.alertsPage(
    bibleHtmlApis: bibleHtmlApis,
    alerts: items,
    title: i18n().label_breaking_news,
    languageSymbol: language.symbol,
    isRtl: language.isRtl,
    emptyMessage: "Aucune alerte d'information disponible dans cette langue.",
  );
}

/// Ouvre les alertes d'information dans le lecteur de documents (DocumentPage en mode alerte :
/// seulement langue, historique et taille du texte). Sans [alerts], elles sont téléchargées
/// dans la langue [language] (langue de la bibliothèque par défaut).
Future<void> showPageAlerts({List<dynamic>? alerts, MepsLanguage? language}) async {
  final alertsLanguage = language ?? EverarySettings().libraryLanguage.value;

  try {
    final items = alerts ?? await JwApi.fetchAlerts(alertsLanguage.symbol);
    final title = i18n().label_breaking_news;

    final publication = await _createWebPublication(alertsLanguage, title);
    final documentsManager = publication.documentsManager!;
    final page = await loadAlertsPage(alertsLanguage, alerts: items);
    documentsManager.onlineSubtitles[page.path] = alertsLanguage.vernacularName ?? alertsLanguage.englishName ?? '';
    documentsManager.cacheOnlinePageFuture(page.path, Future.value(page));

    await showPageOnlineDocument(
      publication,
      0,
      path: page.path,
      title: title,
      subtitle: documentsManager.onlineSubtitles[page.path],
      isAlert: true,
    );
  } catch (e, stackTrace) {
    AppLogger.logger.e('Ouverture des alertes impossible', error: e, stackTrace: stackTrace);
  }
}

Future<void> showPageArticle(
  String title,
  String link, {
  MepsLanguage? language,
  String? publicationTitle,
  bool useBreadcrumbSubtitle = false,
  List<String>? wordsSelected,
  Audio? followAudio,
}) async {
  final uri = Uri.tryParse(link);
  if (uri == null) {
    AppLogger.logger.w("Lien d’article invalide : $link");
    return;
  }

  // Vérification des données cellulaires pour la lecture en ligne
  if (!await ensureOnlineAccess()) {
    return;
  }

  try {
    final articleLanguage =
        language ??
        MepsLanguages.all.firstWhere(
          (candidate) =>
              uri.pathSegments.isNotEmpty &&
              candidate.primaryIetfCode?.toLowerCase() ==
                  uri.pathSegments.first.toLowerCase(),
          orElse: () => EverarySettings().latestLanguage.value,
        );
    final client = JwOrgClient(articleLanguage.symbol);
    final path = JwOrgClient.articlePagePath(uri);

    // La page s'ouvre TOUT DE SUITE (plus d'attente du téléchargement avant l'ouverture) :
    // publication provisoire « Web », complétée dès que l'article est reçu.
    final publication = await _createWebPublication(articleLanguage, publicationTitle ?? 'web');
    final documentsManager = publication.documentsManager!;
    if (publicationTitle != null) {
      documentsManager.onlineSubtitles[path] = publicationTitle;
    }

    final Future<WolPage> pageFuture = () async {
      final page = await client.loadArticleUrl(uri);
      await _applyJwOrgArticleIdentity(
        publication,
        documentsManager,
        path,
        page,
        fallbackLanguage: articleLanguage,
        publicationTitle: publicationTitle,
        useBreadcrumbSubtitle: useBreadcrumbSubtitle,
      );
      return page;
    }();
    documentsManager.cacheOnlinePageFuture(path, pageFuture);
    pageFuture.then<void>((_) {}, onError: (Object e, StackTrace s) {
      AppLogger.logger.e('Article JW.ORG introuvable : $link', error: e, stackTrace: s);
    });

    await showPageOnlineDocument(
      publication,
      0,
      path: path,
      title: title,
      subtitle: publicationTitle,
      wordsSelected: wordsSelected,
      followAudio: followAudio,
    );
  } catch (e, stackTrace) {
    AppLogger.logger.e(
      'Ouverture de l’article dans le lecteur impossible : $link',
      error: e,
      stackTrace: stackTrace,
    );
  }
}

/// Identité réelle d'un article JW.ORG (publication du catalogue, numéro MEPS, titre), appliquée
/// à la publication provisoire dès que la page est reçue, AVANT que la page de lecture ne
/// l'affiche : surlignages, notes et signets sont ainsi rattachés au bon document.
Future<void> _applyJwOrgArticleIdentity(
  Publication publication,
  DocumentsManager documentsManager,
  String path,
  WolPage page, {
  required MepsLanguage fallbackLanguage,
  String? publicationTitle,
  bool useBreadcrumbSubtitle = false,
}) async {
  final metadata = JwOrgClient.metadataFromClassName(page.className);
  final resolvedLanguage =
      MepsLanguages.fromSymbol(metadata.languageSymbol) ?? fallbackLanguage;
  final keySymbol = metadata.keySymbol ?? 'web';
  final issueTagNumber = metadata.issueTagNumber ?? 0;
  Publication? catalogPub;

  try {
    if (metadata.mepsDocumentId != null) {
      catalogPub = await getPublication(
        metadata.mepsDocumentId!,
        resolvedLanguage.languageId,
      );
    }
    catalogPub ??= issueTagNumber == 0
        ? await CatalogDatabase().searchPublicationByKeySymbol(
            keySymbol,
            resolvedLanguage.languageId,
          )
        : await CatalogDatabase().searchPub(
            keySymbol,
            issueTagNumber,
            resolvedLanguage.languageId,
          );
  } catch (e, stackTrace) {
    AppLogger.logger.w(
      'Publication JW.ORG absente du catalogue : $keySymbol',
      error: e,
      stackTrace: stackTrace,
    );
  }

  publication.mepsLanguage = resolvedLanguage;
  if (catalogPub != null) {
    publication
      ..id = catalogPub.id
      ..category = catalogPub.category
      ..attributes = catalogPub.attributes
      ..title = catalogPub.title
      ..issueTagNumber = catalogPub.issueTagNumber
      ..symbol = catalogPub.symbol
      ..keySymbol = catalogPub.keySymbol
      ..imageSqr = catalogPub.imageSqr
      ..imageLsr = catalogPub.imageLsr;
  } else {
    publication
      ..title = publicationTitle ?? keySymbol
      ..issueTagNumber = issueTagNumber
      ..symbol = keySymbol
      ..keySymbol = keySymbol;
  }

  final subtitle =
      publicationTitle ??
      (useBreadcrumbSubtitle ? page.breadcrumbTitle : null) ??
      publication.getTitle();
  documentsManager.onlineSubtitles[path] = subtitle;

  await documentsManager.applyOnlineArticleIdentity(
    path,
    mepsDocumentId: metadata.mepsDocumentId,
    // Page sans texte (paroles introuvables) : on garde le titre déjà affiché
    title: htmlToPlainText(page.innerHtml).trim().isEmpty ? null : page.title,
  );
}

/// Ouvre un résultat de recherche dans WOL, puis utilise JW.ORG si WOL n'est pas disponible.
Future<void> showSearchArticleOnline(
  BuildContext context, {
  required String title,
  required MepsLanguage language,
  String? wolLink,
  String? jwOrgLink,
  List<String>? wordsSelected,
}) async {
  // type: 'stream' pour afficher le dialogue des données cellulaires (comme pour vidéos/audios)
  if (!await hasInternetConnection(context: context, type: 'stream') || !context.mounted) {
    return;
  }

  if (wolLink != null && wolLink.isNotEmpty) {
    try {
      final uri = Uri.tryParse(wolLink);
      if (uri == null) throw WolException('Lien WOL invalide : $wolLink');

      final client = WolClient(language);
      final String path;
      if (uri.path.endsWith('/finder')) {
        final query = Map<String, String>.from(uri.queryParameters)
          ..remove('wtlocale');
        path =
            await client.resolveFinder(query) ??
            (throw WolException('Redirection du finder WOL introuvable'));
      } else {
        path = WolClient.cleanPath(uri.path);
      }

      final cleanPath = WolClient.stripFragment(WolClient.cleanPath(path));
      if (cleanPath.isEmpty || cleanPath.contains('/finder')) {
        throw WolException('Chemin WOL introuvable : $wolLink');
      }

      final response = await client.fetchResponse(cleanPath);
      if (response.pages.isEmpty) {
        throw WolException('Aucun article WOL trouvé : $cleanPath');
      }
      final page = response.pages.first;
      final pagePath = WolClient.stripFragment(
        WolClient.cleanPath(page.path.isNotEmpty ? page.path : cleanPath),
      );
      final ref = WolClient.parseRef(page.url ?? pagePath);
      final mepsDocumentId =
          ref.mepsDocumentId ??
          WolClient.parseRef(pagePath).mepsDocumentId ??
          int.tryParse(pagePath.split('/').last) ??
          0;
      final keySymbol =
          RegExp(r'(?:^|\s)pub-([A-Za-z0-9_-]+)')
              .firstMatch(page.className)
              ?.group(1) ??
          'web';

      PublicationCategory.initialize();
      PublicationAttribute.initialize();
      final publication = Publication(
        id: -1,
        mepsLanguage: language,
        category: PublicationCategory.all.firstWhere(
          (category) => category.type == 'Web',
        ),
        attributes: const [],
        title: page.publicationTitle ?? title,
        issueTagNumber: 0,
        symbol: keySymbol,
        keySymbol: keySymbol,
        isSingleDocument: true,
      );
      final documentsManager = DocumentsManager(
        publication: publication,
        online: true,
      );
      publication.documentsManager = documentsManager;
      await documentsManager.initializeOnline(const [], const {});
      documentsManager.cacheOnlinePage(pagePath, page);

      await showPageOnlineDocument(
        publication,
        mepsDocumentId,
        path: pagePath,
        title: page.title.isEmpty ? title : page.title,
        subtitle: page.publicationTitle ?? title,
        wordsSelected: wordsSelected,
      );
      return;
    } catch (e, stackTrace) {
      AppLogger.logger.w(
        'Ouverture du résultat dans WOL impossible : $wolLink',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  if (jwOrgLink != null && jwOrgLink.isNotEmpty && context.mounted) {
    await showPageArticle(
      title,
      jwOrgLink,
      language: language,
      useBreadcrumbSubtitle: true,
      wordsSelected: wordsSelected,
    );
  }
}

/// Ouvre une nouveauté dans le lecteur en ligne : actualité directement sur JW.ORG,
/// contenu de publication d'abord sur WOL, avec repli JW.ORG si WOL ne le fournit pas.
Future<void> showWhatsNewOnlineItem(
  WhatsNewItem item, {
  Publication? publication,
}) async {
  final language =
      MepsLanguages.fromSymbol(item.languageSymbol) ??
      EverarySettings().latestLanguage.value;

  // Page connue de jw.org (accueil, « Récemment ») : on ouvre exactement celle-là. WOL n'a ni les
  // rubriques ni les vidéos, et le lien « finder » retombe alors sur l'accueil.
  final directPage = item.pageUrl.isNotEmpty && !item.pageUrl.contains('/finder') && !item.isWholePublication;
  if (item.type == 'NewsArticlePage' || directPage) {
    await showPageArticle(
      item.title,
      item.link,
      language: language,
      useBreadcrumbSubtitle: true,
    );
    return;
  }

  Publication onlinePublication;
  if (publication != null) {
    onlinePublication = publication;
  } else {
    PublicationCategory.initialize();
    PublicationAttribute.initialize();
    onlinePublication = Publication(
      id: -1,
      mepsLanguage: language,
      category: PublicationCategory.all.firstWhere(
        (category) => category.type == 'Web',
      ),
      attributes: const [],
      title: item.keySymbol,
      issueTagNumber: item.issueTagNumber,
      symbol: item.keySymbol,
      keySymbol: item.keySymbol,
      isSingleDocument: item.type == 'PublicationArticle',
    );
  }

  if (item.type == 'PublicationArticle' && item.mepsDocumentId != null) {
    if (onlinePublication.documentsManager?.online != true) {
      onlinePublication.documentsManager = DocumentsManager(
        publication: onlinePublication,
        online: true,
      );
    }
    final documentsManager = onlinePublication.documentsManager!;
    if (!documentsManager.initialized) {
      await documentsManager.initializeOnline(const [], const {});
    }
    await showPageOnlineDocument(
      onlinePublication,
      item.mepsDocumentId!,
      title: item.title,
      subtitle: onlinePublication.getTitle(),
    );
    return;
  }

  // Numéro de revue : toujours son MENU (jamais un document), même si WOL ne le connaît pas
  // encore (le sommaire est alors lu sur jw.org par loadPublicationMenu).
  if (item.type == 'PublicationIssue' && item.keySymbol.isNotEmpty) {
    await showOnlinePublicationMenu(onlinePublication);
    return;
  }

  if (item.keySymbol.isNotEmpty) {
    final data = await ensureOnlinePublication(onlinePublication);
    if (data != null) {
      // Publication d'un seul document (ex. « s-478 » : le lien du finder mène directement au
      // document) → lecteur directement, sans passer par un menu d'un seul élément.
      final String? documentPath = data.singleDocumentPath;
      if (documentPath != null) {
        await showPageOnlineDocument(
          onlinePublication,
          WolClient.parseRef(documentPath).mepsDocumentId!,
          path: documentPath,
          title: item.title,
          subtitle: item.contextTitle.isNotEmpty ? item.contextTitle : null,
        );
        return;
      }
      if (data.docPaths.isNotEmpty ||
          data.bookNames.isNotEmpty ||
          data.tabs.length > 1) {
        await showOnlinePublicationMenu(onlinePublication);
        return;
      }
    }
  }

  await showPageArticle(
    item.title,
    item.link,
    language: language,
    publicationTitle: publication?.getTitle(),
  );
}

// ─────────────────────────────────────────────────────────────────────────
// Lecture en ligne (WOL) : mêmes pages (menu, lecteur) que hors ligne
// ─────────────────────────────────────────────────────────────────────────

/// Crée (ou réutilise) le gestionnaire de documents « en ligne » d'une publication non téléchargée.
Future<void> _prepareOnlineDocumentsManager(Publication publication) async {
  if (publication.documentsManager?.online != true) {
    publication.documentsManager = DocumentsManager(
      publication: publication,
      online: true,
    );
  }
  final dm = publication.documentsManager!;
  if (!dm.initialized) await dm.initializeOnline(const [], const {});
  // Ouverture directe d'un document (lien, extrait…) : le reste de la publication est chargé en
  // arrière-plan pour pouvoir passer d'un document à l'autre dans toute la publication.
  unawaited(_loadOnlineReadingOrder(publication, dm));
}

/// Charge le menu en ligne puis tous ses onglets, et remplace la liste des documents à chaque étape
/// (ordre de lecture complet). Sans effet pour une Bible (liste fixe) ou un article isolé.
final Set<DocumentsManager> _readingOrderLoading = {};
Future<void> _loadOnlineReadingOrder(Publication publication, DocumentsManager dm) async {
  if (publication.isSingleDocument || publication.isBible() || dm.bibleDocumentsInitialized) return;
  if (!_readingOrderLoading.add(dm)) return; // déjà en cours pour ce lecteur
  try {
    if (!await hasInternetConnection()) return;
    final data = await WolClient(publication.mepsLanguage).loadOnlineMenu(publication, withThumbs: false);
    if (publication.documentsManager != dm || data.bookNames.isNotEmpty) return;
    dm.replaceOnlineDocuments(data.docPaths, data.titles);
    if (!data.allTabsLoaded) {
      await data.ensureAllTabs(onTabLoaded: (_) {
        if (publication.documentsManager == dm) dm.replaceOnlineDocuments(data.docPaths, data.titles);
      });
    }
  } catch (e) {
    AppLogger.logger.w('Ordre de lecture en ligne indisponible', error: e);
  } finally {
    _readingOrderLoading.remove(dm);
  }
}

/// Charge le menu en ligne d'une publication (sans miniatures) et prépare ses documents :
/// utile quand on ouvre un chapitre / document sans être passé par le menu.
Future<OnlineMenuData?> ensureOnlinePublication(Publication publication) async {
  try {
    final data = await WolClient(publication.mepsLanguage)
        .loadOnlineMenu(publication, withThumbs: false);

    if (publication.documentsManager?.online != true) {
      publication.documentsManager = DocumentsManager(
        publication: publication,
        online: true,
      );
    }
    final dm = publication.documentsManager!;

    if (data.bookNames.isNotEmpty) {
      await dm.initializeOnlineBible(data.bookNames);
    } else {
      await dm.initializeOnline(data.docPaths, data.titles);
      // Seul le premier onglet est chargé : les documents des autres onglets sont ajoutés au
      // lecteur en arrière-plan (glisser d'un document à l'autre), sans retarder l'ouverture.
      if (!data.allTabsLoaded) {
        data.ensureAllTabs(onTabLoaded: (_) {
          if (publication.documentsManager != dm) return;
          // Liste remplacée dans l'ordre de lecture à chaque onglet chargé
          dm.replaceOnlineDocuments(data.docPaths, data.titles);
        });
      }
    }

    return data;
  } catch (e) {
    AppLogger.logger.w('Publication introuvable en ligne', error: e);
    return null;
  }
}

/// Menu d'une publication non téléchargée : la même PublicationMenuPage, alimentée par WOL.
Future<void> showOnlinePublicationMenu(Publication publication) async {
  // type: 'stream' pour afficher le dialogue des données cellulaires (comme pour vidéos/audios)
  if (!await ensureOnlineAccess()) return;
  // La grande image d'en-tête se télécharge pendant l'animation d'ouverture de la page
  for (final url in [publication.networkImageLsr, publication.imageLsr, publication.networkImagePnr]) {
    if (url != null && url.startsWith('https')) unawaited(TilesCacheDatabase().getOrDownloadImage(url));
  }
  await showPage(PublicationMenuPage(publication: publication, online: true));
}

/// Publication non téléchargée composée d'un seul document (ex. « S-478 ») : ouvre directement
/// ce document dans le lecteur, sans passer par le menu de la publication.
/// Renvoie true si le document a été ouvert ; false sinon (publication à plusieurs documents,
/// Bible, hors ligne, introuvable…) : l'appelant affiche alors le menu comme d'habitude.
Future<bool> tryShowOnlineSingleDocument(Publication publication) async {
  if (publication.isBible()) return false;
  if (!await ensureOnlineAccess()) {
    return false;
  }
  final data = await ensureOnlinePublication(publication);

  // WOL ne connaît pas toujours la publication (ex. « S-478 » : le finder renvoie à l'accueil).
  // On suit alors la redirection du finder jw.org : si elle mène à un article, c'est le document.
  if (data == null) {
    if (publication.issueTagNumber != 0) return false;
    final articleUrl = Uri.https('www.jw.org', '/finder', {
      'wtlocale': publication.mepsLanguage.symbol,
      'pub': publication.keySymbol,
    });
    try {
      // Page de sommaire jw.org (plusieurs articles) : on affiche le menu, pas un article.
      final jwMenu = await WolClient(publication.mepsLanguage)
          .loadJwOrgMenu(publication.keySymbol, null);
      if (jwMenu != null) return false;
      // Lève une exception si la redirection ne mène pas à un article (page de liste, etc.)
      await JwOrgClient(publication.mepsLanguage.symbol).loadArticleUrl(articleUrl);
    } catch (e) {
      AppLogger.logger.w('Pas d\'article jw.org pour ${publication.keySymbol}', error: e);
      return false;
    }
    await showPageArticle(
      publication.getTitle(),
      articleUrl.toString(),
      language: publication.mepsLanguage,
      publicationTitle: publication.getTitle(),
    );
    return true;
  }

  final String? documentPath = data.singleDocumentPath;
  final int? mepsDocumentId =
      documentPath == null ? null : WolClient.parseRef(documentPath).mepsDocumentId;
  if (documentPath == null || mepsDocumentId == null) return false;

  await showPageOnlineDocument(
    publication,
    mepsDocumentId,
    path: documentPath,
    title: data.titles[documentPath],
    subtitle: publication.getTitle(),
  );
  return true;
}

/// Point d'entrée UNIQUE pour tout contenu en ligne (article jw.org, document WOL, publication non téléchargée) :
/// vérifie la connexion / le mode hors ligne / les données cellulaires et AFFICHE le dialog adapté.
/// Sans [context], utilise celui de la page principale (jamais d'échec silencieux).
Future<bool> ensureOnlineAccess({BuildContext? context}) => hasInternetConnection(
  context: context ?? GlobalKeyService.mainPageKey.currentContext,
  type: 'stream',
);
/// Ouvre un document en ligne dans le lecteur habituel (DocumentPage).
Future<void> showPageOnlineDocument(
  Publication publication,
  int mepsDocumentId, {
  int? startParagraphId,
  int? endParagraphId,
  String? textTag,
  List<String>? wordsSelected,
  String? path,
  String? title,
  String? subtitle,
  Audio? followAudio,
  bool isAlert = false,
}) async {
  // Vérification des données cellulaires pour la lecture en ligne
  if (!await ensureOnlineAccess()) {
    return;
  }
  final dm = publication.documentsManager!;

  // Titre / sous-titre connus à l'avance (ouverture depuis un extrait) : affichés dès la première ouverture
  final String docPath = path ?? dm.wol.documentPath(mepsDocumentId);
  int index = mepsDocumentId > 0
      ? dm.getIndexFromMepsDocumentId(mepsDocumentId)
      : -1;
  if (index == -1) {
    index = dm.ensureOnlineDocument(
      docPath,
      title: title ?? '',
      subtitle: subtitle,
      mepsDocumentId: mepsDocumentId,
    );
  } else {
    index = dm.ensureOnlineDocument(
      docPath,
      title: title ?? '',
      subtitle: subtitle,
      mepsDocumentId: mepsDocumentId,
    );
  }
  dm.selectedDocumentId = index;

  final GlobalKey<DocumentPageState> documentPageKey =
      GlobalKey<DocumentPageState>();
  GlobalKeyService
      .mainPageKey
      .currentState!
      .webViewPageKeys[GlobalKeyService
          .mainPageKey
          .currentState!
          .currentNavigationBottomBarIndex
          .value]
      .add(documentPageKey);

  await showPage(
    DocumentPage(
      key: documentPageKey,
      publication: publication,
      mepsDocumentId: dm.getDocumentAt(index).mepsDocumentId,
      startBlockIdentifierId: startParagraphId,
      endBlockIdentifierId: endParagraphId,
      textTag: textTag,
      wordsSelected: wordsSelected ?? [],
      followAudio: followAudio,
      initialTitle: title,
      isAlert: isAlert,
    ),
  );
}

/// Chapitre de Bible en ligne dans le lecteur habituel.
Future<void> _showPageOnlineBibleChapter(
  Publication bible,
  int bookNumber,
  int chapterNumber, {
  int? lastBookNumber,
  int? lastChapterNumber,
  int? firstVerse,
  int? lastVerse,
  List<String>? wordsSelected,
}) async {
  // Vérification des données cellulaires pour la lecture en ligne
  if (!await ensureOnlineAccess()) {
    return;
  }
  final dm = bible.documentsManager!;
  if (dm.documents.isEmpty) {
    // Pas passé par le menu : on charge le menu pour avoir la liste des chapitres et le nom des livres
    if (await ensureOnlinePublication(bible) == null) return;
  }

  final int index = dm.getIndexFromBookNumberAndChapterNumber(
    bookNumber,
    chapterNumber,
  );
  if (index == -1) return;
  dm.selectedDocumentId = index;

  final GlobalKey<DocumentPageState> documentPageKey =
      GlobalKey<DocumentPageState>();
  GlobalKeyService
      .mainPageKey
      .currentState!
      .webViewPageKeys[GlobalKeyService
          .mainPageKey
          .currentState!
          .currentNavigationBottomBarIndex
          .value]
      .add(documentPageKey);

  await showPage(
    DocumentPage.bible(
      key: documentPageKey,
      bible: bible,
      bookNumber: bookNumber,
      chapterNumber: chapterNumber,
      lastBookNumber: lastBookNumber,
      lastChapterNumber: lastChapterNumber,
      firstVerseNumber: firstVerse,
      lastVerseNumber: lastVerse,
      wordsSelected: wordsSelected ?? [],
    ),
  );
}

/// Prépare le DocumentsManager d'une publication et sélectionne le document demandé.
Future<void> _prepareDocumentsManager(
  Publication publication,
  int mepsDocumentId,
) async {
  // Un gestionnaire créé pour la lecture en ligne ne sert pas à une publication téléchargée
  if (publication.documentsManager?.online == true) {
    publication.documentsManager = null;
  }

  // 1. On s'assure que le manager existe
  publication.documentsManager ??= DocumentsManager(
    publication: publication,
    initMepsDocumentId: mepsDocumentId,
  );

  // 2. On initialise / charge les documents (si ce n'était pas fait ou si la publication vient d'être téléchargée)
  await publication.documentsManager!.initializeDatabaseAndData();

  // 3. Si la liste des documents est vide (ex: téléchargée entre-temps), on force un fetch
  if (publication.documentsManager!.documents.isEmpty &&
      publication.databasePath != null) {
    await publication.documentsManager!.ensureDatabaseOpen();
    await publication.documentsManager!.fetchDocuments();
  }

  // 4. On sélectionne le bon document
  publication.documentsManager!.selectedDocumentId = publication
      .documentsManager!
      .documents
      .indexWhere((element) => element.mepsDocumentId == mepsDocumentId);

  // 5. Initialisation du contrôleur de suggestions si besoin
  publication.wordsSuggestionsController ??= WordsSuggestionsController(
    publication,
  );
}

Future<void> showPageDocument(
  Publication publication,
  int mepsDocumentId, {
  int? startParagraphId,
  int? endParagraphId,
  String? textTag,
  List<String>? wordsSelected,
  String? path,
  String? title,
  String? subtitle,
  bool fromWorkship = false, // ouvert depuis la page Culte (sélecteur de semaine par jour)
}) async {
  // Une publication non téléchargée doit passer par le lecteur en ligne, même si
  // le changement de langue a renvoyé une instance sans DocumentsManager.
  if (!publication.isDownloadedNotifier.value) {
    await _prepareOnlineDocumentsManager(publication);
    await showPageOnlineDocument(
      publication,
      mepsDocumentId,
      startParagraphId: startParagraphId,
      endParagraphId: endParagraphId,
      textTag: textTag,
      wordsSelected: wordsSelected,
      path: path,
      title: title,
      subtitle: subtitle,
    );
    return;
  }

  await _prepareDocumentsManager(publication, mepsDocumentId);

  // Langue des signes : si le document a une vidéo (avec marqueurs) et que l'utilisateur n'a pas choisi « texte »,
  // on ouvre la vidéo. Une recherche (mots à surligner) ou un lien vers un paragraphe ouvre toujours le texte.
  final dm = publication.documentsManager!;
  final bool wantsText =
      (wordsSelected != null && wordsSelected.isNotEmpty) ||
      startParagraphId != null ||
      textTag != null;
  if (!wantsText &&
      dm.selectedDocumentId >= 0 &&
      dm.selectedDocumentId < dm.documents.length) {
    if (await SignLanguageRepository.shouldOpenVideo(
      publication,
      dm.getCurrentDocument(),
    )) {
      await showPageSignLanguage(publication, mepsDocumentId);
      return;
    }
  }

  final GlobalKey<DocumentPageState> documentPageKey =
      GlobalKey<DocumentPageState>();
  GlobalKeyService
      .mainPageKey
      .currentState!
      .webViewPageKeys[GlobalKeyService
          .mainPageKey
          .currentState!
          .currentNavigationBottomBarIndex
          .value]
      .add(documentPageKey);

  await showPage(
    DocumentPage(
      key: documentPageKey,
      publication: publication,
      mepsDocumentId: mepsDocumentId,
      startBlockIdentifierId: startParagraphId,
      endBlockIdentifierId: endParagraphId,
      textTag: textTag,
      wordsSelected: wordsSelected ?? [],
      initialTitle: title,
      fromWorkship: fromWorkship,
    ),
  );
}

/// Ouvre un document en langue des signes (vidéo + marqueurs).
/// Pour un chapitre de Bible, passer [bookNumber] et [chapterNumber] ; [startVerse] ouvre la vidéo au bon verset.
Future<void> showPageSignLanguage(
  Publication publication,
  int mepsDocumentId, {
  int? bookNumber,
  int? chapterNumber,
  int? startVerse,
  int? endVerse,
}) async {
  final bool isBible = bookNumber != null && chapterNumber != null;

  if (isBible) {
    await _prepareBibleManager(publication, bookNumber, chapterNumber);
  } else {
    await _prepareDocumentsManager(publication, mepsDocumentId);
  }

  // Même résolution que SignLanguageDocumentPage._init, mais AVANT la transition
  SignLanguageVideoInfo? info;
  v.Video? video;

  final dm = publication.documentsManager;
  if (dm != null) {
    final int index = isBible
        ? dm.getIndexFromBookNumberAndChapterNumber(bookNumber, chapterNumber)
        : dm.getIndexFromMepsDocumentId(mepsDocumentId);

    if (index >= 0) {
      try {
        info = await SignLanguageRepository.findForDocument(
          publication,
          dm.getDocumentAt(index),
        );
        if (info != null && info.multimedia.isNotEmpty) {
          video = await SignLanguageRepository.resolveVideo(
            publication,
            info.multimedia,
            title: info.displayTitle ?? info.label,
            duration: info.totalDuration,
          );
        }
      } catch (e) {
        debugPrint('Résolution langue des signes impossible : $e');
      }
    }
  }

  // Comme Video.showPlayer : internet seulement si la vidéo n'est pas téléchargée
  if (video != null && !video.isDownloadedNotifier.value) {
    final context = GlobalKeyService.mainPageKey.currentContext;
    if (!await hasInternetConnection(context: context, type: 'stream')) return;
  }

  await showPage(
    SignLanguageDocumentPage(
      publication: publication,
      mepsDocumentId: mepsDocumentId,
      bookNumber: bookNumber,
      chapterNumber: chapterNumber,
      startVerse: startVerse,
      endVerse: endVerse,
      preloadedInfo: info,
      preloadedVideo: video,
    ),
  );
}

/// Prépare le DocumentsManager d'une Bible et sélectionne le chapitre demandé.
Future<void> _prepareBibleManager(
  Publication bible,
  int bookNumber,
  int chapterNumber,
) async {
  if (bible.documentsManager?.online == true) bible.documentsManager = null;

  if (bible.documentsManager != null) {
    bible.documentsManager!.initBookNumber = bookNumber;
    bible.documentsManager!.initChapterNumber = chapterNumber;
    bible.documentsManager!.selectedDocumentId = bible
        .documentsManager!
        .documents
        .indexWhere(
          (element) =>
              element.bookNumber == bookNumber &&
              element.chapterNumberBible == chapterNumber,
        );
  } else {
    bible.documentsManager = DocumentsManager(
      publication: bible,
      initBookNumber: bookNumber,
      initChapterNumber: chapterNumber,
    );
    await bible.documentsManager!.initializeDatabaseAndData();
    bible.documentsManager!.selectedDocumentId = bible
        .documentsManager!
        .documents
        .indexWhere(
          (element) =>
              element.bookNumber == bookNumber &&
              element.chapterNumberBible == chapterNumber,
        );

    bible.wordsSuggestionsController = WordsSuggestionsController(bible);
  }
}

Future<void> showPageBibleChapter(
  Publication bible,
  int bookNumber,
  int chapterNumber, {
  int? lastBookNumber,
  int? lastChapterNumber,
  int? firstVerse,
  int? lastVerse,
  List<String>? wordsSelected,
  bool forceSignLanguageVideo = false,
}) async {
  // Bible lue en ligne : même lecteur, contenu WOL
  if (bible.documentsManager?.online == true &&
      !bible.isDownloadedNotifier.value) {
    await _showPageOnlineBibleChapter(
      bible,
      bookNumber,
      chapterNumber,
      lastBookNumber: lastBookNumber,
      lastChapterNumber: lastChapterNumber,
      firstVerse: firstVerse,
      lastVerse: lastVerse,
      wordsSelected: wordsSelected,
    );
    return;
  }

  await _prepareBibleManager(bible, bookNumber, chapterNumber);

  // Bible en langue des signes : si le chapitre a une vidéo (avec marqueurs) et que l'utilisateur n'a pas choisi « texte »,
  // on ouvre la vidéo directement au bon verset. Une recherche (mots à surligner) ouvre toujours le texte.
  final dm = bible.documentsManager!;
  final bool wantsText = wordsSelected != null && wordsSelected.isNotEmpty;
  if (!wantsText &&
      dm.selectedDocumentId >= 0 &&
      dm.selectedDocumentId < dm.documents.length) {
    final doc = dm.getCurrentDocument();
    if (await SignLanguageRepository.shouldOpenVideo(
      bible,
      doc,
      startVerse: firstVerse,
      endVerse: lastVerse,
    )) {
      await showPage(
        SignLanguageDocumentPage(
          publication: bible,
          mepsDocumentId: doc.mepsDocumentId,
          bookNumber: bookNumber,
          chapterNumber: chapterNumber,
          startVerse: firstVerse,
          endVerse: lastVerse,
        ),
      );
      return;
    }
  }

  final GlobalKey<DocumentPageState> documentPageKey =
      GlobalKey<DocumentPageState>();
  GlobalKeyService
      .mainPageKey
      .currentState!
      .webViewPageKeys[GlobalKeyService
          .mainPageKey
          .currentState!
          .currentNavigationBottomBarIndex
          .value]
      .add(documentPageKey);

  await showPage(
    DocumentPage.bible(
      key: documentPageKey,
      bible: bible,
      bookNumber: bookNumber,
      chapterNumber: chapterNumber,
      lastBookNumber: lastBookNumber,
      lastChapterNumber: lastChapterNumber,
      firstVerseNumber: firstVerse,
      lastVerseNumber: lastVerse,
      wordsSelected: wordsSelected ?? [],
    ),
  );
}

/// Initialise le DatedTextManager de [publication] et sélectionne le jour [date] (aujourd'hui par défaut).
Future<void> prepareDailyTextManager(Publication publication, DateTime? date) async {
  if (publication.datedTextManager != null) {
    // Peut être en cours de préchauffage (voir AppDataService) : on l'attend.
    await publication.datedTextManager!.initializeDatabaseAndData();
    int index = convertDateTimeToIntDate(date ?? DateTime.now());
    publication.datedTextManager!.selectedDatedTextId = publication
        .datedTextManager!
        .datedTexts
        .indexWhere((element) => element.firstDateOffset == index);
  } else {
    publication.datedTextManager = DatedTextManager(
      publication: publication,
      initDateTime: date ?? DateTime.now(),
    );
    await publication.datedTextManager!.initializeDatabaseAndData();
  }
}

/// Texte du jour téléchargé pour ces dates et cette langue, ou null (à télécharger).
Future<Publication?> getDownloadedDailyText(int start, int end, String keySymbol, int mepsLanguageId) async {
  final dailyText = await PubCollectionsDatabase().getDatedTextFromAvailable(start, end, keySymbol, mepsLanguageId);
  return dailyText != null && dailyText.isDownloadedNotifier.value ? dailyText : null;
}

Future<void> showPageDailyText(
  Publication publication, {
  DateTime? date,
}) async {
  final GlobalKey<DailyTextPageState> dailyTextKey =
      GlobalKey<DailyTextPageState>();
  GlobalKeyService
      .mainPageKey
      .currentState!
      .webViewPageKeys[GlobalKeyService
          .mainPageKey
          .currentState!
          .currentNavigationBottomBarIndex
          .value]
      .add(dailyTextKey);

  await prepareDailyTextManager(publication, date);

  await showPage(
    DailyTextPage(key: dailyTextKey, publication: publication, date: date),
  );
}

/// Pages de la prédication et des notes masquées par le verrouillage.
Widget _guard(Widget page) {
  if (page is EditMyProfilePage) return LockGate(always: true, child: page);
  if (page is AgendaPage || page is BibleStudyDetailPage || page is BibleStudyPage || page is LettersAndQrPage ||
      page is LetterTemplatesPage || page is LetterEditorPage || page is MonthlyReportPage || page is PersonDetailPage ||
      page is PredicationStatsPage || page is PresentationsPage || page is PresentationViewPage ||
      page is TerritoryDetailPage || page is TerritoryMapPage || page is TerritoryPage || page is VisitDetailPage ||
      page is VisitsPage || page is BrothersAndSistersPage) {
    return LockGate(child: page);
  }
  if (page is NotePage || page is NotesTagsPage || page is TagPage) return LockGate(notes: true, child: page);
  return page;
}

bool _replaceCurrent = false;

/// La prochaine page ouverte remplacera celle affichée (page d'attente d'un document), qui ne doit pas rester
/// dessous et réapparaître au retour.
void replaceCurrentPageWithNext() => _replaceCurrent = true;

/// Annule la demande ; vrai si aucune page n'a été ouverte entre-temps.
bool cancelPageReplacement() {
  final pending = _replaceCurrent;
  _replaceCurrent = false;
  return pending;
}

Future<T?> showPage<T>(Widget page) async {
  final bool replace = _replaceCurrent;
  _replaceCurrent = false;
  // 0. On mémorise l'état des barres (nav bar + système) de la page ACTUELLE avant toute modification :
  //    la nouvelle page (ex: une vidéo qui force l'affichage de ses contrôles dans son initState) ne doit
  //    pas pouvoir fausser cette valeur. C'est elle qu'on restaure au retour.
  final mainPageState = GlobalKeyService.mainPageKey.currentState;
  bool isControlsVisible = true;
  bool isTransparent = false;
  // La page quittée est-elle un document / le texte du jour avec « Conserver les barres système » ?
  // Si oui, au retour on ne doit pas passer en plein écran immersif (les barres système doivent rester).
  bool previousKeepsSystemBars = false;
  if (mainPageState != null) {
    final previousPages = mainPageState
        .pagesByNavigator[mainPageState.currentNavigationBottomBarIndex.value];
    final Widget? previousPage =
        (previousPages == null || previousPages.isEmpty)
        ? null
        : previousPages.last;
    previousKeepsSystemBars =
        (previousPage is DocumentPage || previousPage is DailyTextPage) &&
        WebViewSettingsService().keepSystemBars.value;
    isControlsVisible = mainPageState.controlsVisible.value;
    isTransparent = mainPageState
        .navBarIsTransparentNotifier
        .value[mainPageState.currentNavigationBottomBarIndex.value];
  }

  // Poignées / menu de sélection d'un texte de la page quittée : ils ne doivent pas rester par-dessus la nouvelle page
  FocusManager.instance.primaryFocus?.unfocus();
  if (mainPageState != null) {
    for (final keys in mainPageState.webViewPageKeys) {
      for (final key in keys) {
        final st = key.currentState;
        if (st is DocumentPageState) {
          st.releaseTextSelection();
        } else if (st is DailyTextPageState) {
          st.releaseTextSelection();
        }
      }
    }
  }

  // Page plein écran (vidéo, image, audio…) : la barre du bas devient transparente (et la vidéo la masque) AVANT que la
  // page soit ajoutée. Sinon la barre grise et le lecteur audio restaient visibles ~1 s par-dessus le lecteur.
  if (mainPageState != null &&
      (page is VideoPlayerPage ||
          page is SignLanguageDocumentPage ||
          page is PlaylistPlayerPage ||
          page is FullScreenImagePage ||
          page is FullscreenAudioPage)) {
    mainPageState.toggleNavBarTransparent(true);
    if (page is VideoPlayerPage || page is SignLanguageDocumentPage) {
      mainPageState.toggleBottomNavBarVisibility(false);
    }
  }

  if (replace) GlobalKeyService.mainPageKey.currentState!.removePageFromTab();
  GlobalKeyService.mainPageKey.currentState!.addPageToTab(page);

  // 1. Détecter le type de page pour gérer la transparence et les contrôles
  final isTransparentFullscreenPage =
      page is VideoPlayerPage ||
      page is SignLanguageDocumentPage ||
      page is PlaylistPlayerPage ||
      page is FullScreenImagePage ||
      page is FullscreenAudioPage;

  // On attend la fin de la frame active pour éviter de muter l'arbre pendant le layout.
  await Future<void>.delayed(Duration.zero);

  // On applique les modificateurs visuels directement sur l'état de MainPage
  if (mainPageState != null) {
    mainPageState.toggleNavBarTransparent(isTransparentFullscreenPage);
    if (page is VideoPlayerPage || page is SignLanguageDocumentPage) {
      mainPageState.toggleNavBarVisibility(false);
    } else if (page is PlaylistPlayerPage &&
        EverarySettings().playlistStartupAction == 0) {
      mainPageState.toggleNavBarVisibility(false);
    } else if (page is FullScreenImagePage) {
      mainPageState.toggleNavBarVisibility(true);
      mainPageState.toggleBottomNavBarVisibility(false);
    } else if (page is NotePage) {
      mainPageState.toggleNavBarVisibility(false, hideSystemUi: false);
    } else {
      mainPageState.toggleNavBarVisibility(true);
    }
  }

  AppLogger.logger.i('Page Cliquée: ${page.runtimeType}');

  // 2. Navigation adaptative via GoRouter dans la pile de l'onglet actif
  final context = GlobalKeyService.mainPageKey.currentContext!;
  T? result; // Variable pour stocker le résultat

  if (context.mounted) {
    final String currentBranchPath = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;
    final String rootBranch = '/${currentBranchPath.split('/').skip(1).first}';

    // IMPORTANT : On récupère le résultat retourné par le push de GoRouter lorsqu'il fait un pop avec une valeur
    final router = GoRouter.of(context);
    result = replace
        ? await router.pushReplacement<T>('$rootBranch/sub-page', extra: _guard(page))
        : await router.push<T>('$rootBranch/sub-page', extra: _guard(page));
  }

  // 3. Après le retour en arrière (pop de l'utilisateur) : Restaurer l'état de la barre
  if (mainPageState != null) {
    // Retour sur une page normale : les barres reviennent VISIBLES d'un coup (les restaurer masquées puis les
    // réafficher faisait disparaître la barre du bas une seconde). Vidéo / image : on garde l'état d'origine.
    final bool restoreVisible = isTransparent ? isControlsVisible : true;
    mainPageState.toggleNavBarVisibility(
      restoreVisible,
      isWebview: previousKeepsSystemBars,
      keepSystemBars: previousKeepsSystemBars,
    );
    mainPageState.toggleNavBarTransparent(isTransparent);
    // La page précédente retrouve ses barres exactement comme avant (aucun pilotage de scroll resté en cours)
    if (isTransparent) {
      BarsScroll.instance.forceState(restoreVisible);
    } else {
      BarsScroll.instance.holdVisible();
    }

    // Une page vidéo / image programme des réglages de barre du bas APRÈS sa fermeture (callbacks de fin de frame, retour d'orientation) :
    // ils pouvaient remettre la barre transparente sur la page document. On réapplique l'état d'origine une fois tout cela passé.
    if (!isTransparent) {
      for (final ms in const [150, 600]) {
        Future<void>.delayed(Duration(milliseconds: ms), () {
          final st = GlobalKeyService.mainPageKey.currentState;
          if (st == null || !st.mounted) return;
          st.toggleNavBarTransparent(false);
        });
      }
    }
  }

  GlobalKeyService.mainPageKey.currentState!.removePageFromTab(page);

  // Retour sur un document / le texte du jour : sa barre du haut revient en même temps que celle du bas
  final st = GlobalKeyService.mainPageKey.currentState!;
  if (!st.navBarIsTransparentNotifier.value[st.currentNavigationBottomBarIndex.value]) {
    for (final key in [...st.webViewPageKeys[st.currentNavigationBottomBarIndex.value]]) {
      final state = key.currentState;
      if (state is DocumentPageState) {
        state.controlsKey.currentState?.toggleOnScroll(true);
      } else if (state is DailyTextPageState) {
        state.controlsKey.currentState?.toggleOnScroll(true);
      }
    }
  }

  // On retourne le résultat récupéré
  return result;
}

/// Ouvre DANS L'APP (lecteur en ligne, pas le navigateur) un document connu par sa clé :
/// utilisé par les favoris dont la publication n'est pas téléchargée.
Future<void> showOnlineDocumentByKey({
  required String keySymbol,
  required int issueTagNumber,
  required String languageSymbol,
  required int mepsDocumentId,
  required String title,
  Publication? publication,
}) async {
  final language =
      MepsLanguages.fromSymbol(languageSymbol) ??
      EverarySettings().latestLanguage.value;

  Publication onlinePublication;
  if (publication != null) {
    onlinePublication = publication;
  } else {
    PublicationCategory.initialize();
    PublicationAttribute.initialize();
    onlinePublication = Publication(
      id: -1,
      mepsLanguage: language,
      category: PublicationCategory.all.firstWhere(
        (category) => category.type == 'Web',
      ),
      attributes: const [],
      title: keySymbol,
      issueTagNumber: issueTagNumber,
      symbol: keySymbol,
      keySymbol: keySymbol,
      isSingleDocument: true,
    );
  }

  if (onlinePublication.documentsManager?.online != true) {
    onlinePublication.documentsManager = DocumentsManager(
      publication: onlinePublication,
      online: true,
    );
  }
  final documentsManager = onlinePublication.documentsManager!;
  if (!documentsManager.initialized) {
    await documentsManager.initializeOnline(const [], const {});
  }
  await showPageOnlineDocument(
    onlinePublication,
    mepsDocumentId,
    title: title,
    subtitle: onlinePublication.getTitle(),
  );
}
