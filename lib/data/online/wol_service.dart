import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart' show parse, parseFragment;

import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/publication/models/menu_list_item.dart';
import 'package:everary/features/publication/models/tab_items.dart';

/// Lecture en ligne d'une publication via WOL (wol.jw.org).
/// Port Dart du script Python : mêmes URLs, même parsing, mais sans Tkinter.

const String wolOrigin = 'https://wol.jw.org';

/// Préfixe des liens réécrits dans les articles (voir [WolClient.prepareArticleHtml]).
/// Il commence par `jwpub://p/` pour que DocumentView.js l'envoie au handler `fetchExtractPublication`.
const String wolLinkPrefix = 'jwpub://p';

/// Préfixe des liens de VERSETS (chemins WOL contenant `/bc/`) : ce ne sont pas des extraits de
/// publication. Il commence par `jwpub://b/` pour passer par la logique des versets de DocumentView.js.
const String wolVerseLinkPrefix = 'jwpub://b';

class WolException implements Exception {
  final String message;
  WolException(this.message);
  @override
  String toString() => message;
}

/// La publication n'existe ni sur WOL ni sur jw.org : il faut l'importer.
class WolNotFoundException extends WolException {
  WolNotFoundException(super.message);
}

/// Le finder de jw.org renvoie à l'accueil (« /fr/ ») quand il ne connaît pas la publication.
bool isJwOrgHomePage(Document document) {
  if (document.querySelector('article.homeContentBodyGridWrapper') != null) return true;
  final canonical = Uri.tryParse(document.querySelector('link[rel="canonical"]')?.attributes['href'] ?? '');
  return canonical != null &&
      canonical.host.endsWith('jw.org') &&
      canonical.pathSegments.where((s) => s.isNotEmpty).length <= 1;
}

// ─────────────────────────────── Modèles ───────────────────────────────

class WolLink {
  final String path;
  final String label;
  const WolLink(this.path, this.label);
}

abstract class WolItem {
  const WolItem();
}

class WolCard extends WolItem {
  final String path;
  final String line1;
  final String line2;
  final String? thumb;

  /// Description (sommaire jw.org uniquement ; vide sur WOL).
  final String description;
  const WolCard({
    required this.path,
    required this.line1,
    required this.line2,
    this.thumb,
    this.description = '',
  });
}

class WolNumbers extends WolItem {
  final List<WolLink> links;
  const WolNumbers(this.links);
}

class WolBook {
  final String path;
  final String officialAbbreviation;
  final String abbreviation;
  final String name;
  final bool hasCommentary;
  final List<String> cssClasses;
  const WolBook({
    required this.path,
    required this.officialAbbreviation,
    required this.abbreviation,
    required this.name,
    required this.hasCommentary,
    required this.cssClasses,
  });
}

class WolBooks extends WolItem {
  final List<WolBook> books;
  const WolBooks(this.books);
}

class WolSection {
  final String title;
  final List<WolItem> items;
  WolSection(this.title, [List<WolItem>? items]) : items = items ?? [];
}

class WolTab {
  final String title;
  final String path;
  final bool active;
  const WolTab({required this.title, required this.path, required this.active});
}

/// Écran d'un livre biblique (`article.bibleNav`) : image, titre, chapitres et liens supplémentaires.
class WolBibleBookInfo {
  final String title;
  final String? imageUrl;
  final List<WolLink> chapters;
  final WolLink? intro;
  final WolLink? overview;
  final WolLink? gallery;
  const WolBibleBookInfo({
    required this.title,
    this.imageUrl,
    required this.chapters,
    this.intro,
    this.overview,
    this.gallery,
  });
}

/// Une tuile de la galerie multimédia d'un livre.
class WolGalleryItem {
  final String thumbUrl;
  final String largeUrl;
  final String title;
  final bool isVideo;
  const WolGalleryItem({
    required this.thumbUrl,
    required this.largeUrl,
    required this.title,
    required this.isVideo,
  });
}

/// Les tuiles d'un chapitre (titre : « Matthieu 1 »).
class WolGalleryGroup {
  final String title;
  final List<WolGalleryItem> items;
  WolGalleryGroup(this.title, [List<WolGalleryItem>? items])
    : items = items ?? [];
}

enum WolMenuKind { publication, bibleBooks, bibleBook }

class WolMenu {
  final String path;
  final String title;
  final String? cover;

  /// Description de la publication (sommaire jw.org : `p.adDesc`) ; vide sur WOL.
  final String description;

  /// Texte alternatif de l'image d'en-tête (sommaire jw.org : `alt` de `#articleTopRelatedImage`).
  final String imageAlt;
  final WolMenuKind kind;
  final List<WolTab> tabs;
  final List<WolSection> sections;

  /// Chemins des documents dans l'ordre : sert à glisser d'une page à l'autre dans le lecteur.
  final List<String> navSequence;

  const WolMenu({
    required this.path,
    required this.title,
    required this.kind,
    required this.tabs,
    required this.sections,
    required this.navSequence,
    this.cover,
    this.description = '',
    this.imageAlt = '',
  });
}

/// Vidéo d'un extrait WOL (langue des signes) : un élément du `data-playlist` de `mediaHtml`.
/// [jsonSrc] = /wol/vidlink/r383/lp-lsf?pub=sjj&track=141 (même JSON que pub-media, marqueurs inclus) ;
/// [start] / [duration] = la partie de la vidéo citée par l'extrait.
class WolVideo {
  final String jsonSrc;
  final String pub;
  final int? track;
  final int? docId;
  final int? bookNumber;
  final Duration start;
  final Duration duration;

  const WolVideo({
    required this.jsonSrc,
    required this.pub,
    this.track,
    this.docId,
    this.bookNumber,
    this.start = Duration.zero,
    this.duration = Duration.zero,
  });

  Map<String, dynamic> toMap() => {
        'jsonSrc': jsonSrc,
        'pub': pub,
        'track': track,
        'docId': docId,
        'bookNumber': bookNumber,
        'startMs': start.inMilliseconds,
        'durationMs': duration.inMilliseconds,
      };
}

/// Langue proposée par un article JW.ORG (liste « LIRE EN » : `#otherAvailLangsChooser`).
class WolOtherLanguage {
  /// Symbole MEPS (`data-lang-code`, ex. « F »).
  final String symbol;
  final String name;

  /// Adresse absolue de l'article dans cette langue.
  final String url;

  const WolOtherLanguage({required this.symbol, required this.name, required this.url});
}

class WolPage {
  final String path;
  final String title;

  /// HTML complet enveloppé dans `<article id="article" class="...">` (lecture plein écran).
  final String html;

  /// Même contenu SANS l'enveloppe `<article>` : les dialogues du JS ajoutent déjà leur propre
  /// wrapper avec `className`, il ne doit donc y avoir qu'un seul `<article>`.
  final String innerHtml;
  final String className;

  /// Nom de la publication (`source` de l'API, ex. « Bible d’étude »).
  final String? source;

  /// Image de la publication (`imageUrl`, déjà en URL absolue), null si `hideThumbnailImage`.
  final String? imageUrl;

  /// Endpoints Bible HTML lus dans `#pageConfig` d'un article JW.ORG.
  final Map<String, String> bibleHtmlApis;

  /// Légende (`caption`) et titre complet de la publication (`publicationTitle`).
  final String? caption;
  final String? publicationTitle;
  final String? breadcrumbTitle;

  /// Chemin de lecture (`url`, ex. /wol/b/r30/lp-f/nwtsty/40/7#v=40:7:7).
  final String? url;

  /// Verset(s) : livre, chapitre et verset de début / fin.
  final int? book;
  final int? firstChapter;
  final int? firstVerse;
  final int? lastChapter;
  final int? lastVerse;

  /// Extrait avec vidéo (langue des signes) : `hasVideo` + vidéos lues dans `mediaHtml`.
  final bool hasVideo;
  final List<WolVideo> videos;

  /// MepsDocumentId de l'extrait (`did`) et symbole anglais de la publication (`englishSymbol`).
  final int? mepsDocumentId;
  final String? englishSymbol;

  /// Mode image d'un article JW.ORG (bloc `#docSubImg`) : URL de la plus grande image de chaque figure,
  /// affichées comme les SVG des publications (voir DocumentView.js : loadImageSvg). Vide = pas de mode image.
  final List<String> imageModeUrls;

  /// Autres langues disponibles pour l'article (JW.ORG uniquement), lues dans le HTML de la page.
  final List<WolOtherLanguage> otherLanguages;

