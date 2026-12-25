import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/main.dart' show webViewEnvironment;

/// Catégorie de JW Documents. [categoryId] : catégorie de publications identique
/// dans l'application (les deux sont réunies), ou null si elle n'existe pas.
class JwDocsCategory {
  final String id;
  final String name;
  final IconData icon;
  final int? categoryId;

  const JwDocsCategory(this.id, this.name, this.icon, [this.categoryId]);

  /// Catégorie où ranger les PDF téléchargés ; « Instructions » s'il n'y a pas d'équivalent.
  int get pdfCategoryId => categoryId ?? 17;

  String get url => 'https://docs.jw.org/fr/-/cds-cat-docs-$id';
}

const List<JwDocsCategory> kJwDocsCategories = [
  JwDocsCategory('programs', 'Programmes', JwIcons.clock, 31),
  JwDocsCategory('outlines', 'Plans', JwIcons.document_speaker, 0),
  JwDocsCategory('guidelines', 'Instructions', JwIcons.checklist, 17),
  JwDocsCategory('letters', 'Communications', JwIcons.envelope, 8),
  JwDocsCategory('forms', 'Formulaires', JwIcons.text_pencil, 5),
  JwDocsCategory('signage', 'Communication visuelle', JwIcons.article_stack),
  JwDocsCategory('videos', 'Vidéos', JwIcons.video),
  JwDocsCategory('supplier-arrangements', 'Fiches fournisseurs', JwIcons.kingdom_hall),
];

class JwDocsItem {
  final String title;
  final String code;
  final String url;

  const JwDocsItem(this.title, this.code, this.url);
}

class JwDocsSection {
  final String title;
  final List<JwDocsItem> items;

  const JwDocsSection(this.title, this.items);
}

/// Contenu d'une page de docs.jw.org : une liste (sections) ou un article.
class JwDocsData {
  final String title;
  final List<JwDocsSection> sections;
  final String article;
  final List<String> files;

  /// Code de la publication (« S-34 »), vide s'il n'est pas indiqué.
  final String code;

  /// Adresse sur jw.org ou wol.jw.org quand le document n'est pas sur docs.jw.org, sinon vide.
  final String external;

  /// Titre du menu qui contient le document et classe MEPS (donnés par l'API).
  final String menuTitle;
  final int? documentClass;

  /// Locale de la page (« fr »).
  final String locale;

  const JwDocsData({required this.title, required this.sections, required this.article, required this.files, this.code = '', this.locale = '', this.external = '', this.menuTitle = '', this.documentClass});

  /// Nom et taille des fichiers proposés par les pages lues, par adresse.
  static final Map<String, ({String label, int size})> fileInfo = {};

  bool get isArticle => article.isNotEmpty;

  /// Navigateur annoncé par la Webview, repris par les demandes directes.
  static String? userAgent;

  /// Pages déjà lues pendant cette utilisation de l'application.
  static final Map<String, JwDocsData> cache = {};

  static JwDocsData fromJson(Map<dynamic, dynamic> json) {
    userAgent = json['agent'] as String? ?? userAgent;
    for (final entry in (json['downloads'] as Map? ?? const {}).entries) {
      fileInfo[entry.key as String] = (label: entry.value['label'] as String, size: (entry.value['size'] as num).toInt());
    }
    return JwDocsData(
        code: json['code'] as String? ?? '',
        locale: json['locale'] as String? ?? '',
        external: json['external'] as String? ?? '',
        title: json['title'] as String,
        article: json['article'] as String,
        files: (json['files'] as List).cast<String>(),
        sections: [
          for (final section in json['sections'] as List)
            JwDocsSection(section['title'] as String, [
              for (final item in section['items'] as List)
                JwDocsItem(item['title'] as String, item['code'] as String, item['url'] as String),
            ]),
        ],
      );
  }
}

