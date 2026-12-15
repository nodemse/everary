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
  if (pub == null) return;

  final int? book = item['BookNumber'] as int?;
  final int? chapter = item['ChapterNumber'] as int?;
  final int? docId = item['DocumentId'] as int?;

  if (book != null && chapter != null) {
    await showPageBibleChapter(pub, book, chapter);
  } else if (docId != null) {
    await showPageDocument(pub, docId);
  }
}
