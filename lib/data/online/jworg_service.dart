import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:html/dom.dart' show Element;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parse, parseFragment;

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/online/wol_service.dart';

const String jwOrgOrigin = 'https://www.jw.org';
const String jwOrgVerseLinkPrefix = 'jwpub://b/jworg';
const String jwOrgVerseReferenceLinkPrefix = 'jwpub://b/jworg/xref';
const String jwOrgArticleLinkPrefix = 'jwpub://p/jworg';

class JwOrgArticleMetadata {
  final String? keySymbol;
  final int? issueTagNumber;
  final String? languageSymbol;
  final int? mepsDocumentId;

  const JwOrgArticleMetadata({
    this.keySymbol,
    this.issueTagNumber,
    this.languageSymbol,
    this.mepsDocumentId,
  });
}

(int, int, int) _parseBibleVerseId(String id) {
  final bookLength = id.length - 6;
  return (
    int.parse(id.substring(0, bookLength)),
    int.parse(id.substring(bookLength, bookLength + 3)),
    int.parse(id.substring(bookLength + 3)),
  );
}

class JwOrgException implements Exception {
  final String message;

  JwOrgException(this.message);

  @override
  String toString() => message;
}

/// Récupération et normalisation des articles JW.ORG pour le lecteur de documents.
class JwOrgClient {
  final String wtlocale;

  const JwOrgClient(this.wtlocale);

  static (String, String)? parseBibleVerseLink(String href) {
    if (!href.startsWith('$jwOrgVerseLinkPrefix/')) return null;
    final uri = Uri.tryParse(href);
    if (uri == null) return null;
    final segments = uri.pathSegments;
    if (uri.scheme != 'jwpub' ||
        uri.host != 'b' ||
        segments.length != 3 ||
        segments[0] != 'jworg') {
      return null;
    }
    return (segments[1], segments[2]);
  }

  static (String, String)? parseBibleVerseReferenceLink(String href) {
    if (!href.startsWith('$jwOrgVerseReferenceLinkPrefix/')) return null;
    final uri = Uri.tryParse(href);
    if (uri == null) return null;
    final segments = uri.pathSegments;
    if (uri.scheme != 'jwpub' ||
        uri.host != 'b' ||
        segments.length != 4 ||
        segments[0] != 'jworg' ||
        segments[1] != 'xref' ||
        !_isValidBibleTargets(segments[3])) {
      return null;
    }
    return (segments[2], segments[3]);
  }

  static String bibleFootnoteLink({
    required String bible,
    required String verses,
    required String footnoteId,
  }) => Uri(
    scheme: 'jwpub',
    host: 'p',
    path: '/jworg/bible-footnote',
    queryParameters: {'bible': bible, 'verses': verses, 'id': footnoteId},
  ).toString();

  static (String, String, String)? parseBibleFootnoteLink(String href) {
    final uri = Uri.tryParse(href);
    if (uri == null ||
        uri.scheme != 'jwpub' ||
        uri.host != 'p' ||
        uri.path != '/jworg/bible-footnote') {
      return null;
    }
    final bible = uri.queryParameters['bible']?.toLowerCase();
    final verses = uri.queryParameters['verses'];
    final footnoteId = uri.queryParameters['id'];
    if (bible == null ||
        !RegExp(r'^[a-z0-9_-]+$').hasMatch(bible) ||
        verses == null ||
        !_isValidBibleTargets(verses) ||
        footnoteId == null ||
        !RegExp(r'^\d+$').hasMatch(footnoteId)) {
      return null;
    }
    return (bible, verses, footnoteId);
  }

  static Uri articleLink(Uri url) {
    return Uri.parse(
      '$jwOrgArticleLinkPrefix?url=${Uri.encodeQueryComponent(url.toString())}',
    );
  }

  static String articlePagePath(Uri url) =>
      'jworg://article?url=${Uri.encodeQueryComponent(url.toString())}';

  /// Chemin interne de la page des alertes d'information (pas une vraie URL jw.org).
  static const String alertsPagePath = 'jworg://alerts';

  /// Construit une page lisible dans DocumentPage à partir des alertes de l'API
  /// (`{title, body}` en HTML). Les liens sont adaptés comme ceux d'un article jw.org :
  /// versets -> dialogue de versets, pages jw.org -> lecteur de l'application.
  static WolPage alertsPage({
    required List<dynamic> alerts,
    required String title,
    required String languageSymbol,
    required bool isRtl,
    String? emptyMessage,
    Map<String, String> bibleHtmlApis = const {},
  }) {
    // Mêmes classes que l'ancienne page des alertes (styles du site : alertContainer, alertItem…)
    final dirClass = isRtl ? 'dir-rtl' : 'dir-ltr';
    final dir = isRtl ? 'rtl' : 'ltr';
    final buffer = StringBuffer();
    if (alerts.isEmpty) {
      buffer.write('<div dir="$dir" class="alertItem"><p>${emptyMessage ?? ''}</p></div>');
    }
    for (final alert in alerts) {
      final alertTitle = (alert['title'] ?? '').toString();
      final alertBody = (alert['body'] ?? '').toString();
      buffer.write('<div class="alertItem"><h3>$alertTitle</h3><p>$alertBody</p></div>');
    }
    final wrapped = '<div id="newsAlerts" dir="$dir" class="$dirClass jsAlertModule alertContainer cms-clearfix jsAlertsLoaded">'
        '<div class="jsAlertList">$buffer</div></div>';

    final content = Element.tag('div')..innerHtml = wrapped;

    // Liens de versets (https://www.jw.org/bible?ranges=45015005) -> jwpub://b/NWTR/45:15:5-45:15:5
    final apiKey = ['nwtsty', 'nwt', ...bibleHtmlApis.keys].where(bibleHtmlApis.containsKey).firstOrNull;
    final rangesPattern = RegExp(r'[?&]ranges=(\d{7,8})(?:-(\d{7,8}))?');
    for (final anchor in content.querySelectorAll('a[href]')) {
      final match = rangesPattern.firstMatch(anchor.attributes['href'] ?? '');
      if (match == null) continue;
      String coords(String code) {
        final value = int.parse(code);
        return '${value ~/ 1000000}:${(value % 1000000) ~/ 1000}:${value % 1000}';
      }

      final start = match.group(1)!;
      final end = match.group(2) ?? start;
      if (apiKey != null) {
        // Verset lu en ligne via l'API biblique de jw.org (aucune Bible téléchargée requise)
        anchor.attributes['href'] = '$jwOrgVerseLinkPrefix/$apiKey/$start${end == start ? '' : '-$end'}';
      } else {
        anchor.attributes['href'] = 'jwpub://b/NWTR/${coords(start)}-${coords(end)}';
      }
      anchor.classes.add('b');
      anchor.attributes.remove('target');
    }

    // Autres liens jw.org -> jwpub://p/jworg?url=... (ouverts dans l'application)
    _prepareResourcesAndLinks(content, const {});

    for (final anchor in content.querySelectorAll('a[target]')) {
      anchor.attributes.remove('target');
    }

    final className = 'document html5 jwac layout-landing ml-$languageSymbol $dirClass';
    final innerHtml = content.innerHtml;
    return WolPage(
      path: alertsPagePath,
      title: title,
      html: '<article id="article" class="$className">$innerHtml</article>',
      innerHtml: innerHtml,
      className: className,
      bibleHtmlApis: bibleHtmlApis,
    );
  }

