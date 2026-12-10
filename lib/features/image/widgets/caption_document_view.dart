import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/jwpub/bible_verse_queries.dart';
import 'package:everary/data/jwpub/jwpub_popup_content.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Couleur de fond de la légende : le thème est TOUJOURS sombre, même si l'app est en thème clair.
const Color kCaptionBackground = Color(0xFF111111);

/// Affiche la légende (CaptionContent décodé) d'une image dans DocumentView.js :
/// mêmes dialogues de versets, mêmes styles que la page de document, mais une seule page, en lecture seule.
class CaptionDocumentView extends StatefulWidget {
  final Publication publication;
  final String html;
  final String title;

  /// Hauteur occupée en haut (zone système + app bar) et en bas (zone système + navigation + miniatures) par les
  /// barres posées PAR-DESSUS le webview. Le webview est plein écran ; ces valeurs sont les marges internes du JS
  /// (comme sur la page de document), sur mobile comme sur desktop.
  final double topInset;
  final double bottomInset;

  /// Tap dans le vide du webview (hors lien / bouton / dialogue) : la page affiche / masque ses barres.
  final VoidCallback? onToggleControls;

  const CaptionDocumentView({
    super.key,
    required this.publication,
    required this.html,
    required this.title,
    required this.topInset,
    required this.bottomInset,
    this.onToggleControls,
  });

  @override
  State<CaptionDocumentView> createState() => _CaptionDocumentViewState();
}

class _CaptionDocumentViewState extends State<CaptionDocumentView> {
  WebviewPlusController? _controller;
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
  Timer? _fallbackTimer;
  String? _lastInsetsPayload;
  late final String _html;

  @override
  void initState() {
    super.initState();
    String html = widget.html;
    try {
      html = processImagesHtmlWithPublication(widget.publication, html);
    } catch (e) {
      AppLogger.logger.w('Légende : traitement des images impossible : $e');
    }
    _html = html;
  }

  @override
  void didUpdateWidget(covariant CaptionDocumentView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Rotation / changement de barres : le JS doit recevoir les marges COURANTES
    WidgetsBinding.instance.addPostFrameCallback((_) => _pushInsets());
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _isLoading.dispose();
    super.dispose();
  }

  String get _insetsKey => '${widget.topInset}|${widget.bottomInset}';

  /// Script exécuté AVANT initFromFlutter : remplace le calcul des marges du JS (qui les force à 0 sur desktop)
  /// par les nôtres, identiques sur toutes les plateformes. Définit aussi __applyCaptionInsets pour les mises à jour.
  String get _insetsScript => '''
window.__capTop = ${widget.topInset};
window.__capBottom = ${widget.bottomInset};
window.getDynamicTopPadding = function (a) { return window.__capTop + (a || 0); };
window.getDynamicBottomPadding = function (a) { return window.__capBottom + (a || 0); };
window.__applyCaptionInsets = function (t, b) {
  window.__capTop = t;
  window.__capBottom = b;
  try {
    // Pas de test sur controlsVisible (variable du JS) : la visibilité des barres est gérée côté Flutter,
    // qui nous envoie directement des marges réduites quand elles sont masquées.
    appBarHeight = getDynamicTopPadding();
    bottomNavBarHeight = getDynamicBottomPadding();
    syncWindowZeroSidebarPlacement();
    updateSidebarTopAndBottomPosition();
    refreshFloatingButtonAfterLayout();
    updateScrollBarAndArrows();
    requestAnimationFrame(function () {
      resizeElements();
      dialogWindowsHistory.forEach(function (w) { resizeElements(w.dialogElement); });
      relayoutAll();
    });
  } catch (e) { console.error(e); }
};
''';

