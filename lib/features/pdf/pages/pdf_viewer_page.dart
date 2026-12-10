import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/services/config/app_settings_controller.dart';
import 'package:everary/main.dart' show webViewEnvironment;
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

/// Lecteur intégré pour un PDF importé, utilisant WebView + PDF.js.
class PdfViewerPage extends StatefulWidget {
  final PdfPublication pdf;

  const PdfViewerPage({super.key, required this.pdf});

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  WebviewPlusController? _controller;
  bool _isLoading = true;
  int _currentPage = 1;
  int _totalPages = 0;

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

  bool _wasVisible = true;

  /// Au retour sur l'onglet / la page, on remet à zéro l'état des gestes du lecteur (un geste interrompu par le
  /// changement d'onglet laissait le défilement bloqué) et on redonne le focus à la WebView.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
    if (visible && !_wasVisible) {
      _controller?.evaluateJavascript('window.PdfViewer && window.PdfViewer.resetInteraction();');
    }
    _wasVisible = visible;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppSettingsController().themeMode == ThemeMode.system
        ? MediaQuery.of(context).platformBrightness == Brightness.dark
        : AppSettingsController().themeMode == ThemeMode.dark;

    return AppPage(
      appBar: MainAppBar(
        title: widget.pdf.title,
        subTitleWidget: Text(
          _totalPages > 0
              ? '${widget.pdf.keySymbol} · Page $_currentPage/$_totalPages'
              : '${widget.pdf.keySymbol} · ${widget.pdf.mepsLanguage.vernacularName ?? widget.pdf.mepsLanguage.symbol}',
          style: context.appStyles.appBarSubTitle,
        ),
        actions: [
          // Copier le texte sélectionné
          IconTextButton(
            // Même icône « copier » que la page des sous-titres
            icon: Icon(JwIcons.document_stack),
            text: i18n().action_copy,
            onPressed: (_) => _copySelectedText(),
          ),
          // Partager le PDF
          IconTextButton(
            icon: Icon(JwIcons.share),
            text: i18n().action_share,
            onPressed: (anchorContext) => sharePdfPublication(anchorContext, widget.pdf),
          ),
        ],
      ),
      body: Stack(
        children: [
          NoSmoothWheel(child: WebviewWidget(
            webViewEnvironment: webViewEnvironment,
            initialSettings: getWebViewSettings(isDark: isDark),
            initialFile: WebViewSettingsService().getPdfViewFilePath(),
            onWebViewCreated: (controller) {
              _controller = controller;
              _setupHandlers(controller);
            },
            onLoadStop: (controller, url) {
              _loadPdf(isDark);
            },
          )),
          // Indicateur de chargement
          if (_isLoading)
            Container(
              color: isDark ? kWebviewDarkBackground : kWebviewLightBackground,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  /// Configure les handlers JavaScript pour la communication WebView <-> Flutter
  void _setupHandlers(WebviewPlusController controller) {
    // Contenu du PDF demandé par la page (base64)
    controller.addJavaScriptHandler(
      handlerName: 'getPdfData',
      callback: (args) async {
        try {
          return base64Encode(await widget.pdf.file.readAsBytes());
        } catch (e) {
          debugPrint('PdfViewerPage: lecture du PDF impossible : $e');
          return null;
        }
      },
    );

    // PDF chargé avec succès
    controller.addJavaScriptHandler(
      handlerName: 'onPdfLoaded',
      callback: (args) {
        if (args.isNotEmpty && args[0] is Map) {
          final data = args[0] as Map;
          setState(() {
            _totalPages = data['totalPages'] ?? 0;
            _isLoading = false;
          });
        }
      },
    );

    // Changement de page
    controller.addJavaScriptHandler(
      handlerName: 'onPageChanged',
      callback: (args) {
        if (args.isNotEmpty && args[0] is Map) {
          final data = args[0] as Map;
          setState(() {
            _currentPage = data['page'] ?? 1;
          });
        }
      },
    );

    // Erreur de chargement
    controller.addJavaScriptHandler(
      handlerName: 'onPdfError',
      callback: (args) {
        setState(() => _isLoading = false);
        showBottomMessage('Erreur de chargement du PDF');
      },
    );

    // Texte copié
    controller.addJavaScriptHandler(
      handlerName: 'onTextCopied',
      callback: (args) {
        showBottomMessage(i18n().feedback_copied);
      },
    );

    // Lien cliqué dans le PDF
    controller.addJavaScriptHandler(
      handlerName: 'onLinkClicked',
      callback: (args) async {
        if (args.isNotEmpty && args[0] is Map) {
          final data = args[0] as Map;
          final url = data['url']?.toString();
          if (url != null && url.isNotEmpty) {
            final uri = Uri.tryParse(url);
            if (uri != null) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          }
        }
      },
    );

    // Partager du texte sélectionné
    controller.addJavaScriptHandler(
      handlerName: 'shareText',
      callback: (args) async {
        if (args.isNotEmpty && args[0] is Map) {
          final data = args[0] as Map;
          final text = data['text']?.toString() ?? '';
          if (text.isNotEmpty) {
            await SharePlus.instance.share(ShareParams(
              text: '« $text »\n\n${widget.pdf.title}',
            ));
          }
        }
      },
    );
  }

  /// Lance le chargement : la page récupère elle-même le contenu via le handler 'getPdfData'
  /// (une page file:// ne peut pas lire un autre fichier local sous Windows).
  Future<void> _loadPdf(bool isDark) async {
    final controller = _controller;
    if (controller == null) return;

    try {
      await controller.evaluateJavascript('window.PdfViewer.loadPdfFromFlutter(1, $isDark);');
    } catch (e) {
      debugPrint('PdfViewerPage: évaluation JS impossible : $e');
      if (mounted) setState(() => _isLoading = false);
      showBottomMessage('Erreur de chargement du PDF');
    }
  }

  /// Copie le texte sélectionné dans le presse-papiers
  Future<void> _copySelectedText() async {
    final controller = _controller;
    if (controller == null) return;

    final result = await controller.evaluateJavascript('window.PdfViewer.getSelectedText();');
    final text = result?.toString().trim() ?? '';
    if (text.isNotEmpty && text != 'null') {
      await Clipboard.setData(ClipboardData(text: text));
      showBottomMessage(i18n().feedback_copied);
    } else {
      showBottomMessage('Aucun texte sélectionné');
    }
  }
}