  /// Endpoints de l'API biblique (`#pageConfig`) lus sur une page jw.org (vide en cas d'échec).
  Future<Map<String, String>> loadBibleHtmlApis(Uri url) async {
    try {
      final response = await JwApi.httpGet(url.toString(), responseType: ResponseType.plain);
      final document = parse(response.data?.toString() ?? '');
      final pageConfig = document.querySelector('#pageConfig');
      final apis = <String, String>{};
      if (pageConfig != null) {
        const prefix = 'data-bible_html_api_';
        for (final rawName in pageConfig.attributes.keys) {
          final name = rawName.toString();
          final value = pageConfig.attributes[rawName]?.toString().trim() ?? '';
          if (name.startsWith(prefix) && value.isNotEmpty) {
            apis[name.substring(prefix.length).toLowerCase()] = value;
          }
        }
      }
      return apis;
    } catch (_) {
      return const {};
    }
  }

  static Uri? parseArticlePagePath(String path) {
    final link = Uri.tryParse(path);
    if (link == null || link.scheme != 'jworg' || link.host != 'article') {
      return null;
    }
    return _validatedArticleUrl(link.queryParameters['url']);
  }

  static Uri? parseFootnoteLink(String href) {
    final link = Uri.tryParse(href);
    if (link == null ||
        link.scheme != 'jwpub' ||
        link.host != 'p' ||
        link.path != '/jworg/fn') {
      return null;
    }

    final url = _validatedArticleUrl(link.queryParameters['url']);
    final anchor = link.queryParameters['anchor'] ?? '';
    if (url == null || !RegExp(r'^footnote\d+$').hasMatch(anchor)) {
      return null;
    }
    return url.replace(fragment: anchor);
  }

  static Uri? parseArticleLink(String href) {
    final link = Uri.tryParse(href);
    if (link == null ||
        link.scheme != 'jwpub' ||
        link.host != 'p' ||
        link.path != '/jworg') {
      return null;
    }

    return _validatedArticleUrl(link.queryParameters['url']);
  }

  static Uri? _validatedArticleUrl(String? rawUrl) {
    final url = Uri.tryParse(rawUrl ?? '');
    if (url == null ||
        url.scheme != 'https' ||
        !const {'jw.org', 'www.jw.org'}.contains(url.host.toLowerCase())) {
      return null;
    }
    return url;
  }

  static JwOrgArticleMetadata metadataFromClassName(String className) {
    final classes = className.split(RegExp(r'\s+'));
    String? valueFor(String prefix) {
      for (final value in classes) {
        if (value.startsWith(prefix) && value.length > prefix.length) {
          return value.substring(prefix.length);
        }
      }
      return null;
    }

    final issue = int.tryParse(valueFor('iss-') ?? '');
    return JwOrgArticleMetadata(
      keySymbol: valueFor('pub-'),
      issueTagNumber: issue == null
          ? null
          : (issue.toString().length == 6 ? issue * 100 : issue),
      languageSymbol: valueFor('ml-'),
      mepsDocumentId: int.tryParse(valueFor('docId-') ?? ''),
    );
  }

  Future<WolPage> loadPage(int docId, {required String path}) async {
    final url = JwOrgUri.document(wtlocale: wtlocale, docid: docId).toString();
    return _loadArticle(Uri.parse(url), path: path);
  }

  Future<WolPage> loadArticleUrl(Uri url) {
    final host = url.host.toLowerCase();
    if (url.scheme != 'https' || (host != 'jw.org' && host != 'www.jw.org')) {
      throw JwOrgException('URL JW.ORG invalide : $url');
    }
    return _loadArticle(url, path: articlePagePath(url));
  }

  Future<WolPage> _loadArticle(Uri url, {required String path}) async {
    final response = await JwApi.httpGet(
      url.toString(),
      responseType: ResponseType.plain,
    );
    final statusCode = response.statusCode ?? 500;
    if (statusCode == 404) {
      final direct = await _linkFromWhatsNew(url);
      if (direct != null) return _loadArticle(direct, path: path);
    }
    if (statusCode < 200 || statusCode >= 300) {
      throw JwOrgException('HTTP $statusCode : $url');
    }
    // 202 sans contenu : jw.org demande une vérification anti-robot que seul un navigateur peut passer
    if (statusCode == 202) {
      throw JwOrgException('jw.org demande une vérification, réessayez plus tard ou ouvrez la page dans le navigateur');
    }

    final html = response.data?.toString() ?? '';
    // Lien « finder » inconnu : jw.org répond avec son accueil, ce n'est pas l'article demandé
    if (url.path == '/finder' &&
        (url.queryParameters.containsKey('pub') || url.queryParameters.containsKey('docid')) &&
        isJwOrgHomePage(parse(html))) {
      // Article tout juste mis en ligne : le lien « finder » ne le connaît pas encore, la page
      // « Nouveautés » donne déjà son adresse
      final direct = await _linkFromWhatsNew(url);
      if (direct != null) return _loadArticle(direct, path: path);
      throw JwOrgException('Publication absente de jw.org : $url');
    }

    return parseArticleHtml(
      html,
      path: path,
      url: url,
    );
  }

  /// Paragraphes visés par un lien d'article (« par=3-5 », « #p3 », « #h=3:0-5:12 »), ou null.
  static (int, int)? paragraphRange(Uri url) {
    final par = RegExp(r'^(\d+)(?:-(\d+))?$').firstMatch(url.queryParameters['par'] ?? '');
    if (par != null) return (int.parse(par[1]!), int.parse(par[2] ?? par[1]!));
    final anchor = RegExp(r'^(?:p=?(\d+)(?:-p?(\d+))?|h=(\d+)(?::\d+)?(?:-(\d+)(?::\d+)?)?)$').firstMatch(url.fragment);
    if (anchor == null) return null;
    final first = int.parse(anchor[1] ?? anchor[3]!);
    return (first, int.parse(anchor[2] ?? anchor[4] ?? '$first'));
  }

