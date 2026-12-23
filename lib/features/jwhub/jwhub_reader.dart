import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Fichiers joints aux articles ouverts (par numéro de document) : la page Document
/// les propose au téléchargement dans son menu.
final Map<int, ({List<String> files, String title, int categoryId})> jwArticleFiles = {};

/// Ouvre un article de JW Documents dans la page Document de l'application
/// (surlignages, notes, signets...), comme un article lu en ligne sur WOL.
Future<void> openJwArticle(JwDocsData data, String url, int categoryId) async {
  final language = MepsLanguages.fromSymbol('F');
  if (language == null) return;

  // « doc-1201078 » est le numéro MEPS du document : notes et surlignages y sont rattachés.
  // Sinon, un numéro stable tiré de l'adresse.
  final match = RegExp(r'/doc-(\d+)').firstMatch(url);
  final int documentId = match != null
      ? int.parse(match.group(1)!)
      : Uri.parse(url).path.codeUnits.fold(0, (hash, c) => (hash * 31 + c) & 0x3fffffff);
  final path = '/jwdocs/$documentId';
  jwArticleFiles[documentId] = (files: data.files, title: data.title, categoryId: categoryId);

  final className = 'jwac docId-$documentId ms-ROMAN ml-F dir-ltr';
  final page = WolPage(
    path: path,
    title: data.title,
    html: WolClient.prepareArticleHtml(data.article, className: className),
    innerHtml: WolClient.prepareArticleHtml(data.article),
    className: className,
    mepsDocumentId: documentId,
  );

  PublicationCategory.initialize();
  PublicationAttribute.initialize();
  final publication = Publication(
    id: -1,
    mepsLanguage: language,
    category: PublicationCategory.all.firstWhere((c) => c.type == 'Web'),
    attributes: const [],
    title: data.title,
    issueTagNumber: 0,
    symbol: 'jwdocs',
    keySymbol: 'jwdocs',
    isSingleDocument: true,
  );
  final manager = DocumentsManager(publication: publication, online: true);
  publication.documentsManager = manager;
  await manager.initializeOnline(const [], const {});
  manager.cacheOnlinePage(path, page);

  await showPageOnlineDocument(publication, documentId, path: path, title: data.title);
}
