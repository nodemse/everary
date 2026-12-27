import 'package:html/parser.dart' as html_parser;
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/utils/debug_utils.dart';
import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart' show webViewEnvironment;
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

// + les imports de getWebViewSettings / getInitialCss / getLoadingWidget
//   (les mêmes que dans le fichier où se trouve ton _HtmlContentView)

/// Gère l'acceptation obligatoire des CGU.
class TermsService {
  /// À CHANGER à chaque modification importante des CGU :
  /// tous les utilisateurs devront alors ré-accepter.
  static const String currentVersion = '2026-10-13';

  static const String _prefsKey = 'terms_accepted_version';
  static bool _isShowing = false;

  static bool get isAccepted =>
      AppSharedPreferences().sharedPreferences.getString(_prefsKey) ==
      currentVersion;

  static Future<void> _saveAccepted() => AppSharedPreferences()
      .sharedPreferences
      .setString(_prefsKey, currentVersion);

  /// Affiche le dialog (style showAppDialog) tant que les CGU (dans leur version actuelle) ne sont pas acceptées.
  static Future<void> ensureAccepted(BuildContext context) async {
    if (isAccepted || _isShowing) return;
    _isShowing = true;
    // Passe à true quand l'utilisateur a lu les CGU jusqu'en bas.
    final ValueNotifier<bool> canAccept = ValueNotifier<bool>(false);
    try {
      // La WebView a besoin de la webapp copiée en arrière-plan.
      await CopyAssets.webAppReady;
      if (!context.mounted) return;

      await showAppDialog<void>(
        context: context,
        barrierDismissible: false, // ni clic à côté, ni retour Android, ni Échap
        useHorizontalPadding: true,
        titleText: i18n().terms_title,
        content: DialogContentHtmlView(
          html: buildTermsHtml(),
          onScrolledToEnd: () => canAccept.value = true,
        ),
        buttons: [
          AppDialogButton(
            label: i18n().action_decline_uppercase,
            closeDialog: false,
            onPressed: (_) => _quitApp(),
          ),
          AppDialogButton(
            label: i18n().action_accept_uppercase,
            enabled: canAccept, // grisé tant que le document n'est pas lu jusqu'au bout
            closeDialog: false, // on ferme seulement après l'enregistrement
            onPressed: (dialogContext) async {
              await _saveAccepted();
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
          ),
        ],
      );
    } finally {
      canAccept.dispose();
      _isShowing = false;
    }
  }

  static Future<void> readTermsOfUse(BuildContext context) async {
    final ValueNotifier<bool> canAccept = ValueNotifier<bool>(false);
    try {
      await CopyAssets.webAppReady;
      if (!context.mounted) return;

      await showAppDialog<void>(
        context: context,
        barrierDismissible: true,
        useHorizontalPadding: true,
        titleText: i18n().terms_title,
        content: DialogContentHtmlView(
          html: buildTermsHtml(),
          onScrolledToEnd: () => canAccept.value = true,
        ),
        buttons: [
          AppDialogButton(
            label: i18n().action_ok,
            enabled: canAccept,
            closeDialog: true,
            onPressed: (_) {},
          ),
        ],
      );
    } finally {
      canAccept.dispose();
    }
  }

  static Future<void> _quitApp() async {
    if (!isWeb() && Platform.isAndroid) {
      await SystemNavigator.pop();
    } else {
      exit(0); // iOS / desktop
    }
  }
}

/// Construit le HTML des CGU à partir des textes du .arb.
String buildTermsHtml() {
  final t = i18n();
  const esc = HtmlEscape();
  String e(String s) => esc.convert(s);

  final b = StringBuffer();
  b.write('<div style="padding:0 16px;">');

  void h2(String s) =>
      b.write('<h2 style="font-size:1.15em;margin:28px 0 8px;">${e(s)}</h2>');
  void p(String s) => b.write('<p>${e(s)}</p>');
  void list(List<String> items, {bool ordered = false}) {
    final tag = ordered ? 'ol' : 'ul';
    b.write('<$tag style="padding-left:22px;">');
    for (final i in items) {
      b.write('<li style="margin-bottom:6px;">$i</li>');
    }
    b.write('</$tag>');
  }

  String labeled(String label, String text) =>
      '<strong>${e(label)}</strong> ${e(text)}';

  // En-tête
  b.write(
    '<h1 style="font-size:1.4em;margin:0 0 4px;">${e(t.terms_title)}</h1>',
  );
  b.write(
    '<p style="opacity:.7;margin:0 0 16px;"><em>${e(t.terms_last_update)}</em></p>',
  );
  p(t.terms_intro);
  b.write('<p style="opacity:.7;"><em>${e(t.terms_scroll_to_accept)}</em></p>');

  // Article 1
  h2(t.terms_article_1_title);
  p(t.terms_article_1_p1);
  b.write(
    '<div style="border-left:4px solid currentColor;padding:4px 14px;margin:16px 0;background:rgba(128,128,128,.12);">'
    '<p><strong>${e(t.terms_article_1_notice_title.toUpperCase())}</strong></p>'
    '<p>${e(t.terms_article_1_notice_text)}</p></div>',
  );

  // Article 2
  h2(t.terms_article_2_title);
  b.write(
    '<p>${e(t.terms_article_2_p1)} <strong>${e(t.terms_article_2_p1_highlight.toUpperCase())}</strong></p>',
  );
  p(t.terms_article_2_p2_intro);
  list([e(t.terms_article_2_p2_item1), e(t.terms_article_2_p2_item2)]);

  // Article 3
  h2(t.terms_article_3_title);
  list([
    labeled(t.terms_article_3_p1_label, t.terms_article_3_p1_text),
    labeled(t.terms_article_3_p2_label, t.terms_article_3_p2_text),
    e(t.terms_article_3_p3),
  ], ordered: true);

  // Article 4
  h2(t.terms_article_4_title);
  b.write(
    '<p>${labeled(t.terms_article_4_p1_label, t.terms_article_4_p1_text)}</p>',
  );
  p(t.terms_article_4_p2_intro);
  list([
    e(t.terms_article_4_p2_item1),
    e(t.terms_article_4_p2_item2),
    e(t.terms_article_4_p2_item3),
  ]);
  p(t.terms_article_4_p3);

  // Article 5 – Données personnelles
  h2(t.terms_article_5_title);
  p(t.terms_article_5_p1);
  p(t.terms_article_5_p2_intro);
  list([e(t.terms_article_5_p2_item1), e(t.terms_article_5_p2_item2)]);
  p(t.terms_article_5_p3);
  p(t.terms_article_5_p4);
  p(t.terms_article_5_p5);

  // Article 6
  h2(t.terms_article_6_title);
  p(t.terms_article_6_p1);

  // Article 7
  h2(t.terms_article_7_title);
  p(t.terms_article_7_p1);
  p(t.terms_article_7_p2);

  // Article 8
  h2(t.terms_article_8_title);
  p(t.terms_article_8_p1);
  p(t.terms_article_8_p2);

  // Article 9
  h2(t.terms_article_9_title);
  p(t.terms_article_9_p1);

  // Article 10
  h2(t.terms_article_10_title);
  p(t.terms_article_10_p1);

  // Rappel final
  b.write(
    '<p style="margin-top:28px;"><strong>${e(t.terms_must_accept)}</strong></p>',
  );
  b.write('</div>');
  return b.toString();
}

/// Même principe que ton _HtmlContentView, sans la gestion des liens jwpub://.
class DialogContentHtmlView extends StatefulWidget {
  final String html;
  final VoidCallback?
  onScrolledToEnd; // null = pas de suivi du scroll (messages)
  const DialogContentHtmlView({
    super.key,
    required this.html,
    this.onScrolledToEnd,
  });

