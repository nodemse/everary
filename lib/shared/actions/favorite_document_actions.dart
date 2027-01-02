import 'package:everary/app/services/system/new_window.dart';
import 'dart:convert';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'package:everary/features/jwhub/jwhub_reader.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Un favori « document » est une ligne `Location` de type 0 (document ou chapitre de la Bible),
/// reliée au tag Favoris par `TagMap`. Le titre est rangé dans `Location.Title`.
bool isFavoriteDocumentRow(Object? item) => item is Map && item['Type'] == 0;

/// Titre affiché d'un favori document (repli : symbole de la publication).
String favoriteDocumentTitle(Map item) {
  final title = (item['Title'] as String?)?.trim() ?? '';
  return title.isNotEmpty ? title : '${item['KeySymbol'] ?? ''}';
}

/// Ouvre le document (ou le chapitre de la Bible) d'un favori.
Future<void> openFavoriteDocument(Map item) async {
  if (item['KeySymbol'] == 'jwdocs') {
    await reopenJwArticle(item['DocumentId'] as int, languageSymbol: item['LanguageSymbol'] as String?);
    return;
  }
  final pub = PublicationRepository().getPublicationWithMepsLanguageId(
    item['KeySymbol'] ?? '',
    item['IssueTagNumber'] ?? 0,
    item['MepsLanguage'] ?? 0,
  );
  final int? book = item['BookNumber'] as int?;
  final int? chapter = item['ChapterNumber'] as int?;
  final int? docId = item['DocumentId'] as int?;

  // Publication absente ou non téléchargée : le document s'ouvre en ligne, DANS l'app (lecteur en ligne)
  if ((pub == null || !pub.isDownloadedNotifier.value) && docId != null && book == null) {
    if (!await ensureOnlineAccess()) return;
    await showOnlineDocumentByKey(
      keySymbol: item['KeySymbol'] ?? '',
      issueTagNumber: item['IssueTagNumber'] ?? 0,
      languageSymbol: (item['LanguageSymbol'] as String?) ?? '',
      mepsDocumentId: docId,
      title: favoriteDocumentTitle(item),
      publication: pub,
    );
    return;
  }
  if (pub == null) return;

  if (book != null && chapter != null) {
    await showPageBibleChapter(pub, book, chapter);
  } else if (docId != null) {
    await showPageDocument(pub, docId);
  }
}


/// Ligne de favori d'un document, à partir de sa clé (pas besoin de publication locale).
Map<String, dynamic> favoriteRowForDocument({
  required String keySymbol,
  required int issueTagNumber,
  required int mepsLanguageId,
  required String languageSymbol,
  required int mepsDocumentId,
  required String title,
}) =>
    {
      'BookNumber': null,
      'ChapterNumber': null,
      'DocumentId': mepsDocumentId,
      'Track': null,
      'IssueTagNumber': issueTagNumber,
      'KeySymbol': keySymbol,
      'MepsLanguage': mepsLanguageId,
      'Type': 0,
      'Title': title,
      'LanguageSymbol': languageSymbol,
      'LanguageVernacularName': MepsLanguages.fromSymbol(languageSymbol)?.vernacularName,
      'LanguagePrimaryIetfCode': MepsLanguages.fromSymbol(languageSymbol)?.primaryIetfCode,
    };

/// Entrée de menu unique « Ajouter aux favoris » / « Supprimer des favoris » pour un DOCUMENT
/// (pour une publication, on utilise getPubFavoriteItem : même libellé).
AppPopupMenuItem getDocumentFavoriteItem(Publication publication, int mepsDocumentId, String title) {
  final Map<String, dynamic> row = favoriteRowForDocument(
    keySymbol: publication.keySymbol,
    issueTagNumber: publication.issueTagNumber,
    mepsLanguageId: publication.mepsLanguage.languageId,
    languageSymbol: publication.mepsLanguage.symbol,
    mepsDocumentId: mepsDocumentId,
    title: title,
  );
  return documentFavoriteMenuItem(row);
}

