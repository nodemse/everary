import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:html/dom.dart' as html;
import 'package:html/parser.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/data/models/media/marker.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/databases/media_collections_database.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/webview_reader_actions.dart';

class LyricsPage extends StatefulWidget {
  final Audio audio;
  final String audioJwPage;
  final String query;

  const LyricsPage({
    super.key,
    required this.audio,
    required this.audioJwPage,
    this.query = "",
  });

  @override
  _LyricsPageState createState() => _LyricsPageState();
}

/// Un paragraphe MEPS des paroles et sa plage de lecture dans l'audio.
class _TimedParagraph {
  final int pid;
  final Duration start;
  final Duration end;

  const _TimedParagraph(this.pid, this.start, this.end);
}

class _LyricsPageState extends State<LyricsPage> with WebviewReaderActions<LyricsPage> {
  WebviewPlusController? _controller;

  @override
  WebviewPlusController? get readerController => _controller;

  @override
  void showReaderControls() => toggleOnScroll(true);

  @override
  Media get readerMedia => widget.audio;

  @override
  Future<void> showReaderLanguages() async {
    await showAudioLanguageDialog(context, widget.audio);
  }

  // Synchronisation audio -> paragraphe en évidence
  List<_TimedParagraph> _timeline = [];
  int _highlightedPid = -1;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<dynamic>? _playlistSub;
  
  // Notifiers pour éviter le setState global
  final ValueNotifier<int> _currentMatchIndex = ValueNotifier(-1);
  final ValueNotifier<int> _totalMatches = ValueNotifier(0);
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
  final ValueNotifier<List<html.Element>> _elements = ValueNotifier<List<html.Element>>([]);
  
  final ValueNotifier<bool> _controlsVisible = ValueNotifier<bool>(true);
  bool _controlsVisibleSave = true;