  /// Ne garde de [html] que les paragraphes [first] à [last]. Inchangé si aucun n'est trouvé.
  static String keepParagraphs(String html, int first, int last) {
    final fragment = parseFragment(html);
    int? number(Element element) =>
        int.tryParse(element.attributes['data-pid'] ?? RegExp(r'^p(\d+)$').firstMatch(element.id)?.group(1) ?? '');
    final kept = [
      for (final element in fragment.querySelectorAll('[data-pid], [id^="p"]'))
        if (number(element) case final n? when n >= first && n <= last) element,
    ];
    if (kept.isEmpty) return html;
    // L'enveloppe de l'article porte la langue et le style
    final article = fragment.querySelector('article');
    final body = kept.map((e) => e.outerHtml).join();
    if (article == null) return body;
    final shell = article.clone(false)..innerHtml = body;
    return shell.outerHtml;
  }

  /// Page « Nouveautés » de jw.org.
  static const int _whatsNewDocId = 1011267;

  /// Adresse directe d'un document d'après la page « Nouveautés », pour un lien « finder » resté sans réponse.
  static Future<Uri?> _linkFromWhatsNew(Uri url) async {
    final docId = url.queryParameters['docid'];
    final language = url.queryParameters['wtlocale'];
    if (url.path != '/finder' || docId == null || language == null || docId == '$_whatsNewDocId') return null;
    try {
      final response = await JwApi.httpGet(
        JwOrgUri.document(wtlocale: language, docid: _whatsNewDocId).toString(),
        responseType: ResponseType.plain,
      );
      if (response.statusCode != 200) return null;
      return articleLinkIn(response.data?.toString() ?? '', docId);
    } catch (_) {
      return null;
    }
  }

  /// Lien du titre de l'élément qui porte la classe « docId-[docId] » dans une page jw.org.
  static Uri? articleLinkIn(String html, String docId) {
    final href = parse(html).querySelector('.synopsis.docId-$docId h3 a')?.attributes['href'];
    if (href == null || href.isEmpty) return null;
    final direct = _validatedArticleUrl(Uri.parse('https://www.jw.org').resolve(href).toString());
    return direct == null || direct.path == '/finder' ? null : direct;
  }

  /// Les vidéos d'une page jw.org sont chargées par ses scripts : on n'en garde que la vignette, au même
  /// format que sur WOL, pour l'ouvrir dans le lecteur de l'application.
  static void _insertVideoCovers(dom.Document document, Element content) {
    final seen = <String>{};
    final covers = <Element>[];
    for (final video in document.querySelectorAll('.jsIncludeVideo[data-jsonurl]')) {
      final query = Uri.tryParse(video.attributes['data-jsonurl'] ?? '')?.queryParameters ?? const {};
      final link = Uri(
        scheme: 'webpubvid',
        host: '',
        queryParameters: {
          for (final key in ['pub', 'issue', 'docid', 'track', 'langwritten'])
            if ((query[key] ?? '').isNotEmpty) key: query[key]!,
        },
      ).toString();
      final poster = video.attributes['data-poster'] ?? '';
      if (poster.isEmpty || !(query.containsKey('pub') || query.containsKey('docid')) || !seen.add(link)) continue;
      covers.add(
        Element.tag('a')
          ..attributes['data-video'] = link
          ..append(
            Element.tag('img')
              ..classes.add('video-cover')
              ..attributes['src'] = poster
              ..attributes['style'] = 'width:100%',
          ),
      );
    }
    // Le lecteur et sa liste de formats sont inutiles : seule la vignette reste
    for (final player in content.querySelectorAll('.jsIncludeVideo, .jsVideoPoster, .vjs-modal-dialog, .vjs-control-bar')) {
      player.remove();
    }
    if (covers.isEmpty) return;
    final holder = Element.tag('div')..classes.add('jwVideoCovers');
    covers.forEach(holder.append);
    final header = content.querySelector('header');
    final parent = header?.parent ?? content;
    final next = header == null ? content.nodes.firstOrNull : parent.nodes.skip(parent.nodes.indexOf(header) + 1).firstOrNull;
    parent.insertBefore(holder, next);
  }