AppPopupMenuItem documentFavoriteMenuItem(Map<String, dynamic> row, {String? imageUrl}) {
  final bool isFavorite = UserdataDatabase().isDocumentRowFavorite(row);
  return AppPopupMenuItem(
    child: Row(
      children: [
        Icon(isFavorite ? JwIcons.star_crossed : JwIcons.star),
        const SizedBox(width: AppSpacing.s16),
        Text(isFavorite ? i18n().action_favorites_remove : i18n().action_favorites_add),
      ],
    ),
    onTap: () async {
      try {
        if (isFavorite) {
          await UserdataDatabase().removeAFavorite(row);
          await setFavoriteImageUrl(row, null);
        } else {
          await UserdataDatabase().addInFavorite(row);
          await setFavoriteImageUrl(row, imageUrl);
        }
      } catch (e) {
        AppLogger.logger.e('Favori document', error: e);
      }
    },
  );
}

/// « mwb • Français » : la langue n'est affichée que si elle est connue (jamais « null »).
String favoriteSubtitle(Map item, {bool withLanguage = true}) {
  final String symbol = '${item['KeySymbol'] ?? ''}';
  final String language = '${item['LanguageVernacularName'] ?? ''}'.trim();
  return (!withLanguage || language.isEmpty) ? symbol : '$symbol • $language';
}

/// Entrées du menu « … » d'un favori DOCUMENT : marque-page, partage, retirer des favoris.
List<PopupMenuEntry> favoriteDocumentMenuItems(BuildContext context, Map item) {
  final int? docId = item['DocumentId'] as int?;
  final String keySymbol = '${item['KeySymbol'] ?? ''}';
  final String title = favoriteDocumentTitle(item);
  final String languageSymbol = '${item['LanguageSymbol'] ?? ''}';
  return [
    if (NewWindow.available && docId != null && languageSymbol.isNotEmpty)
      getLinkNewWindowItem((keySymbol == 'jwdocs' ? jwDocsShareLink(docId, languageSymbol) : null) ??
          JwOrgUri.document(wtlocale: languageSymbol, docid: docId, par: null).toString()),
    if (docId != null)
      AppPopupMenuItem(
        onTap: () => showBookmarkDialogForDocument(
          context,
          mepsDocumentId: docId,
          keySymbol: keySymbol,
          issueTagNumber: (item['IssueTagNumber'] as int?) ?? 0,
          mepsLanguageId: (item['MepsLanguage'] as int?) ?? 0,
          title: title,
          snippet: '',
        ),
        child: Row(children: [
          const Icon(JwIcons.bookmark),
          const SizedBox(width: AppSpacing.s16),
          Text(i18n().action_bookmarks),
        ]),
      ),
    if (docId != null && languageSymbol.isNotEmpty)
      AppPopupMenuItem(
        onTap: () => showShareDialog(
          context,
          title: title,
          subtitle: keySymbol,
          icon: JwIcons.document_text,
          link: (keySymbol == 'jwdocs' ? jwDocsShareLink(docId, languageSymbol) : null) ??
              JwOrgUri.document(wtlocale: languageSymbol, docid: docId, par: null).toString(),
        ),
        child: Row(children: [
          const Icon(JwIcons.share),
          const SizedBox(width: AppSpacing.s16),
          Text(i18n().action_share),
        ]),
      ),
    AppPopupMenuItem(
      onTap: () async {
        await UserdataDatabase().removeAFavorite(item);
        await setFavoriteImageUrl(item, null);
      },
      child: Row(children: [
        const Icon(JwIcons.star_crossed),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().action_favorites_remove),
      ]),
    ),
  ];
}

// ── Images des favoris « article » (Nouveautés) ─────────────────────────────
// La table Location n'a pas de colonne image : l'URL de l'image est gardée à part, par clé de document.
const String _favoriteImagesPref = 'favorite_document_images';

