import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:html/parser.dart' show parseFragment;
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/main.dart' show webViewEnvironment;

const String jwDocsOrigin = 'https://docs.jw.org';

/// Préfixe des liens d'extraits réécrits dans les articles. Il commence par `jwpub://p/`
/// pour que DocumentView.js les envoie au handler `fetchExtractPublication`.
const String jwDocsExtractPrefix = 'jwpub://p/jwdocs';

/// « doc-1000000 » ou « pub-s-34 » : l'identifiant d'une page de docs.jw.org, ou null.
String? jwDocsLank(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  final query = uri.queryParameters['lank'];
  if (query != null && query.isNotEmpty) return query;
  // Le document prime sur la publication qui le contient dans l'adresse
  return uri.pathSegments.where(RegExp(r'^doc-\d+$').hasMatch).lastOrNull ?? uri.pathSegments.where(RegExp(r'^pub-.+$').hasMatch).lastOrNull;
}

/// Numéro sous lequel sont rangés notes, surlignages et favoris : celui de « doc-… »,
/// sinon un numéro stable tiré de l'identifiant.
int jwDocsId(String url) {
  final key = jwDocsLank(url) ?? Uri.parse(url).path;
  final match = RegExp(r'^doc-(\d+)$').firstMatch(key);
  return match != null ? int.parse(match.group(1)!) : key.codeUnits.fold(0, (hash, c) => (hash * 31 + c) & 0x3fffffff);
}

/// Code de langue MEPS (« F », « E »...) d'une page : indiqué dans l'adresse (lang=F)
/// ou par sa locale (/fr/-/...).
String jwDocsLanguage(String url, [String locale = '']) {
  final uri = Uri.tryParse(url);
  final symbol = uri?.queryParameters['lang'];
  if (symbol != null && symbol.isNotEmpty) return symbol;
  final ietf = locale.isNotEmpty ? locale : (uri?.pathSegments.firstOrNull ?? '');
  return MepsLanguages.all.where((l) => l.primaryIetfCode == ietf).firstOrNull?.symbol ?? 'F';
}

/// Lien à partager.
String jwDocsLink(String lank, String language) => '$jwDocsOrigin/finder?lank=$lank&lang=$language';

// Adresse de la page de chaque article ouvert, retrouvée par son numéro et sa langue
String _prefKey(int id, String language) => 'jwdocs_article_${language}_$id';

Future<void> saveJwDocsPage(int id, String language, Map<String, dynamic> data) async {
  final preferences = AppSharedPreferences().sharedPreferences;
  final value = jsonEncode(data);
  await preferences.setString(_prefKey(id, language), value);
  await preferences.setString('jwdocs_article_$id', value);
}

Map<String, dynamic>? savedJwDocsPage(int id, [String? language]) {
  final preferences = AppSharedPreferences().sharedPreferences;
  final raw = (language == null ? null : preferences.getString(_prefKey(id, language))) ?? preferences.getString('jwdocs_article_$id');
  return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
}

/// Lien de partage d'un article déjà ouvert, sinon null.
String? jwDocsShareLink(int id, String language) {
  final url = savedJwDocsPage(id, language)?['url'] as String?;
  if (url == null) return null;
  return jwDocsLink(jwDocsLank(url) ?? 'doc-$id', language);
}

/// Appelle une API de docs.jw.org : d'abord directement, avec les cookies de la connexion
/// (comme la demande du site), sinon en ouvrant son adresse dans une Webview cachée.
Future<dynamic> jwDocsGet(String path) async {
  final url = '$jwDocsOrigin$path';
  var reason = 'sans cookies';
  try {
    // Ceux de CETTE adresse (certains sont réservés à un chemin) ; jamais journalisés
    final cookies = await WebviewCookieManager.getCookies(url);
    if (cookies != null) {
      reason = cookies.contains('auth-session=') ? 'connecté' : 'sans auth-session';
      final userAgent = JwDocsData.userAgent ?? JwHubService.instance.userAgent;
      final response = await Dio().get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          followRedirects: false,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Accept': 'application/json; charset=utf-8',
            'Accept-Language': 'fr-FR,fr;q=0.9,en-US;q=0.8,en;q=0.7',
            'Referer': '$jwDocsOrigin/',
            'Cookie': cookies,
            'User-Agent': ?userAgent,
          },
        ),
      );
      return jsonDecode(response.data!);
    }
  } on DioException catch (e) {
    reason = '$reason, ${e.response?.statusCode ?? e.type.name}';
  } catch (e) {
    reason = '$reason, ${e.runtimeType}';
  }
  try {
    return await _openJwDocsApi(path);
  } on JwDocsException catch (e) {
    throw JwDocsException('$reason ; ${e.where}');
  }
}