  /// Convertit la page JW.ORG en contenu compatible avec l'enveloppe du lecteur WOL.
  static WolPage parseArticleHtml(
    String rawHtml, {
    required String path,
    Uri? url,
  }) {
    final document = parse(rawHtml);
    final article = document.querySelector('article#article');
    if (article == null) {
      throw JwOrgException('Article JW.ORG introuvable');
    }

    final publishDate =
        article.querySelector('.newsPublishDate') ??
        document.querySelector('.newsPublishDate');
    final topImage = document.querySelector('#articleTopRelatedImage');
    final relatedImage = document.querySelector(
      '.sqr.relatedImage, .cvr.relatedImage',
    );
    final relatedImageUrl =
        relatedImage?.attributes['data-src'] ??
        topImage?.querySelector('img')?.attributes['src'];
    final header = article.querySelector('header');
    final body = article.querySelector('.bodyTxt');
    final content = Element.tag('div');
    final extractedRoot = body ?? article.querySelector('.textSizeIncrement');

    // L'image du haut est rendue au format WOL : `figure.north_center` DANS le header, avant le titre.
    // Structure : <div id="f1" class="north_center"><figure><img class="north_center" ...></figure></div>
    // L'image doit TOUJOURS être dans le header, jamais avant.
    Element? headerFigure;
    if (topImage != null) {
      final topImg = topImage.querySelector('img');
      if (topImg != null) {
        final img = topImg.clone(true)..attributes['class'] = 'north_center';
        final zoomLink = topImage.querySelector('a.zoom');
        final figure = Element.tag('figure');
        if (zoomLink != null) {
          final anchor = Element.tag('a')
            ..attributes['class'] = 'zoom'
            ..attributes['href'] = zoomLink.attributes['href'] ?? ''
            ..attributes['target'] = '_blank'
            ..attributes['rel'] = 'noreferrer noopener'
            ..append(img);
          figure.append(anchor);
        } else {
          figure.append(img);
        }
        // Exactement la structure WOL : <div id="f1" class="north_center"><figure>…</figure></div>
        headerFigure = Element.tag('div')
          ..attributes['id'] = 'f1'
          ..attributes['class'] = 'north_center'
          ..append(figure);
      } else {
        // Fallback : pas d'img trouvé, on enveloppe quand même topImage dans la structure WOL
        final wrapper = Element.tag('div')
          ..attributes['id'] = 'f1'
          ..attributes['class'] = 'north_center';
        final clonedFigure = topImage.clone(true);
        clonedFigure.attributes.remove('id'); // Supprime l'id articleTopRelatedImage
        wrapper.append(clonedFigure);
        headerFigure = wrapper;
      }
    }

    if (publishDate != null) content.append(publishDate.clone(true));

    // Construction du header : soit on enrichit le header existant, soit on en crée un synthétique.
    // L'image du haut (headerFigure) est TOUJOURS insérée au début du header.
    if (header != null) {
      final headerClone = header.clone(true);
      headerClone.querySelector('.newsPublishDate')?.remove();
      if (headerFigure != null) headerClone.nodes.insert(0, headerFigure);
      content.append(headerClone);
    } else {
      // Pas de header natif : on construit un <header> complet avec l'image et le titre <h1>.
      final syntheticHeader = Element.tag('header');
      if (headerFigure != null) syntheticHeader.append(headerFigure);
      final titleElement = article.querySelector('h1');
      if (titleElement != null) {
        syntheticHeader.append(titleElement.clone(true));
      }
      // On ajoute le header synthétique même s'il est vide (cas rare)
      if (syntheticHeader.hasChildNodes()) {
        content.append(syntheticHeader);
      }
    }
    if (body != null) {
      final bodyClone = body.clone(true);
      bodyClone.querySelector('.newsPublishDate')?.remove();
      content.append(bodyClone);
    } else {
      final fallback = article.querySelector('.textSizeIncrement');
      if (fallback != null) {
        final fallbackClone = fallback.clone(true);
        fallbackClone.querySelector('.newsPublishDate')?.remove();
        content.append(fallbackClone);
      } else {
        content.append(parseFragment(article.innerHtml));
      }
    }
    // Vidéos intégrées qui peuvent être à côté du bodyTxt ou ailleurs dans l'article
    // Chercher .videoModal ou .embeddedVideo ou .jsMediaPlayer
    for (final selector in ['.videoModal', '.embeddedVideo', '.jsMediaPlayer']) {
      for (final video in article.querySelectorAll(selector)) {
        if (extractedRoot?.contains(video) != true &&
            content.querySelector(selector) == null) {
          content.append(video.clone(true));
          break; // Un seul élément par type suffit
        }
      }
    }
    for (final section in document.querySelectorAll(
      '.pageSectionContainer.shaded',
    )) {
      if (extractedRoot?.contains(section) != true) {
        content.append(section.clone(true));
      }
    }
    // Sections boxSupplement (encadrés « Idées reçues », etc.) qui peuvent être hors du bodyTxt
    for (final boxSupplement in article.querySelectorAll('.boxSupplement')) {
      if (extractedRoot?.contains(boxSupplement) != true &&
          content.querySelector('.boxSupplement') == null) {
        content.append(boxSupplement.clone(true));
      }
    }
    // Liste d'actualités régionales (pages d'index des news)
    final newsRegionList = article.querySelector('.newsRegionArticleList');
    if (newsRegionList != null &&
        extractedRoot?.contains(newsRegionList) != true &&
        content.querySelector('.newsRegionArticleList') == null) {
      content.append(newsRegionList.clone(true));
    }
    // Articles synopsis directement dans l'article (pages suivantes des news, sans .newsRegionArticleList)
    // On les regroupe dans un conteneur pour garder la même structure.
    final looseSynopsis = article
        .querySelectorAll('.synopsis')
        .where((s) => s.parent == article)
        .toList();
    if (looseSynopsis.isNotEmpty && content.querySelector('.synopsis') == null) {
      final synopsisContainer = Element.tag('div')
        ..attributes['class'] = 'newsArticleList';
      for (final synopsis in looseSynopsis) {
        synopsisContainer.append(synopsis.clone(true));
      }
      content.append(synopsisContainer);
    }
    // Navigation par tags (Tout / Par région)
    final tagNavigation = article.querySelector('.jsTagNavigation');
    if (tagNavigation != null &&
        extractedRoot?.contains(tagNavigation) != true &&
        content.querySelector('.jsTagNavigation') == null) {
      content.append(tagNavigation.clone(true));
    }
    // Pagination (pages d'index des news)
    for (final pagination in article.querySelectorAll('.pagination')) {
      if (extractedRoot?.contains(pagination) != true &&
          !content.querySelectorAll('.pagination').any(
            (p) => p.innerHtml == pagination.innerHtml,
          )) {
        content.append(pagination.clone(true));
      }
    }
    // Section "feature" principale (pages de type landing/rubriques)
    final landingFeature = article.querySelector('.landingPagePrimaryFeature');
    if (landingFeature != null &&
        extractedRoot?.contains(landingFeature) != true &&
        content.querySelector('.landingPagePrimaryFeature') == null) {
      content.append(landingFeature.clone(true));
    }
    final footnotes = article.querySelector('.groupFootnote');
    if (footnotes != null && content.querySelector('.groupFootnote') == null) {
      content.append(footnotes.clone(true));
    }

    // L'image du haut prend l'id « f1 » : les figures du corps (f1, f2, f3…) sont décalées (f2, f3, f4…)
    // pour ne pas avoir deux fois le même id.
    if (headerFigure != null) {
      for (final element in content.querySelectorAll('[id]')) {
        if (identical(element, headerFigure)) continue;
        final match = RegExp(r'^f(\d+)$').firstMatch(element.id);
        if (match != null) {
          element.attributes['id'] = 'f${int.parse(match.group(1)!) + 1}';
        }
      }
    }

    for (final element in content.querySelectorAll(
      'script, nav, input, #playerwrapper',
    )) {
      element.remove();
    }

    _insertVideoCovers(document, content);

    final bibleHtmlApis = <String, String>{};
    final pageConfig = document.querySelector('#pageConfig');
    if (pageConfig != null) {
      for (final rawName in pageConfig.attributes.keys) {
        const prefix = 'data-bible_html_api_';
        final name = rawName.toString();
        final value = pageConfig.attributes[rawName]?.toString().trim() ?? '';
        if (name.startsWith(prefix) && value.isNotEmpty) {
          bibleHtmlApis[name.substring(prefix.length).toLowerCase()] = value;
        }
      }
    }

    // Adresse réelle de la page : la page peut avoir été ouverte par un lien de redirection
    // (finder?docid=…), les renvois internes pointent eux vers l'URL canonique.
    final Set<Uri> pageUrls = {
      ?url,
      for (final raw in [
        document.querySelector('link[rel="canonical"]')?.attributes['href'],
        document.querySelector('meta[property="og:url"]')?.attributes['content'],
      ])
        if (raw != null && raw.trim().isNotEmpty) ?Uri.tryParse(_absoluteUrl(raw.trim())),
    };

    _prepareResourcesAndLinks(content, bibleHtmlApis, sourceUrl: url, pageUrls: pageUrls);

    // Mode image (#docSubImg) : la plus grande image de chaque figure (lien « zoom » _xl, sinon data-largest, sinon src).
    // Lu dans tout le document (le bloc peut être hors de l'article extrait).
    final imageModeUrls = <String>[];
    for (final figure in document.querySelectorAll('#docSubImg figure')) {
      final img = figure.querySelector('img');
      final resp = figure.querySelector('.jsRespImg');
      final raw = [
        figure.querySelector('a.zoom')?.attributes['href'],
        // Image responsive générée en JS : span.jsRespImg[data-zoom] (_xl), puis la plus grande taille dispo.
        resp?.attributes['data-zoom'],
        resp?.attributes['data-img-size-lg'],
        resp?.attributes['data-img-size-md'],
        img?.attributes['data-largest'],
        img?.attributes['src'],
      ].firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => null);
      if (raw == null) continue;
      final absolute = _absoluteUrl(raw.trim());
      if (!imageModeUrls.contains(absolute)) imageModeUrls.add(absolute);
    }