  @override
  State<DialogContentHtmlView> createState() => _DialogContentHtmlViewState();
}

class _DialogContentHtmlViewState extends State<DialogContentHtmlView> {
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
  WebviewPlusController? _controller;

  /// macOS : la WKWebView (platform view) dans un dialog ne reçoit pas toujours
  /// la molette / le trackpad. On relaie donc le scroll Flutter à la page,
  /// sauf si la page vient déjà de recevoir l'événement nativement (anti double scroll).
  void _forwardScroll(double dy) {
    final c = _controller;
    if (c == null || dy == 0) return;
    c.evaluateJavascript("""
      if (!window.__lastNativeWheel || Date.now() - window.__lastNativeWheel > 150) {
        window.scrollBy(0, $dy);
        if (window.__termsCheckEnd) window.__termsCheckEnd();
      }
    """);
  }

  @override
  void dispose() {
    _isLoading.dispose();
    super.dispose();
  }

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
    // Sur le web, une iframe dans un dialogue avale les clics : le texte est rendu par Flutter.
    if (isWeb()) return _PlainHtmlText(html: widget.html, onScrolledToEnd: widget.onScrolledToEnd);
    final bool relayScroll = !isWeb() && Platform.isMacOS;
    return Stack(
      children: [
        Listener(
          onPointerSignal: relayScroll
              ? (event) {
                  if (event is PointerScrollEvent) {
                    _forwardScroll(event.scrollDelta.dy);
                  }
                }
              : null,
          onPointerPanZoomUpdate: relayScroll
              ? (event) => _forwardScroll(-event.panDelta.dy)
              : null,
          child: NoSmoothWheel(child: WebviewWidget(
            webViewEnvironment: webViewEnvironment,
            // isWhite: false => même gris clair (#F1F1F1) que initialCss.
            initialSettings: getWebViewSettings(isWhite: false),
            initialCss: getInitialCss(context, isWhite: false),
            contextMenuItems: getContextMenu(),
            gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{}
              ..add(
                Factory<VerticalDragGestureRecognizer>(
                  () =>
                      VerticalDragGestureRecognizer()
                        ..dragStartBehavior = DragStartBehavior.start,
                ),
              ),
            initialFile: WebViewSettingsService().getContentViewFilePath(),
            onWebViewCreated: (controller) {
              _controller = controller;
              controller.addJavaScriptHandler(
                handlerName: 'onScrolledToEnd',
                callback: (args) async {
                  if (mounted) widget.onScrolledToEnd?.call();
                },
              );
            },
            onNavigationRequest: (controller, uri) async => true,
            onDOMContentLoaded: (controller, url) async {
              final encodedHtml = jsonEncode(widget.html);
              final fontSize = WebViewSettingsService().fontSize;
              final themeClass = WebViewSettingsService().theme;

              controller.evaluateJavascript(EveraryThemes.webScript(Theme.of(context).brightness == Brightness.dark));
              controller.evaluateJavascript("""
              document.body.style.fontSize = '${fontSize}px';
              var container = document.getElementById('content-container');
              if (container) {
                container.innerHTML = '<article id="article" class="jwac $themeClass">' + $encodedHtml + '</article>';
                var article = document.getElementById('article');
                article.style.paddingTop = '20px';
                article.style.paddingBottom = '20px';
                article.style.minHeight = '100vh';
                document.documentElement.style.overflow = 'auto';
                document.body.style.overflow = 'auto';

                window.__termsEndNotified = false;
                
                function checkEnd() {
                  if (window.__termsEndNotified) return;
                  var root = document.scrollingElement || document.documentElement;
                  
                  var scrollTop = Math.ceil(root.scrollTop || document.body.scrollTop || window.scrollY || 0);
                  var scrollHeight = root.scrollHeight || document.body.scrollHeight;
                  var clientHeight = root.clientHeight;

                  var maxScrollTop = scrollHeight - clientHeight;
                  
                  // Sécurité : s'il n'y a pas assez de contenu pour scroller, on active direct ou on gère selon le besoin
                  if (maxScrollTop <= 10) {
                    window.__termsEndNotified = true;
                    window.webview_plus.callHandler('onScrolledToEnd');
                    return;
                  }

                  // On active uniquement si on est à moins de 5 pixels du tout dernier pixel,
                  // ET qu'on a parcouru au moins la moitié du contenu pour éviter les faux positifs du début.
                  if (scrollTop >= maxScrollTop - 5) {
                    window.__termsEndNotified = true;
                    window.webview_plus.callHandler('onScrolledToEnd');
                  }
                }

                window.__termsCheckEnd = checkEnd;
                window.addEventListener('wheel', function () { window.__lastNativeWheel = Date.now(); }, { passive: true, capture: true });
                window.addEventListener('scroll', checkEnd, { passive: true });
                document.addEventListener('scroll', checkEnd, true);
              }
            """);

              if (mounted) _isLoading.value = false;
            },
          )),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _isLoading,
          builder: (context, isLoading, _) {
            if (!isLoading) return const SizedBox.shrink();
            return Positioned.fill(
              child: getLoadingWidget(Theme.of(context).primaryColor),
            );
          },
        ),
      ],
    );
  }
}

/// Titres, paragraphes et listes d'un texte HTML simple.
class _PlainHtmlText extends StatelessWidget {
  final String html;
  final VoidCallback? onScrolledToEnd;
  const _PlainHtmlText({required this.html, this.onScrolledToEnd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final blocks = html_parser.parse(html).querySelectorAll('h1, h2, h3, p, li');
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 20) onScrolledToEnd?.call();
        return false;
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final block in blocks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${block.localName == 'li' ? '• ' : ''}${block.text.trim()}',
                style: block.localName!.startsWith('h') ? theme.titleMedium : theme.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}
