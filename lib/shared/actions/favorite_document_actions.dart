import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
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
    if (!await hasInternetConnection(context: null, type: 'stream')) return;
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

AppPopupMenuItem documentFavoriteMenuItem(Map<String, dynamic> row) {
  final bool isFavorite = UserdataDatabase().isDocumentRowFavorite(row);
  return AppPopupMenuItem(
    child: Row(
      children: [
        Icon(isFavorite ? JwIcons.star_crossed : JwIcons.star),
        const SizedBox(width: AppSpacing.s8),
        Text(isFavorite ? i18n().action_favorites_remove : i18n().action_favorites_add),
      ],
    ),
    onTap: () async {
      try {
        if (isFavorite) {
          await UserdataDatabase().removeAFavorite(row);
        } else {
          await UserdataDatabase().addInFavorite(row);
        }
      } catch (e) {
        AppLogger.logger.e('Favori document', error: e);
      }
    },
  );
}