/// Lit la page affichée (le HTML est celui de docs.jw.org) et retire tout ce qui est exécutable.
const String _extractScript = r'''
(function() {
  // Redirigé hors de docs.jw.org (cantique, article public) : on rend l'adresse
  if (location.hostname === 'www.jw.org' || location.hostname === 'wol.jw.org') {
    return JSON.stringify({external: location.href, title: '', article: '', sections: [], files: []});
  }
  if (location.hostname !== 'docs.jw.org' || document.readyState !== 'complete') return '';
  const main = document.getElementById('mainContent');
  if (!main || !main.querySelector('h1')) return '';
  const text = (e) => e ? e.textContent.replace(/\s+/g, ' ').trim() : '';

  const body = main.querySelector('div.jwac, div.bodyTxt');
  let article = '';
  if (body) {
    const copy = body.cloneNode(true);
    copy.querySelectorAll('script, style, iframe, object, embed, form').forEach((e) => e.remove());
    [copy, ...copy.querySelectorAll('*')].forEach((e) => {
      [...e.attributes].forEach((a) => {
        if (a.name.startsWith('on') || /^\s*javascript:/i.test(a.value)) e.removeAttribute(a.name);
      });
    });
    copy.querySelectorAll('img[src]').forEach((e) => e.setAttribute('src', e.src));
    article = copy.classList.contains('jwac') ? copy.innerHTML : copy.outerHTML;
  }

  const sections = body ? [] : [...main.querySelectorAll('section.section')].map((s) => ({
    title: text(s.querySelector('h2')),
    items: [...s.querySelectorAll('div.cc-card')].map((card) => {
      const link = card.querySelector('a.cc-card-body-primaryArea') || card.querySelector('a[href]');
      return {
        title: text(card.querySelector('.cc-card-title')),
        code: text(card.querySelector('.cc-card-additionalInfo-text')),
        url: link ? link.href : '',
      };
    }).filter((item) => item.url),
  })).filter((s) => s.items.length);

  // Les vidéos sont décrites dans un attribut (data-props), les autres fichiers dans des liens
  const page = document.documentElement.outerHTML.replace(/&quot;/g, '"').replace(/&amp;/g, '&');
  const pattern = /https:\/\/[a-z0-9.-]*jw-cdn\.org\/[^"'<>\s\\]+?\.(?:mp4|m4v|3gp|mp3|jwpub|pdf|docx|rtf|epub)(?:\?[^"'<>\s\\]*)?(?=["'<>\s\\])/g;
  const files = [...new Set(page.match(pattern) || [])];

  // Le volet « Télécharger » reçoit ses données en JSON (souvent à plat : les valeurs sont des index)
  const downloads = {};
  document.querySelectorAll('[data-props], script[type="application/json"]').forEach((element) => {
    let data;
    try { data = JSON.parse(element.getAttribute('data-props') || element.textContent); } catch (e) { return; }
    const get = (v) => typeof v === 'number' && Array.isArray(data) ? data[v] : v;
    const visit = (o) => {
      if (!o || typeof o !== 'object') return;
      if (o.url !== undefined && o.label !== undefined) {
        const url = get(o.url);
        if (typeof url === 'string' && url.includes('jw-cdn.org')) {
          let label = get(o.label);
          if (label && typeof label === 'object') label = get(label.plain !== undefined ? label.plain : label.html);
          downloads[url] = {
            label: String(label || '').replace(/<[^>]*>/g, '').replace(/&nbsp;/g, ' ').trim(),
            size: Number(get(o.fileSizeBytes)) || 0,
          };
        }
      }
      Object.values(o).forEach(visit);
    };
    visit(data);
  });

  const banner = main.querySelector('[data-component="Banner"]');
  const lank = banner && (banner.getAttribute('data-props') || '').match(/"pub-([a-z]+)-([0-9a-z-]+)"/);
  const code = lank ? lank[1].toUpperCase() + '-' + lank[2] : '';

  return JSON.stringify({agent: navigator.userAgent, title: text(main.querySelector('h1')), article: article, sections: sections, files: files, downloads: downloads, code: code, locale: (document.documentElement.lang || '').split('-')[0]});
})();
''';

/// WebView qui charge [url] avec la session JW et en extrait le contenu.
/// Cachée (1 pixel) pour lire, ou en plein écran quand il faut se connecter.
class JwDocsFetcher extends StatefulWidget {
  final String url;
  final ValueChanged<JwDocsData> onData;

  /// Rien lu après un délai : la page demande sans doute une connexion.
  final VoidCallback? onBlocked;

  const JwDocsFetcher({super.key, required this.url, required this.onData, this.onBlocked});

  @override
  State<JwDocsFetcher> createState() => _JwDocsFetcherState();
}

class _JwDocsFetcherState extends State<JwDocsFetcher> {
  WebviewPlusController? _controller;
  Timer? _timer;
  int _ticks = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    if (++_ticks == 20) widget.onBlocked?.call();
    final controller = _controller;
    if (controller == null || _busy) return;
    _busy = true;
    try {
      dynamic result = await controller.evaluateJavascript(_extractScript);
      while (result is String && result.isNotEmpty) {
        result = jsonDecode(result);
      }
      if (result is Map && mounted) {
        _timer?.cancel();
        final data = JwDocsData.fromJson(result);
        JwDocsData.cache[widget.url] = data;
        widget.onData(data);
      }
    } catch (e) {
      debugPrint('JW Documents : page pas encore prête ($e)');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WebviewWidget(
      webViewEnvironment: webViewEnvironment,
      initialUrl: widget.url,
      onWebViewCreated: (controller) => _controller = controller,
    );
  }
}