  const WolPage({
    required this.path,
    required this.title,
    required this.html,
    required this.innerHtml,
    required this.className,
    this.source,
    this.imageUrl,
    this.bibleHtmlApis = const {},
    this.caption,
    this.publicationTitle,
    this.breadcrumbTitle,
    this.url,
    this.book,
    this.firstChapter,
    this.firstVerse,
    this.lastChapter,
    this.lastVerse,
    this.hasVideo = false,
    this.videos = const [],
    this.mepsDocumentId,
    this.englishSymbol,
    this.imageModeUrls = const [],
    this.otherLanguages = const [],
  });

  /// Copie de la page avec le mode image (`#docSubImg` de jw.org) : WOL ne fournit pas ces images.
  WolPage withImageModeUrls(List<String> urls) => WolPage(
    path: path,
    title: title,
    html: html,
    innerHtml: innerHtml,
    className: className,
    source: source,
    imageUrl: imageUrl,
    bibleHtmlApis: bibleHtmlApis,
    caption: caption,
    publicationTitle: publicationTitle,
    breadcrumbTitle: breadcrumbTitle,
    url: url,
    book: book,
    firstChapter: firstChapter,
    firstVerse: firstVerse,
    lastChapter: lastChapter,
    lastVerse: lastVerse,
    hasVideo: hasVideo,
    videos: videos,
    mepsDocumentId: mepsDocumentId,
    englishSymbol: englishSymbol,
    imageModeUrls: urls,
    otherLanguages: otherLanguages,
  );

  /// true : verset(s) (chemin /bc/ ou classe `bibleCitation`), pas un extrait de publication.
  bool get isVerse =>
      WolClient.isVersePath(path) ||
      className.split(' ').contains('bibleCitation');
}

class WolResponse {
  /// true : réponse de type « items » (référence, verset, note d'étude) -> à afficher dans un dialogue.
  final bool fromItems;
  final List<WolPage> pages;

  /// Titre de la réponse (ex. « Verset(s) »).
  final String? title;

  const WolResponse(this.fromItems, this.pages, {this.title});

  /// true : la réponse est un verset -> dialogue « verset », pas « Extrait de publication ».
  bool get isVerse => pages.isNotEmpty && pages.first.isVerse;
}

/// Ce qu'un chemin WOL désigne : un document (MepsDocumentId) ou un chapitre de Bible.
class WolRef {
  final int? mepsDocumentId;
  final int? bookNumber;
  final int? chapterNumber;
  const WolRef({this.mepsDocumentId, this.bookNumber, this.chapterNumber});

  bool get isBibleChapter => bookNumber != null && chapterNumber != null;
  bool get isReadable => mepsDocumentId != null || isBibleChapter;
}

/// Menu d'une publication en ligne, déjà converti dans les classes du menu hors ligne
/// (TabWithItems / ListItem) : PublicationMenuPage l'affiche sans rien savoir de WOL.
///
/// Chargement progressif : seul l'onglet ouvert par WOL est chargé au départ (la page s'affiche
/// tout de suite) ; les autres onglets sont des emplacements vides ([isTabLoaded] = false) chargés
/// à la demande avec [ensureTab] (ou tous avec [ensureAllTabs]). [docPaths], [titles] et
/// [bookNames] s'enrichissent au fur et à mesure.
class OnlineMenuData {
  final List<TabWithItems> tabs;
  int initialTabIndex;

  /// Documents dans l'ordre de lecture (glisser gauche / droite dans le lecteur).
  final List<String> docPaths;

  /// Chemin (sans fragment) -> titre affiché.
  final Map<String, String> titles;

  /// Bible : numéro du livre -> nom du livre.
  final Map<int, String> bookNames;

  /// Description de la publication (sommaire jw.org) ; vide sinon.
  String description = '';

  /// Image d'en-tête et son texte alternatif (sommaire jw.org) ; vides sinon.
  String imageUrl = '';
  String imageAlt = '';

  final WolClient? _client;
  final List<WolTab> _tabDefs;
  final bool _withThumbs;
  final Set<int> _loadedTabs;
  final Set<String> _docPathSet;
  final Map<int, Future<bool>> _pendingTabs = {};

  OnlineMenuData({
    required this.tabs,
    required this.initialTabIndex,
    required this.docPaths,
    required this.titles,
    required this.bookNames,
  })  : _client = null,
        _tabDefs = const [],
        _withThumbs = false,
        _loadedTabs = {for (var i = 0; i < tabs.length; i++) i},
        _docPathSet = docPaths.toSet();

  OnlineMenuData._lazy({
    required WolClient client,
    required List<WolTab> tabDefs,
    required bool withThumbs,
    required this.initialTabIndex,
  })  : _client = client,
        _tabDefs = tabDefs,
        _withThumbs = withThumbs,
        _loadedTabs = {},
        _docPathSet = {},
        docPaths = [],
        titles = {},
        bookNames = {},
        tabs = [
          for (var i = 0; i < tabDefs.length; i++)
            TabWithItems(
              tab: {
                'PublicationViewItemId': i,
                'Title': tabDefs[i].title,
                'DataType': 'name',
              },
              items: const [],
            ),
        ];

  /// Publication d'un seul document (le finder mène directement à ce document, ou le menu n'en
  /// contient qu'un) : chemin WOL de ce document, à ouvrir directement dans le lecteur.
  String? get singleDocumentPath {
    if (tabs.length != 1 || !allTabsLoaded || docPaths.length != 1) return null;
    final path = docPaths.first;
    return WolClient.parseRef(path).mepsDocumentId != null ? path : null;
  }

  bool isTabLoaded(int index) => _loadedTabs.contains(index);

  bool get allTabsLoaded => _loadedTabs.length >= tabs.length;

  /// Charge l'onglet [index] s'il ne l'est pas encore. Retourne true s'il vient d'être chargé
  /// (l'appelant doit alors rafraîchir l'affichage). Un échec laisse l'onglet vide (réessayé au
  /// prochain appel).
  Future<bool> ensureTab(int index) {
    if (index < 0 || index >= tabs.length || isTabLoaded(index)) {
      return Future<bool>.value(false);
    }
    final client = _client;
    if (client == null) return Future<bool>.value(false);

    return _pendingTabs[index] ??= () async {
      try {
        final menu = await client.loadMenuAt(_tabDefs[index].path);
        await client._fillTab(this, index, menu, withThumbs: _withThumbs);
        return true;
      } catch (_) {
        return false;
      } finally {
        _pendingTabs.remove(index);
      }
    }();
  }

  /// Charge tous les onglets restants (l'un après l'autre : le réseau reste disponible pour ce
  /// que l'utilisateur ouvre). [onTabLoaded] est appelé après chaque onglet chargé.
  Future<void> ensureAllTabs({void Function(int index)? onTabLoaded}) async {
    for (var i = 0; i < tabs.length; i++) {
      if (await ensureTab(i)) onTabLoaded?.call(i);
    }
  }

  void _addDocPath(String path) {
    if (_docPathSet.add(path)) docPaths.add(path);
  }
}

/// Nombre de chapitres de chacun des 66 livres (1189 chapitres) : la Bible en ligne connaît ainsi
/// tous ses chapitres sans une requête par livre.
const List<int> kBibleChapterCounts = [
  50,
  40,
  27,
  36,
  34,
  24,
  21,
  4,
  31,
  24,
  22,
  25,
  29,
  36,
  10,
  13,
  10,
  42,
  150,
  31,
  12,
  8,
  66,
  52,
  5,
  48,
  12,
  14,
  3,
  9,
  1,
  4,
  7,
  3,
  3,
  3,
  2,
  14,
  4,
  28,
  16,
  24,
  21,
  28,
  16,
  16,
  13,
  6,
  6,
  4,
  4,
  5,
  3,
  6,
  4,
  3,
  1,
  13,
  5,
  5,
  3,
  5,
  1,
  1,
  1,
  22,
];

class _OnlineMenuCacheEntry {
  final OnlineMenuData data;
  final DateTime time;
  _OnlineMenuCacheEntry(this.data, this.time);
}

// ─────────────────────────────── Client ───────────────────────────────

class WolClient {
  final MepsLanguage language;
  WolClient(this.language);

  // ---------- Chemins WOL construits à partir des identifiants ----------

  /// /wol/d/r30/lp-f/<MepsDocumentId>
  String documentPath(int mepsDocumentId) =>
      '${JwApi.wolPath('d', language)}/$mepsDocumentId';

  /// /wol/b/r30/lp-f/<pub>/<livre>/<chapitre>
  String chapterPath(String keySymbol, int book, int chapter) =>
      '${JwApi.wolPath('b', language)}/$keySymbol/$book/$chapter';

  /// /wol/binav/r30/lp-f/<pub>/<livre>
  String bookNavPath(String keySymbol, int book) =>
      '${JwApi.wolPath('binav', language)}/$keySymbol/$book';