    // Autres langues de l'article : <select id="otherAvailLangsChooser"> (« LIRE EN »)
    final otherLanguages = <WolOtherLanguage>[];
    for (final option in document.querySelectorAll('#otherAvailLangsChooser option')) {
      final langUrl = option.attributes['data-url']?.trim() ?? '';
      final symbol = option.attributes['data-lang-code']?.trim() ?? '';
      if (langUrl.isEmpty || symbol.isEmpty) continue;
      otherLanguages.add(WolOtherLanguage(
        symbol: symbol,
        name: _normalizeText(option.text),
        url: _absoluteUrl(langUrl),
      ));
    }

    final imageUrl = relatedImageUrl != null && relatedImageUrl.isNotEmpty
        ? _absoluteUrl(relatedImageUrl)
        : content.querySelector('img')?.attributes['src'];
    final breadcrumbLinks = document.querySelectorAll(
      'ol.breadcrumbMenu .breadcrumbItem a',
    );
    final breadcrumbTitle = breadcrumbLinks.isEmpty
        ? null
        : _normalizeText(
            breadcrumbLinks.last.attributes['title']?.trim().isNotEmpty == true
                ? breadcrumbLinks.last.attributes['title']!
                : breadcrumbLinks.last.text,
          );
    final titleElement =
        header?.querySelector('h1') ?? article.querySelector('h1');
    final title = _normalizeText(
      titleElement?.text ?? document.querySelector('title')?.text ?? '',
    );
    final classes = <String>{
      'document',
      'html5',
      'layout-reading',
      'layout-sidebar',
      ...?article.attributes['class']
          ?.split(RegExp(r'\s+'))
          .where((value) => value.isNotEmpty),
    };
    final className = classes.join(' ');
    final innerHtml = content.innerHtml;
    final escapedClass = const HtmlEscape(HtmlEscapeMode.attribute)
        .convert(className);

