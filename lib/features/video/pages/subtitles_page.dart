import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:share_plus/share_plus.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/shared/services/bars_scroll.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/video/models/subtitles.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/floating_video_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/webview_reader_actions.dart';

class SubtitlesPage extends StatefulWidget {
  final Video video;
  final String? query;

  const SubtitlesPage({super.key, required this.video, this.query});

  @override
  State<SubtitlesPage> createState() => _SubtitlesPageState();
}

class _SubtitlesPageState extends State<SubtitlesPage>
    with WebviewReaderActions<SubtitlesPage> {
  final SubtitlesParser _subtitles = SubtitlesParser();
  WebviewPlusController? _controller;

  @override
  WebviewPlusController? get readerController => _controller;

  @override
  void showReaderControls() => toggleOnScroll(true);

  @override
  Media get readerMedia => widget.video;

  @override
  Future<void> showReaderLanguages() async {
    // Même dialogue que le lecteur vidéo (bouton « Autres langues »)
    await showVideoLanguageDialog(context, widget.video);
  }

  final ValueNotifier<List<Subtitle>> _subtitlesItems =
      ValueNotifier<List<Subtitle>>([]);
  final ValueNotifier<int> _currentMatchIndex = ValueNotifier(-1);
  final ValueNotifier<int> _totalMatches = ValueNotifier(0);
  final ValueNotifier<bool> _isLoading = ValueNotifier(true);

  final ValueNotifier<bool> _controlsVisible = ValueNotifier<bool>(true);
  bool _controlsVisibleSave = true;

  // Synchronisation vidéo -> sous-titre en évidence
  int _highlightedPid = -1;
  mk.Player? _watchedPlayer;
  StreamSubscription<Duration>? _positionSub;

  @override
  void initState() {
    super.initState();

    final mainState = GlobalKeyService.mainPageKey.currentState;
    if (mainState != null) {
      mainState.floatingMediaController.addListener(_onFloatingChanged);
      mainState.isVideoFloating.addListener(_onFloatingChanged);
      _onFloatingChanged();
    }
  }

  @override
  void dispose() {
    final mainState = GlobalKeyService.mainPageKey.currentState;
    mainState?.floatingMediaController.removeListener(_onFloatingChanged);
    mainState?.isVideoFloating.removeListener(_onFloatingChanged);
    _positionSub?.cancel();

    _currentMatchIndex.dispose();
    _totalMatches.dispose();
    _isLoading.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Position de la vidéo -> sous-titre en évidence
  // ---------------------------------------------------------------------------

  /// La fenêtre flottante change (ouverture, fermeture, autre vidéo) : on suit le Player
  /// uniquement si elle lit CETTE vidéo.
  void _onFloatingChanged() {
    final mainState = GlobalKeyService.mainPageKey.currentState;
    if (mainState == null) return;

    final bool isThisVideo =
        mainState.isVideoFloating.value &&
        mainState.currentFloatingMedia?.getUniqueKey() ==
            widget.video.getUniqueKey();
    final mk.Player? player = isThisVideo
        ? mainState.floatingMediaController.value
        : null;

    if (identical(player, _watchedPlayer)) return;

    _positionSub?.cancel();
    _positionSub = null;
    _watchedPlayer = player;

    if (player == null) {
      _clearHighlight();
      return;
    }

    _positionSub = player.stream.position.listen(_onVideoPosition);
  }

  /// Met en évidence le sous-titre en cours (même mécanique que les paroles / les versets :
  /// les autres paragraphes sont atténués et la page défile).
  void _onVideoPosition(Duration position) {
    final controller = _controller;
    if (!mounted || controller == null || _isLoading.value) return;

    final items = _subtitlesItems.value;
    if (items.isEmpty) return;

    // Dernier sous-titre dont le début est <= position
    int index = -1;
    for (int i = items.length - 1; i >= 0; i--) {
      if (items[i].startTime <= position) {
        index = i;
        break;
      }
    }

    if (index == -1) {
      if (_highlightedPid != -1) _clearHighlight();
      return;
    }

    // L'en-tête (catégorie, titre) occupe les data-pid 0 et 1 : le 1er sous-titre est le 2
    final int pid = index + 2;
    if (pid == _highlightedPid) return;

    _highlightedPid = pid;
    controller.evaluateJavascript("jumpToBlockId('page-center', $pid, $pid);");
  }

  void _clearHighlight() {
    if (_highlightedPid == -1) return;
    _highlightedPid = -1;
    _controller?.evaluateJavascript("jumpToBlockId('page-center', -1, -1);");
  }

  Future<void> fetchSubtitles(WebviewPlusController controller) async {

    if (widget.video.isDownloadedNotifier.value) {
      await _fetchLocalSubtitles(widget.video);
    } else {
      await _fetchOnlineSubtitles();
    }

    String htmlContent;
    try {
      htmlContent = await _buildHtmlContent();
    } catch (e) {
      debugPrint('Erreur _buildHtmlContent : $e');
      _isLoading.value = false;
      return;
    }
    String encodedHtml = jsonEncode(htmlContent);
    String themeClass = WebViewSettingsService().theme;

    MepsLanguage mepsLanguage = widget.video.mepsLanguage;
    String className =
        'jwac ms-${mepsLanguage.script.internalName} ml-${widget.video.mepsLanguage.symbol} dir-${mepsLanguage.isRtl ? 'rtl' : 'ltr'} layout-reading layout-sidebar';


    if (htmlContent.isNotEmpty && _subtitlesItems.value.isNotEmpty) {
      await controller.evaluateJavascript('''
        pageCenter.innerHTML = '<article id="article-center" class="$className $themeClass">' + $encodedHtml + '</article>';
        const article = document.getElementById("article-center");
        adjustArticle(article, '');
        wrapWordsWithSpan(article, false);
        paragraphsData = fetchAllParagraphsOfTheArticle(article);
        pageCenter.classList.add('visible');

        // Tout l'article (paragraphes + espaces entre les mots) est sélectionnable,
        // sinon les espaces hors des spans mot/ponctuation créent des trous dans la sélection.
        article.style.userSelect = 'text';
        article.style.webkitUserSelect = 'text';
        article.querySelectorAll('p[data-pid], h1[data-pid]').forEach(p => {
          p.style.userSelect = 'text';
          p.style.webkitUserSelect = 'text';
        });

        const allSpans = getAllWordsPunctsAndEscape(article);
        allSpans.forEach(span => span.style.userSelect = 'text');
      ''');
    } else {
    }

    _isLoading.value = false;

    // Image en arrière-plan (non bloquant) une fois les sous-titres affichés
    if (htmlContent.isNotEmpty && _subtitlesItems.value.isNotEmpty) {
      unawaited(_loadHeroImage(controller));
    }
  }

  Future<void> _fetchLocalSubtitles(Video localVideo) async {
    try {

      if (localVideo.subtitlesFilePath != null) {
        final file = File(localVideo.subtitlesFilePath!);
        final exists = await file.exists();

        if (!exists) {
          _subtitlesItems.value = [];
          return;
        }

        await _subtitles.loadSubtitlesFromFile(file);
        _subtitlesItems.value = [..._subtitles.getSubtitles()];
      } else {
        _subtitlesItems.value = [];
      }
    } catch (e) {
      debugPrint('Erreur sous-titres locaux : $e');
      _subtitlesItems.value = [];
    }
  }

  Future<void> _fetchOnlineSubtitles() async {
    try {
      final naturalKey = await widget.video.getNaturalKey();

      final apiLink = JwApi.getMediaUrl(
        widget.video.mepsLanguageSymbol,
        naturalKey,
      );

      final response = await JwApi.httpGet(
        apiLink,
        responseType: ResponseType.json,
      );

      if (response.statusCode == 200) {
        final mediaData = response.data['media'];
        if (mediaData == null || (mediaData as List).isEmpty) {
          _subtitlesItems.value = [];
          return;
        }

        await _subtitles.loadSubtitles(mediaData[0]);
        _subtitlesItems.value = [..._subtitles.getSubtitles()];
      } else {
        debugPrint('Subtitles: Erreur HTTP ${response.statusCode}');
        _subtitlesItems.value = [];
      }
    } catch (e) {
      debugPrint('Erreur sous-titres en ligne : $e');
      _subtitlesItems.value = [];
    }
  }

  /// Chemin (URL ou fichier) de l'image large de la vidéo, ou null s'il n'y en a pas.
  String? _heroImageSource() {
    final String? raw =
        widget.video.images?.wideFullSizeImageUrl ??
        widget.video.images?.wideImageUrl ??
        widget.video.imagePath;
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  /// Charge l'image en arrière-plan puis l'insère dans la place réservée.
  /// En cas d'échec, la place réservée est retirée (rien n'est bloqué).
  Future<void> _loadHeroImage(WebviewPlusController controller) async {
    final raw = _heroImageSource();
    if (raw == null) return;

    try {
      String path = raw;
      if (path.startsWith('https')) {
        final cacheResult = await TilesCacheDatabase()
            .getOrDownloadImage(path)
            .timeout(const Duration(seconds: 20));
        if (cacheResult != null) path = cacheResult.file.path;
      }

      int width = 0;
      int height = 0;
      final imageFile = File(path);
      if (await imageFile.exists()) {
        final bytes = await imageFile.readAsBytes();
        final decodedImage = await decodeImageFromList(bytes);
        width = decodedImage.width;
        height = decodedImage.height;
      }

      if (!mounted) return;

      final src = jsonEncode(path);
      final alt = jsonEncode(widget.video.title);
      await controller.evaluateJavascript('''
        (function() {
          const fig = document.getElementById('subtitles-hero');
          if (!fig) return;
          const img = document.createElement('img');
          img.className = 'north_center';
          img.alt = $alt;
          img.width = $width;
          img.height = $height;
          img.src = $src;
          // block : pas d'espace de ligne sous l'image -> même hauteur que le cadre réservé
          img.style.display = 'block';
          fig.removeAttribute('style');
          fig.appendChild(img);
        })();
      ''');
    } catch (e) {
      debugPrint('Image ignorée (erreur) : $e');
      if (!mounted) return;
      // On retire la place réservée : pas de grand rectangle vide
      await controller.evaluateJavascript(
        "document.getElementById('f1')?.remove();",
      );
    }
  }

  Future<String> _buildHtmlContent() async {
    final buffer = StringBuffer();
    int pid = 0;

    buffer.writeln('<header>');

    // Image : on réserve seulement la place (2/1 : les images JW « lsr » font 1200×600) ; elle est chargée ensuite en arrière-plan
    // (voir _loadHeroImage) pour ne jamais retarder l'affichage des sous-titres.
    if (_heroImageSource() != null) {
      buffer.writeln('<div id="f1" class="north_center">');
      buffer.writeln(
        '<figure id="subtitles-hero" style="aspect-ratio:2/1;width:100%;margin:0;background:rgba(128,128,128,.15);"></figure>',
      );
      buffer.writeln('</div>');
    }

    final safeCategoryName = htmlEscape.convert(widget.video.getCategoryName());
    buffer.writeln(
      '<p id="p$pid" data-pid="$pid" class="contextTtl">$safeCategoryName</p>',
    );
    pid++;

    // 2. Titre
    buffer.writeln(
      '<h1 id="p$pid" data-pid="$pid">${htmlEscape.convert(widget.video.title)}</h1>',
    );
    pid++;

    buffer.writeln('</header>');

    buffer.writeln('<div class="bodyTxt">');

    for (int i = 0; i < _subtitlesItems.value.length; i++) {
      final s = _subtitlesItems.value[i];
      buffer.writeln('<p id="p$pid" data-pid="$pid">${s.text}</p>');
      pid++;
    }

    buffer.writeln('</div>');

    return buffer.toString();
  }

  void _search(String query) async {
    if (_controller == null) return;

    if (query.isEmpty) {
      await _controller!.evaluateJavascript("selectWords([''], true);");
      _totalMatches.value = 0;
      _currentMatchIndex.value = -1;
      return;
    }

    List<String> wordsSelected = query.split(' ');

    try {
      final safeQuery = jsonEncode(wordsSelected);
      _totalMatches.value = await _controller!.evaluateJavascript(
        "selectWords($safeQuery, true);",
      );

      if (_totalMatches.value > 0) {
        _currentMatchIndex.value = 1;
      }
    } catch (e) {
      debugPrint('Erreur recherche: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Vidéo en fenêtre flottante, à l'instant d'un sous-titre
  // ---------------------------------------------------------------------------

  /// Ouvre la vidéo directement en mode flottant à l'instant du sous-titre.
  Future<void> _openFloatingVideo(Duration start) async {
    await openVideoAsFloating(context, widget.video, start);
  }

  void _copySubtitles() async {
    Clipboard.setData(ClipboardData(text: _subtitles.toString()))
        .then((value) => showBottomMessage("Sous-titres copiés"));
  }

  /// Centralise la mise à jour de la barre de navigation globale de manière sécurisée
  void _updateGlobalNavBarVisibility() {
    // Le ?. s'assure que si MainPage est temporairement démontée, l'app ne crashe pas.
    GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(
      _controlsVisible.value,
      isWebview: true,
      keepSystemBars: WebViewSettingsService().keepSystemBars.value,
    );
  }

  void toggleControls(bool visible) {
    if (_controlsVisible.value == visible) return;
    setState(() {
      _controlsVisible.value = visible;
    });
    _updateGlobalNavBarVisibility();
  }

  void toggleOnScroll(bool visible) {
    if (_controlsVisible.value == visible) return;
    setState(() {
      _controlsVisible.value = visible;
      _controlsVisibleSave = visible;
    });
    _updateGlobalNavBarVisibility();
  }

  void setControlsBySave() {
    if (_controlsVisibleSave == _controlsVisible.value) return;
    setState(() {
      _controlsVisible.value = _controlsVisibleSave;
    });
    _updateGlobalNavBarVisibility();
  }

  void toggleMaximized(bool isMaximized) {
    final targetVisibility = isMaximized ? true : _controlsVisibleSave;
    if (_controlsVisible.value == targetVisibility) return;
    setState(() {
      _controlsVisible.value = targetVisibility;
    });
    _updateGlobalNavBarVisibility();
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
      isWebview: true,
      backgroundColor: EveraryThemes.pageBackground(context, isDarkMode ? AppColors.grey121212 : AppColors.white),
      body: Stack(
        children: [
          Padding(
            padding: isMobile()
                ? EdgeInsets.zero
                : EdgeInsets.only(top: kNavigationBarWidth),
            child: SafeArea(
              top: true,
              child: NoSmoothWheel(child: WebviewWidget(
                webViewEnvironment: webViewEnvironment,
                initialSettings: getDocumentWebviewSettings(),
                contextMenuItems: getContextMenu(),
                initialFile: WebViewSettingsService().getDocumentViewFilePath(),
                initialCss: getDocumentWebviewCss(context),
                onWebViewCreated: (controller) {
                  _controller = controller;

                  // Toolbar d'un paragraphe : bouton vidéo -> fenêtre flottante à l'instant du sous-titre
                  controller.addJavaScriptHandler(
                    handlerName: 'playVideo',
                    callback: (args) async {
                      final int id = args[0]['id'];

                      // L'en-tête (catégorie, titre) occupe les data-pid 0 et 1 : le 1er sous-titre est le 2
                      final int idx = id - 2;
                      if (idx >= 0 && idx < _subtitlesItems.value.length) {
                        await _openFloatingVideo(
                          _subtitlesItems.value[idx].startTime,
                        );
                      }
                    },
                  );

                  // Toolbar d'un paragraphe : copier / partager
                  controller.addJavaScriptHandler(
                    handlerName: 'copyText',
                    callback: (args) async {
                      Clipboard.setData(ClipboardData(text: args[0]['text']));
                    },
                  );

                  controller.addJavaScriptHandler(
                    handlerName: 'shareParagraph',
                    callback: (args) async {
                      final String text = args[0]['text'] ?? '';
                      final link = await readerMediaLink();
                      SharePlus.instance.share(
                        ShareParams(
                          title: widget.video.title,
                          text: link == null ? text : '$text\n\n$link',
                        ),
                      );
                    },
                  );

                  // Barres qui suivent le doigt (même animation que la page document)
                  controller.addJavaScriptHandler(
                    handlerName: 'onBarsProgress',
                    callback: (args) {
                      BarsScroll.instance.onJsProgress(
                        (args[0] as num).toDouble(),
                        args[1] == true,
                        topTravel: args.length > 2 ? (args[2] as num?)?.toDouble() : null,
                        bottomTravel: args.length > 3 ? (args[3] as num?)?.toDouble() : null,
                        onShow: () => toggleOnScroll(true),
                        onHidden: () => toggleOnScroll(false),
                      );
                    },
                  );

                  controller.addJavaScriptHandler(
                    handlerName: 'onScroll',
                    callback: (args) {
                      if (args[1] == "down") {
                        toggleOnScroll(false);
                      } else if (args[1] == "up") {
                        toggleOnScroll(true);
                      }
                    },
                  );

                  controller.addJavaScriptHandler(
                    handlerName: 'onImageClick',
                    callback: (args) {
                      final filePath = (args[0] as String).replaceFirst(
                        'file:///',
                        '',
                      );
                      Multimedia m = Multimedia(filePath: filePath);
                      showPage(
                        FullScreenImagePage(
                          publication: null,
                          multimedias: [m],
                          multimedia: m,
                        ),
                      );
                    },
                  );

                  controller.addJavaScriptHandler(
                    handlerName: 'selectWords',
                    callback: (args) async {
                      if (widget.query?.isNotEmpty ?? false) {
                        final wordsSelected = widget.query?.split(' ') ?? [];
                        final safeQuery = jsonEncode(wordsSelected);
                        _totalMatches.value = await controller
                            .evaluateJavascript(
                              "selectWords($safeQuery, true);",
                            );

                        if (_totalMatches.value > 0) {
                          _currentMatchIndex.value = 1;
                        } else {
                          _currentMatchIndex.value = 0;
                        }
                      }
                    },
                  );

                  controller.addJavaScriptHandler(
                    handlerName: 'fetchSubtitles',
                    callback: (args) async {
                      await fetchSubtitles(controller);
                    },
                  );
                },
                onNavigationRequest: (controller, uri) async {
                  return true;
                },
                onDOMContentLoaded: (controller, url) async {
                  final webViewData = WebViewSettingsService();
                  final firstIndex = 0;
                  final maxIndex = 1;
                  final audioVisible =
                      GlobalKeyService
                          .mainPageKey
                          .currentState
                          ?.audioWidgetVisible
                          .value ??
                      false;
                  final noteVisible =
                      GlobalKeyService
                          .mainPageKey
                          .currentState
                          ?.noteWidgetVisible
                          .value ??
                      false;
                  final isFullscreenMode = isDesktop()
                      ? false
                      : webViewData.isFullScreenMode;

                  final double topPadding = AppDimensions.getTopPadding();
                  final double bottomPadding = AppDimensions.getBottomPadding();

                  final map = {
                    'isDark': webViewData.theme == 'cc-theme--dark',
                    'newDesign': EverarySettings().isNewDesign,
                    'fontSize': webViewData.fontSize,
                    'isRtl': false, // TODO : Récupérer la direction du texte
                    'lightPrimaryColor': toHex(
                      EverarySettings().lightPrimaryColor,
                    ),
                    'darkPrimaryColor': toHex(
                      EverarySettings().darkPrimaryColor,
                    ),
                    'isDesktop': isDesktop(),
                    'platform': getCurrentPlatform(),

                    'isFullscreenMode': isFullscreenMode,
                    'progressiveBars': true,
                    'keepSystemBars': webViewData.keepSystemBars.value,
                    'isReadingMode': webViewData.isReadingMode,
                    'isBlockingHorizontallyMode':
                        webViewData.isBlockingHorizontallyMode,
                    'isDebugMode': kDebugMode,

                    'audioPlayerVisible': audioVisible,
                    'noteWidgetVisible': noteVisible,

                    'topPadding': topPadding,
                    'bottomPadding': bottomPadding,
                    'appBarHeight': kToolbarHeight,
                    'bottomNavBarHeight': AppDimensions.bottomNavBarHeight() > 0 ? kBottomNavigationBarHeight - 1 : 0,
                    'audioPlayerHeight': kAudioWidgetHeight,
                    'noteWidgetHeight': kNoteHeight,

                    'currentIndex': firstIndex,
                    'maxIndex': maxIndex,
                    'currentStyleIndex': webViewData.styleIndex,
                    'colorIndex': webViewData.colorIndex,
                    'wordsSelected': widget.query?.split(' '),
                    'pageKind': 'subtitles',
                    'themeCss': EveraryThemes.webCss(),
                  };

                  final jsonConfigs = jsonEncode(map);
                  await controller.evaluateJavascript(
                    "initFromFlutterSubtitles($jsonConfigs);",
                  );
                },
              )),
            ),
          ),

          // Loader : placé SOUS l'appbar pour que celle-ci reste visible pendant le chargement
          ValueListenableBuilder<bool>(
            valueListenable: _isLoading,
            builder: (context, isLoading, _) {
              if (!isLoading) return const SizedBox.shrink();
              return Positioned.fill(
                child: Container(
                  color: getDocumentBackgroundColor(),
                  child: Center(
                    child: getLoadingWidget(Theme.of(context).primaryColor),
                  ),
                ),
              );
            },
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: BarsScrollTranslate(
              fromTop: true,
              child: ValueListenableBuilder(
              valueListenable: _controlsVisible,
              builder: (context, visible, child) {
                return Visibility(
                  maintainState: true,
                  visible: visible,
                  child: Container(
                    padding: EdgeInsets.only(
                      top: AppDimensions.getTopPadding(),
                    ),
                    color: Theme.of(context).appBarTheme.backgroundColor,
                    child: AppSearchBar(
                      title: widget.video.title,
                      subTitle: 'Sous-titres',
                      query: widget.query,
                      onSearchTextChanged: (text) {
                        _search(text);
                      },
                      onSubmit: (text) {
                        _search(text);
                      },
                      onReset: () {
                        _search('');
                      },
                      useNavigationArrows: true,
                      onNavigationArrowsNext: () async {
                        _currentMatchIndex.value = await _controller!
                            .evaluateJavascript("nextWord();");
                      },
                      onNavigationArrowsPrevious: () async {
                        _currentMatchIndex.value = await _controller!
                            .evaluateJavascript("previousWord();");
                      },
                      totalMatches: _totalMatches,
                      currentMatchIndex: _currentMatchIndex,
                      additionalActions: [
                        // Vidéo : ouvre le lecteur
                        IconTextButton(
                          icon: const Icon(JwIcons.video),
                          text: i18n().action_play,
                          onPressed: (BuildContext context) =>
                              widget.video.showPlayer(context),
                        ),
                        IconTextButton(
                          icon: const Icon(JwIcons.document_stack),
                          text: i18n().action_copy_subtitles,
                          onPressed: (BuildContext context) => _copySubtitles(),
                        ),
                        // Historique, Taille de police, Plein écran, Blocage horizontal
                        ...buildReaderActions(),
                      ],
                      openOnCreate: widget.query?.isNotEmpty ?? false,
                      autofocus: widget.query?.isEmpty ?? true,
                    ),
                  ),
                );
              },
              ),
            ),
          ),

          // Progression du téléchargement de la vidéo (sous la barre d'application)
          MediaDownloadProgressBar(
            media: widget.video,
            controlsVisible: _controlsVisible,
            top:
                AppDimensions.getTopPadding() + AppDimensions.getAppBarHeight(),
          ),

          MultiValueListenableBuilder(
            listenables: [_subtitlesItems, _isLoading],
            builder: (context) {
              final subtitlesItems = _subtitlesItems.value;
              final isLoading = _isLoading.value;

              if (subtitlesItems.isNotEmpty || isLoading) {
                return const SizedBox.shrink();
              }
              return emptyStateWidget(i18n().message_no_content, JwIcons.video);
            },
          ),
        ],
      ),
    );
  }
}