  /// /wol/gallery/r30/lp-f/<pub>/<livre> : galerie multimédia d'un livre.
  String galleryPath(String keySymbol, int book) =>
      '${JwApi.wolPath('gallery', language)}/$keySymbol/$book';

  /// /wol/bibledocument/r30/lp-f/<pub>/<livre>/<introduction|overview>
  String bibleDocumentPath(String keySymbol, int book, String kind) =>
      '${JwApi.wolPath('bibledocument', language)}/$keySymbol/$book/$kind';

  /// /wol/publication/r30/lp-f/<pub> : URL directe d'une publication (secours si le finder n'est pas lisible).
  String publicationPath(String keySymbol) =>
      '${JwApi.wolPath('publication', language)}/$keySymbol';

  /// Identifie ce que désigne un chemin WOL (document ou chapitre).
  static WolRef parseRef(String path) {
    final p = stripFragment(cleanPath(path));

    // Document standard : /wol/d/r30/lp-f/<docId>
    final d = RegExp(r'^/wol/d(?:sp)?/[^/]+/[^/]+/(\d+)$').firstMatch(p);
    if (d != null) return WolRef(mepsDocumentId: int.parse(d.group(1)!));

    // Table des matières (table of contents) : /wol/tc/r30/lp-f/<docId>/<position>
    // Le docId est le MepsDocumentId, la position est l'index dans le document
    final tc = RegExp(r'^/wol/tc/[^/]+/[^/]+/(\d+)(?:/\d+)?$').firstMatch(p);
    if (tc != null) return WolRef(mepsDocumentId: int.parse(tc.group(1)!));

    // Chapitre de Bible : /wol/b/r30/lp-f/<pub>/<livre>/<chapitre>
    final b = RegExp(r'^/wol/b/[^/]+/[^/]+/[^/]+/(\d+)/(\d+)$').firstMatch(p);
    if (b != null) {
      return WolRef(
        bookNumber: int.parse(b.group(1)!),
        chapterNumber: int.parse(b.group(2)!),
      );
    }

    return const WolRef();
  }

  // ---------- Chemins ----------

  /// Nettoie file://, https://wol.jw.org et le préfixe de langue (/fr/) -> chemin API propre.
  static String cleanPath(String? urlOrPath) {
    if (urlOrPath == null || urlOrPath.trim().isEmpty) return '';
    var path = urlOrPath.trim();
    path = path.replaceFirst(RegExp(r'^file:/+'), '/');
    // Liens réécrits par prepareArticleHtml : jwpub://p/wol/fn/... , jwpub://b/wol/bc/... -> /wol/...
    path = path.replaceFirst(RegExp(r'^jwpub://[a-z]+(?=/)'), '');
    path = path.replaceFirst(RegExp(r'^https?://wol\.jw\.org'), '');
    path = path.split('\\').first;
    path = path.replaceFirst(
      RegExp(r'^/[a-z]{2,3}(?:-[A-Za-z]{2,4})?(?=/wol/)'),
      '',
    );
    if (!path.startsWith('/')) path = '/$path';
    return path;
  }

  /// true si le chemin WOL désigne un verset (/wol/bc/...) et non un extrait de publication.
  static bool isVersePath(String path) => path.contains('/bc/');

  /// true si le chemin WOL désigne une note de bas de page (/wol/fn/<r>/<lp>/<docId>/<n>).
  static bool isFootnotePath(String path) => path.contains('/wol/fn/');

  static String stripFragment(String path) =>
      path.split('#').first.replaceFirst(RegExp(r'/+$'), '');

  /// Numéro de paragraphe visé par un fragment (#p=12, #h=12:0-14:0) ou un chemin /wol/tc/, sinon null.
  static int? paragraphFromFragment(String path) {
    // Fragment : #p=12 ou #h=12:0-14:0
    final m =
        RegExp(r'#.*?(?:^|[&#])(?:p|h)=(\d+)').firstMatch(path) ??
        RegExp(r'[#&](?:p|h)=(\d+)').firstMatch(path);
    if (m != null) return int.tryParse(m.group(1)!);

    // Table des matières : /wol/tc/r30/lp-f/<docId>/<position>
    final tc = RegExp(r'/wol/tc/[^/]+/[^/]+/\d+/(\d+)').firstMatch(path);
    if (tc != null) return int.tryParse(tc.group(1)!);

    return null;
  }

  static String? _issueParam(int? tag, {String? keySymbol}) {
    if (tag == null || tag == 0) return null;
    var s = tag.toString();
    if (s.length == 8 && s.endsWith('00')) {
      s = s.substring(0, 6); // 20251100 -> 202511
    }

    // Réveillez-vous ! (keySymbol == 'g') : numéro d'édition (ex. 202511 -> '1')
    if (keySymbol == 'g' && s.length == 6) {
      return '1';
    }

    if (s.length == 6) {
      return s.substring(4, 6); // 202611 -> 11 (mois seul)
    }
    return s;
  }

  // ---------- Réseau ----------

  Future<Response> _get(
    String url, {
    ResponseType responseType = ResponseType.plain,
    bool followRedirects = true,
  }) async {
    final r = await JwApi.httpGet(
      url,
      headers: ApiService.getHeaders(),
      responseType: responseType,
      followRedirects: followRedirects,
    );
    final code = r.statusCode ?? 500;
    if (code >= 400) throw WolException('HTTP $code : $url');
    return r;
  }

  Future<Map<String, dynamic>> fetchJsonMap(String path) async {
    final r = await _get(
      '$wolOrigin${cleanPath(path)}',
      responseType: ResponseType.json,
    );
    final raw = r.data;
    final decoded = raw is String ? jsonDecode(raw) : raw;
    if (decoded is! Map) throw WolException('Réponse WOL inattendue');
    return Map<String, dynamic>.from(decoded);
  }

  /// Page HTML complète -> <article id="article"> (ou toute la page si absent).
  Future<String> fetchArticleHtml(String path) async {
    final r = await _get(
      '$wolOrigin/${language.primaryIetfCode}${cleanPath(path)}',
    );
    final html = (r.data ?? '').toString();
    final article = parse(html).querySelector('article#article');
    return article?.outerHtml ?? html;
  }

  /// /wol/finder?wtlocale=..&<query> : renvoie le chemin final après redirection (ex. /wol/d/r30/lp-f/1102020001).
  Future<String?> resolveFinder(Map<String, String> query) async {
    final uri = Uri.https(JwApi.wolHost, '/wol/finder', {
      'wtlocale': language.symbol,
      ...query,
    });
    // followRedirects: false garantit qu'on récupère la 302 et son header Location
    final r = await _get(uri.toString(), followRedirects: false);
    return _finalPath(r);
  }

  /// Chemin final d'une réponse du finder.
  String? _finalPath(Response r) {
    // 1) En-tête Location (cas nominal avec followRedirects: false)
    final locList = r.headers['location'];
    final loc = (locList != null && locList.isNotEmpty)
        ? locList.first.trim()
        : null;
    if (loc != null && loc.isNotEmpty) {
      final rawPath = Uri.tryParse(loc)?.path ?? loc.split('?').first;
      final lp = cleanPath(rawPath);
      if (lp.isNotEmpty && !lp.contains('/finder')) return lp;
    }

    // 2) Dernière redirection enregistrée par Dio (si followRedirects: true)
    if (r.redirects.isNotEmpty) {
      final rp = cleanPath(r.redirects.last.location.path);
      if (rp.isNotEmpty && !rp.contains('/finder')) return rp;
    }

    // 3) realUri mis à jour par l'adaptateur HTTP
    var p = cleanPath(r.realUri.path);
    if (p.isNotEmpty && !p.contains('/finder')) return p;

    // 4) Fallback dans le HTML (canonical / og:url / meta refresh)
    final body = r.data;
    if (body is! String || body.isEmpty) return null;
    final doc = parse(body);
    final canonical =
        doc.querySelector('link[rel="canonical"]')?.attributes['href'] ??
        doc.querySelector('meta[property="og:url"]')?.attributes['content'] ??
        RegExp(r'url=([^"\s>]+)', caseSensitive: false)
            .firstMatch(
              doc
                      .querySelector('meta[http-equiv="refresh"]')
                      ?.attributes['content'] ??
                  '',
            )
            ?.group(1);
    if (canonical != null && canonical.isNotEmpty) {
      p = cleanPath(Uri.tryParse(canonical)?.path ?? canonical);
      if (p.isNotEmpty && !p.contains('/finder')) return p;
    }

    return null;
  }

  // ---------- Menus ----------

