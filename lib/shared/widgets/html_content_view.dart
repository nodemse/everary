import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Affiche un fragment HTML (aperçu d'un livre, légende d'une image…) dans le même webview
/// que l'overview de BibleChapterPage (mêmes styles, thème, taille de police, RTL).
class HtmlContentView extends StatefulWidget {
  final String html;
  final bool isRtl;

  /// Titre affiché en haut du contenu (ignoré si null ou vide)
  final String? title;

  /// Appelé quand on tape sur un lien jwpub://… (ignoré si null)
  final void Function(String url)? onJwPubLink;

  const HtmlContentView({
    super.key,
    required this.html,
    required this.isRtl,
    this.title,
    this.onJwPubLink,
  });

  @override
  State<HtmlContentView> createState() => _HtmlContentViewState();
}

class _HtmlContentViewState extends State<HtmlContentView> {
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
  WebviewPlusController? _webController;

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
        await _webController?.reload();
        printTime('Rechargement de la page terminée');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        NoSmoothWheel(child: WebviewWidget(
          webViewEnvironment: webViewEnvironment,
          // Même couleur que le loader Flutter et que le fond de l'article : pas de flash à l'ouverture
          initialSettings: getWebViewSettings(backgroundColor: Theme.of(context).scaffoldBackgroundColor),
          initialCss: getInitialCss(context, isWhite: false),
          contextMenuItems: getContextMenu(),
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{}
            ..add(
              Factory<VerticalDragGestureRecognizer>(
                () => VerticalDragGestureRecognizer()..dragStartBehavior = DragStartBehavior.start,
              ),
            ),
          initialFile: WebViewSettingsService().getContentViewFilePath(),
          onWebViewCreated: (controller) async {
            _webController = controller;
            controller.addJavaScriptHandler(
              handlerName: 'onClick',
              callback: (args) async {
                final String url = args[0] as String;
                widget.onJwPubLink?.call(url);
              },
            );
          },
          onNavigationRequest: (controller, uri) async {
            return true;
          },
          onDOMContentLoaded: (controller, url) async {
            final String titleText = widget.title?.trim() ?? '';
            final String fullHtml = titleText.isEmpty
                ? widget.html
                : '<h1 style="margin:0 0 16px 0;font-size:1.4em;font-weight:bold;">${const HtmlEscape().convert(titleText)}</h1>${widget.html}';
            String encodedHtml = jsonEncode(fullHtml);
            double fontSize = WebViewSettingsService().fontSize;
            String themeClass = WebViewSettingsService().theme;
            String hexBgColor = '#${Theme.of(context).scaffoldBackgroundColor.toARGB32().toRadixString(16).substring(2)}';

            controller.evaluateJavascript(EveraryThemes.webScript(Theme.of(context).brightness == Brightness.dark));
            controller.evaluateJavascript("""
              var isRtl = ${widget.isRtl};
              document.body.classList.add(isRtl ? 'dir-rtl' : 'dir-ltr');
              document.documentElement.setAttribute('dir', isRtl ? 'rtl' : 'ltr');
              document.body.style.fontSize = '${fontSize}px';

              var container = document.getElementById('content-container');
              if (container) {
                container.style.height = '100vh';
                container.style.overflowX = 'hidden';
                container.style.overflowY = 'auto';
                container.style.boxSizing = 'border-box';
                container.style.direction = isRtl ? 'rtl' : 'ltr';

                container.innerHTML = '<article id="article" class="jwac $themeClass">' + $encodedHtml + '</article>';

                var article = document.getElementById('article');
                article.style.paddingTop = '20px';
                article.style.paddingBottom = '20px';
                article.style.minHeight = '100vh';
                article.style.backgroundColor = '$hexBgColor';

                if (window.jwPubClickHandler) {
                  document.removeEventListener('click', window.jwPubClickHandler);
                }

                window.jwPubClickHandler = function(event) {
                  var target = event.target.closest('a');
                  if (target && target.href && target.href.startsWith('jwpub://')) {
                    event.preventDefault();
                    window.webview_plus.callHandler('onClick', target.href);
                  }
                };

                document.addEventListener('click', window.jwPubClickHandler);
              }
            """);

            if (mounted) {
              _isLoading.value = false;
            }
          },
        )),
        ValueListenableBuilder<bool>(
          valueListenable: _isLoading,
          builder: (context, isLoading, _) {
            if (!isLoading) return const SizedBox.shrink();
            return Positioned.fill(
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
              ),
            );
          },
        ),
      ],
    );
  }
}