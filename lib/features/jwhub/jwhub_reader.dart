

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:html/parser.dart' show parseFragment;


import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/jwhub/jwhub_docs_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/online/jworg_service.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Fichiers joints aux articles ouverts (par numéro de document) : la page Document
/// les propose au téléchargement dans son menu.
final Map<int, ({List<String> files, String url, String title, String menuTitle, int categoryId, int attributeId})> jwArticleFiles = {};

/// Ouvre un article de JW Documents dans la page Document de l'application
/// (surlignages, notes, signets...), comme un article lu en ligne sur WOL.
/// Publication des articles de JW Documents : c'est elle qui porte leurs notes, favoris et marque-pages.
Publication jwDocsArticles(MepsLanguage language, {String title = 'JW Documents'}) {
  PublicationCategory.initialize();
  PublicationAttribute.initialize();
  return Publication(
    id: -1,
    mepsLanguage: language,
    category: PublicationCategory.all.firstWhere((c) => c.type == 'Web'),
    attributes: const [],
    title: title,
    shortTitle: title,
    issueTagNumber: 0,
    symbol: 'jwdocs',
    keySymbol: 'jwdocs',
    isSingleDocument: true,
  );
}

/// [menuTitle] : titre du menu d'où vient l'article ; il lui sert de description.
Future<void> openJwArticle(JwDocsData data, String url, int categoryId, {int attributeId = 0, String menuTitle = ''}) async {
  if (menuTitle.isEmpty) menuTitle = data.menuTitle;
  final symbol = jwDocsLanguage(url, data.locale);
  final language = MepsLanguages.fromSymbol(symbol);
  if (language == null) return;

  // « doc-1201078 » est le numéro MEPS du document : notes et surlignages y sont rattachés.
  // Sinon, un numéro stable tiré de l'adresse.
  final int documentId = jwDocsId(url);
  final path = '/jwdocs/$symbol/$documentId';
  jwArticleFiles[documentId] = (files: data.files, url: url, title: data.title, menuTitle: menuTitle, categoryId: categoryId, attributeId: attributeId);
  // Gardé pour pouvoir rouvrir l'article depuis l'historique et les favoris, et le partager
  await saveJwDocsPage(documentId, symbol, {'url': url, 'category': categoryId, 'attribute': attributeId, 'title': data.title, 'menu': menuTitle});

  final article = prepareJwDocsExtractLinks(data.article, jwDocsLank(url) ?? 'doc-$documentId', symbol);
  final verses = await _prepareVerseLinks(article, symbol, data.locale);

  final className = 'jwac docId-$documentId ${data.documentClass == null ? '' : 'docClass-${data.documentClass} '}ms-ROMAN ml-$symbol dir-${language.isRtl ? 'rtl' : 'ltr'}';
  final page = WolPage(
    path: path,
    title: data.title,
    html: WolClient.prepareArticleHtml(verses.html, className: className),
    innerHtml: WolClient.prepareArticleHtml(verses.html),
    bibleHtmlApis: verses.bibleHtmlApis,
    className: className,
    mepsDocumentId: documentId,
  );

  final publication = jwDocsArticles(language, title: menuTitle.isEmpty ? data.title : menuTitle);
  final manager = DocumentsManager(publication: publication, online: true);
  publication.documentsManager = manager;
  await manager.initializeOnline(const [], const {});
  manager.cacheOnlinePage(path, page);

  await showPageOnlineDocument(publication, documentId, path: path, title: data.title);
}

/// Les versets sont des liens « jw.org/finder?bible=18038031-18038033 » : on les réécrit
/// vers les Bibles téléchargées ou, s'il n'y en a aucune, vers l'API biblique de jw.org.
Future<String> prepareJwDocsVerses(String html, String language) async =>
    (await _prepareVerseLinks(html, language, MepsLanguages.fromSymbol(language)?.primaryIetfCode ?? '')).html;

Future<({String html, Map<String, String> bibleHtmlApis})> _prepareVerseLinks(String article, String language, String locale) async {
  final fragment = parseFragment(article);
  final pattern = RegExp(r'[?&]bible=(\d{7,8})(?:-(\d{7,8}))?');
  final anchors = [
    for (final anchor in fragment.querySelectorAll('a[href]'))
      if (pattern.hasMatch(anchor.attributes['href'] ?? '')) anchor,
  ];
  if (anchors.isEmpty) return (html: article, bibleHtmlApis: const <String, String>{});

  Map<String, String> apis = const {};
  String? apiKey;
  if (PublicationRepository().getOrderBibles().isEmpty) {
    apis = await JwOrgClient(language).loadBibleHtmlApis(Uri.parse('https://www.jw.org/${locale.isEmpty ? 'fr' : locale}/'));
    apiKey = ['nwtsty', 'nwt', ...apis.keys].where(apis.containsKey).firstOrNull;
  }

  String coords(String code) {
    final value = int.parse(code);
    return '${value ~/ 1000000}:${(value % 1000000) ~/ 1000}:${value % 1000}';
  }

  for (final anchor in anchors) {
    final match = pattern.firstMatch(anchor.attributes['href']!)!;
    final start = match.group(1)!;
    final end = match.group(2) ?? start;
    anchor.attributes['href'] = apiKey != null
        ? '$jwOrgVerseLinkPrefix/$apiKey/$start${end == start ? '' : '-$end'}'
        : 'jwpub://b/NWTR/${coords(start)}-${coords(end)}';
    anchor.classes.add('b');
    anchor.attributes.remove('target');
  }
  return (html: fragment.outerHtml, bibleHtmlApis: apis);
}

/// Rouvre un article de JW Documents depuis l'historique.
Future<void> reopenJwArticle(int documentId, {String? languageSymbol}) async {
  final saved = savedJwDocsPage(documentId, languageSymbol);
  if (saved == null) {
    showBottomMessage(i18n().history_reopen_impossible);
    return;
  }
  final context = GlobalKeyService.mainPageKey.currentState?.getCurrentState().context;
  if (context == null) return;
  openJwDocs(context, title: saved['title'] as String, url: saved['url'] as String, icon: JwIcons.publications_pile, categoryId: saved['category'] as int, attributeId: saved['attribute'] as int? ?? 0, menuTitle: saved['menu'] as String? ?? '');
}