/// Lit une réponse de l'API de docs.jw.org en OUVRANT son adresse dans une Webview cachée,
/// comme dans un navigateur : tous les cookies de la connexion partent avec la demande, et une
/// éventuelle redirection de connexion se fait toute seule.
Future<dynamic> _openJwDocsApi(String path) {
  final overlay = GlobalKeyService.rootNavigatorKey.currentState!.overlay!;
  final result = Completer<dynamic>();
  WebviewPlusController? controller;
  // Où la Webview s'est arrêtée (sans les paramètres) : pour comprendre un échec
  var where = 'aucune page';
  var busy = false;
  var ticks = 0;
  Timer? timer;
  late final OverlayEntry entry;

  void finish({dynamic data, Object? error}) {
    if (result.isCompleted) return;
    timer?.cancel();
    entry.remove();
    error == null ? result.complete(data) : result.completeError(error);
  }

  entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 0,
      top: 0,
      width: 1,
      height: 1,
      child: IgnorePointer(
        child: WebviewWidget(
          webViewEnvironment: webViewEnvironment,
          initialUrl: '$jwDocsOrigin$path',
          onWebViewCreated: (created) => controller = created,
        ),
      ),
    ),
  );
  overlay.insert(entry);

  timer = Timer.periodic(const Duration(milliseconds: 300), (_) async {
    if (++ticks > 66) return finish(error: JwDocsException(where)); // 20 secondes
    final current = controller;
    if (current == null || busy) return;
    busy = true;
    try {
      dynamic page = await current.evaluateJavascript('''
(function() {
  if (document.readyState !== 'complete' || !document.body) return '';
  return JSON.stringify({
    host: location.hostname,
    path: location.pathname,
    text: (document.querySelector('pre') || document.body).textContent.trim()
  });
})();
''');
      while (page is String && page.isNotEmpty) {
        page = jsonDecode(page);
      }
      if (page is! Map) return;
      where = '${page['host']}${page['path']}';
      final String text = page['text'] as String;
      if (page['host'] == 'docs.jw.org' && text.startsWith('{')) {
        finish(data: jsonDecode(text));
      }
    } catch (_) {
      // page en cours de chargement
    } finally {
      busy = false;
    }
  });

  return result.future;
}

/// docs.jw.org n'a pas donné de réponse lisible ; [where] : la page atteinte.
class JwDocsException implements Exception {
  final String where;
  const JwDocsException(this.where);

  @override
  String toString() => 'JwDocsException($where)';
}

/// Les extraits sont des liens « /finder?lank=doc-… » avec data-xtids : on les réécrit
/// pour que le dialogue d'extrait s'ouvre. [lank] : la page qui les contient.
String prepareJwDocsExtractLinks(String html, String lank, String language) {
  final fragment = parseFragment(html);
  final anchors = fragment.querySelectorAll('a[data-xtids], a[href*="finder?lank="]');
  if (anchors.isEmpty) return html;
  for (final anchor in anchors) {
    final ids = (anchor.attributes['data-xtids'] ?? '').trim().split(RegExp(r'[\s,]+')).join(',');
    // Le document visé est gardé : on l'ouvre si aucun extrait n'est proposé
    final target = Uri.tryParse(anchor.attributes['href'] ?? '')?.queryParameters ?? const {};
    anchor.attributes['href'] = Uri.parse('$jwDocsExtractPrefix/$lank/$language/${ids.isEmpty ? '0' : ids}').replace(queryParameters: {
      if (target['lank'] != null) 'lank': target['lank'],
      'lang': target['lang'] ?? language,
    }).toString();
    anchor.classes.add('xt');
    anchor.attributes.remove('target');
  }
  return fragment.outerHtml;
}

/// Retire tout ce qui est exécutable d'un HTML reçu.
String _sanitize(String html) {
  final fragment = parseFragment(html);
  for (final element in fragment.querySelectorAll('script, style, iframe, object, embed, form')) {
    element.remove();
  }
  for (final element in fragment.querySelectorAll('*')) {
    element.attributes.removeWhere((name, value) => '$name'.startsWith('on') || value.trimLeft().toLowerCase().startsWith('javascript:'));
  }
  return fragment.outerHtml;
}