  Future<WolMenu> loadPublicationMenu(
    String symbol, {
    int? issueTagNumber,
    String? keySymbol,
  }) async {
    final effectiveKey = keySymbol ?? symbol;
    var pubParam = symbol;
    final queryParams = <String, String>{'wtlocale': language.symbol};

    if (issueTagNumber != null && issueTagNumber != 0) {
      final raw = issueTagNumber.toString();
      if (raw.length >= 8) {
        final year = int.parse(raw.substring(0, 4));
        final month = int.parse(raw.substring(4, 6));
        final day = int.parse(raw.substring(6, 8));

        if (effectiveKey == 'km') {
          pubParam = 'km${raw.substring(2, 4)}';
        }

        queryParams['year'] = '$year';
        queryParams['month'] = '$month';
        queryParams['day'] = '$day';
      }
    }

    queryParams['pub'] = pubParam;

    final uri = Uri.https(JwApi.wolHost, '/wol/finder', queryParams);

    // Chemin final via le header Location du finder ; à défaut, URL directe de la publication.
    // Une erreur WOL (HTTP, réseau) ne doit pas empêcher le repli jw.org : finalPath reste null.
    String? finalPath;
    var finderFailed = false;
    try {
      final r = await _get(uri.toString(), followRedirects: false);
      finalPath =
          _finalPath(r) ??
          (issueTagNumber == null || issueTagNumber == 0
              ? publicationPath(pubParam)
              : null);
    } catch (e) {
      finderFailed = true;
      AppLogger.logger.w('Finder WOL en échec pour $pubParam', error: e);
    }
    // Le finder renvoie à l'accueil WOL (/wol/h/...) quand il ne connaît pas la publication
    // (ex. S-478) : ce n'est pas un menu, la publication est introuvable sur WOL.
    if (finalPath == null || finalPath.startsWith('/wol/h/')) {
      // Repli : le sommaire existe peut-être sur jw.org (ex. numéro de La Tour de Garde à venir).
      final jwMenu = await loadJwOrgMenu(effectiveKey, issueTagNumber);
      if (jwMenu != null) return jwMenu;
      final message = 'Publication introuvable en ligne : $pubParam';
      throw finderFailed ? WolException(message) : WolNotFoundException(message);
    }

    // Publication d'un seul document (ex. « s-478 ») : le finder mène directement au document.
    // Inutile de le télécharger ici pour en faire un menu : le lecteur l'ouvrira lui-même.
    if (parseRef(finalPath).mepsDocumentId != null) {
      return WolMenu(
        path: finalPath,
        title: '',
        kind: WolMenuKind.publication,
        tabs: const [],
        sections: const [],
        navSequence: [finalPath],
      );
    }

    final raw = await fetchArticleHtml(finalPath);
    if (raw.isEmpty) {
      throw WolException('Aucun contenu trouvé pour $pubParam');
    }

    return _parseByPath(raw, finalPath);
  }

  /// Sommaire d'une publication lu sur jw.org quand WOL ne la connaît pas.
  /// Suit https://www.jw.org/finder?wtlocale=..&pub=..[&issue=AAAAMM] puis lit les `div.synopsis`.
  /// Renvoie null si la page n'est pas un sommaire (article isolé, erreur réseau…).
  Future<WolMenu?> loadJwOrgMenu(String keySymbol, int? issueTagNumber) async {
    try {
      final query = <String, String>{
        'wtlocale': language.symbol,
        'pub': keySymbol,
      };
      final raw = issueTagNumber?.toString() ?? '';
      if (raw.length >= 6) query['issue'] = raw.substring(0, 6); // 20270300 -> 202703
      final r = await _get(Uri.https('www.jw.org', '/finder', query).toString());
      return parseJwOrgMenu((r.data ?? '').toString(), language);
    } catch (e) {
      AppLogger.logger.w('Sommaire jw.org indisponible pour $keySymbol', error: e);
      return null;
    }
  }

  /// Convertit la page de sommaire jw.org (`div.toc > div.synopsis`) en [WolMenu].
  /// Chaque article devient une [WolCard] pointant sur son document WOL (`docId-XXXX`).
  /// Renvoie null s'il n'y a aucun article lisible (la page n'est pas un sommaire).
  static WolMenu? parseJwOrgMenu(String html, MepsLanguage language) {
    final doc = parse(html);
    // Les vignettes de l'accueil ne sont pas le sommaire d'une publication
    if (isJwOrgHomePage(doc)) return null;
    final wol = WolClient(language);
    final cards = <WolCard>[];
    final nav = <String>[];

    for (final s in doc.querySelectorAll('article .synopsis')) {
      // Identifiant du document : classe « docId-2027322 » (sinon data-page-id="mid2027322")
      final id =
          RegExp(r'docId-(\d+)').firstMatch(s.className)?.group(1) ??
          RegExp(r'mid(\d+)')
              .firstMatch(
                s.querySelector('[data-page-id]')?.attributes['data-page-id'] ?? '',
              )
              ?.group(1);
      if (id == null) continue;
      final title = _txt(s.querySelector('h2'));
      if (title.isEmpty) continue;
      final path = wol.documentPath(int.parse(id));
      cards.add(WolCard(
        path: path,
        line1: _txt(s.querySelector('p.contextTitle')), // ex. « 3-9 MAI 2027 »
        line2: title,
        description: _txt(s.querySelector('p.desc')),
        // Le HTML serveur utilise un <span class="jsRespImg" data-img-size-lg=…> (le <img> n'est
        // créé que par le JS du navigateur) ; on accepte aussi <img data-largest / src>.
        thumb: () {
          final resp = s.querySelector('.syn-img [data-img-size-lg]')?.attributes;
          final img = s.querySelector('.syn-img img')?.attributes;
          return resp?['data-img-size-lg'] ??
              resp?['data-img-size-md'] ??
              img?['data-largest'] ??
              img?['src'];
        }(),
      ));
      nav.add(path);
    }
    if (cards.isEmpty) return null;

    // Grande image d'en-tête (hors de l'article) : URL + texte alternatif
    // Le HTML serveur utilise <span class="jsRespImg" data-img-att-alt=… data-img-size-lg=…> ;
    // l'<img> (alt / data-largest / src) n'existe que dans un <noscript> ou après le JS du navigateur.
    final topResp = doc.querySelector('#articleTopRelatedImage [data-img-size-lg]')?.attributes;
    final topImg = doc.querySelector('#articleTopRelatedImage img')?.attributes;
    final topAlt = (topResp?['data-img-att-alt'] ?? topImg?['alt'] ?? '').trim();
    final topUrl =
        topResp?['data-img-size-lg'] ?? topImg?['data-largest'] ?? topImg?['src'];

    return WolMenu(
      path: '',
      cover: topUrl,
      imageAlt: topAlt,
      title: _txt(doc.querySelector('article h1')),
      description: _txt(doc.querySelector('article p.adDesc')),
      kind: WolMenuKind.publication,
      tabs: const [],
      sections: [WolSection('', [...cards])],
      navSequence: nav,
    );
  }

  Future<WolMenu> loadMenuAt(String path) async {
    final p = cleanPath(path);
    return _parseByPath(await fetchArticleHtml(p), p);
  }

  WolMenu _parseByPath(String raw, String path) => path.contains('/wol/binav/')
      ? parseBibleBook(raw, path: path)
      : parseMenu(raw, path: path);

  // ---------- Menu en ligne -> classes du menu hors ligne ----------

  static final Map<String, _OnlineMenuCacheEntry> _menuCache = {};
  static const Duration _menuCacheTtl = Duration(minutes: 20);