String favoriteImageKey(Map item) =>
    '${item['KeySymbol'] ?? ''}|${item['IssueTagNumber'] ?? 0}|${item['MepsLanguage'] ?? 0}|${item['DocumentId'] ?? ''}';

Map<String, dynamic> _readFavoriteImages() {
  try {
    final String? raw = AppSharedPreferences().sharedPreferences.getString(_favoriteImagesPref);
    if (raw != null && raw.isNotEmpty) return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  } catch (_) {}
  return {};
}

String? favoriteImageUrl(Map item) {
  final String? url = _readFavoriteImages()[favoriteImageKey(item)] as String?;
  return (url == null || url.isEmpty) ? null : url;
}

Future<void> setFavoriteImageUrl(Map item, String? url) async {
  try {
    final map = _readFavoriteImages();
    if (url == null || url.isEmpty) {
      map.remove(favoriteImageKey(item));
    } else {
      map[favoriteImageKey(item)] = url;
    }
    await AppSharedPreferences().sharedPreferences.setString(_favoriteImagesPref, jsonEncode(map));
  } catch (e) {
    AppLogger.logger.w('Image du favori non enregistrée : $e');
  }
}

/// Vrai si la PUBLICATION (numéro compris) est dans les favoris.
bool isPublicationFavoriteKey(String keySymbol, int issueTagNumber, int mepsLanguageId) {
  return AppDataService().favorites.value.any((f) =>
      f is Map &&
      f['Type'] == 1 &&
      f['KeySymbol'] == keySymbol &&
      (f['IssueTagNumber'] ?? 0) == issueTagNumber &&
      f['MepsLanguage'] == mepsLanguageId);
}

/// Pastilles d'un document : étoile (document en favoris, MAIS pas si sa publication l'est déjà)
/// et marque-page (au moins un marque-page dans le document). Quand il y a les deux, le marque-page
/// est posé au-dessus de l'étoile. À placer dans un `Stack`.
class DocumentMarkers extends StatelessWidget {
  final String keySymbol;
  final int issueTagNumber;
  final int mepsLanguageId;
  final String languageSymbol;
  final int mepsDocumentId;
  final String title;
  final Color color;
  final double bottom;
  final double end;
  final double size;

  const DocumentMarkers({
    super.key,
    required this.keySymbol,
    required this.issueTagNumber,
    required this.mepsLanguageId,
    required this.languageSymbol,
    required this.mepsDocumentId,
    required this.title,
    required this.color,
    this.bottom = 2,
    this.end = 8,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<dynamic>>(
      valueListenable: AppDataService().favorites,
      builder: (context, _, _) {
        final bool pubFavorite = isPublicationFavoriteKey(keySymbol, issueTagNumber, mepsLanguageId);
        final bool docFavorite = !pubFavorite &&
            UserdataDatabase().isDocumentRowFavorite(favoriteRowForDocument(
              keySymbol: keySymbol,
              issueTagNumber: issueTagNumber,
              mepsLanguageId: mepsLanguageId,
              languageSymbol: languageSymbol,
              mepsDocumentId: mepsDocumentId,
              title: title,
            ));
        // Écoute les changements de marque-pages pour rafraîchir l'icône
        return ValueListenableBuilder<int>(
          valueListenable: AppDataService().bookmarksVersion,
          builder: (context, _, _) {
            return FutureBuilder<List<Map<String, dynamic>>>(
              future: UserdataDatabase().getBookmarksFromDocumentId(mepsDocumentId, mepsLanguageId).catchError((_) => <Map<String, dynamic>>[]),
              builder: (context, snap) {
                final bool bookmarked = (snap.data ?? const []).isNotEmpty;
                if (!docFavorite && !bookmarked) return const SizedBox.shrink();
                return PositionedDirectional(
                  bottom: bottom,
                  end: end,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (bookmarked) Icon(JwIcons.bookmark, size: size, color: color),
                      if (docFavorite) Icon(JwIcons.star, size: size, color: color),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