/// Adresse du document visé par un lien d'extrait, ou null.
String? jwDocsExtractTarget(String href) {
  final query = Uri.parse(href).queryParameters;
  final lank = query['lank'];
  return lank == null ? null : jwDocsLink(lank, query['lang'] ?? 'F');
}

/// Un document lu par l'API (« /content »), ou null si elle ne donne pas d'article.
Future<JwDocsData?> loadJwDocsContent(String url) async {
  final lank = jwDocsLank(url);
  if (lank == null || !lank.startsWith('doc-')) return null;
  final response = await jwDocsGet('/apis/content/v2/$lank/${jwDocsLanguage(url)}/content');
  return jwDocsContentData(response as Map);
}

JwDocsData? jwDocsContentData(Map response) {
  final html = _sanitize(response['content'] as String? ?? '');
  final fragment = parseFragment(html);
  if ((fragment.text ?? '').trim().isEmpty && fragment.querySelector('img') == null) return null;
  for (final image in fragment.querySelectorAll('img[src^="/"]')) {
    image.attributes['src'] = '$jwDocsOrigin${image.attributes['src']}';
  }
  final up = (response['relatives'] as List? ?? const []).whereType<Map>().where((r) => r['type'] == 'nav-up').firstOrNull;
  return JwDocsData(
    title: response['title'] as String? ?? '',
    sections: const [],
    article: fragment.outerHtml,
    files: const [],
    menuTitle: up?['label'] as String? ?? '',
    documentClass: (response['details'] as Map?)?['mepsDocumentClass'] as int?,
  );
}

/// Données du dialogue d'extrait pour un lien [jwDocsExtractPrefix].
/// [prepareVerses] réécrit les versets contenus dans l'extrait.
Future<Map<String, dynamic>> fetchJwDocsExtracts(String href, Future<String> Function(String html, String language) prepareVerses) async {
  final parts = Uri.parse(href).pathSegments;
  final lank = parts[1], language = parts[2], ids = parts[3];
  // « 0 » : simple lien vers un document, sans extrait
  if (ids == '0') return {'extractsPublications': const []};
  final response = await jwDocsGet('/apis/content/v2/$lank/$language/extracts?ids=$ids');
  return jwDocsExtractData(response as Map, language, prepareVerses);
}

/// La réponse de l'API des extraits, au format du dialogue d'extrait.
Future<Map<String, dynamic>> jwDocsExtractData(Map response, String language, Future<String> Function(String html, String language) prepareVerses) async {
  final items = <Map<String, dynamic>>[];
  for (final extract in response['extracts'] as List) {
    if ((extract['content'] as String? ?? '').trim().isEmpty) continue;
    final title = parseFragment(extract['title'] as String? ?? '');
    final reference = title.querySelector('.eloc')?.text.trim() ?? '';
    final name = title.querySelector('.etitle')?.text.trim() ?? title.text?.trim() ?? '';
    final meta = extract['language'] as Map? ?? const {};
    final String extractLank = extract['lank'] as String;
    final String extractLanguage = meta['languageCode'] as String? ?? language;
    final range = extract['paragraphRange'] as Map?;

    var content = _sanitize(extract['content'] as String? ?? '');
    content = prepareJwDocsExtractLinks(content, extractLank, extractLanguage);
    content = await prepareVerses(content, extractLanguage);

    items.add({
      'type': 'publication',
      'titleText': name.isEmpty ? reference : name,
      'subtitleText': name.isEmpty ? '' : reference,
      'imageUrl': 'icon:book-stack',
      'content': content,
      'className': 'jwac ms-${meta['script'] ?? 'ROMAN'} dir-${meta['direction'] ?? 'ltr'} dialog-reading dialog-sidebar',
      'publicationPath': '',
      'blockRanges': const [],
      'notes': const [],
      'keySymbol': 'jwdocs',
      'issueTagNumber': 0,
      'mepsLanguageId': MepsLanguages.fromSymbol(extractLanguage)?.languageId ?? 0,
      'mepsDocumentId': jwDocsId(jwDocsLink(extractLank, extractLanguage)),
      'startParagraphId': range?['start'],
      'endParagraphId': range?['end'],
      'showImage': true,
      'canTranslate': false,
      'isSignLanguage': false,
      'signLanguageVideos': const [],
      'jwdocsLank': extractLank,
      'jwdocsLanguage': extractLanguage,
    });
  }
  return {'extractsPublications': items};
}
