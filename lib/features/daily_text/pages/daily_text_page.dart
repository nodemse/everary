import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/study/verse_tools.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/data/jwpub/verse_study_queries.dart';
import 'package:everary/shared/actions/dialog_audio_actions.dart';
import 'package:everary/shared/services/bars_scroll.dart';
import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/uri/uri_handler.dart';
import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/models/userdata/location.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/databases/userdata_undo_service.dart';
import 'package:everary/data/jwpub/bible_verse_queries.dart';
import 'package:everary/data/jwpub/jwpub_popup_content.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/daily_text/models/dated_text.dart';
import 'package:everary/features/daily_text/widgets/daily_text_controls_overlay.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/notes/utils/tag_filter.dart';
import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/confirm_dialog.dart';
import 'package:everary/shared/dialogs/download_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/publication_dialogs.dart';
import 'package:everary/shared/widgets/loading_widget.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/actions/note_webview_actions.dart';

class DailyTextPage extends StatefulWidget {
  final Publication publication;
  final DateTime? date;

  const DailyTextPage({super.key, required this.publication, this.date});

  @override
  DailyTextPageState createState() => DailyTextPageState();
}

class DailyTextPageState extends State<DailyTextPage> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Publication affichée (change quand on bascule de langue sans fermer la page).
  late Publication _publication = widget.publication;

  /* CONTROLLER */
  late WebviewPlusController _controller;

  final GlobalKey<LoadingWidgetState> loadingKey = GlobalKey<LoadingWidgetState>();
  final GlobalKey<DailyTextControlsOverlayState> controlsKey = GlobalKey<DailyTextControlsOverlayState>();

  final List<int> _pageHistory = []; // Historique des pages visitées
  int _currentPageHistory = 0;

  late BlockRangesController _blockRangesController;
  late NotesController _notesController;
  late TagsController _tagsController;

  bool _controllerReady = false;
  String? _lastInsetsPayload;
  Timer? _notesDebounce;
  Timer? _insetsTimer;
  Timer? _insetsTimer2;
  bool _isOpeningPublicationLink = false;

  /// Session « dialogue ouvert » du mode hors ligne (voir enterOnlineSession).
  bool _dialogSessionHeld = false;

  @override
  void initState() {
    super.initState();
    _blockRangesController = context.read<BlockRangesController>();
    _notesController = context.read<NotesController>();
    _tagsController = context.read<TagsController>();
    // Plus chargés au démarrage : demandés ici (idempotent, instantané s'ils sont déjà chargés).
    _notesController.loadNotes();
    _tagsController.loadTags();

    WidgetsBinding.instance.addObserver(this);
    WebViewSettingsService().keepSystemBars.addListener(_pushSystemInsets);
    GlobalKeyService.everaryAppKey.currentState?.globalFixedKeyboardHeight.addListener(_pushKeyboardInset);

    init();
  }

  @override
  void dispose() {
    if (_dialogSessionHeld) {
      _dialogSessionHeld = false;
      leaveOnlineSession();
    }
    WebViewSettingsService().keepSystemBars.removeListener(_pushSystemInsets);
    GlobalKeyService.everaryAppKey.currentState?.globalFixedKeyboardHeight.removeListener(_pushKeyboardInset);
    WidgetsBinding.instance.removeObserver(this);
    _notesDebounce?.cancel();
    _insetsTimer?.cancel();
    _insetsTimer2?.cancel();
    _notesController.removeListener(_updateNotesListener);
    _tagsController.removeListener(_updateTagsListener);
    
    super.dispose();
  }

  // Rotation / insets : voir DocumentPageState.didChangeMetrics (même correction)
  @override
  void didChangeMetrics() {
    if (!_controllerReady) return;
    _insetsTimer?.cancel();
    _insetsTimer2?.cancel();
    // 1) tout de suite, après le frame courant (les insets de la plateforme sont déjà à jour) : la sidebar suit
    //    l'app bar sans décalage visible ; 2) confirmation une fois la rotation terminée (envoi ignoré si rien n'a changé)
    WidgetsBinding.instance.addPostFrameCallback((_) => _pushSystemInsets());
    _insetsTimer2 = Timer(const Duration(milliseconds: 300), _pushSystemInsets);
  }

  // L'app est en `adjustNothing` : la WebView n'est jamais redimensionnée par le clavier et window.visualViewport ne
  // bouge pas. Flutter (qui connaît la hauteur du clavier) la transmet donc à la page, qui y cale la fenêtre ancrée
  // en bas, les fenêtres flottantes et le curseur de la note en cours de saisie.
  double _sentKeyboardInset = -1;
  Future<void> _pushKeyboardInset() async {
    if (!mounted || !_controllerReady) return;
    final double kb = GlobalKeyService.everaryAppKey.currentState?.globalFixedKeyboardHeight.value ?? 0.0;
    if ((kb - _sentKeyboardInset).abs() < 1) return;
    _sentKeyboardInset = kb;
    try {
      await _controller.evaluateJavascript('typeof setKeyboardInset === "function" && setKeyboardInset(${kb.round()});');
    } catch (_) {}
  }

  Future<void> _pushSystemInsets() async {
    if (!mounted || !_controllerReady) return;
    final Map<String, dynamic> insets = {
      'keepSystemBars': WebViewSettingsService().keepSystemBars.value,
      'topPadding': AppDimensions.getTopPadding(),
      'bottomPadding': AppDimensions.getBottomPadding(),
      'appBarHeight': kToolbarHeight,
      'bottomNavBarHeight': AppDimensions.bottomNavBarHeight() > 0 ? kBottomNavigationBarHeight - 1 : 0,
    };
    final String payload = jsonEncode(insets);
    if (payload == _lastInsetsPayload) return; // inchangé : rien à envoyer
    _lastInsetsPayload = payload;
    try {
      await _controller.evaluateJavascript('updateSystemInsets($payload);');
    } catch (e) {
      AppLogger.logger.w('updateSystemInsets a échoué : $e');
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    if (kDebugMode) {

      // Copier le fichier js et le html depuis les assets
      CopyAssets.copyWebAppFolder().then((value) {
        _controller.reload();
       printTime('Rechargement de la page terminée');
      });
    }
  }

  /// Bascule vers le texte du jour d'une autre langue dans la MÊME page (pas de fermeture / réouverture).
  Future<void> switchPublication(Publication publication, {DateTime? date}) async {
    await prepareDailyTextManager(publication, date);
    if (!mounted) return;
    setState(() => _publication = publication);
    WidgetsBinding.instance.addPostFrameCallback((_) => controlsKey.currentState?.changeTitle());
    await _controller.reload();
  }

  Future<void> init() async {
    controlsKey.currentState?.changeTitle();
  }

  String? _lastSentNotes;

  // Dans init ou onLoadStop, tu crées des fonctions pour pouvoir les retirer :
  void _updateNotesListener() {
    if (!mounted || !_controllerReady) return;
    _notesDebounce?.cancel();
    _notesDebounce = Timer(const Duration(milliseconds: 120), _sendNotesToWebView);
  }

  Future<void> _sendNotesToWebView() async {
    if (!mounted || !_controllerReady) return;
    final notes = _notesController.getNotesByItem(datedText: _publication.datedTextManager!.getCurrentDatedText()).map((note) => note.toMap()).toList();
    final jsonNotes = jsonEncode(notes);
    if (jsonNotes == _lastSentNotes) return;
    _lastSentNotes = jsonNotes;

    await _controller.evaluateJavascript("updateAllNotesUI($jsonNotes);");
  }

  void _updateTagsListener() {
    if (!mounted) return;
    final tags = _tagsController.tags.map((t) => t.toMap()).toList();
    final jsonTags = jsonEncode(tags);_controller.evaluateJavascript("updateTags($jsonTags);"
    );
  }

  Future<void> changePageAt(int index) async {
    if (index <= _publication.datedTextManager!.datedTexts.length - 1 && index >= 0) {
      _publication.datedTextManager!.selectedDatedTextId = index;
      controlsKey.currentState?.changeTitle();

      DatedText currentDatedText = _publication.datedTextManager!.getCurrentDatedText();
      await currentDatedText.changePageAt();
      controlsKey.currentState?.changePageAt(index);
    }
  }

  Map<String, dynamic> _getPageData(int index) {
    final dm = _publication.datedTextManager!;

    if (index < 0 || index >= dm.datedTexts.length) {
      return {'title': '', 'html': '', 'className': '', 'audiosMarkers': '', 'isBibleChapter': false, 'error': 'out_of_bounds'};
    }

    final datedText = dm.datedTexts[index];
    // Utiliser la publication du datedText (peut être différente si on a chargé plusieurs années)
    final pub = datedText.publication;

    // Vérifier si la publication est toujours téléchargée
    if (pub != _publication && !pub.isDownloadedNotifier.value) {
      // Publication supprimée ! Retourner une erreur pour que JS fasse le cleanup
      return {
        'title': '', 'html': '', 'className': '', 'audiosMarkers': '', 'isBibleChapter': false,
        'error': 'publication_deleted',
        'needsCleanup': true,
      };
    }

    String html = decodeBlobContent(datedText.content!, pub.hash!);

    String showRuby = '';
    if(datedText.hasPronunciationGuide) {
      final languageCode = pub.mepsLanguage.primaryIetfCode ?? '';
      if (languageCode == 'ja' && WebViewSettingsService().isFuriganaActive) {
        showRuby = 'showRuby';
      }
      else if (languageCode.contains('cmn') && WebViewSettingsService().isPinyinActive) {
        showRuby = 'showRuby';
      }
      else if (WebViewSettingsService().isYaleActive) {
        showRuby = 'showRuby';
      }
    }

    html = processImagesHtmlWithPublication(pub, html);

    final className = [
      'document',
      'jwac',
      'pub-${pub.symbol}',
      'docClass-${datedText.classType}',
      'docId-${datedText.mepsDocumentId}',
      'ms-${pub.mepsLanguage.script.internalName}',
      'ml-${pub.mepsLanguage.symbol}',
      'dir-${pub.mepsLanguage.isRtl ? 'rtl' : 'ltr'}',
      'layout-reading',
      'layout-sidebar',
      showRuby
    ].join(' ');

    // Le link de la base peut déjà contenir jwpub:// ou non
    final linkValue = datedText.link.startsWith('jwpub://')
        ? datedText.link
        : 'jwpub://${datedText.link}';

    return {
      'title': datedText.getTitle(),
      'html': html,
      'className': className,
      'audiosMarkers': [],
      'isBibleChapter': false,
      'link': linkValue,
      'linkTitle': pub.getShortTitle(), // Titre de la publication pour le lien (peut changer entre années)
    };
  }

  Future<void> _jumpToBlockId(int firstBlockId, int lastBlockId, {String? articleId}) async {
    articleId ??= 'page-center';
    await _controller.evaluateJavascript("jumpToBlockId('$articleId', $firstBlockId, $lastBlockId);");
  }

  Future<void> _jumpToPage(int page, {int? startBlockId, int? endBlockId, String? articleId}) async {
    articleId ??= 'page-center';
    if (page != _publication.datedTextManager!.selectedDatedTextId) {
      _pageHistory.add(_publication.datedTextManager!.selectedDatedTextId); // Ajouter la page actuelle à l'historique
      _currentPageHistory = page;

      _publication.datedTextManager!.selectedDatedTextId = page;
      await _controller.evaluateJavascript("jumpToPage($page, $startBlockId, $endBlockId, '$articleId');");

      controlsKey.currentState?.toggleControls(true);
    }
  }

  /// Relance la recherche des userdata (surlignages, notes) des dialogues ouverts (versets, extraits,
  /// commentaires, notes de bas de page...) : ce sont eux qui affichent d'autres documents que la page.
  Future<void> _refreshDialogsUserdata({bool rerenderBase = false}) async {
    await _controller.evaluateJavascript('refreshDialogsUserdata({rerenderBase: $rerenderBase});');
  }

  Future<void> _saveDialogsState() async {
    try {
      await _controller.evaluateJavascript('saveDialogsState();');
    } catch (_) {}
  }

  /// Retour d'une page poussée : notes + userdata des dialogues rechargés, dialogues redessinés à leur position.
  Future<void> _syncAfterNavigation() async {
    if (!mounted) return;
    _lastSentNotes = null;
    await _sendNotesToWebView();
    await _refreshDialogsUserdata(rerenderBase: true);
  }

  Future<bool> _canHandleBackPress() async {
    if (_pageHistory.isNotEmpty) {
      _currentPageHistory = _pageHistory.removeLast(); // Revenir à la dernière page dans l'historique
      await _controller.evaluateJavascript('jumpToPage($_currentPageHistory);');
      return false; // Ne pas quitter l'application
    }
    return true; // Quitter la vue si aucun historique
  }

  Future<bool> handleBackPress({bool fromPopScope = false}) async {
    if(await _controller.evaluateJavascript("closeAllWindowsAndCheck();")) {
      controlsKey.currentState?.setControlsBySave();
      return false;
    }
    else {
      if (await _canHandleBackPress()) {
        if(fromPopScope) {
          return true;
        }
        else {
          GlobalKeyService.mainPageKey.currentState!.handleBack(context);
          return false;
        }
      }
    }
    return false;
  }

  void _openFullScreenImageView(String path) {
    final filePath = path.replaceFirst('file:///', '');
    Multimedia? multimedia = Multimedia(filePath: filePath);
    showPage(FullScreenImagePage(
          publication: null,
          multimedias: [multimedia],
          multimedia: multimedia
      )
    );
  }

  Future<void> changeThemeCss(String css) async {
    await _controller.evaluateJavascript("setThemeCss(${jsonEncode(css)});");
  }

  Future<void> changeTheme(bool isDark) async {
    await _controller.evaluateJavascript("changeTheme($isDark);");
    preloadDocumentWebview(isDark: isDark); // voir DocumentPage.changeTheme
  }

  Future<void> changeStyleAndColorIndex(int styleIndex, colorIndex) async {
    await _controller.evaluateJavascript("changeStyleAndColorIndex($styleIndex, $colorIndex);");
  }

  Future<void> changeFontSize(double size) async {
    await _controller.evaluateJavascript("changeFontSize($size);");
  }

  Future<void> changeStrings(Map<String, String> strings) async {
    await _controller.evaluateJavascript("changeStrings(${jsonEncode(strings)});");
  }

  Future<void> changeHasBibles(bool hasBibles) async {
    await _controller.evaluateJavascript("updateHasBibles($hasBibles);");
  }

  Future<void> changeFullScreenMode(bool isFullScreen) async {
    await _controller.evaluateJavascript("changeFullScreenMode($isFullScreen);");
  }

  Future<void> changeHideHighlights(bool hide) async {
    await _controller.evaluateJavascript("changeHideHighlights($hide);");
  }

  Future<void> changeReadingMode(bool isReading) async {
    await _controller.evaluateJavascript("changeReadingMode($isReading);");
  }

  Future<void> changePreparingMode(bool isPreparing) async {
    await _controller.evaluateJavascript("changePreparingMode($isPreparing);");
  }

  Future<void> changePronunciationGuideMode(bool isPronunciationGuideActive) async {
    await _controller.evaluateJavascript("switchPronunciationGuideMode($isPronunciationGuideActive);");
  }

  Future<void> changePrimaryColor(Color lightColor, Color darkColor) async {
    final lightPrimaryColor = toHex(lightColor);
    final darkPrimaryColor = toHex(darkColor);

    await _controller.evaluateJavascript("changePrimaryColor($lightPrimaryColor, $darkPrimaryColor);");
  }

  /// Retire le focus du champ de texte et la sélection de la page : sinon les poignées de sélection (dessinées par
  /// Android au-dessus de tout) restent affichées par-dessus la page ouverte ensuite (vidéo, image...).
  Future<void> releaseTextSelection() async {
    try {
      await _controller.evaluateJavascript("(function(){try{var a=document.activeElement;if(a&&a!==document.body&&a.blur)a.blur();var s=window.getSelection&&window.getSelection();if(s)s.removeAllRanges();}catch(e){}})();");
    } catch (_) {}
  }

  Future<void> toggleAudioPlayer(bool visible) async {
    await _controller.evaluateJavascript("toggleAudioPlayer($visible);");
    updateBottomBar();
  }

  Future<void> toggleNoteWidget(bool visible) async {
    await _controller.evaluateJavascript("toggleNoteWidget($visible);");
    updateBottomBar();
  }

  Future<void> updateBottomBar() async {
    controlsKey.currentState?.refreshWidget();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
        isWebview: true,
        backgroundColor: EveraryThemes.pageBackground(context, Theme.of(context).brightness == Brightness.dark ? AppColors.grey121212 : AppColors.white),
        body: Stack(
            children: [
              Padding(
                padding: isMobile() ? EdgeInsets.zero : EdgeInsets.only(top: kNavigationBarWidth),
                child: NoSmoothWheel(child: WebviewWidget(
                  key: ValueKey('daily${widget.date}'),
                  webViewEnvironment: webViewEnvironment,
                  initialSettings: getDocumentWebviewSettings(),
                  contextMenuItems: getContextMenu(),
                  initialFile: WebViewSettingsService().getDocumentViewFilePath(),
                  initialCss: getDocumentWebviewCss(context),
                  onWebViewCreated: (controller) async {
                    _controller = controller;
                    _controllerReady = true;
                    _notesController.removeListener(_updateNotesListener);
                    _notesController.addListener(_updateNotesListener);
                    _tagsController.addListener(_updateTagsListener);
                    registerWebViewJavaScriptChannel(controller);
                  },
                  onReceivedError: (controller, request, error, description) {
                      AppLogger.logger.e('WebView (daily text) error: $error on $request, description: $description');
                  },
                  onNavigationRequest: (controller, uri) async {
                    String url = uri.toString();
                    if(url.startsWith('jwpub://') || url.startsWith('webpubdl://')) {
                      return false;
                    }
                    else if (uri.host == 'www.jw.org' && uri.path == '/finder') {
                        JwOrgUri jwOrgUri = JwOrgUri.parse(uri.toString());
                        if(jwOrgUri.isPublication) {
                          Publication? publication = await CatalogDatabase().searchPub(jwOrgUri.pub!, jwOrgUri.issue!, jwOrgUri.wtlocale);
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
                
                          Media? media = await MediatorDatabase().getMediaItemFromLank(jwOrgUri.lank!, jwOrgUri.wtlocale.isEmpty ? _publication.mepsLanguage.symbol : jwOrgUri.wtlocale);
                                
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
                          int langId = MepsLanguages.fromSymbol(jwOrgUri.wtlocale)?.languageId ?? EverarySettings().libraryLanguage.value.languageId;
                          showDocumentPage(context, jwOrgUri.docid!, langId);
                        }
                        else {
                          controlsKey.currentState?.toggleControls(true);
                
                          if(await hasInternetConnection(context: context)) {
                            // ouvrir le lien dans le navigateur externe
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        }
                      }
                      // On vérifie que c'est bien un lien vers le web et qu'on a une connexion internet
                      else if(url.startsWith('https://')) {
                        controlsKey.currentState?.toggleControls(true);
                
                        // Permet la navigation pour tous les autres liens
                        if(await hasInternetConnection(context: context)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                        return false;
                      }
                      else if(url.endsWith('.html') || url.endsWith('.css') || url.endsWith('.js') || url.endsWith('.png') || url.endsWith('.jpg') || url.endsWith('.jpeg') || url.endsWith('.gif') || url.endsWith('.webp') || url.endsWith('.svg') || url.endsWith('.mp3') || url.endsWith('.mp4') || url.endsWith('.woff2') || url.endsWith('.woff') || url.endsWith('.ttf') || url.endsWith('.otf')) {
                        return true;
                      }
                      return false;
                  },
                  onDOMContentLoaded: (controller, url) async {
                    final webViewData = WebViewSettingsService();
        
                    // États de visibilité depuis tes services/clés
                    final publication = _publication;
                    final firstIndex = _publication.datedTextManager!.selectedDatedTextId;
                    final maxIndex = _publication.datedTextManager!.datedTexts.length - 1;

                    final firstPageData = _getPageData(firstIndex);

                    final audioVisible = GlobalKeyService.mainPageKey.currentState?.audioWidgetVisible.value ?? false;
                    final noteVisible = GlobalKeyService.mainPageKey.currentState?.noteWidgetVisible.value ?? false;
                    final isFullscreenMode = isDesktop() ? false : webViewData.isFullScreenMode;

                    final double topPadding = AppDimensions.getTopPadding();
                    final double bottomPadding = AppDimensions.getBottomPadding();

                    // Vérifier si les années adjacentes existent (même si non téléchargées)
                    // Si elles existent mais ne sont pas téléchargées, on proposera le téléchargement
                    final dm = publication.datedTextManager!;
                    final nextPubCheck = await dm.getNextYearPublication(downloadedOnly: false);
                    final prevPubCheck = await dm.getPreviousYearPublication(downloadedOnly: false);
                    final hasNextYear = nextPubCheck != null;
                    final hasPreviousYear = prevPubCheck != null;

                    final map = {
                      // Configuration Thème & UI
                      'isDark': webViewData.theme == 'cc-theme--dark',
                      'newDesign': EverarySettings().isNewDesign,
            'progressiveBars': true,
            'keepSystemBars': WebViewSettingsService().keepSystemBars.value,
            'themeCss': EveraryThemes.webCss(),
            'firstDialogDocked': EverarySettings().firstDialogDocked,
                      'fontSize': webViewData.fontSize,
                      'isRtl': publication.mepsLanguage.isRtl,
                      'lightPrimaryColor': toHex(EverarySettings().lightPrimaryColor),
                      'darkPrimaryColor': toHex(EverarySettings().darkPrimaryColor),
                      'isDesktop': isDesktop(),
                      'platform': getCurrentPlatform(),

                      // Modes
                      'isFullscreenMode': isFullscreenMode,
                      'isReadingMode': webViewData.isReadingMode,
            'hideHighlights': webViewData.hideHighlights,
                      'isBlockingHorizontallyMode': webViewData.isBlockingHorizontallyMode,
                      'isDebugMode': kDebugMode,

                      // Visibilité Widgets
                      'audioPlayerVisible': audioVisible,
                      'noteWidgetVisible': noteVisible,

                      // Dimensions
                      'topPadding': topPadding,
                      'bottomPadding': bottomPadding,
                      'appBarHeight': kToolbarHeight,
                      'bottomNavBarHeight': AppDimensions.bottomNavBarHeight() > 0 ? kBottomNavigationBarHeight - 1 : 0,
                      'audioPlayerHeight': kAudioWidgetHeight,
                      'noteWidgetHeight': kNoteHeight,

                      // Navigation & Contenu
                      'currentIndex': firstIndex,
                      'maxIndex': maxIndex,
                      'currentStyleIndex': webViewData.styleIndex,
                      'colorIndex': webViewData.colorIndex,
                      'strings': webViewData.getWebViewStrings(),
                      'hasBibles': webViewData.hasBibles,
                      'bible': await buildNoteBibleConfig(), // livres de la Bible pour l'autocomplétion des versets des notes
                      'publicationPath': publication.path ?? '',
                      'shortTitle': publication.getShortTitle(),

                      // Navigation entre années (texte du jour)
                      'hasNextYear': hasNextYear,
                      'hasPreviousYear': hasPreviousYear,
                      'currentYear': dm.currentYear,

                      'firstPageData': firstPageData,
                    };

                    // 3. Injection directe en une seule transaction
                    final jsonConfigs = jsonEncode(map);
                    await controller.evaluateJavascript("initFromFlutter($jsonConfigs);");

                    // Resynchronise les marges RÉELLES juste après l'init (voir DocumentPage).
                    WidgetsBinding.instance.addPostFrameCallback((_) => _pushSystemInsets());
                    Future.delayed(const Duration(milliseconds: 350), _pushSystemInsets);

                    // Spinner retiré par le handler 'onFirstPageReady' ; filet de sécurité après 5 s.
                    Future.delayed(const Duration(seconds: 5), () {
                      if (mounted) loadingKey.currentState?.loadingFinish();
                    });
                  },
                )),
              ),  

            LoadingWidget(key: loadingKey),

            DailyTextControlsOverlay(key: controlsKey,
                publication: _publication,
                handleBackPress: handleBackPress,
                jumpToPage: _jumpToPage,
                switchPublication: switchPublication
            ),
          ]
        )
    );
  }

  void registerWebViewJavaScriptChannel(WebviewPlusController controller) {
    controlsKey.currentState?.initWebviewPlusController(controller);
    registerNoteImageHandlers(controller); // images des notes (getNoteImage / saveNoteImage / pickNoteImage)

    // Mode hors ligne : un dialogue ouvert (extrait, verset…) a le droit à toutes ses requêtes
    controller.addJavaScriptHandler(
      handlerName: 'dialogSession',
      callback: (args) {
        final bool open = args.isNotEmpty && args[0] == true;
        if (open && !_dialogSessionHeld) {
          _dialogSessionHeld = true;
          enterOnlineSession();
        } else if (!open && _dialogSessionHeld) {
          _dialogSessionHeld = false;
          leaveOnlineSession();
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'showFullscreenDialog',
      callback: (args) {
        bool isMaximized = args[0] as bool;
        controlsKey.currentState?.toggleMaximized(isMaximized);
      }
    );

    controller.addJavaScriptHandler(
      handlerName: 'showConfirmationDialog',
      callback: (args) async {
        final Map<String, dynamic> params = args.isNotEmpty ? args[0] : {};
        final String title = params['title'] ?? 'Confirmation';
        final String message = params['message'] ?? 'Êtes-vous sûr ?';

        bool result = false;

        await showConfirmDialog(
          context,
          title: title,
          content: message,
          onConfirm: () {
            result = true;
          },
        );

        return result;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getPage',
      callback: (args) {
        return _getPageData(args[0] as int);
      },
    );

    // Handler pour nettoyer les publications supprimées et obtenir le nouvel état
    controller.addJavaScriptHandler(
      handlerName: 'cleanupAndGetState',
      callback: (args) async {
        final dm = _publication.datedTextManager!;
        final cleaned = dm.cleanupDeletedPublications();

        // Recalculer les années adjacentes
        final nextPub = await dm.getNextYearPublication(downloadedOnly: false);
        final prevPub = await dm.getPreviousYearPublication(downloadedOnly: false);

        return {
          'cleaned': cleaned,
          'newMaxIndex': dm.datedTexts.length - 1,
          'newCurrentIndex': dm.selectedDatedTextId,
          'hasNextYear': nextPub != null,
          'hasPreviousYear': prevPub != null,
        };
      },
    );

    // Le JS prévient quand la 1re page est réellement affichée
    controller.addJavaScriptHandler(
      handlerName: 'onFirstPageReady',
      callback: (args) {
        loadingKey.currentState?.loadingFinish();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'changePageAt',
      callback: (args) async {
        await changePageAt(args[0] as int);
      },
    );

    // Handler pour vérifier si on peut naviguer vers l'année suivante ou précédente
    controller.addJavaScriptHandler(
      handlerName: 'checkAdjacentYear',
      callback: (args) async {
        final direction = args[0] as String; // 'next' ou 'previous'
        final dm = _publication.datedTextManager!;

        if (direction == 'next') {
          final nextPub = await dm.getNextYearPublication(downloadedOnly: false);
          final isDownloaded = nextPub?.isDownloadedNotifier.value ?? false;
          return {
            'exists': nextPub != null,
            'downloaded': isDownloaded,
            'year': dm.currentYear + 1,
          };
        } else {
          final prevPub = await dm.getPreviousYearPublication(downloadedOnly: false);
          final isDownloaded = prevPub?.isDownloadedNotifier.value ?? false;
          return {
            'exists': prevPub != null,
            'downloaded': isDownloaded,
            'year': dm.currentYear - 1,
          };
        }
      },
    );

    // Handler pour charger les textes de l'année adjacente (ajoute à la suite sans changer de page)
    controller.addJavaScriptHandler(
      handlerName: 'loadAdjacentYearTexts',
      callback: (args) async {
        final direction = args[0] as String; // 'next' ou 'previous'
        final dm = _publication.datedTextManager!;

        // Nettoyer les textes des publications supprimées avant toute navigation
        final cleaned = dm.cleanupDeletedPublications();

        bool success = false;
        int newMaxIndex = dm.datedTexts.length - 1;
        int newCurrentIndex = dm.selectedDatedTextId;

        if (direction == 'next') {
          // Vérifier si téléchargé
          final nextPub = await dm.getNextYearPublication(downloadedOnly: false);
        
          if (nextPub == null) {
            return {'success': false, 'reason': 'not_found'};
          }

          if (!nextPub.isDownloadedNotifier.value) {
            // Proposer le téléchargement (sans ouvrir après - on continue la navigation)
            if (mounted) {
              await showDownloadPublicationDialog(context, nextPub, openOnSuccess: false);
            }
            // Revérifier après le dialog
            if (!nextPub.isDownloadedNotifier.value) {
              return {'success': false, 'reason': 'not_downloaded'};
            }
          }

          // Charger les textes de l'année suivante
          success = await dm.loadNextYearTexts();
          if (success) {
            newMaxIndex = dm.datedTexts.length - 1;
          }
        } else {
          // Vérifier si téléchargé
          final prevPub = await dm.getPreviousYearPublication(downloadedOnly: false);
          if (prevPub == null) {
            return {'success': false, 'reason': 'not_found'};
          }

          if (!prevPub.isDownloadedNotifier.value) {
            // Proposer le téléchargement (sans ouvrir après - on continue la navigation)
            if (mounted) {
              await showDownloadPublicationDialog(context, prevPub, openOnSuccess: false);
            }
            // Revérifier après le dialog
            if (!prevPub.isDownloadedNotifier.value) {
              return {'success': false, 'reason': 'not_downloaded'};
            }
          }

          // Charger les textes de l'année précédente
          success = await dm.loadPreviousYearTexts();
          if (success) {
            newMaxIndex = dm.datedTexts.length - 1;
            newCurrentIndex = dm.selectedDatedTextId; // Ajusté par loadPreviousYearTexts
          }
        }

        // Recalculer si les années adjacentes existent après le chargement
        final newNextPub = await dm.getNextYearPublication(downloadedOnly: false);
        final newPrevPub = await dm.getPreviousYearPublication(downloadedOnly: false);

        // Si un nettoyage a eu lieu, mettre à jour les indices
        if (cleaned) {
          newMaxIndex = dm.datedTexts.length - 1;
          newCurrentIndex = dm.selectedDatedTextId;
        }

        return {
          'success': success,
          'newMaxIndex': newMaxIndex,
          'newCurrentIndex': newCurrentIndex,
          'hasNextYear': newNextPub != null,
          'hasPreviousYear': newPrevPub != null,
          'cleaned': cleaned, // Indique si un nettoyage a eu lieu
        };
      },
    );

    // Position des barres pendant le scroll (voir BarsScroll) : 1 = visibles, 0 = masquées
    controller.addJavaScriptHandler(
      handlerName: 'onBarsProgress',
      callback: (args) {
        BarsScroll.instance.onJsProgress(
          (args[0] as num).toDouble(),
          args[1] == true,
          topTravel: args.length > 2 ? (args[2] as num?)?.toDouble() : null,
          bottomTravel: args.length > 3 ? (args[3] as num?)?.toDouble() : null,
          onShow: () => controlsKey.currentState?.toggleOnScroll(true),
          onHidden: () => controlsKey.currentState?.toggleOnScroll(false),
        );
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'onScroll',
      callback: (args) {
        if (args[1] == "down") {
          controlsKey.currentState?.toggleOnScroll(false);
        }
        else if (args[1] == "up") {
          controlsKey.currentState?.toggleOnScroll(true);
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getFilteredTags',
      callback: (args) {
        String query = args[0] as String;

        List<dynamic> dynamicTags = args[1] as List<dynamic>;
        List<int> tagsId = dynamicTags.whereType<int>().cast<int>().toList();
        return getFilteredTags(query, tagsId).map((t) => t.toMap()).toList();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getUserdata',
      callback: (args) async {
        int index = args[0];
        DatedText datedText = _publication.datedTextManager!.getDatedTextAt(index);
        await datedText.loadUserdata();

        return {
          'blockRanges': _blockRangesController.getBlockRangesByDocument(datedText: datedText).map((blockRange) => blockRange.toMap()).toList(),
          'notes': _notesController.getNotesByItem(datedText: datedText).map((note) => note.toMap()).toList(),
          'tags': _tagsController.tags.map((tag) => tag.toMap()).toList(),
          'inputFields': [],
          'bookmarks': _publication.datedTextManager!.getCurrentDatedText().bookmarks,
        };
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addBlockRanges',
      callback: (args) {
        String guid = args[0];
        int styleIndex = args[1];
        int colorIndex = args[2];
        List<dynamic> blockRangeParagraphs = args[3];
        // args[4] : localisation cible quand le surlignage est fait dans un dialog (extrait, verset...)
        final Location? target = args.length > 4 ? locationFromJs(args[4]) : null;

        _blockRangesController.addBlockRanges(guid, styleIndex, colorIndex, blockRangeParagraphs,
            datedText: target == null ? _publication.datedTextManager!.getCurrentDatedText() : null,
            location: target);
      },
    );

    // Quand on clique supprime le highlight
    controller.addJavaScriptHandler(
        handlerName: 'removeBlockRange',
        callback: (args) async {
          DatedText datedText = _publication.datedTextManager!.getCurrentDatedText();
          String userMarkGuid = args[0]['UserMarkGuid'];
          String? newUserMarkGuid = args[0]['NewUserMarkGuid'];
          bool showAlertDialog = args[0]['ShowAlertDialog'];
          final bool inDialog = locationFromJs(args[0]['Location']) != null;

          await _blockRangesController.removeBlockRange(userMarkGuid);

          // Toutes les notes associées à ce surlignage (il peut y en avoir plusieurs)
          // Dans un dialog, le surlignage n'appartient pas au texte du jour ouvert : on filtre uniquement sur le guid.
          final linkedNotes = (inDialog ? _notesController.notes : _notesController.getNotesByItem(datedText: datedText)).where((n) => n.userMarkGuid == userMarkGuid).toList();

          if (linkedNotes.isNotEmpty) {
            if (showAlertDialog) {
              final String title = i18n().action_delete;
              final String message = linkedNotes.length == 1
                  ? 'Voulez-vous supprimer la note "${linkedNotes.first.title}" associé à votre surlignage ?'
                  : 'Voulez-vous supprimer les ${linkedNotes.length} notes associées à votre surlignage ?';

              // Affiche un dialog Flutter et retourne la réponse
              final bool? confirmed = await showAppDialog(
                  context: context,
                  titleText: title,
                  contentText: message,
                  buttonAxisAlignment: MainAxisAlignment.end,
                  buttons: [
                    AppDialogButton(
                        label: i18n().action_no,
                        closeDialog: false,
                        onPressed: (buildContext) async {
                          Navigator.of(buildContext).pop(false);
                        }
                    ),
                    AppDialogButton(
                        label: i18n().action_yes,
                        closeDialog: false,
                        onPressed: (buildContext) async {
                          Navigator.of(buildContext).pop(true);
                        }
                    ),
                  ]
              );

              for (final note in linkedNotes) {
                if (confirmed == true) {
                  controller.evaluateJavascript('removeNote("${note.guid}", false)');
                  _notesController.removeNote(note.guid);
                }
                else {
                  controller.evaluateJavascript('repositionNote(null, "${note.guid}")');
                }
              }
            }
            else if (newUserMarkGuid != null) {
              final blockRange = _blockRangesController.getBlockRangesByDocument(datedText: datedText).firstWhereOrNull((h) => h.userMarkGuid == userMarkGuid);
              if (blockRange != null) {
                for (final note in linkedNotes) {
                  _notesController.changeNoteUserMark(note.guid, newUserMarkGuid, blockRange.styleIndex, blockRange.colorIndex);
                }
              }
            }
          }
        }
    );

    // ── ANNULER (Ctrl+Z) : handlers appelés par DocumentView.js ──
    controller.addJavaScriptHandler(
      handlerName: 'getBlockRangeSnapshots',
      callback: (args) {
        final datedText = _publication.datedTextManager!.getCurrentDatedText();
        final List<dynamic>? wanted = args.isNotEmpty ? args[0] as List<dynamic>? : null;
        final Location? target = args.length > 1 ? locationFromJs(args[1]) : null;
        final snapshots = <String, Map<String, dynamic>>{};
        final candidates = target != null
            ? _blockRangesController.getBlockRangesByLocation(target)
            : _blockRangesController.getBlockRangesByDocument(datedText: datedText);
        for (final b in candidates) {
          if (wanted != null && !wanted.contains(b.userMarkGuid)) continue;
          final s = snapshots.putIfAbsent(b.userMarkGuid, () => {
                'UserMarkGuid': b.userMarkGuid,
                'StyleIndex': b.styleIndex,
                'ColorIndex': b.colorIndex,
                'Ranges': <Map<String, dynamic>>[],
              });
          (s['Ranges'] as List).add({'BlockType': b.blockType, 'Identifier': b.identifier, 'StartToken': b.startToken, 'EndToken': b.endToken});
        }
        return snapshots.values.toList();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'restoreBlockRange',
      callback: (args) async {
        final s = Map<String, dynamic>.from(args[0]);
        final guid = s['UserMarkGuid'] as String;
        if (_blockRangesController.blockRanges.any((b) => b.userMarkGuid == guid)) return false;
        final Location? target = locationFromJs(s['Location']);
        await _blockRangesController.addBlockRanges(
          guid, s['StyleIndex'], s['ColorIndex'], List<dynamic>.from(s['Ranges']),
          datedText: target == null ? _publication.datedTextManager!.getCurrentDatedText() : null,
          location: target,
        );
        return true;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getNoteSnapshots',
      callback: (args) async => await UserdataUndoService.snapshotNotes(List<String>.from(args[0])),
    );

    controller.addJavaScriptHandler(
      handlerName: 'restoreNote',
      callback: (args) async {
        final note = await _notesController.restoreNote(Map<String, dynamic>.from(args[0]));
        return note?.toMap();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'undoStateChanged',
      callback: (args) {
        controlsKey.currentState?.setCanUndo(args[0]['canUndo'] == true);
      },
    );

    // On change le color index d'un highlight
    controller.addJavaScriptHandler(
        handlerName: 'changeBlockRangeStyle',
        callback: (args) {
          String userMarkGuid = args[0]['UserMarkGuid'];
          int styleIndex = args[0]['StyleIndex'];
          int colorIndex = args[0]['ColorIndex'];

          _blockRangesController.changeBlockRangeStyle(userMarkGuid, styleIndex, colorIndex);
        }
    );

    controller.addJavaScriptHandler(
      handlerName: 'getNoteByGuid',
      callback: (args) {
        String guid = args[0] as String;
        Note? note = _notesController.getNoteByGuid(guid);

        return {
          'DialogTitle': i18n().label_note,
          'Title': note == null ? '' : note.title,
          'Content': note == null ? '' : note.content,
          'TagsId': note == null ? [] : note.tagsId.join(','),
          'ColorIndex': note == null ? 0 : note.colorIndex,
        };
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addNote',
      callback: (args) async {
        String guid = Uuid().v4();
        String title = args[0]['Title'];
        String? userMarkGuid = args[0]['UserMarkGuid'];
        int blockType = args[0]['BlockType'];
        int blockIdentifier = args[0]['BlockIdentifier'];
        int colorIndex = args[0]['ColorIndex'];
        final Location? target = locationFromJs(args[0]['Location']);

        Note note = await _notesController.addNoteWithGuid(
            guid,
            title,
            userMarkGuid,
            blockType,
            blockIdentifier,
            0,
            colorIndex,
            datedText: target == null ? _publication.datedTextManager!.getCurrentDatedText() : null,
            location: target,
        );

        return note.toMap();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'removeNote',
      callback: (args) async {
        String guid = args[0]['Guid'];

        await _notesController.removeNote(guid);
      },
    );

    // Note ouverte en plein écran : à la fermeture / réduction, la note affichée ici est réactualisée
    controller.addJavaScriptHandler(
      handlerName: 'openNoteFullScreen',
      callback: (args) async {
        final Note? note = _notesController.getNoteByGuid(args[0]['Guid'] as String);
        if (note == null) return;
        await showPage(NotePage(note: note));
        if (!mounted) return;
        _lastSentNotes = null;
        await _sendNotesToWebView();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openNoteMenu',
      callback: (args) async {
        final String guid = args[0]['Guid'];
        Note? note = _notesController.getNoteByGuid(guid);
        final double dx = (args[0]['x'] as num).toDouble();
        final double dy = (args[0]['y'] as num).toDouble();

        if(note == null) return null;

        // Définir l'emplacement où afficher le menu basé sur le clic JS
        final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
        final RelativeRect position = RelativeRect.fromRect(
          Rect.fromLTWH(dx, dy, 0, 0),
          Offset.zero & overlay.size,
        );

        // null tant qu'aucun choix n'est fait : menu fermé sans rien changer => le JS ne recharge rien
        Map<String, dynamic>? resultToReturn;
        final int originalColorIndex = note.colorIndex;

        await showMenu<String>(
          context: context,
          useRootNavigator: true,
          position: position,
          items: [
            // 0. Option Modifier : passe la carte de la note en mode édition (barre d'outils riche, catégories)
            // Style compact Fluent (appPopupMenuItem) : le menu se ferme tout seul après onTap.
            appPopupMenuItem<String>(
              value: 'edit',
              icon: JwIcons.pencil,
              title: 'Modifier', // TODO : remplacer par la clé i18n « modifier » de l'app
              onTap: () {
                resultToReturn = {'Edit': true, 'Guid': guid};
              },
            ),

            // Ouvrir la note en plein écran (NotePage)
            appPopupMenuItem<String>(
              value: 'fullscreen',
              icon: JwIcons.arrows_outward,
              title: 'Ouvrir la note en plein écran', // fr uniquement (pas de clé i18n)
              onTap: () {
                resultToReturn = {'OpenFull': true, 'Guid': guid};
              },
            ),

            // 1. Option Supprimer
            appPopupMenuItem<String>(
              value: 'delete',
              icon: JwIcons.trash,
              title: i18n().action_delete,
              onTap: () {
                // On vide le guid
                note.guid = '';

                // On prépare l'objet map mis à jour à renvoyer au handler JS
                resultToReturn = note.toMap();

                note.guid = guid;
              },
            ),

            // 2. Option Changer la couleur avec un peu d'espace (padding)
            AppPopupMenuItem<String>(
              enabled: false, // Empêche de fermer le menu au clic
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), // 8 en haut : décolle la grille de « Supprimer »
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Grille des 9 couleurs disposées proprement
                  SizedBox(
                    width: 180, // Limite la largeur pour forcer un retour à la ligne
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(9, (index) {
                        return GestureDetector(
                          onTap: () {
                            // Même couleur que l'actuelle : on ferme simplement le menu, sans rien renvoyer
                            if (index != originalColorIndex) {
                              setState(() {
                                note.colorIndex = index;
                              });
                              resultToReturn = note.toMap();
                            }
                            Navigator.of(context, rootNavigator: true).pop(); // Ferme proprement le menu root
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: note.getIndicatorColor(context, colorId: index),
                              border: Border.all(
                                color: note.colorIndex == index ? Colors.white : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        return resultToReturn;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'updateNote',
      callback: (args) {
        String guid = args[0]['Guid'];
        String title = args[0]['Title'];
        String content = args[0]['Content'];

        _notesController.updateNote(guid, title, content);
      },
    );

    controller.addJavaScriptHandler(
        handlerName: 'changeNoteColor',
        callback: (args) {
          String guid = args[0]['Guid'];
          int styleIndex = args[0]['StyleIndex'];
          int colorIndex = args[0]['ColorIndex'];

          _notesController.changeNoteColor(guid, styleIndex, colorIndex);
        }
    );

    controller.addJavaScriptHandler(
      handlerName: 'addTagIdToNote',
      callback: (args) {
        String guid = args[0]['Guid'];
        int tagId = args[0]['TagId'];

        _notesController.addTagIdToNote(guid, tagId);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'removeTagIdFromNote',
      callback: (args) {
        String guid = args[0]['Guid'];
        int tagId = args[0]['TagId'];

        _notesController.removeTagIdFromNote(guid, tagId);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openTagPage',
      callback: (args) {
        int tagId = args[0]['TagId'];
        Tag tag = _tagsController.tags.firstWhere((tag) => tag.id == tagId);
        showPage(TagPage(tag: tag));
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addTag',
      callback: (args) async {
        String tagName = args[0]['Name'];
        Tag tag = await _tagsController.addTag(tagName);
        return {
          'Tag': tag.toMap()
        };
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'onImageClick',
      callback: (args) {
        _openFullScreenImageView(args[0]); // Gérer l'affichage de l'image
      }
    );

    controller.addJavaScriptHandler(
      handlerName: 'collect',
      callback: (args) async {
        final values = Map<String, dynamic>.from(args[0] as Map);
        await addToCollection(context, {
          'kind': 'text',
          'title': widget.publication.getTitle(),
          'text': '${values['snippet']}'.trim(),
        });
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'everaryVerseTools',
      callback: (args) => showVerseTools(context, Map<String, dynamic>.from(args[0] as Map)),
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchVerseStudy',
      callback: (args) => fetchVerseStudy(context, Map<String, dynamic>.from(args[0] as Map)),
    );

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

        return await fetchVerses(payload, _publication);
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

    controller.addJavaScriptHandler(
      handlerName: 'fetchExtractPublication',
      callback: (args) async {
        final href = args[0];
        final infoPublication = args[1];

        Publication? publication;
        int? mepsDocumentId;

        if (infoPublication != null) {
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
            mepsLanguageId,
          );
        }

        final bool previewOnly = args.length > 2 ? (args[2] == true) : false;

        Map<String, dynamic>? extractPublication = await fetchExtractPublication(
          context,
          'daily',
          _publication,
          publication,
          mepsDocumentId,
          href,
          (page, startBlockId, endBlockId, articleId) => _jumpToPage(
            page,
            startBlockId: startBlockId,
            endBlockId: endBlockId,
            articleId: articleId,
          ),
          (firstBlockId, lastBlockId, {articleId}) => _jumpToBlockId(
            firstBlockId,
            lastBlockId,
            articleId: articleId,
          ),
          previewOnly: previewOnly,
          inDialog: infoPublication != null,
          dialogMepsLanguageId: infoPublication == null
              ? null
              : int.tryParse('${infoPublication['mepsLanguageId']}'),
          onBeforeOpenPage: _saveDialogsState,
          onAfterOpenPage: _syncAfterNavigation,
        );

        return extractPublication;
      },
    );

    // Lien vers une publication sans extrait à afficher (page entière) : on propose d'ouvrir la publication à la bonne page.
    // Non téléchargée : même comportement que pour un lien vers une publication non téléchargée (showDocumentDialog).
    // Si le document appartient à la publication courante (texte du jour), on navigue directement dessus.
    controller.addJavaScriptHandler(
      handlerName: 'openPublicationLink',
      callback: (args) async {
        if (_isOpeningPublicationLink) return;
        _isOpeningPublicationLink = true;

        try {
          final String? link = args.isNotEmpty ? args[0]?.toString() : null;
          final infoPublication = args.length > 1 ? args[1] : null;
          if (infoPublication == null) return;

          int? toInt(dynamic v) => v == null ? null : (v is int ? v : int.tryParse(v.toString()));

          final String keySymbol = infoPublication['keySymbol'].toString();
          final int issueTag = toInt(infoPublication['issueTagNumber']) ?? 0;
          final int? mepsLanguageId = toInt(infoPublication['mepsLanguageId']);
          int? mepsDocumentId = toInt(infoPublication['mepsDocumentId']);
          if (mepsLanguageId == null) return;

          int? startParagraph;
          int? endParagraph;

          // Découpage du lien (ex: jwpub://p/E:43000023/55-55)
          // Gère aussi les liens avec double préfixe (jwpub://jwpub://...)
          if (link != null && link.isNotEmpty) {
            String cleanLink = link;
            while (cleanLink.startsWith('jwpub://')) {
              cleanLink = cleanLink.substring(8); // longueur de 'jwpub://'
            }
            List<String> parts = cleanLink.split('/');

            // Priorité au mepsDocumentId présent dans le lien
            if (parts.length > 1 && parts[1].contains(':')) {
              mepsDocumentId = int.tryParse(parts[1].split(':')[1]) ?? mepsDocumentId;
            }

            if (parts.length > 2) {
              String lastPart = parts.last.split(':')[0]; // Ignore tout après ":"

              if (lastPart.contains('-')) {
                List<String> paragraphParts = lastPart.split('-');
                startParagraph = int.tryParse(paragraphParts[0]);
                endParagraph = int.tryParse(paragraphParts[1]);
              } else if (RegExp(r'^\d+$').hasMatch(lastPart)) {
                startParagraph = int.tryParse(lastPart);
                endParagraph = startParagraph;
              }
            }
          }

          // Vérifie si le document appartient à la publication courante (texte du jour)
          // Si oui, navigue directement dessus au lieu d'ouvrir une nouvelle page
          if (mepsDocumentId != null && _publication.datedTextManager != null) {
            final int pageIndex = _publication.datedTextManager!.getIndexFromMepsDocumentId(mepsDocumentId);
            if (pageIndex >= 0) {
              // Le document est dans la publication courante : navigation interne
              await _jumpToPage(pageIndex, startBlockId: startParagraph, endBlockId: endParagraph);
              return;
            }
          }

          final Publication? publication = PublicationRepository().getByCompositeKeyForDownloadWithMepsLanguageId(
            keySymbol,
            issueTag,
            mepsLanguageId,
          );

          if (publication != null && publication.isDownloadedNotifier.value && mepsDocumentId != null) {
            await _saveDialogsState();
            await showDocumentPage(
              context,
              mepsDocumentId,
              mepsLanguageId,
              startParagraphId: startParagraph,
              endParagraphId: endParagraph,
              launchInWeb: false,
              // Titre de l'article en haut, nom de la publication en sous-titre
              // NB: Dans le JSON, titleText = titre de l'article, subtitleText = nom de la pub
              title: infoPublication['titleText']?.toString(),
              subtitle: infoPublication['subtitleText']?.toString(),
            );
            await _syncAfterNavigation();
          } else {
            showDocumentDialog(
              context,
              keySymbol.toLowerCase(),
              mepsDocumentId?.toString(),
              null,
              issueTag == 0 ? null : issueTag.toString(),
              publication?.mepsLanguage.symbol ?? _publication.mepsLanguage.symbol,
              null,
            );
          }
        } finally {
          await Future.delayed(const Duration(milliseconds: 300));
          if (mounted) {
            _isOpeningPublicationLink = false;
          }
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchCommentaries',
      callback: (args) async {
        Map<String, dynamic>? versesCommentaries = await fetchCommentaries(context, _publication, args[0], _jumpToPage, _jumpToBlockId);
        return versesCommentaries;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchFootnote',
      callback: (args) async {
        Map<String, dynamic> footnote = await fetchFootnote(context, _publication, args[0]);
        return footnote;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchVersesReference',
      callback: (args) async {
        Map<String, dynamic> versesReference = await fetchVersesReference(context, _publication, args[0]);
        return versesReference;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openMepsDocument',
      callback: (args) async {
        Map<String, dynamic>? document = args[0];
        if (document != null) {
          if (document['mepsDocumentId'] != null) {
            int? mepsDocumentId = document['mepsDocumentId'] is int ? document['mepsDocumentId'] : int.tryParse(document['mepsDocumentId'].toString());
            int? mepsLanguageId = document['mepsLanguageId'] is int ? document['mepsLanguageId'] : int.tryParse(document['mepsLanguageId'].toString());

            int? startParagraphId = document['startParagraphId'] != null
                ? (document['startParagraphId'] is int ? document['startParagraphId'] : int.tryParse(document['startParagraphId'].toString()))
                : null;

            int? endParagraphId = document['endParagraphId'] != null
                ? (document['endParagraphId'] is int ? document['endParagraphId'] : int.tryParse(document['endParagraphId'].toString()))
                : null;

            await _saveDialogsState();

            // Appel de la vue de document avec les IDs convertis
            await showDocumentPage(
                context,
                mepsDocumentId!,
                mepsLanguageId!,
                startParagraphId: startParagraphId,
                endParagraphId: endParagraphId,
                launchInWeb: false,
                // Titre de l'article en haut, nom de la publication en sous-titre
                // NB: Dans le JSON, titleText = titre de l'article, subtitleText = nom de la pub
                title: document['titleText']?.toString(),
                subtitle: document['subtitleText']?.toString(),
            );

            // Retour de la nouvelle page : notes + userdata des dialogues rechargés
            await _syncAfterNavigation();
          }
          else if (document['type'] != null && (document['type'] == 'verse' || document['type'] == 'verse-references' || document['type'] == 'commentary')) {
            Map<String, dynamic> verse = args.length == 1 ? args[0] : args[1];
            String keySymbol = document['keySymbol'];
            int mepsLanguageId = document['mepsLanguageId'];
            int bookNumber1 = verse['firstBookNumber'] ?? verse['bookNumber'];
            int bookNumber2 = verse['lastBookNumber'] ?? bookNumber1;
            int chapterNumber1 = verse['firstChapterNumber'] ?? verse['chapterNumber'];
            int chapterNumber2 = verse['lastChapterNumber'] ?? chapterNumber1;

            int? firstVerseNumber = verse['firstVerseNumber'] ?? verse['verseNumber'];
            int? lastVerseNumber = verse['lastVerseNumber'] ?? firstVerseNumber;

            await _saveDialogsState();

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

            // Retour de la nouvelle page : notes + userdata des dialogues rechargés
            await _syncAfterNavigation();
          }
        }
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'share',
      callback: (args) async {
        final arg = args[0];
        final int id = arg['id'];

        showDocumentShareDialog(context, _publication.documentsManager!.getCurrentDocument(), id: id);
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'copyText',
      callback: (args) async {
        Clipboard.setData(ClipboardData(text: args[0]['text']));
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'search',
      callback: (args) async {
        String query = args[0]['query'];
        showPage(SearchPage(query: query));
      },
    );

    // Appui long sur une vidéo : popup menu « Télécharger la vidéo »
    controller.addJavaScriptHandler(
      handlerName: 'videoLongPressHandler',
      callback: (args) {
        if (args.length >= 3 && args[0] is String && args[1] is num && args[2] is num) {
          showVideoFloatingMenuAtPosition(
            context,
            args[0] as String,
            _publication.mepsLanguage.symbol,
            (args[1] as num).toDouble(),
            (args[2] as num).toDouble(),
          );
        }
      },
    );

    // Traduction à la demande d'un extrait (bouton « Traduire » d'un dialog)
    controller.addJavaScriptHandler(
      handlerName: 'translateExtract',
      callback: (args) async {
        try {
          final data = args[0];
          return await translateExtractHtml(
            data['html'] as String,
            data['sourceLang'] as String,
            data['targetLang'] as String,
          );
        } catch (e) {
          return {'translatedText': ''};
        }
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'onVideoClick',
      callback: (args) async {
        String link = args[0];

        // Extraire les paramètres
        Uri uri = Uri.parse(link);
        String? pub = uri.queryParameters['pub']?.toLowerCase();
        int? issue = uri.queryParameters['issue'] != null ? int.parse(uri.queryParameters['issue']!) : null;
        int? docId = uri.queryParameters['docid'] != null ? int.parse(uri.queryParameters['docid']!) : null;
        int? track = uri.queryParameters['track'] != null ? int.parse(uri.queryParameters['track']!) : null;
        String? langwritten = uri.queryParameters['langwritten'] ?? uri.queryParameters['wtlocale'] ?? _publication.mepsLanguage.symbol;
        int? langId = uri.queryParameters['langId'] != null ? int.parse(uri.queryParameters['langId']!) : null;

        Media? media;
        if(pub == null && issue == null && docId == null) {
          JwOrgUri? jwOrgUri = JwOrgUri.parse(link);
          if(jwOrgUri.isMediaItem) {
            handleUri(jwOrgUri, currentContext: context, openInCurrentContext: true);
            return;
          }
        }

        media = await MediatorDatabase().getMediaItem(keySymbol: pub, track: track, documentId: docId, issueTagNumber: issue, mepsLanguage: langId ?? langwritten, isVideo: true);

        if(media != null) {
          media.showPlayer(context);
        }
        else {
          final video = await JwApi.getVideoFromPub(
            pub: pub,
            issue: issue,
            docId: docId,
            track: track,
            langId: langId ?? 0,
          );

          if (video != null) {
            video.showPlayer(context);
          }
          else {
            // dialog pour importer le média
            showImportMedia(context, keySymbol: pub, documentId: docId, issueTagNumber: issue, mepsLanguageId: langId);
          }
        }
      }
    );

    // Redonne le focus natif à la WebView (après un bouton de l'app bar Flutter) pour que focus() / le clavier fonctionnent.
    // Windows (WebView2) : le menu / la barre Flutter reprend le focus APRÈS la fermeture de son animation,
    // donc on le redemande plusieurs fois, en retirant d'abord le focus au widget Flutter courant.
    controller.addJavaScriptHandler(
      handlerName: 'requestWebViewFocus',
      callback: (args) async {
        Future<void> give() async {
          if (!mounted) return;
          try {
            FocusManager.instance.primaryFocus?.unfocus();
            await _controller.requestFocus();
          } catch (_) {}
        }

        await give();
        if (isDesktop()) {
          for (final ms in const [150, 350, 700]) {
            Future.delayed(Duration(milliseconds: ms), give);
          }
        }
      }
    );

    // NOTE: Le handler 'openPublicationLink' est déjà enregistré plus haut (lignes ~1154-1237)
    // Ne pas dupliquer ce handler

    controller.addJavaScriptHandler(
      handlerName: 'showDocumentDialog',
      callback: (args) async {
        String href = args[0];

        // Extraire les paramètres
        final uri = Uri.parse(href);
                                
        final pub = uri.queryParameters['pub']?.toLowerCase();
        final docId = uri.queryParameters['docid'];
        final track = uri.queryParameters['track'];
        final issue = uri.queryParameters['issue'];
        final fileformat = uri.queryParameters['fileformat'];
        final langwritten = uri.queryParameters['langwritten'] ?? _publication.mepsLanguage.symbol;
                  
        if ((pub != null || docId != null)) {
          // PDF : renvoyé au JS (pages en images) pour être affiché dans le dialogue d'extrait
          if (isPdfDownloadFormat(fileformat)) {
            return await fetchPdfDialogData(context, pub, docId, track, issue, langwritten);
          }
          showDocumentDialog(context, pub, docId, track, issue, langwritten, fileformat);
        }
        return null;
      }
    );

    // Bouton « Ouvrir en grand » du dialogue PDF : ouvre le PDF dans la page PDF complète
    controller.addJavaScriptHandler(
      handlerName: 'openPdfDocument',
      callback: (args) async {
        await openPdfDocumentFromLink(context, args[0] as String, _publication.mepsLanguage.symbol);
      },
    );

    // Bouton « Télécharger une bible » (affiché quand aucune Bible n'est disponible)
    controller.addJavaScriptHandler(
      handlerName: 'openBibleDownload',
      callback: (args) async {
        // À ADAPTER : même choix que dans document_page.dart
        await showLanguagePubDialog(context, null, bookNumber: 1);
        WebViewSettingsService().updateHasBibles();
      },
    );
    
    // Liens des notes (NoteView.js) : verset jwpub://b/NWTR/43:11:55-43:11:55 et liens web
    controller.addJavaScriptHandler(
      handlerName: 'openVerse',
      callback: (args) async {
        await openNoteVerse(context, Map<String, dynamic>.from(args[0]));
      },
    );

    registerNoteLinkHandlers(controller);

    controller.addJavaScriptHandler(
      handlerName: 'pickNoteLink',
      callback: (args) async {
        return await pickNoteLink(context, args[0]['kind'] as String);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openJwLink',
      callback: (args) async {
        await openNoteJwLink(context, args[0]['href'] as String);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openLink',
      callback: (args) async {
        await openNoteLink(context, args[0]['url'] as String);
      },
    );

    registerDialogAudioHandlers(controller, () => context);

    controller.addJavaScriptHandler(
      handlerName: 'openCustomizeVersesDialog',
      callback: (args) async {
        bool hasChanges = await showCustomizeVersesDialog(context);
        if (hasChanges) {
          WebViewSettingsService().updateHasBibles();
        }
      },
    );
  }
}