  @override
  void initState() {
    super.initState();
    _positionSub = MediaPlayer().player.stream.position.listen(_onAudioPosition);
    _playlistSub = MediaPlayer().playlistStream.listen((_) => _onPlaylistChanged());
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _playlistSub?.cancel();
    _isLoading.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Audio : marqueurs, mise en évidence des paragraphes, lecture
  // ---------------------------------------------------------------------------

  /// Marqueurs de l'audio : ceux déjà présents sur l'objet, sinon ceux de l'API.
  Future<List<Marker>> _loadMarkers() async {
    final audio = widget.audio;
    if (audio.markers.isNotEmpty) return audio.markers;

    // Audio téléchargé : on lit les markers dans la base locale (fonctionne hors-ligne)
    final id = audio.audioId;
    if (audio.isDownloadedNotifier.value && id != null && id > 0) {
      final local = await MediaCollectionsDatabase().getMarkers(id);
      if (local.isNotEmpty) {
        audio.markers = local;
        return local;
      }
    }

    final pub = audio.keySymbol;
    final lang = audio.mepsLanguage.symbol;
    if (pub == null || pub.isEmpty) return const [];

    final markers = await JwApi.fetchAudioMarkers(
      keySymbol: pub,
      langSymbol: lang,
      issueTagNumber: audio.issueTagNumber,
      documentId: audio.documentId,
      track: audio.track,
      bookNumber: audio.bookNumber,
    );

    audio.markers = markers; // mis en cache sur l'objet
    return markers;
  }

  void _buildTimeline(List<Marker> markers) {
    _timeline = markers
        .where((m) => m.mepsParagraphId != null)
        .map((m) => _TimedParagraph(m.mepsParagraphId!, m.startDuration, m.endDuration))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  /// Vrai si le lecteur est en train de jouer (ou a chargé) CET audio.
  bool _isThisAudioLoaded() {
    final playlist = MediaPlayer().player.state.playlist;
    if (playlist.index < 0 || playlist.index >= playlist.medias.length) return false;

    final extras = playlist.medias[playlist.index].extras;
    if (extras == null) return false;

    final a = widget.audio;
    return (extras['keySymbol'] ?? '') == (a.keySymbol ?? '') &&
        (extras['documentId'] ?? 0) == (a.documentId ?? 0) &&
        (extras['track'] ?? 0) == (a.track ?? 0) &&
        (extras['bookNumber'] ?? 0) == (a.bookNumber ?? 0) &&
        (extras['issueTagNumber'] ?? 0) == (a.issueTagNumber ?? 0) &&
        extras['mepsLanguage'] == a.mepsLanguage.symbol;
  }

  /// Met en évidence le paragraphe en cours de lecture (même mécanique que les versets
  /// de la Bible : les autres paragraphes sont atténués et la page défile).
  void _onAudioPosition(Duration position) {
    if (!mounted || _controller == null || _isLoading.value || _timeline.isEmpty) return;
    if (!_isThisAudioLoaded()) return;

    final current = _timeline.firstWhereOrNull((t) => position >= t.start && position < t.end);
    if (current == null || current.pid == _highlightedPid) return;

    _highlightedPid = current.pid;
    _controller!.evaluateJavascript("jumpToBlockId('page-center', ${current.pid}, ${current.pid});");
  }

  /// Un autre audio est lancé (ou le lecteur est fermé) : on retire la mise en évidence.
  void _onPlaylistChanged() {
    if (!mounted || _controller == null || _highlightedPid == -1) return;
    if (_isThisAudioLoaded()) return;

    _highlightedPid = -1;
    _controller!.evaluateJavascript("jumpToBlockId('page-center', -1, -1);");
  }

  Future<void> _playAudio({Duration start = Duration.zero}) async {
    if (_isThisAudioLoaded()) {
      if (start > Duration.zero) await MediaPlayer().seek(start);
      await MediaPlayer().play();
      return;
    }

    if (!mounted) return;
    await widget.audio.showPlayer(context, initialPosition: start);

    // En streaming, MediaPlayer.playAudio n'applique pas la position initiale : on la force.
    if (start > Duration.zero && _isThisAudioLoaded()) {
      await MediaPlayer().seek(start);
    }
  }

  Future<void> fetchLyrics(WebviewPlusController controller) async {
    // Les marqueurs se chargent pendant la récupération de la page
    final markersFuture = _loadMarkers();

    final response = await JwApi.httpGet(widget.audioJwPage);

    final markers = await markersFuture;
    _buildTimeline(markers);
    await controller.evaluateJavascript(
      'simpleAudioMarkers = ${jsonEncode(markers.map((m) => m.toJson()).toList())};',
    );

    if (response.statusCode == 200) {
      var document = parse(response.data);
      _elements.value = document.querySelectorAll('ol.source');

      String htmlContent = await _buildHtmlContent();
      String encodedHtml = jsonEncode(htmlContent);
      String themeClass = WebViewSettingsService().theme;

      MepsLanguage mepsLanguage = widget.audio.mepsLanguage;
      String className = 'jwac docClass-31 ms-${mepsLanguage.script.internalName} ml-${mepsLanguage.symbol} dir-${mepsLanguage.isRtl ? 'rtl' : 'ltr'} layout-reading layout-sidebar';

      // Injection du contenu dans le container de la WebView
      if(htmlContent.isNotEmpty && _elements.value.isNotEmpty) {
        await controller.evaluateJavascript('''
          pageCenter.innerHTML = '<article id="article-center" class="$className $themeClass">' + $encodedHtml + '</article>';
          const article = document.getElementById("article-center");
          adjustArticle(article, '');
          wrapWordsWithSpan(article, false);
          paragraphsData = fetchAllParagraphsOfTheArticle(article);
          pageCenter.classList.add('visible');

          const allSpans = getAllWordsPunctsAndEscape(article);
          allSpans.forEach(span => span.style.userSelect = 'text');
        ''');
      }

      // On cache le loader
      _isLoading.value = false;
    } 
    else {
      AppLogger.logger.w('Erreur ${response.statusCode} lors de la récupération des paroles.');
      _isLoading.value = false;
    }
  }

  Future<String> _buildHtmlContent() async {
    final buffer = StringBuffer();
    int pid = 0;

    buffer.writeln('<header>');

    if(widget.audio.images?.wideImageUrl != null || widget.audio.images?.wideFullSizeImageUrl != null || widget.audio.imagePath != null) {
      // 1. Récupération priorisée du chemin
      final String? rawPath = widget.audio.images?.wideFullSizeImageUrl 
          ?? widget.audio.images?.wideImageUrl
          ?? widget.audio.imagePath;

      if (rawPath != null && rawPath.isNotEmpty) {
        String path = rawPath;
        int width = 0;
        int height = 0;

        // 2. Gestion si c'est une URL distante
        if (path.startsWith('https')) {
          final cacheResult = await TilesCacheDatabase().getOrDownloadImage(path);
          if (cacheResult != null) {
            path = cacheResult.file.path;
          }
        }

        // 3. Lecture correcte des dimensions
        final imageFile = File(path);
        if (await imageFile.exists()) {
          final bytes = await imageFile.readAsBytes();
          final decodedImage = await decodeImageFromList(bytes);
          width = decodedImage.width;
          height = decodedImage.height;
        }

        // 4. Génération du HTML
        buffer.writeln('<div id="f1" class="north_center">');
        buffer.writeln('<figure>');
        buffer.writeln('<img src="$path" alt="${widget.audio.title}" width="$width" height="$height" class="north_center">');
        buffer.writeln('</figure>');
        buffer.writeln('</div>');
      }
    }

    final safeCategoryName = htmlEscape.convert(widget.audio.getCategoryName());
    buffer.writeln('<p id="p$pid" data-pid="$pid" class="contextTtl">$safeCategoryName</p>');
    pid++;
  
    // 2. Titre
    buffer.writeln('<h1 id="p$pid" data-pid="$pid">${htmlEscape.convert(widget.audio.title)}</h1>');
    pid++;

    buffer.writeln('</header>');

    buffer.writeln('<div class="bodyTxt">');

    // 3. Contenu (On itère proprement sur la liste sans mélanger les index)
    for (final element in _elements.value) {
      // On utilise innerHtml pour garder la mise en forme du Web
      buffer.writeln(element.outerHtml);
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
      _totalMatches.value = await _controller!.evaluateJavascript("selectWords($safeQuery, true);");

      if(_totalMatches.value > 0) {
        _currentMatchIndex.value = 1;
      }   
    } 
    catch (e) {
      debugPrint('Erreur recherche: $e');
    }
  }

  Future<String> getLyrics() async { // Renommé de getLyricsText
    return await _controller!.evaluateJavascript("""
      (function() {
        const el = document.querySelector('.bodyTxt');
        return el ? el.innerText.trim() : ''; 
      })();
    """);
  }

  /// Centralise la mise à jour de la barre de navigation globale de manière sécurisée
  void _updateGlobalNavBarVisibility() {
    // Le ?. s'assure que si MainPage est temporairement démontée, l'app ne crashe pas.
    GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(_controlsVisible.value, isWebview: true, keepSystemBars: WebViewSettingsService().keepSystemBars.value);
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

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return AppPage(
      isWebview: true,
      backgroundColor: EveraryThemes.pageBackground(context, isDarkMode ? AppColors.grey121212 : AppColors.white),
      body: Stack(
        children: [
          Padding(
            padding: isMobile() ? EdgeInsets.zero : EdgeInsets.only(top: kNavigationBarWidth),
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
                        
                  controller.addJavaScriptHandler(
                    handlerName: 'onScroll',
                    callback: (args) {
                      if (args[1] == "down") {
                        toggleOnScroll(false);
                      }
                      else if (args[1] == "up") {
                        toggleOnScroll(true);
                      }
                    }
                  );
                        
                  controller.addJavaScriptHandler(
                    handlerName: 'onImageClick',
                    callback: (args) {
                      final filePath = (args[0] as String).replaceFirst('file:///', '');
                      Multimedia m = Multimedia(filePath: filePath);
                      showPage(FullScreenImagePage(publication: null, multimedias: [m], multimedia: m));
                    }
                  );
                        
                  controller.addJavaScriptHandler(
                    handlerName: 'selectWords',
                    callback: (args) async {
                      if(widget.query.isNotEmpty) {
                        final wordsSelected = widget.query.split(' ');
                        final safeQuery = jsonEncode(wordsSelected);
                        _totalMatches.value = await controller.evaluateJavascript("selectWords($safeQuery, true);");
                        
                        if(_totalMatches.value > 0) {
                          _currentMatchIndex.value = 1;
                        }
                        else {
                          _currentMatchIndex.value = 0;
                        }
                      }
                    }
                  );
                  
                  controller.addJavaScriptHandler(
                    handlerName: 'fetchSubtitles',
                    callback: (args) async {
                      await fetchLyrics(controller);
                    },
                  );

                  // --- Toolbar d'un paragraphe : copier / partager / audio ---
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
                      final link = readerMediaLink();
                      SharePlus.instance.share(ShareParams(
                        title: widget.audio.title,
                        text: '$text\n\n$link',
                      ));
                    },
                  );

                  controller.addJavaScriptHandler(
                    handlerName: 'playAudio',
                    callback: (args) async {
                      final int id = args[0]['id'];
                      final paragraph = _timeline.firstWhereOrNull((t) => t.pid == id);
                      if (paragraph == null) return;

                      await _playAudio(start: paragraph.start);
                    },
                  );
                },
                onDOMContentLoaded: (controller, url) async {
                  final webViewData = WebViewSettingsService();
                  final firstIndex = 0;
                  final maxIndex = 1;
                  final audioVisible = GlobalKeyService.mainPageKey.currentState?.audioWidgetVisible.value ?? false;
                  final noteVisible = GlobalKeyService.mainPageKey.currentState?.noteWidgetVisible.value ?? false;
                  final isFullscreenMode = isDesktop() ? false : webViewData.isFullScreenMode;
                    
                  final double topPadding = AppDimensions.getTopPadding();
                  final double bottomPadding = AppDimensions.getBottomPadding();
          
                  final map = {
                    'isDark': webViewData.theme == 'cc-theme--dark',
                    'newDesign': EverarySettings().isNewDesign,
                    'fontSize': webViewData.fontSize,
                    'isRtl': false, // TODO : Récupérer la direction du texte (à partir de la langue)
                    'lightPrimaryColor': toHex(EverarySettings().lightPrimaryColor),
                    'darkPrimaryColor': toHex(EverarySettings().darkPrimaryColor),
                    'isDesktop': isDesktop(),
                    'platform': getCurrentPlatform(),
                    
                    'isFullscreenMode': isFullscreenMode,
                    'isReadingMode': webViewData.isReadingMode,
                    'isBlockingHorizontallyMode': webViewData.isBlockingHorizontallyMode,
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
                    'wordsSelected': widget.query.split(' '),
                    'pageKind': 'lyrics',
                    'themeCss': EveraryThemes.webCss(),
                  };
              
                  final jsonConfigs = jsonEncode(map);
                  controller.evaluateJavascript("initFromFlutterSubtitles($jsonConfigs);");
                },
              )),
            ),
          ),

          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder(
              valueListenable: _controlsVisible,
              builder: (context, visible, child) {
                return Visibility(
                  visible: visible,
                  child: Container(
                    padding: EdgeInsets.only(top: AppDimensions.getTopPadding()),
                    color: Theme.of(context).appBarTheme.backgroundColor,
                    child: AppSearchBar(
                      title: widget.audio.title,
                      subTitle: i18n().action_show_lyrics,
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
                        _currentMatchIndex.value = await _controller!.evaluateJavascript("nextWord();");
                      },
                      onNavigationArrowsPrevious: () async {
                        _currentMatchIndex.value = await _controller!.evaluateJavascript("previousWord();");
                      },
                      totalMatches: _totalMatches,
                      currentMatchIndex: _currentMatchIndex,
                      additionalActions: [
                        // Audio : ouvre le lecteur, les paragraphes sont mis en évidence pendant la lecture
                        IconTextButton(
                          icon: const Icon(JwIcons.headphones__simple),
                          text: i18n().action_play,
                          onPressed: (BuildContext context) => _playAudio(),
                        ),
                        // Bouton Copier
                        IconTextButton(
                          icon: const Icon(JwIcons.document_stack),
                          text: i18n().action_copy_lyrics,
                          onPressed: (BuildContext context) async {
                            String lyrics = await getLyrics();
                            if (lyrics.isNotEmpty) {
                              Clipboard.setData(ClipboardData(text: lyrics));
                            }
                          },
                        ),
                        // Historique, Taille de police, Plein écran, Blocage horizontal
                        ...buildReaderActions(),
                      ],
                      openOnCreate: widget.query.isNotEmpty,
                      autofocus: widget.query.isEmpty,
                    ),
                  ),
                );
              }
            ),
          ),

          // Progression du téléchargement de l'audio (sous la barre d'application)
          MediaDownloadProgressBar(
            media: widget.audio,
            controlsVisible: _controlsVisible,
            top: AppDimensions.getTopPadding() + AppDimensions.getAppBarHeight(),
          ),

          // 2. Le Loader
          ValueListenableBuilder<bool>(
            valueListenable: _isLoading,
            builder: (context, isLoading, _) {
              if (!isLoading) return const SizedBox.shrink();
              return Positioned.fill(
                child: Container(
                  color: getDocumentBackgroundColor(),
                  child: Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
                ),
              );
            },
          ),

          // Le contenu vide
          MultiValueListenableBuilder(
            listenables: [_elements, _isLoading],
            builder: (context) {
              final elements = _elements.value;
              final isLoading = _isLoading.value;

              if (elements.isNotEmpty || isLoading) return const SizedBox.shrink();
              return emptyStateWidget(i18n().message_no_content, JwIcons.document_stack);
            },
          ),
        ],
      ),
    );
  }
}