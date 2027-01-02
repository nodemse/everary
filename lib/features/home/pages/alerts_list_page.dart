import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class AlertsListPage extends StatefulWidget {
  final List<dynamic> alerts; // URL de l'alerte à afficher

  const AlertsListPage({super.key, required this.alerts});

  @override
  _AlertsListPageState createState() => _AlertsListPageState();
}

class _AlertsListPageState extends State<AlertsListPage> {
  WebviewPlusController? _controller;

  String _language = '';
  String _languageSymbol = '';
  bool _isRtl = false;

  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);

  @override
  void initState() {
    super.initState();
    setLanguage();
  }

  @override
  void dispose() {
    _isLoading.dispose();
    super.dispose();
  }

  String convertAlertsToHtml(List<dynamic> alerts, {required bool isRtl}) {
    WebViewSettingsService webViewData = WebViewSettingsService();

    final String dirClass = isRtl ? 'dir-rtl' : 'dir-ltr';
    final String dir = isRtl ? 'rtl' : 'ltr';

    String htmlAlerts = '';

    if (alerts.isEmpty) {
      // Message à afficher quand il n'y a pas d'alerte
      htmlAlerts = '''
        <div dir="$dir" style="padding: 20px; text-align: center; color: ${webViewData.theme == 'cc-theme--dark' ? '#c3c3c3' : '#626262'};">
          <p style="font-size: 1.1em; margin-bottom: 10px;">
            Aucune alerte d'information disponible dans cette langue.
          </p>
          <p style="font-size: 0.9em;">
            Veuillez vérifier ultérieurement.
          </p>
        </div>
      ''';
    }
    else {
      // Générer le HTML pour chaque alerte existante
      for (var alert in alerts) {
        String title = alert['title'] ?? 'Sans titre';
        String body = alert['body'] ?? '';

        htmlAlerts += '''
          <div class="alertItem">
            <h3>$title</h3>
            <p>$body</p>
          </div> 
        ''';
      }
    }

    String htmlContent = '''
      <div id="newsAlerts" dir="$dir" class="$dirClass jsAlertModule alertContainer cms-clearfix jsAlertsLoaded">
        <div class="jsAlertList">
          $htmlAlerts
        </div> 
      </div>  
    ''';

    return htmlContent;
  }


  void setLanguage() async {
    final lang = EverarySettings().libraryLanguage.value;

    setState(() {
      _language = lang.vernacularName ?? lang.englishName ?? '';
      _languageSymbol = lang.symbol;
      _isRtl = lang.isRtl;
    });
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
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return AppPage(
      appBar: MainAppBar(
        title: i18n().label_breaking_news,
        subTitle: _language,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.language),
            onPressed: (BuildContext context) async {
              showLanguageDialog(context, firstSelectedLanguage: _languageSymbol).then((language) async {
                _loadAlerts(language);
              });
            },
          ),
          IconTextButton(
            text: i18n().action_history,
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (anchorContext) {
              HistoryDatabase().showHistoryDialog(context);
            },
          ),
          IconTextButton(
            text: i18n().action_text_settings,
            icon: const Icon(JwIcons.text_size),
            onPressed: (anchorContext) => showFontSizeDialog(context, _controller),
          ),
        ],
      ),
      backgroundColor: isDarkMode ? AppColors.grey111111 : AppColors.white,
      body: Stack(
        children: [
          SafeArea(
            left: false,
            right: false,
            child: NoSmoothWheel(child: WebviewWidget(
              webViewEnvironment: webViewEnvironment,
              // Même couleur que le loader et que le fond posé par le JS.
              initialSettings: getWebViewSettings(
                backgroundColor: isDarkMode ? AppColors.grey111111 : AppColors.white,
              ),
              contextMenuItems: getContextMenu(),
              initialFile: WebViewSettingsService().getContentViewFilePath(),
              onWebViewCreated: (controller) {
                _controller = controller;

                _controller!.injectJsData(
                  """
                  function changeFontSize(fontSize) {
                    document.body.style.fontSize = `\${fontSize}px`;
                    resizeElements();

                    dialogWindowsHistory.forEach(win => {
                        resizeElements(win.dialogElement);    
                    });
                  }
                  """
                );

                // Je veux qu'on puisse selectionner le texte
                _controller!.evaluateJavascript('document.body.style.userSelect = "text";');
              },
              onReceivedError: (controller, request, error, description) {
                  AppLogger.logger.e('WebView (alert) error: $error on $request');
              },
              onNavigationRequest: (controller, uri) async {
                String url = uri.toString();
                            
                if(url.startsWith('jwpub://')) {
                  return false;
                }
                else if (url.startsWith('webpubdl://')) {
                  return false;
                }
                else if (uri.host == 'www.jw.org' && uri.path == '/finder' || uri.path == '/open' || uri.path == '/bible') {
                  JwOrgUri jwOrgUri = JwOrgUri.parse(uri.toString());

                  String languageLang = jwOrgUri.wtlocale.isNotEmpty ? jwOrgUri.wtlocale : _languageSymbol;

                  if(jwOrgUri.isPublication) {
                    Publication? publication = await CatalogDatabase().searchPub(jwOrgUri.pub!, jwOrgUri.issue!, languageLang);
                    if (publication != null) {
                      publication.showMenu(context);
                    }
                  }
                  else if (jwOrgUri.isMediaItem) {
                    Duration startTime = Duration.zero;
                    Duration? endTime;
                            
                    if (jwOrgUri.ts != null && jwOrgUri.ts!.isNotEmpty) {
                      final parts = jwOrgUri.ts!.split('-');
                      if (parts.isNotEmpty) {
                        startTime = JwOrgUri.parseDuration(parts[0]) ?? Duration.zero;
                      }
                      if (parts.length > 1) {
                        endTime = JwOrgUri.parseDuration(parts[1]);
                      }
                    }

                    Media? media = await MediatorDatabase().getMediaItemFromLank(jwOrgUri.lank!, languageLang);
                                
                    if (media == null) {
                      if (await hasInternetConnection(context: context)) {
                        // ouvrir le lien dans le navigateur externe
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                      return false;
                    }
                            
                    if(media is Audio) {
                      media.showPlayer(context, initialPosition: startTime);
                    }
                    else {
                      media.showPlayer(context, initialPosition: startTime);
                    }
                  }
                  else if(jwOrgUri.isDocument) {
                    int langId = MepsLanguages.fromSymbol(languageLang)?.languageId ?? EverarySettings().libraryLanguage.value.languageId;
                    showDocumentPage(context, jwOrgUri.docid!, langId);
                  }
                  else if(jwOrgUri.isRanges) {
                    // On ouvre la première bible de la languy
                    final bible = PublicationRepository().getLookUpBible();
                    if(bible == null) return false;
                    showPageBibleChapter(bible, jwOrgUri.ranges!['book']!, jwOrgUri.ranges!['chapter']!, firstVerse: jwOrgUri.ranges!['verse']!, lastVerse: jwOrgUri.ranges!['verse']!);
                  }
                  else {         
                    if(await hasInternetConnection(context: context)) {
                      // ouvrir le lien dans le navigateur externe
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  }
                            
                  // Annule la navigation pour gérer le lien manuellement
                  return false;
                }
                // On vérifie que c'est bien un lien vers le web et qu'on a une connexion internet
                else if(url.startsWith('https://')) {        
                  // Permet la navigation pour tous les autres liens
                  if(await hasInternetConnection(context: context)) {
                    return true;
                  }
                  else {
                    return false;
                  } 
                }
                else if(url.endsWith('.html') || url.endsWith('.css') || url.endsWith('.js') || url.endsWith('.png') || url.endsWith('.jpg') || url.endsWith('.jpeg') || url.endsWith('.gif') || url.endsWith('.webp') || url.endsWith('.svg') || url.endsWith('.mp3') || url.endsWith('.mp4') || url.endsWith('.woff2') || url.endsWith('.woff') || url.endsWith('.ttf') || url.endsWith('.otf')) {
                  return true;
                }
                return false;
              },
              onLoadStop: (controller, url) async {
                // 1. Préparation des données
                String encodedHtml = jsonEncode(convertAlertsToHtml(widget.alerts, isRtl: _isRtl));
                double fontSize = WebViewSettingsService().fontSize;
                String themeClass = WebViewSettingsService().theme;
                bool isDark = Theme.of(context).brightness == Brightness.dark;

                final String dirClass = _isRtl ? 'dir-rtl' : 'dir-ltr';
                final String dir = _isRtl ? 'rtl' : 'ltr';

                // Conversion de la couleur Flutter (0xAARRGGBB) en Hex CSS (#RRGGBB)
                Color scaffoldBg = Theme.of(context).scaffoldBackgroundColor;
                String bgColor = '#${scaffoldBg.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
                String textColor = isDark ? '#ffffff' : '#000000';

                await controller.evaluateJavascript("""
                  (function() {
                    const content = $encodedHtml;
                    const container = document.getElementById('content-container');
                    
                    if (container) {
                      container.innerHTML = `
                        <main role="main" id="content" class="topWhiteSpace">
                          <article id="article" class="jwac layout-landing"
                                  style="padding-top: 20px; padding-bottom: 20px; min-height: 100vh;">
                            \${content}
                          </article>
                        </main>`;
                    }

                    // Application des styles au body
                    document.body.classList.add('$themeClass');
                    document.body.classList.remove('dir-rtl', 'dir-ltr');
                    document.body.classList.add('$dirClass');
                    document.body.dir = '$dir';
                    Object.assign(document.body.style, {
                      fontSize: '${fontSize}px',
                      backgroundColor: '$bgColor',
                      color: '$textColor',
                      overflow: 'auto'
                    });

                    document.documentElement.style.overflow = 'auto';
                  })();
                """);

                await Future.delayed(const Duration(milliseconds: 50));

                _isLoading.value = false;
              },
            )),
          ),

          // 2. Le Loader
          ValueListenableBuilder<bool>(
            valueListenable: _isLoading,
            builder: (context, isLoading, _) {
              if (!isLoading) return const SizedBox.shrink();
              return Positioned.fill(
                child: Container(
                  color: isDarkMode ? AppColors.grey111111 : AppColors.white,
                  child: Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
                ),
              );
            },
          ),
        ]
      ),
    );
  }

  Future<void> _loadAlerts(Map<String, dynamic> language) async {
    // Appel de la fonction propre dans JwApi
    final alerts = await JwApi.fetchAlerts(language['Symbol']);

    // Si la map ne contient pas 'IsRTL', isRtl vaudra false par défaut
    final mepsLanguage = MepsLanguages.fromJson(language);
    if (mepsLanguage == null) return;

    setState(() {
      _language = mepsLanguage.vernacularName ?? '';
      _languageSymbol = mepsLanguage.symbol;
      _isRtl = mepsLanguage.isRtl;
    });

    final String dirClass = _isRtl ? 'dir-rtl' : 'dir-ltr';
    final String dir = _isRtl ? 'rtl' : 'ltr';

    String encodedHtml = jsonEncode(convertAlertsToHtml(alerts, isRtl: _isRtl));

    await _controller!.evaluateJavascript("""
      document.body.classList.remove('dir-rtl', 'dir-ltr');
      document.body.classList.add('$dirClass');
      document.body.dir = '$dir';
      document.getElementById('article').innerHTML = $encodedHtml;
    """);
  }
}