    return WolPage(
      path: path,
      title: title,
      html: '<article id="article" class="$escapedClass">$innerHtml</article>',
      innerHtml: innerHtml,
      className: className,
      imageUrl: imageUrl,
      breadcrumbTitle: breadcrumbTitle,
      bibleHtmlApis: bibleHtmlApis,
      url: url?.toString(),
      imageModeUrls: imageModeUrls,
      otherLanguages: otherLanguages,
    );
  }

  Future<List<WolPage>> loadBibleVersePages({
    required Map<String, String> bibleHtmlApis,
    required String bible,
    required String targetVerses,
  }) async {
    final data = await _fetchBibleApiData(
      bibleHtmlApis: bibleHtmlApis,
      bible: bible,
      targetVerses: targetVerses,
    );
    return parseBibleVerseResponse(
      data: data,
      bibleHtmlApis: bibleHtmlApis,
      bible: bible,
      targetVerses: targetVerses,
    );
  }

  Future<Map<String, dynamic>?> loadBibleFootnoteData({
    required Map<String, String> bibleHtmlApis,
    required String bible,
    required String verses,
    required String footnoteId,
  }) async {
    final data = await _fetchBibleApiData(
      bibleHtmlApis: bibleHtmlApis,
      bible: bible,
      targetVerses: verses,
    );
    return parseBibleFootnoteData(
      data: data,
      bible: bible,
      verses: verses,
      footnoteId: footnoteId,
    );
  }

  Future<Map<String, dynamic>> _fetchBibleApiData({
    required Map<String, String> bibleHtmlApis,
    required String bible,
    required String targetVerses,
  }) async {
    final bibleKey = bible.toLowerCase();
    // Normaliser les targets (espaces → virgules)
    final normalizedTargets = _normalizeTargetVerses(targetVerses);
    if (!_isValidBibleTargets(normalizedTargets)) {
      throw FormatException(
        'Référence biblique JW.ORG invalide : $targetVerses',
      );
    }
    final apiPath = bibleHtmlApis[bibleKey];
    if (apiPath == null) {
      throw JwOrgException('API biblique indisponible pour « $bible »');
    }

    final baseUrl = Uri.parse(apiPath).hasScheme
        ? apiPath
        : Uri.parse(jwOrgOrigin).resolve(apiPath).toString();
    final uri = Uri.parse(
      '${baseUrl.endsWith('/') ? baseUrl : '$baseUrl/'}$normalizedTargets',
    );
    final response = await JwApi.httpGet(
      uri.toString(),
      responseType: ResponseType.json,
    );
    final statusCode = response.statusCode ?? 500;
    if (statusCode < 200 || statusCode >= 300) {
      throw JwOrgException('HTTP $statusCode : $uri');
    }

    final rawData = response.data;
    final data = rawData is String ? jsonDecode(rawData) : rawData;
    if (data is! Map) {
      throw JwOrgException('Réponse de l’API biblique JW.ORG invalide');
    }
    return Map<String, dynamic>.from(data);
  }

  static List<WolPage> parseBibleVerseResponse({
    required Map<String, dynamic> data,
    required Map<String, String> bibleHtmlApis,
    required String bible,
    required String targetVerses,
  }) {
    final bibleKey = bible.toLowerCase();
    // Normaliser les targets (espaces → virgules)
    final normalizedTargets = _normalizeTargetVerses(targetVerses);
    if (!_isValidBibleTargets(normalizedTargets)) {
      throw FormatException(
        'Référence biblique JW.ORG invalide : $targetVerses',
      );
    }
    final ranges = data['ranges'];
    if (ranges is! Map) {
      throw JwOrgException(
        'Références bibliques absentes de la réponse JW.ORG',
      );
    }

    final pages = <WolPage>[];
    for (final target in normalizedTargets.split(',')) {
      final ids = target.split('-');
      final firstId = ids.first;
      final lastId = ids.length == 2 ? ids.last : firstId;
      final targetRange = _selectBibleRange(
        ranges[target] ?? ranges[firstId],
        bibleKey,
      );
      if (targetRange != null &&
          (targetRange['html']?.toString().isNotEmpty ?? false)) {
        pages.add(
          _buildBibleVersePage(
            data: data,
            bible: bibleKey,
            firstId: firstId,
            lastId: lastId,
            range: targetRange,
            bibleHtmlApis: bibleHtmlApis,
          ),
        );
        continue;
      }

      for (final verseId in _expandSameChapterRange(firstId, lastId)) {
        final verseRange = _selectBibleRange(ranges[verseId], bibleKey);
        if (verseRange == null ||
            !(verseRange['html']?.toString().isNotEmpty ?? false)) {
          continue;
        }
        pages.add(
          _buildBibleVersePage(
            data: data,
            bible: bibleKey,
            firstId: verseId,
            lastId: verseId,
            range: verseRange,
            bibleHtmlApis: bibleHtmlApis,
          ),
        );
      }
    }

    if (pages.isEmpty) {
      throw JwOrgException('Aucun verset JW.ORG correspondant à $targetVerses');
    }
    return pages;
  }

  static Map<String, dynamic>? parseBibleFootnoteData({
    required Map<String, dynamic> data,
    required String bible,
    required String verses,
    required String footnoteId,
  }) {
    final ranges = data['ranges'];
    if (ranges is! Map) return null;

    for (final target in verses.split(',')) {
      final firstId = target.split('-').first;
      final range = _selectBibleRange(
        ranges[target] ?? ranges[firstId],
        bible.toLowerCase(),
      );
      final footnotes = range?['footnotes'];
      if (footnotes is! List) continue;
      for (final footnote in footnotes) {
        if (footnote is! Map || footnote['id']?.toString() != footnoteId) {
          continue;
        }
        final edition = _editionData(range, data);
        final rawContent = footnote['content']?.toString() ?? '';
        // Envelopper le contenu dans la structure WOL : <div class="fn-ref fcc"><p>...</p></div>
        final wrappedContent =
            '<div id="footnote$footnoteId" data-fnid="$footnoteId" class="fn-ref fcc">'
            '<p id="p$footnoteId" data-pid="$footnoteId">$rawContent</p></div>';
        return {
          'content': wrappedContent,
          'className': edition?['articleCSSClassNames']?.toString() ?? 'jwac',
        };
      }
    }
    return null;
  }

  /// Normalise les targetverses (espace → virgule) pour uniformiser le traitement.
  static String _normalizeTargetVerses(String targets) {
    // Les API JW.org utilisent parfois des espaces au lieu de virgules
    return targets.trim().replaceAll(RegExp(r'\s+'), ',');
  }

  static bool _isValidBibleTargets(String targets) {
    final normalized = _normalizeTargetVerses(targets);
    final values = normalized.split(',');
    final targetPattern = RegExp(r'^\d{7,8}(?:-\d{7,8})?$');
    return values.isNotEmpty &&
        values.every((target) {
          if (!targetPattern.hasMatch(target)) return false;
          final ids = target.split('-');
          return ids.length != 2 || int.parse(ids[0]) <= int.parse(ids[1]);
        });
  }

  static Map<String, dynamic>? _selectBibleRange(
    dynamic rawRange,
    String bible,
  ) {
    if (rawRange is! Map) return null;
    final exact = rawRange[bible];
    if (exact is Map) return Map<String, dynamic>.from(exact);
    for (final entry in rawRange.entries) {
      if (entry.key.toString().toLowerCase() == bible && entry.value is Map) {
        return Map<String, dynamic>.from(entry.value as Map);
      }
    }
    if (rawRange.containsKey('html')) {
      return Map<String, dynamic>.from(rawRange);
    }
    return null;
  }

  static Map? _editionData(Map? range, Map<String, dynamic> data) {
    final rangeEdition = range?['editionData'];
    if (rangeEdition is Map) return rangeEdition;
    final responseEdition = data['editionData'];
    return responseEdition is Map ? responseEdition : null;
  }

  static String? _bibleImageXs(
    Map<String, dynamic> data,
    Map? rangeEdition,
    String bible,
    int bookNumber,
  ) {
    if (rangeEdition != null) {
      final image = _imageXsFromEdition(rangeEdition, bookNumber);
      if (image != null) return image;
    }
    final responseEdition = data['editionData'];
    if (responseEdition is! Map ||
        !_editionMatchesBible(responseEdition, bible)) {
      return null;
    }
    return _imageXsFromEdition(responseEdition, bookNumber);
  }

  static bool _editionMatchesBible(Map edition, String bible) {
    final className =
        edition['articleCSSClassNames']?.toString().toLowerCase() ?? '';
    final abbreviation =
        edition['vernacularAbbreviation']?.toString().toLowerCase() ?? '';
    final fullName =
        edition['vernacularFullName']?.toString().toLowerCase() ?? '';
    return className.split(RegExp(r'\s+')).contains('pub-$bible') ||
        abbreviation.endsWith('-$bible') ||
        fullName.endsWith('($bible)');
  }

  static String? _imageXsFromEdition(Map edition, int bookNumber) {
    final candidates = <dynamic>[edition['images']];
    final books = edition['books'];
    if (books is Map) {
      final selectedBook = books[bookNumber.toString()];
      if (selectedBook is Map) {
        candidates.insert(0, selectedBook['images']);
      }
      final firstBook = books['1'];
      if (firstBook is Map) candidates.add(firstBook['images']);
      candidates.addAll(
        books.values.whereType<Map>().map((book) => book['images']),
      );
    }
    for (final images in candidates) {
      if (images is! List) continue;
      for (final image in images) {
        if (image is! Map || image['type'] != 'sqr') continue;
        final sizes = image['sizes'];
        if (sizes is! Map) continue;
        final xs = sizes['xs']?.toString();
        if (xs != null && xs.trim().isNotEmpty) return xs.trim();
      }
    }
    return null;
  }

  static WolPage _buildBibleVersePage({
    required Map<String, dynamic> data,
    required String bible,
    required String firstId,
    required String lastId,
    required Map range,
    required Map<String, String> bibleHtmlApis,
  }) {
    final html = range['html']?.toString() ?? '';
    final content = Element.tag('div')..append(parseFragment(html));

    final (book, chapter, verse) = _parseBibleVerseId(firstId);
    final (lastBook, lastChapter, lastVerse) = _parseBibleVerseId(lastId);
    for (final element in content.querySelectorAll('.verse[id]')) {
      final rawId = element.attributes['id'] ?? '';
      final verseId = RegExp(r'^v(\d{7,8})$').firstMatch(rawId)?.group(1);
      if (verseId == null) continue;

      final (verseBook, verseChapter, verseNumber) = _parseBibleVerseId(
        verseId,
      );
      element
        ..classes.add('v')
        ..attributes['id'] = 'v$verseBook-$verseChapter-$verseNumber-0';
    }

    final rangeTarget =
        range['validRange']?.toString() ??
        (firstId == lastId ? firstId : '$firstId-$lastId');
    _prepareResourcesAndLinks(
      content,
      bibleHtmlApis,
      bible: bible,
      verses: rangeTarget,
    );

    final edition = _editionData(range, data);
    final rawSource = edition?['vernacularFullName']?.toString();
    final source = rawSource?.replaceFirst(
      RegExp(r'\s*\(' + RegExp.escape(bible) + r'\)$', caseSensitive: false),
      '',
    );
    final className = edition?['articleCSSClassNames']?.toString() ?? 'jwac';
    final imageUrl = _bibleImageXs(data, edition, bible, book);
    final citation = Element.tag('div')
      ..append(parseFragment(range['citation']?.toString() ?? ''));
    final title = _normalizeText(citation.text);
    final contentHtml = content.innerHtml;
    final classes = <String>{
      'document',
      'html5',
      'bibleCitation',
      ...className.split(RegExp(r'\s+')).where((value) => value.isNotEmpty),
    };

    return WolPage(
      path: 'jworg://bible/$bible/$firstId-$lastId',
      title: title,
      html: contentHtml,
      innerHtml: contentHtml,
      className: classes.join(' '),
      source: source,
      imageUrl: imageUrl,
      book: book,
      firstChapter: chapter,
      firstVerse: verse,
      lastChapter: lastBook == book ? lastChapter : chapter,
      lastVerse: lastBook == book ? lastVerse : verse,
      bibleHtmlApis: bibleHtmlApis,
    );
  }

  static List<String> _expandSameChapterRange(String firstId, String lastId) {
    if (firstId == lastId) return [firstId];
    final firstPrefix = firstId.substring(0, firstId.length - 3);
    final lastPrefix = lastId.substring(0, lastId.length - 3);
    if (firstPrefix != lastPrefix) {
      return [firstId, lastId];
    }

    final firstVerse = int.parse(firstId.substring(firstId.length - 3));
    final lastVerse = int.parse(lastId.substring(lastId.length - 3));
    return List.generate(
      lastVerse - firstVerse + 1,
      (index) =>
          '$firstPrefix${(firstVerse + index).toString().padLeft(3, '0')}',
    );
  }

  static void _prepareResourcesAndLinks(
    Element fragment,
    Map<String, String> bibleHtmlApis, {
    Uri? sourceUrl,
    Set<Uri> pageUrls = const {},
    String? bible,
    String? verses,
  }) {
    _replaceResponsiveImages(fragment);

    for (final image in fragment.querySelectorAll('img')) {
      image.attributes['data-jworg-image'] = 'true';
      final source =
          [
            image.attributes['data-img-large-src'],
            image.attributes['data-src'],
            image.attributes['data-image'],
            image.attributes['src'],
          ].firstWhere(
            (value) => value != null && value.trim().isNotEmpty,
            orElse: () => null,
          );
      if (source != null) {
        image.attributes['src'] = _absoluteUrl(source.trim());
      }
      image.attributes.remove('data-img-small-src');
      image.attributes.remove('data-img-large-src');
      final zoom = image.attributes['data-jworg-zoom-src'];
      if (zoom != null && zoom.trim().isNotEmpty) {
        image.attributes['data-jworg-zoom-src'] = _absoluteUrl(zoom.trim());
      }
      for (final attribute in ['data-src', 'data-image']) {
        final value = image.attributes[attribute];
        if (value != null && value.trim().isNotEmpty) {
          image.attributes[attribute] = _absoluteUrl(value.trim());
        }
      }
    }

    for (final element in fragment.querySelectorAll(
      '[style*="url("], [data-bg-image]',
    )) {
      final style = element.attributes['style'];
      if (style != null) {
        element.attributes['style'] = style.replaceAllMapped(
          RegExp(r'''url\(\s*(['"]?)([^'")]+)\1\s*\)'''),
          (match) {
            final imageUrl = match.group(2)?.trim() ?? '';
            if (imageUrl.isEmpty || imageUrl.startsWith('#')) {
              return match.group(0)!;
            }
            return 'url("${_absoluteUrl(imageUrl)}")';
          },
        );
      }
      final background = element.attributes['data-bg-image'];
      if (background != null && background.trim().isNotEmpty) {
        element.attributes['data-bg-image'] = _absoluteUrl(background.trim());
      }
    }

    for (final anchor in fragment.querySelectorAll('a[href]')) {
      final href = (anchor.attributes['href'] ?? '').trim();
      final footnoteAnchor = anchor.attributes['data-anchor']?.trim();
      final footnoteMatch = RegExp(r'^#(footnote\d+)$')
          .firstMatch(footnoteAnchor ?? '');
      if (sourceUrl != null && footnoteMatch != null) {
        anchor.classes.add('fn');
        anchor.attributes['data-fnid'] = footnoteMatch
            .group(1)!
            .substring('footnote'.length);
        anchor.attributes['href'] = Uri(
          scheme: 'jwpub',
          host: 'p',
          path: '/jworg/fn',
          queryParameters: {
            'url': sourceUrl.toString(),
            'anchor': footnoteMatch.group(1),
          },
        ).toString();
        continue;
      }

      final linkBible = (anchor.attributes['data-bible'] ?? '').toLowerCase();
      final targetVerses = anchor.attributes['data-targetverses']?.trim();
      if (anchor.classes.contains('footnoteLink') &&
          bible != null &&
          verses != null &&
          bibleHtmlApis.containsKey(bible)) {
        final footnoteId = RegExp(r'^footnotesource(\d+)$')
            .firstMatch(anchor.attributes['id'] ?? '')
            ?.group(1);
        if (footnoteId != null) {
          anchor.attributes['href'] = bibleFootnoteLink(
            bible: bible,
            verses: verses,
            footnoteId: footnoteId,
          );
          anchor.attributes['data-fnid'] = footnoteId;
          anchor.classes.remove('footnoteLink');
          anchor.classes.add('fn');
          continue;
        }
      }

      if (anchor.classes.contains('xrefLink') &&
          targetVerses != null &&
          _isValidBibleTargets(targetVerses) &&
          bibleHtmlApis.containsKey(linkBible)) {
        // Normaliser les targetverses (espaces → virgules)
        final normalizedTargets = _normalizeTargetVerses(targetVerses);
        anchor.attributes['href'] =
            '$jwOrgVerseReferenceLinkPrefix/$linkBible/$normalizedTargets';
        // Transformer en format WOL avec caractères de renvois marginaux (a, b, c...)
        // UNIQUEMENT dans le contexte d'un verset (showVerseDialog), pas dans les articles
        if (bible != null) {
          _transformToMarginalReference(anchor, fragment);
        }
        continue;
      }

      if (anchor.classes.contains('jsBibleLink') &&
          targetVerses != null &&
          _isValidBibleTargets(targetVerses) &&
          bibleHtmlApis.containsKey(linkBible)) {
        // Normaliser les targetverses (espaces → virgules)
        final normalizedTargets = _normalizeTargetVerses(targetVerses);
        anchor.attributes['href'] =
            '$jwOrgVerseLinkPrefix/$linkBible/$normalizedTargets';
        // NE PAS transformer le texte : jsBibleLink contient le texte du verset
        // (ex: "Ecclésiaste 7:20"), on le garde intact
        anchor.classes.add('b');
        continue;
      }

      if (anchor.attributes.containsKey('data-video')) continue;
      if (href.isNotEmpty &&
          !href.startsWith('#') &&
          !href.startsWith('javascript:') &&
          !href.startsWith('jwpub:')) {
        final absoluteHref = _absoluteUrl(href);
        final target = Uri.tryParse(absoluteHref);

        // Renvoi interne de l'article (« linksourceN » -> « linkN ») : l'URL complète de la même
        // page + #ancre. On garde une ancre locale : le clic fait défiler jusqu'au paragraphe
        // au lieu de rouvrir la page dans un extrait de publication.
        if (target != null &&
            target.fragment.isNotEmpty &&
            {?sourceUrl, ...pageUrls}.any((page) => _isSamePage(target, page)) &&
            fragment.querySelector('[id="${target.fragment}"]') != null) {
          anchor.attributes['href'] = '#${target.fragment}';
          continue;
        }

        if (target != null &&
            target.scheme == 'https' &&
            const {
              'jw.org',
              'www.jw.org',
            }.contains(target.host.toLowerCase())) {
          anchor.attributes['href'] = articleLink(target).toString();
        } else {
          anchor.attributes['href'] = absoluteHref;
        }
      }
    }
  }

  /// Même page jw.org (hôte avec ou sans www, chemin sans « / » final), quel que soit le #fragment.
  static bool _isSamePage(Uri a, Uri b) {
    String host(Uri u) => u.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    String path(Uri u) => Uri.decodeComponent(u.path).replaceAll(RegExp(r'/+$'), '').toLowerCase();
    return host(a) == host(b) && path(a) == path(b);
  }

  static void _replaceResponsiveImages(Element fragment) {
    for (final responsiveImage in fragment.querySelectorAll('.jsRespImg')) {
      final source =
          [
            responsiveImage.attributes['data-img-size-md'],
            responsiveImage.attributes['data-img-size-sm'],
            responsiveImage.attributes['data-img-size-xs'],
            responsiveImage.attributes['data-img-size-lg'],
            responsiveImage.attributes['data-img-size-xl'],
            responsiveImage.attributes['data-src'],
          ].firstWhere(
            (value) => value != null && value.trim().isNotEmpty,
            orElse: () => null,
          );
      if (source == null) continue;

      final image = Element.tag('img')
        ..attributes['src'] = _absoluteUrl(source.trim())
        ..attributes['data-jworg-image'] = 'true';
      final alt = responsiveImage.attributes['data-img-att-alt'];
      if (alt != null) image.attributes['alt'] = alt;
      final className = responsiveImage.attributes['data-img-att-class'];
      if (className != null && className.trim().isNotEmpty) {
        image.attributes['class'] = className.trim();
      }
      final zoom = responsiveImage.attributes['data-zoom'];
      if (zoom != null && zoom.trim().isNotEmpty) {
        image.attributes['data-jworg-zoom-src'] = _absoluteUrl(zoom.trim());
      }
      responsiveImage.replaceWith(image);
    }
  }

  static String _absoluteUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.hasScheme) return value;
    return Uri.parse('$jwOrgOrigin/').resolve(value).toString();
  }

  static String _normalizeText(String value) =>
      value.replaceAll(RegExp(r'\s+'), ' ').replaceAll('\u200b', '').trim();

  /// Caract\u00e8res de renvois marginaux utilis\u00e9s par WOL/JW.org
  static const String _marginalReferenceChars = 'abcdefghijklmnopqrstuvwxyz';

  /// Transforme un lien xrefLink/jsBibleLink JW.org en format WOL avec
  /// caract\u00e8res de renvois marginaux (a, b, c...) au lieu de +
  static void _transformToMarginalReference(Element anchor, Element fragment) {
    // Trouver le verset parent (span.verse ou \u00e9l\u00e9ment avec id commen\u00e7ant par 'v')
    Element? verse = anchor.parent;
    while (verse != null) {
      final id = verse.attributes['id'] ?? '';
      if (verse.classes.contains('verse') ||
          verse.classes.contains('v') ||
          RegExp(r'^v\d').hasMatch(id)) {
        break;
      }
      verse = verse.parent;
    }

    // Compter les liens xref AVANT celui-ci dans le m\u00eame verset
    // On cherche :
    // - les \u00e9l\u00e9ments d\u00e9j\u00e0 trait\u00e9s (.m avec data-mid)
    // - les \u00e9l\u00e9ments pas encore trait\u00e9s (.xrefLink ou .jsBibleLink)
    int index = 0;
    if (verse != null) {
      // Chercher tous les liens de renvoi (trait\u00e9s ou non)
      final allXrefs = verse.querySelectorAll('.m[data-mid], .xrefLink, .jsBibleLink');
      for (final xref in allXrefs) {
        if (identical(xref, anchor)) break;
        // Chaque \u00e9l\u00e9ment unique compte une seule fois
        // (un \u00e9l\u00e9ment avec .m a d\u00e9j\u00e0 \u00e9t\u00e9 compt\u00e9, ne pas le recompter s'il a aussi une autre classe)
        if (xref.classes.contains('m')) {
          index++;
        } else if (xref.classes.contains('xrefLink') || xref.classes.contains('jsBibleLink')) {
          // \u00c9l\u00e9ment pas encore trait\u00e9
          index++;
        }
      }
    }

    // Remplacer le texte (+) par le caract\u00e8re de renvoi marginal
    final char = index < _marginalReferenceChars.length
        ? _marginalReferenceChars[index]
        : '+'; // Fallback si plus de 26 renvois

    // Mettre \u00e0 jour le contenu et les attributs
    anchor.text = char;
    anchor.attributes['data-mid'] = (index + 1).toString();

    // Remplacer les classes JW.org par les classes WOL
    anchor.classes.remove('xrefLink');
    anchor.classes.remove('jsBibleLink');
    anchor.classes.add('m'); // classe WOL pour les renvois marginaux
  }
}