  /// Charge le menu WOL d'une publication et le convertit en [TabWithItems] / [ListItem] :
  /// exactement ce que le menu hors ligne fournit à PublicationMenuPage.
  ///
  /// Seul l'onglet renvoyé par le finder (onglet actif de WOL) est chargé : le menu s'affiche dès
  /// qu'il est prêt. Les autres onglets se chargent ensuite avec [OnlineMenuData.ensureTab].
  /// Les descriptions n'existent pas en ligne : elles restent vides.
  Future<OnlineMenuData> loadOnlineMenu(
    Publication pub, {
    bool withThumbs = true,
  }) async {
    final key = '${language.symbol}|${pub.keySymbol}|${pub.issueTagNumber}';
    final cached = _menuCache[key];
    if (cached != null &&
        DateTime.now().difference(cached.time) < _menuCacheTtl) {
      return cached.data;
    }

    final first = await loadPublicationMenu(
      pub.issueTagNumber != 0 ? pub.symbol : pub.keySymbol,
      issueTagNumber: pub.issueTagNumber,
      keySymbol: pub.keySymbol,
    );

    // Un onglet WOL = une page : la première page reçue est celle de l'onglet actif.
    final tabDefs = first.tabs.isEmpty
        ? [WolTab(title: first.title, path: first.path, active: true)]
        : first.tabs;
    final active = tabDefs.indexWhere((t) => t.active);
    final initial = active < 0 ? 0 : active;

    final data = OnlineMenuData._lazy(
      client: this,
      tabDefs: tabDefs,
      withThumbs: withThumbs,
      initialTabIndex: initial,
    );
    data.description = first.description;
    data.imageUrl = first.cover ?? '';
    data.imageAlt = first.imageAlt;
    await _fillTab(data, initial, first, withThumbs: withThumbs);

    // Bible : les livres sont indispensables (liste des chapitres). S'ils ne sont pas dans l'onglet
    // actif, on charge les autres onglets jusqu'à les trouver, et on ouvre cet onglet.
    if (pub.isBible() && data.bookNames.isEmpty) {
      for (var i = 0; i < tabDefs.length && data.bookNames.isEmpty; i++) {
        if (await data.ensureTab(i) && data.bookNames.isNotEmpty) {
          data.initialTabIndex = i;
        }
      }
    }

    if (withThumbs) {
      _menuCache[key] = _OnlineMenuCacheEntry(data, DateTime.now());
    }
    return data;
  }

  /// Convertit la page WOL [m] en contenu de l'onglet [index] de [data] (miniatures comprises).
  Future<void> _fillTab(
    OnlineMenuData data,
    int index,
    WolMenu m, {
    required bool withThumbs,
  }) async {
    // Miniatures de CET onglet seulement : téléchargées une fois dans le cache d'images, puis
    // affichées depuis un fichier local.
    final thumbPaths = <String, String>{};
    if (withThumbs) {
      final urls = <String>{
        for (final s in m.sections)
          for (final it in s.items)
            if (it is WolCard && it.thumb != null) it.thumb!,
      };
      await Future.wait(
        urls.map((u) async {
          final file = await _cacheThumb(u);
          if (file != null) thumbPaths[u] = file;
        }),
      );
    }

    for (final p in m.navSequence) {
      if (parseRef(p).isReadable) data._addDocPath(p);
    }

    final numbersOnly =
        m.sections.isNotEmpty &&
        m.sections.every((s) => s.items.every((it) => it is WolNumbers));
    final tabHasThumbs = m.sections.any(
      (s) => s.items.any((x) => x is WolCard && x.thumb != null),
    );
    final items = <ListItem>[];

    for (final section in m.sections) {
      final sectionItems = <ListItem>[];
      var sectionHasBooks = false;

      for (final it in section.items) {
        if (it is WolCard) {
          final ref = parseRef(it.path);
          if (!ref.isReadable) continue;
          final shown = it.line2.isNotEmpty ? it.line2 : it.line1;
          data.titles[stripFragment(it.path)] = shown;
          final thumb = it.thumb == null ? null : thumbPaths[it.thumb!];
          sectionItems.add(
            ListItem(
              title: shown,
              subTitle: it.line2.isNotEmpty ? it.line1 : '',
              description: it.description,
              displayTitle: shown,
              imageFilePath: thumb ?? '',
              mepsDocumentId: ref.mepsDocumentId ?? -1,
              dataType: 'name',
              showImage: tabHasThumbs,
            ),
          );
        } else if (it is WolNumbers) {
          for (final l in it.links) {
            final ref = parseRef(l.path);
            if (!ref.isReadable) continue;
            data.titles[stripFragment(l.path)] = l.label;
            sectionItems.add(
              ListItem(
                title: l.label,
                displayTitle: l.label,
                mepsDocumentId: ref.mepsDocumentId ?? -1,
                dataType: numbersOnly ? 'number' : 'name',
                showImage: false,
              ),
            );
          }
        } else if (it is WolBooks) {
          sectionHasBooks = true;
          for (final b in it.books) {
            final number = int.tryParse(b.path.split('/').last);
            if (number == null) continue;
            data.bookNames[number] = b.name;
            sectionItems.add(
              ListItem(
                title: b.officialAbbreviation.isNotEmpty
                    ? b.officialAbbreviation
                    : b.abbreviation,
                mediumTitle: b.abbreviation.isNotEmpty
                    ? b.abbreviation
                    : b.name,
                largeTitle: b.name.isNotEmpty ? b.name : b.abbreviation,
                displayTitle: b.name.isNotEmpty ? b.name : b.abbreviation,
                bibleBookNumber: number,
                groupId: _bibleGroupId(number),
                hasCommentary: b.hasCommentary,
                isBookExist: true,
                showImage: false,
              ),
            );
          }
        }
      }

      if (section.title.isNotEmpty) {
        items.add(
          ListItem(
            title: section.title,
            displayTitle: section.title,
            isTitle: true,
            isBibleBooks: sectionHasBooks,
            subItems: sectionItems,
            showImage: false,
          ),
        );
      } else {
        items.addAll(sectionItems);
      }
    }

    data.tabs[index] = TabWithItems(
      tab: {
        'PublicationViewItemId': index,
        'Title': data._tabDefs.isEmpty ? m.title : data._tabDefs[index].title,
        'DataType': numbersOnly ? 'number' : 'name',
      },
      items: items,
    );
    data._loadedTabs.add(index);
  }