  /// Marges COURANTES (rotation, barres...) -> JS
  Future<void> _pushInsets() async {
    final controller = _controller;
    if (!mounted || controller == null) return;
    if (_insetsKey == _lastInsetsPayload) return;
    _lastInsetsPayload = _insetsKey;
    try {
      await controller.evaluateJavascript('__applyCaptionInsets(${widget.topInset}, ${widget.bottomInset});');
    } catch (e) {
      AppLogger.logger.w('Légende : mise à jour des marges impossible : $e');
    }
  }

  /// Le Label est toujours affiché en titre, en haut du contenu
  String get _htmlWithTitle {
    final String title = widget.title.trim();
    if (title.isEmpty) return _html;
    return '<h1 style="margin:0 0 16px 0;font-size:1.4em;font-weight:bold;">${const HtmlEscape().convert(title)}</h1>$_html';
  }

  /// La page unique envoyée au JS (même structure que DocumentPage._getPageData)
  Map<String, dynamic> get _pageData => {
        'title': widget.title,
        'html': _htmlWithTitle,
        'htmlPending': false,
        'className': 'jwac',
        'audiosMarkers': '',
        'isBibleChapter': false,
        'link': '',
        'svgs': '',
        'preferredPresentation': 'text',
        'documentPresentation': 'text',
        'hasVideo': false,
      };