  /// Miniature mise en cache dans un fichier dont le nom dérive de l'URL COMPLÈTE :
  /// toutes les URL WOL finissent par « /thumbnail », donc une clé basée sur la fin de l'URL
  /// ferait afficher la même image partout.
  static Future<String?> _cacheThumb(String url) async {
    try {
      final dir = Directory('${Directory.systemTemp.path}/wol_thumbs');
      if (!await dir.exists()) await dir.create(recursive: true);

      final name = base64Url.encode(utf8.encode(url)).replaceAll('=', '');
      final file = File('${dir.path}/$name.img');
      if (await file.exists() && await file.length() > 0) return file.path;

      final r = await JwApi.httpGet(
        url,
        headers: ApiService.getHeaders(),
        responseType: ResponseType.bytes,
      ).timeout(const Duration(seconds: 8));
      if ((r.statusCode ?? 500) >= 400) return null;

      final data = r.data;
      if (data is! List<int> || data.isEmpty) return null;
      await file.writeAsBytes(data, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  /// Groupe de couleur d'un livre biblique (Pentateuque, historiques, poétiques, prophétiques, Évangiles, Actes, lettres, Révélation).
  static int _bibleGroupId(int book) {
    if (book <= 5) return 1;
    if (book <= 17) return 2;
    if (book <= 22) return 3;
    if (book <= 39) return 4;
    if (book <= 43) return 5;
    if (book == 44) return 6;
    if (book <= 65) return 7;
    return 8;
  }

  // ---------- Documents ----------

  Future<WolResponse> fetchResponse(String path) async {
    try {
      return await _fetchResponseJson(path);
    } catch (e) {
      // Introduction / vue d'ensemble d'un livre biblique : page HTML sans JSON
      if (cleanPath(path).contains('/wol/bibledocument/')) {
        return _responseFromHtml(path);
      }
      rethrow;
    }
  }

  Future<WolResponse> _responseFromHtml(String path) async {
    final raw = await fetchArticleHtml(path);
    final article =
        parse(raw).querySelector('article#article') ?? parse(raw).body;
    if (article == null) throw WolException('Contenu non reconnu');
    final className = article.attributes['class'] ?? _defaultClass();
    final title = _txt(
      article.querySelector('h1') ?? article.querySelector('h2'),
    );
    // On retire les éléments de navigation (lecteur audio, listes de chapitres...)
    for (final sel in [
      'nav',
      '.materialNav',
      'input',
      'script',
      '#playerwrapper',
    ]) {
      for (final el in article.querySelectorAll(sel)) {
        el.remove();
      }
    }
    final inner = article.innerHtml;
    return WolResponse(false, [
      WolPage(
        path: path,
        title: title,
        html: prepareArticleHtml(inner, className: className),
        innerHtml: prepareArticleHtml(inner),
        className: className,
      ),
    ]);
  }

  Future<WolResponse> _fetchResponseJson(String path) async {
    final data = await fetchJsonMap(path);
    final fallbackClass = data['articleClasses']?.toString() ?? _defaultClass();

    final items = data['items'];
    if (items is List && items.isNotEmpty) {
      return WolResponse(
        true,
        items
            .whereType<Map>()
            .map(
              (i) => _toPage(
                path,
                Map<String, dynamic>.from(i),
                data['title']?.toString(),
                fallbackClass,
              ),
            )
            .toList(),
        title: _plain(data['title']),
      );
    }

    if (data['content'] != null && data['exists'] != false) {
      return WolResponse(false, [_toPage(path, data, null, fallbackClass)]);
    }
    throw WolException('Contenu non reconnu');
  }

  Future<WolPage> loadPage(String path) async =>
      (await fetchResponse(path)).pages.first;

  /// HTML d'une note WOL au format du dialogue : sans l'enveloppe `.groupFootnote`, `.fn-ref` + `fcc`
  /// -> <div id="footnote24" data-fnid="24" class="fcc fn-ref"><p ...>...</p></div>
  static String _footnoteHtml(String html) {
    final frag = parseFragment(html);
    for (final g in frag.querySelectorAll('.groupFootnote')) {
      final parent = g.parentNode;
      if (parent == null) continue;
      for (final child in g.nodes.toList()) {
        parent.insertBefore(child, g);
      }
      g.remove();
    }
    for (final el in frag.querySelectorAll('.fn-ref')) {
      el.classes.add('fcc');
    }
    return frag.outerHtml.trim();
  }

  /// `articleClasses` de WOL (« document html5 pub- docId-1001070105 pub-nwtsty pub- pub-nwtsty docClass-1 bible
  /// bibleBook jwac ... ») -> « document pub-nwtsty docId-1001070105 jwac ... docClass-13 » (comme hors ligne).
  static String _footnoteClass(String raw) {
    const drop = {'html5', 'pub-', 'bible', 'bibleBook'};
    final seen = <String>{};
    final out = <String>[];
    for (final c in raw.split(RegExp(r'\s+'))) {
      if (c.isEmpty || drop.contains(c) || c.startsWith('docClass-')) continue;
      if (seen.add(c)) out.add(c);
    }
    final i = out.indexOf('jwac');
    out.insert(i < 0 ? out.length : i, 'docClass-13');
    return out.join(' ');
  }

  /// Note de bas de page WOL (`jwpub://p/wol/fn/...` ou `/wol/fn/...`) -> données du dialogue « footnote »
  /// de DocumentView.js (buildFootNoteDialogOptions : `content`, `className`, `blockRanges`, `notes`).
  ///
  /// Côté handler `fetchExtractPublication`, DocumentView.js attend la clé `footnote` :
  /// `return {'footnote': await WolClient(language).fetchFootnoteData(link)};`
  Future<Map<String, dynamic>> fetchFootnoteData(String link) async {
    final path = stripFragment(cleanPath(link));
    final res = await fetchResponse(path);

    // Plusieurs notes possibles dans une réponse « items » : on les met bout à bout
    final html = res.pages
        .map((p) => _footnoteHtml(p.innerHtml))
        .where((h) => h.trim().isNotEmpty)
        .join();
    final rawClass =
        res.pages.isNotEmpty && res.pages.first.className.isNotEmpty
        ? res.pages.first.className
        : _defaultClass();
    final className = _footnoteClass(rawClass);

    return {
      'type': 'footnote',
      'content': html,
      'className': '$className dialog-reading dialog-sidebar',
      // Pas de surlignage ni de note utilisateur sur une note de bas de page en ligne,
      // mais buildFootNoteDialogOptions fait forEach dessus : ils doivent être des listes.
      'blockRanges': <Map<String, dynamic>>[],
      'notes': <Map<String, dynamic>>[],
    };
  }

  String _defaultClass() =>
      'document html5 jwac showRuby ml-${language.symbol} ms-${language.script.internalName} dir-${language.isRtl ? 'rtl' : 'ltr'}';

  WolPage _toPage(
    String path,
    Map<String, dynamic> item,
    String? fallbackTitle,
    String fallbackClass,
  ) {
    final rawTitle = (item['title'] ?? fallbackTitle ?? '').toString();
    final className = (item['articleClasses'] ?? fallbackClass).toString();
    final hideImage = item['hideThumbnailImage'] == true;
    return WolPage(
      path: path,
      title: parseFragment(rawTitle).text?.trim() ?? '',
      html: prepareArticleHtml(
        _unescape((item['content'] ?? '').toString()),
        className: className,
      ),
      innerHtml: prepareArticleHtml(
        _unescape((item['content'] ?? '').toString()),
      ),
      className: className,
      source: _plain(item['source']),
      imageUrl: hideImage ? null : _abs(item['imageUrl']?.toString()),
      caption: _plain(item['caption']),
      publicationTitle: _plain(item['publicationTitle']),
      url: item['url']?.toString(),
      book: _int(item['book']),
      firstChapter: _int(item['first_chapter']),
      firstVerse: _int(item['first_verse']),
      lastChapter: _int(item['last_chapter']),
      lastVerse: _int(item['last_verse']),
      hasVideo: item['hasVideo'] == true,
      videos: parseVideos(item['mediaHtml']),
      mepsDocumentId: _int(item['did']),
      englishSymbol: _plain(item['englishSymbol']),
    );
  }

  /// Vidéos d'un extrait : `mediaHtml` (liste de fragments HTML) contient un
  /// `<div data-playlist="[{startTime, duration, jsonSrc}]">`. Les `&amp;amp;` du jsonSrc sont décodés.
  static List<WolVideo> parseVideos(Object? mediaHtml) {
    final List<String> fragments = mediaHtml is List
        ? mediaHtml.map((e) => e.toString()).toList()
        : (mediaHtml == null ? const [] : [mediaHtml.toString()]);

    final List<WolVideo> result = [];
    for (final fragment in fragments) {
      for (final el in parse(fragment).querySelectorAll('[data-playlist]')) {
        final raw = el.attributes['data-playlist'];
        if (raw == null || raw.trim().isEmpty) continue;
        try {
          final list = jsonDecode(raw);
          if (list is! List) continue;
          for (final entry in list.whereType<Map>()) {
            var src = (entry['jsonSrc'] ?? '').toString();
            while (src.contains('&amp;')) {
              src = src.replaceAll('&amp;', '&');
            }
            if (src.isEmpty) continue;

            final q = Uri.tryParse(src)?.queryParameters ?? const <String, String>{};
            final pub = q['pub'];
            if (pub == null || pub.isEmpty) continue;

            Duration seconds(Object? v) =>
                Duration(milliseconds: ((v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0) * 1000).round());

            result.add(WolVideo(
              jsonSrc: src,
              pub: pub,
              track: int.tryParse(q['track'] ?? ''),
              docId: int.tryParse(q['docid'] ?? ''),
              bookNumber: int.tryParse(q['booknum'] ?? ''),
              start: seconds(entry['startTime']),
              duration: seconds(entry['duration']),
            ));
          }
        } catch (_) {}
      }
    }
    return result;
  }

  /// Vidéo + marqueurs d'un extrait WOL : le lien `vidlink` renvoie le même JSON que pub-media.
  Future<PubVideoMedia?> fetchVideo(WolVideo video) async {
    final data = await fetchJsonMap(video.jsonSrc);
    final files = data['files'];
    if (files is! Map || files.isEmpty) return null;

    final String langSymbol = files.keys.first.toString();
    final byFormat = files[langSymbol];
    if (byFormat is! Map) return null;

    final medias = PubVideoMedia.parseAll(Map<String, dynamic>.from(byFormat), langSymbol, 0);
    for (final m in medias) {
      if (video.track == null || m.track == video.track) return m;
    }
    return medias.isEmpty ? null : medias.first;
  }

  /// Métadonnées d'une vidéo WOL (lien vidlink) : image de couverture et lien data-video.
  /// [jsonSrc] = /wol/vidlink/r30/lp-f?pub=thv&track=2&style=chromeless
  /// Retourne {'imageUrl': '...', 'dataVideo': 'webpubvid://...'} ou null si introuvable.
  Future<Map<String, String>?> fetchVideoMetadata(String jsonSrc) async {
    try {
      final data = await fetchJsonMap(jsonSrc);

      // Image de couverture : pubImage.url
      final pubImage = data['pubImage'];
      final imageUrl = pubImage is Map ? pubImage['url']?.toString() : null;

      // Construire le lien data-video à partir des paramètres du jsonSrc
      final uri = Uri.tryParse(jsonSrc);
      final pub = uri?.queryParameters['pub'];
      final track = uri?.queryParameters['track'];

      if (pub == null) return null;

      // Format: webpubvid://?pub=thv&track=2&style=chromeless
      final buffer = StringBuffer('webpubvid://?pub=$pub');
      if (track != null) buffer.write('&track=$track');
      buffer.write('&langwritten=${language.symbol}');

      return {
        'imageUrl': imageUrl ?? '',
        'dataVideo': buffer.toString(),
      };
    } catch (e) {
      return null;
    }
  }

  /// Texte brut d'une valeur de l'API (balises HTML retirées), null si vide.
  static String? _plain(Object? v) {
    final t = parseFragment(v?.toString() ?? '').text?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  static int? _int(Object? v) => v is int ? v : int.tryParse('${v ?? ''}');

  /// Le HTML est normalement déjà en clair ; si on reçoit du HTML échappé (&lt;p&gt;), on le décode.
  static String _unescape(String s) {
    if (s.contains('<') || !s.contains('&lt;')) return s;
    return s
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');
  }

  /// Images en absolu + liens WOL réécrits en `jwpub://p/wol/<chemin>` :
  /// DocumentView.js les envoie alors à `fetchExtractPublication` (dialogue ou saut de page).
  ///
  /// [className] = `articleClasses` de l'API (« document html5 pub-lff docId-... docClass-13 jwac ... ») :
  /// le contenu est enveloppé dans `<article id="article" class="...">`, comme sur wol.jw.org, pour que
  /// les règles CSS de la publication (`.pub-lff`, `.docClass-13`, `.jwac`...) s'appliquent.
  static String prepareArticleHtml(String rawHtml, {String className = ''}) {
    final frag = parseFragment(rawHtml);

    for (final img in frag.querySelectorAll('img')) {
      var src = img.attributes['src'] ?? '';
      if (src.isEmpty) src = img.attributes['data-img-small-src'] ?? '';
      if (src.startsWith('/')) src = '$wolOrigin$src';
      if (src.isNotEmpty) img.attributes['src'] = src;
      // Version « small » de WOL : absente du rendu hors ligne (une seule image), on la retire
      // pour que le JS n'échange pas l'image contre la petite version.
      img.attributes.remove('data-img-small-src');
    }

    // Images de fond (style="background-image: url('/wol/mp/...')" et data-bg-image) en absolu
    for (final el in frag.querySelectorAll(
      '[style*="url("], [data-bg-image]',
    )) {
      final style = el.attributes['style'];
      if (style != null && style.contains('url(')) {
        el.attributes['style'] = style.replaceAllMapped(
          RegExp(r'''url\((['"]?)/(?!/)'''),
          (m) => 'url(${m.group(1)}$wolOrigin/',
        );
      }
      final bg = el.attributes['data-bg-image'];
      if (bg != null && bg.startsWith('/')) {
        el.attributes['data-bg-image'] = '$wolOrigin$bg';
      }
    }

    // Couvertures de vidéos video.js (<div class="vjs-poster" style="background-image: url(...)">) :
    // la div est vide (donc invisible) -> on la remplace par une vraie image. Si un élément
    // [data-video] se trouve dans le même conteneur, la couverture devient <a data-video><img class="video-cover">,
    // que addVideoCover (DocumentView.js) transforme en vidéo cliquable ; sinon, simple image.
    // Fenêtre de réglages et barre de commandes du lecteur web : inutiles sans son programme
    for (final control in frag.querySelectorAll('.vjs-modal-dialog, .vjs-control-bar, .vjs-text-track-settings')) {
      control.remove();
    }
    for (final poster in frag.querySelectorAll('.vjs-poster')) {
      final m = RegExp(
        r'''url\(\s*(?:&quot;|["'])?([^)"']+?)(?:&quot;|["'])?\s*\)''',
      ).firstMatch(poster.attributes['style'] ?? '');
      var url = m?.group(1) ?? '';
      if (url.isEmpty) continue;
      if (url.startsWith('/')) url = '$wolOrigin$url';

      // Conteneur le plus proche qui porte (ou contient) un data-video
      Element? container;
      String? dataVideo;
      var depth = 0;
      for (
        Element? e = poster.parent;
        e != null && depth < 8;
        e = e.parent, depth++
      ) {
        final holder = e.attributes.containsKey('data-video')
            ? e
            : e.querySelector('[data-video]');
        if (holder != null) {
          container = e;
          dataVideo = holder.attributes['data-video'];
          break;
        }
      }

      final img = Element.tag('img')
        ..attributes['src'] = url
        ..attributes['alt'] = poster.attributes['aria-label'] ?? '';
      if (container != null && dataVideo != null && dataVideo.isNotEmpty) {
        img.classes.add('video-cover');
        final link = Element.tag('a')
          ..attributes['href'] = '#'
          ..attributes['data-video'] = dataVideo
          ..append(img);
        container.replaceWith(link);
      } else {
        poster.replaceWith(img);
      }
    }

    for (final a in frag.querySelectorAll('a[href]')) {
      final href = (a.attributes['href'] ?? '').trim();
      if (a.attributes.containsKey('data-video') ||
          href.isEmpty ||
          href.startsWith('#') ||
          href.startsWith('javascript:')) {
        continue;
      }
      if (!(href.startsWith('/') || href.contains('wol.jw.org'))) continue;

      // Versets (/wol/bc/...) compris : tout passe par jwpub://p/wol (fetchExtractPublication).
      // Le handler peut tester WolClient.isVersePath(path) pour traiter les versets à part.
      // (wolVerseLinkPrefix, jwpub://b/wol, est prêt mais désactivé : il faisait planter
      // le handler de versets de DocumentView.js avec un RangeError.)
      final clean = cleanPath(href);
      if (isVersePath(clean)) {
        // Verset : jwpub://b/wol/... + classe « b » -> dialogue de VERSET de DocumentView.js
        // (handler fetchVerses), comme hors ligne.
        a.attributes['href'] = '$wolVerseLinkPrefix$clean';
        a.classes.add('b');
      } else {
        a.attributes['href'] = '$wolLinkPrefix$clean';
        // La classe « b » enverrait le lien vers la logique des versets JWPUB (jwpub://b/...)
        a.classes.remove('b');
      }
    }

    final inner = frag.outerHtml;
    if (className.trim().isEmpty) return inner;
    final cls = const HtmlEscape(HtmlEscapeMode.attribute)
        .convert(className.trim());
    final article =
        '<article id="article" class="$cls layout-reading layout-sidebar">$inner</article>';
    return article;
  }

  // ─────────────────────────── Parsing des menus ───────────────────────────

  static String _txt(Element? e) =>
      (e?.text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// URL absolue d'une ressource WOL (/wol/mp/... -> https://wol.jw.org/wol/mp/...).
  static String absoluteUrl(String src) =>
      src.startsWith('/') ? '$wolOrigin$src' : src;

  /// Écran d'un livre biblique : image, titre, chapitres, introduction, vue d'ensemble, galerie.
  static WolBibleBookInfo parseBibleBookInfo(String rawHtml) {
    final doc = parse(rawHtml);

    // Image du livre (Matthieu : <div class="north_center"><figure><img src="/fr/wol/mp/...">) :
    // la première image de contenu WOL, sinon n'importe quelle image de la figure
    Element? img;
    for (final candidate in doc.querySelectorAll(
      '.north_center img, figure img, nav img',
    )) {
      final s = candidate.attributes['src'] ?? '';
      if (s.contains('/wol/mp/')) {
        img = candidate;
        break;
      }
      img ??= s.isNotEmpty ? candidate : null;
    }
    final src = img?.attributes['src'];

    final chapters = <WolLink>[];
    for (final a in doc.querySelectorAll('ul.chapters li a')) {
      final href = a.attributes['href'] ?? '';
      if (href.isEmpty) continue;
      chapters.add(WolLink(cleanPath(href), _txt(a)));
    }

    WolLink? link(String liClass) {
      final a = doc.querySelector('li.$liClass a');
      final href = a?.attributes['href'] ?? '';
      if (a == null || href.isEmpty) return null;
      return WolLink(cleanPath(href), _txt(a.querySelector('span.title') ?? a));
    }

    return WolBibleBookInfo(
      title: _txt(doc.querySelector('h1.navBook') ?? doc.querySelector('h1')),
      imageUrl: (src == null || src.isEmpty) ? null : absoluteUrl(src),
      chapters: chapters,
      intro: link('bibleBookIntro'),
      // Matthieu... : « Vue d'ensemble » ; les autres livres : « Aperçu du contenu » (/outline)
      overview: link('bibleBookOverview') ?? link('bibleBookOutline'),
      gallery: link('bibleMediaGallery'),
    );
  }

  /// Galerie multimédia d'un livre : groupes par chapitre (`li.chapterItem`), puis tuiles (`li.tile`).
  static List<WolGalleryGroup> parseGallery(String rawHtml) {
    final doc = parse(rawHtml);
    final groups = <WolGalleryGroup>[];
    WolGalleryGroup? current;

    final ul =
        doc.querySelector('ul.grid.noTooltips') ?? doc.querySelector('ul.grid');
    if (ul == null) return groups;

    for (final li in ul.children) {
      if (li.classes.contains('chapterItem')) {
        current = WolGalleryGroup(_txt(li.querySelector('h2')));
        groups.add(current);
      } else if (li.classes.contains('tile')) {
        final img = li.querySelector('img');
        if (img == null) continue;
        final thumb = img.attributes['src'] ?? '';
        final large = img.attributes['data-img-large-src'] ?? thumb;
        if (large.isEmpty) continue;
        if (current == null) {
          current = WolGalleryGroup('');
          groups.add(current);
        }
        current.items.add(
          WolGalleryItem(
            thumbUrl: absoluteUrl(thumb),
            largeUrl: absoluteUrl(large),
            title: _txt(li.querySelector('span.title')),
            isVideo: li.classes.contains('hasVideo'),
          ),
        );
      }
    }
    return groups.where((g) => g.items.isNotEmpty).toList();
  }

  static String? _abs(String? src) {
    if (src == null || src.isEmpty) return null;
    return src.startsWith('/') ? '$wolOrigin$src' : src;
  }

  static WolMenu parseMenu(String rawHtml, {String path = ''}) {
    final doc = parse(rawHtml);
    final nav = <String>[];
    void addNav(String? href) {
      if (href == null || href.isEmpty) return;
      final p = cleanPath(href);
      if (!nav.contains(p)) nav.add(p);
    }

    final title = _txt(doc.querySelector('h1'));

    final tabs = <WolTab>[];
    for (final li in doc.querySelectorAll('ul.pageList li.viewPage')) {
      final a = li.querySelector('a');
      if (a == null) continue;
      tabs.add(
        WolTab(
          title: _txt(a),
          path: cleanPath(a.attributes['href']),
          active: li.classes.contains('selected'),
        ),
      );
    }

    // Liste des livres de la Bible
    if (doc.querySelector('ul.books') != null) {
      return WolMenu(
        path: path,
        title: title,
        kind: WolMenuKind.bibleBooks,
        tabs: tabs,
        sections: _bibleSections(doc),
        navSequence: nav,
      );
    }

    final sections = <WolSection>[];
    var current = WolSection('');
    void closeSection() {
      if (current.items.isNotEmpty || current.title.isNotEmpty) {
        sections.add(current);
      }
    }

    // Grille de numéros (ex. numéros d'une revue)
    final grid = doc.querySelector('ul.grid');
    if (grid != null && !grid.classes.contains('books')) {
      final links = <WolLink>[];
      for (final li in grid.querySelectorAll('li')) {
        final a = li.querySelector('a');
        if (a == null || (a.attributes['href'] ?? '').isEmpty) continue;
        links.add(WolLink(cleanPath(a.attributes['href']), _txt(a)));
        addNav(a.attributes['href']);
      }
      if (links.isNotEmpty) current.items.add(WolNumbers(links));
    }

    String? cover;
    // Selon la publication, les cartes sont dans ul.thumbnails (li.navCard) ou ul.directory (li.card)
    final thumbs =
        doc.querySelector('ul.thumbnails') ?? doc.querySelector('ul.directory');
    if (thumbs != null) {
      // Titres des pistes audio (cantiques) : « 12. Titre »
      final playlist = <String, String>{};
      for (final li in doc.querySelectorAll('#playerplaylist li.mediaTitle')) {
        final txt = _txt(li);
        final i = txt.indexOf('. ');
        if (i > 0) {
          final num = txt.substring(0, i);
          if (int.tryParse(num) != null) {
            playlist.putIfAbsent(num, () => txt.substring(i + 2));
          }
        }
      }

      final numeric = <WolLink>[];
      void flush() {
        if (numeric.isNotEmpty) {
          current.items.add(WolNumbers(List.of(numeric)));
          numeric.clear();
        }
      }

      for (final child in thumbs.children) {
        if (child.classes.contains('group')) {
          flush();
          closeSection();
          current = WolSection(_txt(child.querySelector('div.title')));
          for (final sub in child.querySelectorAll('li.navCard, li.card')) {
            final card = _card(sub, playlist);
            if (card == null) continue;
            addNav(card.path);
            current.items.add(card);
          }
        } else if (child.classes.contains('navCard') ||
            child.classes.contains('card')) {
          final a = child.querySelector('a');
          final l1 = _txt(child.querySelector('div.cardLine1'));
          final l2 = _txt(child.querySelector('div.cardLine2'));
          if (a != null) addNav(a.attributes['href']);

          if (a != null &&
              l1.isNotEmpty &&
              int.tryParse(l1) != null &&
              l2.isEmpty) {
            numeric.add(WolLink(cleanPath(a.attributes['href']), l1));
          } else {
            flush();
            final card = _card(child, playlist);
            if (card == null) continue;
            cover ??= card.thumb;
            current.items.add(card);
          }
        }
      }
      flush();
    }
    closeSection();

    return WolMenu(
      path: path,
      title: title,
      cover: cover,
      kind: WolMenuKind.publication,
      tabs: tabs,
      sections: sections,
      navSequence: nav,
    );
  }

  static WolCard? _card(Element li, Map<String, String> playlist) {
    final a = li.querySelector('a');
    if (a == null) return null;
    final l1 = _txt(li.querySelector('div.cardLine1'));
    var l2 = _txt(li.querySelector('div.cardLine2'));
    if (l2.isEmpty && playlist.containsKey(l1)) l2 = playlist[l1]!;
    return WolCard(
      path: cleanPath(a.attributes['href']),
      line1: l1,
      line2: l2,
      thumb: _abs(li.querySelector('img')?.attributes['src']),
    );
  }

  static List<WolSection> _bibleSections(Document doc) {
    final Element root =
        doc.querySelector('nav.bibleNav') ?? doc.documentElement!;
    final out = <WolSection>[];

    for (final group in root.querySelectorAll('div.group')) {
      if (!group.classes.contains('grid')) continue;

      Element? ul = group.nextElementSibling;
      while (ul != null &&
          !(ul.localName == 'ul' && ul.classes.contains('books'))) {
        ul = ul.nextElementSibling;
      }
      if (ul == null) continue;

      final books = <WolBook>[];
      for (final li in ul.querySelectorAll('li.book')) {
        final a = li.querySelector('a.bookLink');
        if (a == null) continue;
        books.add(
          WolBook(
            path: cleanPath(a.attributes['href']),
            officialAbbreviation: _txt(a.querySelector('span.official')),
            abbreviation: _txt(a.querySelector('span.abbreviation')),
            name: _txt(a.querySelector('span.name')),
            hasCommentary: li.classes.contains('study'),
            cssClasses: li.classes.toList(),
          ),
        );
      }
      out.add(WolSection(_txt(group), [WolBooks(books)]));
    }
    return out;
  }

  /// Écran d'un livre biblique : aperçu éventuel + numéros de chapitres.
  static WolMenu parseBibleBook(String rawHtml, {String path = ''}) {
    final doc = parse(rawHtml);
    final nav = <String>[];
    void addNav(String? href) {
      if (href == null || href.isEmpty) return;
      final p = cleanPath(href);
      if (!nav.contains(p)) nav.add(p);
    }

    final sections = <WolSection>[];

    final overview = WolSection('');
    final thumbs = doc.querySelector('ul.thumbnails');
    if (thumbs != null) {
      for (final li in thumbs.querySelectorAll('li.navCard')) {
        final card = _card(li, const {});
        if (card == null) continue;
        addNav(card.path);
        overview.items.add(card);
      }
    }
    if (overview.items.isNotEmpty) sections.add(overview);

    final chapters = <WolLink>[];
    final ul = doc.querySelector('ul.chapters');
    if (ul != null) {
      for (final li in ul.querySelectorAll('li')) {
        final a = li.querySelector('a');
        if (a == null || (a.attributes['href'] ?? '').isEmpty) continue;
        chapters.add(WolLink(cleanPath(a.attributes['href']), _txt(a)));
        addNav(a.attributes['href']);
      }
    } else {
      for (final a in doc.querySelectorAll('a')) {
        final href = a.attributes['href'] ?? '';
        final txt = _txt(a);
        if (href.contains('/wol/b/') && int.tryParse(txt) != null) {
          chapters.add(WolLink(cleanPath(href), txt));
          addNav(href);
        }
      }
    }
    if (chapters.isNotEmpty) {
      sections.add(WolSection('', [WolNumbers(chapters)]));
    }

    return WolMenu(
      path: path,
      title: _txt(doc.querySelector('h1')),
      kind: WolMenuKind.bibleBook,
      tabs: const [],
      sections: sections,
      navSequence: nav,
    );
  }
}