  /// Debug (hot reload) : recopie les fichiers webapp depuis les assets puis recharge la WebView.
  @override
  void reassemble() {
    super.reassemble();
    if (kDebugMode) {
      CopyAssets.copyWebAppFolder().then((value) async {
        await _controller?.reload();
        printTime('Rechargement de la page terminée');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Thème sombre forcé pour tout ce qui lit le Theme (CSS initial, fond, loader)
    final ThemeData darkTheme = Theme.of(context).copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: kCaptionBackground,
    );

    return Theme(
      data: darkTheme,
      child: Builder(
        builder: (context) => ColoredBox(
          color: kCaptionBackground,
          child: Stack(
            children: [
              NoSmoothWheel(child: WebviewWidget(
                webViewEnvironment: webViewEnvironment,
                initialSettings: getDocumentWebviewSettings(isDark: true),
                initialFile: WebViewSettingsService().getDocumentViewFilePath(),
                initialCss: getDocumentWebviewCss(context, isDark: true),
                contextMenuItems: const [],
                onWebViewCreated: (controller) {
                  _controller = controller;
                  _registerHandlers(controller);
                },
                onReceivedError: (controller, request, error, description) {
                  AppLogger.logger.e('WebView (légende) error: $description on $request');
                },
                onNavigationRequest: (controller, uri) async {
                  final String url = uri.toString();
                  if (url.startsWith('jwpub://') || url.startsWith('webpubdl://')) return false;
                  if (url.startsWith('https://')) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                    return false;
                  }
                  const localExt = ['.html', '.css', '.js', '.png', '.jpg', '.jpeg', '.gif', '.webp', '.svg', '.mp3', '.mp4', '.woff2', '.woff', '.ttf', '.otf'];
                  return localExt.any(url.endsWith);
                },
                onDOMContentLoaded: (controller, uri) async {
                  final webViewData = WebViewSettingsService();

                  // Les marges doivent être en place avant l'init (qui calcule la mise en page)
                  await controller.evaluateJavascript(_insetsScript);
                  _lastInsetsPayload = _insetsKey;

                  final map = {
                    // Toujours sombre, quel que soit le thème de l'app
                    'isDark': true,
                    'fontSize': webViewData.fontSize,
                    'isRtl': widget.publication.mepsLanguage.isRtl,
                    'lightPrimaryColor': toHex(EverarySettings().lightPrimaryColor),
                    'darkPrimaryColor': toHex(EverarySettings().darkPrimaryColor),
                    'isDesktop': isDesktop(),
                    'platform': getCurrentPlatform(),
                    'isFullscreenMode': false,
                    'isReadingMode': true,
                    'isBlockingHorizontallyMode': true,
                    'isDebugMode': kDebugMode,
                    'audioPlayerVisible': false,
                    'noteWidgetVisible': false,
                    // Valeurs ignorées par notre calcul (voir _insetsScript), conservées pour le reste du JS
                    'topPadding': 0,
                    'bottomPadding': 0,
                    'appBarHeight': 0,
                    'bottomNavBarHeight': 0,
                    'audioPlayerHeight': 0,
                    'noteWidgetHeight': 0,
                    'currentIndex': 0,
                    'maxIndex': 0,
                    'startParagraphId': null,
                    'endParagraphId': null,
                    'startVerseId': null,
                    'endVerseId': null,
                    'bookNumber': null,
                    'chapterNumber': null,
                    'lastBookNumber': null,
                    'lastChapterNumber': null,
                    'textTag': '',
                    'wordsSelected': [],
                    'currentStyleIndex': webViewData.styleIndex,
                    'colorIndex': webViewData.colorIndex,
                    'strings': webViewData.getWebViewStrings(),
                    'hasBibles': webViewData.hasBibles,
                    'publicationPath': widget.publication.path ?? '',
                    'shortTitle': widget.publication.getShortTitle(),
                    'firstPageData': _pageData,
                  };

                  await controller.evaluateJavascript('initFromFlutter(${jsonEncode(map)});');
                  try {
                    await controller.evaluateJavascript(_readOnlyScript);
                  } catch (e) {
                    AppLogger.logger.w('Légende : script lecture seule en échec : $e');
                  }
                  // 2e passage une fois la page injectée : recale scrollbar, dialogues et contenu sur nos marges
                  Future.delayed(const Duration(milliseconds: 300), () async {
                    if (!mounted) return;
                    try {
                      await controller.evaluateJavascript('__applyCaptionInsets(${widget.topInset}, ${widget.bottomInset});');
                    } catch (_) {}
                  });

                  // Filet de sécurité : si le JS ne répond pas, on retire quand même le loader
                  _fallbackTimer = Timer(const Duration(seconds: 5), () {
                    if (mounted) _isLoading.value = false;
                  });
                },
              )),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: widget.topInset,
                child: const IgnorePointer(child: ColoredBox(color: kCaptionBackground)),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: widget.bottomInset,
                child: const IgnorePointer(child: ColoredBox(color: kCaptionBackground)),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _isLoading,
                builder: (context, loading, _) {
                  if (!loading) return const SizedBox.shrink();
                  return Positioned.fill(
                    child: ColoredBox(
                      color: kCaptionBackground,
                      child: Center(child: getLoadingWidget(Colors.white)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Légende en lecture seule, sans navigation entre pages, sans bouton flottant « vide ».
  static const String _readOnlyScript = r'''
(function () {
  // 1. Impossible de sélectionner / surligner un paragraphe ou un verset (les liens, eux, restent cliquables)
  window.whenClickOnBlock = function () {};
  window.showToolbarBlockRange = function () {};
  var st = document.createElement('style');
  st.textContent =
    '*{-webkit-user-select:none!important;user-select:none!important;-webkit-touch-callout:none!important}' +
    'input,textarea{-webkit-user-select:text!important;user-select:text!important}' +
    // 2. Pas de flèches page précédente / suivante
    '#arrow-left,#arrow-right{display:none!important}';
  document.head.appendChild(st);
  document.addEventListener('selectstart', function (e) {
    var t = e.target;
    if (!(t && t.closest && t.closest('input,textarea'))) e.preventDefault();
  }, true);

  // 2. Flèches : on empêche leur création et on retire celles déjà créées
  window.setupNavArrows = function () {};
  ['arrow-left', 'arrow-right'].forEach(function (id) {
    var el = document.getElementById(id);
    if (el) el.remove();
  });

  // 3. Bouton flottant : seulement s'il y a un dialogue (verset...) à masquer / rouvrir
  var origShow = window.showFloatingButton;
  window.showFloatingButton = function (force) {
    if (dialogWindowsHistory.length === 0) { hideFloatingButton(); return; }
    return origShow.apply(this, arguments);
  };
  hideFloatingButton();

  // 4. Tap dans le vide (ni lien, ni bouton, ni dialogue ouvert) : Flutter affiche / masque les barres
  document.addEventListener('click', function (e) {
    if (typeof dialogWindowsHistory !== 'undefined' && dialogWindowsHistory.length > 0) return;
    var t = e.target;
    if (t && t.closest && t.closest('a,button,input,textarea,select,[role="button"],[onclick]')) return;
    try { window.flutter_inappwebview.callHandler('toggleControls'); } catch (err) { console.error(err); }
  }, true);
})();
''';

  // ───────────── Handlers JS (sous-ensemble de DocumentPage) ─────────────

  void _registerHandlers(WebviewPlusController controller) {
    // Le JS prévient quand la page est réellement affichée
    controller.addJavaScriptHandler(
      handlerName: 'onFirstPageReady',
      callback: (args) {
        if (mounted) _isLoading.value = false;
      },
    );

    controller.addJavaScriptHandler(handlerName: 'getPage', callback: (args) async => _pageData);
    controller.addJavaScriptHandler(handlerName: 'changePageAt', callback: (args) {});
    controller.addJavaScriptHandler(handlerName: 'toggleControls', callback: (args) => widget.onToggleControls?.call());
    controller.addJavaScriptHandler(handlerName: 'onScroll', callback: (args) {});
    controller.addJavaScriptHandler(handlerName: 'selectWords', callback: (args) {});
    controller.addJavaScriptHandler(handlerName: 'showFullscreenDialog', callback: (args) {});
    controller.addJavaScriptHandler(handlerName: 'verseClickNumber', callback: (args) {});
    controller.addJavaScriptHandler(handlerName: 'getFilteredTags', callback: (args) => []);
    controller.addJavaScriptHandler(
      handlerName: 'requestWebViewFocus',
      callback: (args) async {
        try {
          await controller.requestFocus();
        } catch (_) {}
      },
    );
    controller.addJavaScriptHandler(
      handlerName: 'console',
      callback: (args) => debugPrint('WebConsole (légende) : ${args.isNotEmpty ? args[0] : ''}'),
    );

    // Légende en lecture seule : ni surlignages, ni notes, ni signets
    controller.addJavaScriptHandler(
      handlerName: 'getUserdata',
      callback: (args) async => {
        'blockRanges': [],
        'notes': [],
        'tags': [],
        'inputFields': [],
        'bookmarks': [],
      },
    );

    // ── Versets ──
    controller.addJavaScriptHandler(
      handlerName: 'fetchVerses',
      callback: (args) async {
        Map<String, dynamic> payload;

        if (args[0] is Map) {
          payload = Map<String, dynamic>.from(args[0]);
        } else if (args[0] is List && args[0].isNotEmpty && args[0][0] is Map) {
          payload = Map<String, dynamic>.from(args[0][0]);
        } else {
          final List<String> hrefs = List<String>.from(args[0] is List ? args[0] : [args[0]]);
          payload = {
            'clicked': hrefs.first,
            'others': hrefs.length > 1 ? hrefs.sublist(1) : []
          };
        }

        return await fetchVerses(payload, widget.publication);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchExtractPublication',
      callback: (args) async {
        final href = args[0];
        final infoPublication = args[1];

        Publication? publication;
        int? mepsDocumentId;

        if(infoPublication != null) {
          // Récupération sécurisée des valeurs
          final rawIssueTag = infoPublication['issueTagNumber'] ?? 0;
          final rawMepsLanguageId = infoPublication['mepsLanguageId'];
          final rawMepsDocumentId = infoPublication['mepsDocumentId'];

          int issueTag = rawIssueTag is int ? rawIssueTag : int.parse(rawIssueTag.toString());
          int mepsLanguageId = rawMepsLanguageId is int ? rawMepsLanguageId : int.parse(rawMepsLanguageId.toString());
          mepsDocumentId = rawMepsDocumentId != null ? (rawMepsDocumentId is int ? rawMepsDocumentId : int.parse(rawMepsDocumentId.toString())) : null;

          publication = PublicationRepository().getByCompositeKeyForDownloadWithMepsLanguageId(
            infoPublication['keySymbol'],
            issueTag,
            mepsLanguageId
          );
        }

        Map<String, dynamic>? extractPublication = await fetchExtractPublication(
          context, 
          'document', 
          widget.publication, 
          publication, 
          mepsDocumentId, 
          href, 
          (page, start, end, article) => {},
          (firstBlockId, lastBlockId, {articleId}) => {},

          previewOnly: args.length > 2 && args[2] == true,
        );
        if (extractPublication != null) {
          return extractPublication;
        }
      }
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchVersesReference',
      callback: (args) async {
        Map<String, dynamic> versesReference = await fetchVersesReference(context, widget.publication, args[0]);
        return versesReference;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchFootnote',
      callback: (args) async {
        Map<String, dynamic> footnote = await fetchFootnote(context, widget.publication, args[0]);
        return footnote;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchGuideVerse',
      callback: (args) async {
        Map<String, dynamic>? extractPublication = await fetchGuideVerse(context, args[0]);
        if (extractPublication != null) {
          return extractPublication;
        }
      },
    );

    // Bouton « ouvrir » d'un dialogue : document (mepsDocumentId) ou verset(s) de la Bible
    controller.addJavaScriptHandler(
      handlerName: 'openMepsDocument',
      callback: (args) async {
        final Map<String, dynamic>? document = args[0];
        if (document == null) return;

        int? toInt(dynamic v) => v == null ? null : (v is int ? v : int.tryParse(v.toString()));

        if (document['mepsDocumentId'] != null) {
          final int? mepsDocumentId = toInt(document['mepsDocumentId']);
          final int? mepsLanguageId = toInt(document['mepsLanguageId']);
          if (mepsDocumentId == null || mepsLanguageId == null) return;

          await showDocumentPage(
            context,
            mepsDocumentId,
            mepsLanguageId,
            startParagraphId: toInt(document['startParagraphId']),
            endParagraphId: toInt(document['endParagraphId']),
            launchInWeb: false,
            // Titre de l'article en haut, nom de la publication en sous-titre
            // NB: Dans le JSON, titleText = titre de l'article, subtitleText = nom de la pub
            title: document['titleText']?.toString(),
            subtitle: document['subtitleText']?.toString(),
          );
        } else if (document['type'] != null && (document['type'] == 'verse' || document['type'] == 'verse-references' || document['type'] == 'commentary')) {
          final Map<String, dynamic> verse = args.length == 1 ? args[0] : args[1];
          final String keySymbol = document['keySymbol'];
          final int mepsLanguageId = document['mepsLanguageId'];
          final int bookNumber1 = verse['firstBookNumber'] ?? verse['bookNumber'];
          final int bookNumber2 = verse['lastBookNumber'] ?? bookNumber1;
          final int chapterNumber1 = verse['firstChapterNumber'] ?? verse['chapterNumber'];
          final int chapterNumber2 = verse['lastChapterNumber'] ?? chapterNumber1;
          final int? firstVerseNumber = verse['firstVerseNumber'] ?? verse['verseNumber'];
          final int? lastVerseNumber = verse['lastVerseNumber'] ?? firstVerseNumber;

          await showChapterView(
            context,
            keySymbol,
            mepsLanguageId,
            bookNumber1,
            chapterNumber1,
            lastBookNumber: bookNumber2,
            lastChapterNumber: chapterNumber2,
            firstVerseNumber: firstVerseNumber,
            lastVerseNumber: lastVerseNumber,
          );
        }
      },
    );
  }
}