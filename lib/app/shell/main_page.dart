import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/app/services/system/news_links.dart';
import 'package:everary/app/services/system/desktop_update_watcher.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/predication/pages/agenda_notifications.dart';
import 'package:everary/app/services/system/background_checks.dart';
import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/app/services/system/search_focus_service.dart';
import 'package:everary/features/backup/auto_backup.dart';
import 'package:everary/data/everary/app_lock.dart';
import 'package:everary/features/study/study_tracker.dart';
import 'package:everary/data/everary/everary_links.dart';
import 'package:everary/app/services/cloud/feedback_notifier.dart';
import 'package:everary/app/services/media/media_kit_setup.dart';
import 'package:everary/shared/services/bars_scroll.dart';

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:everary/app/shell/back_interceptors.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/app/services/config/terms_service.dart';
import 'package:everary/app/services/congregation/chronometer_service.dart';
import 'package:everary/app/services/media/floating_playback_controller.dart';
import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/app/shell/left_line_indicator.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/audio/widgets/audio_player_widget.dart';
import 'package:everary/features/daily_text/pages/daily_text_page.dart';
import 'package:everary/features/document/pages/document_page.dart';
import 'package:everary/features/audio/pages/fullscreen_audio_page.dart';
import 'package:everary/features/document/pages/sign_language_document_page.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/notes/widgets/note_widget.dart';
import 'package:everary/features/playlists/pages/playlist_player_page.dart';
import 'package:everary/features/video/models/video_player_core_media.dart';
import 'package:everary/features/video/pages/video_player_page.dart';
import 'package:everary/features/video/widgets/video_player_core.dart';
import 'package:everary/features/workship/pages/chronometer_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/long_press_bottom_navigation_bar.dart';
import 'package:everary/features/widgets/services/home_widget_sync.dart';

class MainPage extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  final List<GlobalKey<NavigatorState>> branchNavigatorKeys;

  const MainPage({
    super.key,
    required this.navigationShell,
    required this.branchNavigatorKeys,
  });

  @override
  State<MainPage> createState() => MainPageState();
}

class MainPageState extends State<MainPage> {
  // Une entrée par onglet : leur nombre vient du routeur
  late final ValueNotifier<List<bool>> navBarIsTransparentNotifier =
      ValueNotifier<List<bool>>(List<bool>.filled(widget.branchNavigatorKeys.length, false));

  final ValueNotifier<bool> audioWidgetVisible = ValueNotifier<bool>(false);
  final ValueNotifier<bool> noteWidgetVisible = ValueNotifier<bool>(false);
  final ValueNotifier<int> currentNavigationBottomBarIndex = ValueNotifier<int>(
    0,
  );
  final ValueNotifier<bool> controlsVisible = ValueNotifier<bool>(true);
  final ValueNotifier<bool> isRailExtended = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isFullScreenMode = ValueNotifier<bool>(false);

  final ValueNotifier<Player?> floatingMediaController = ValueNotifier<Player?>(
    null,
  );
  VideoController? _mediaKitVideoController;
  final ValueNotifier<bool> isVideoFloating = ValueNotifier<bool>(false);

  /// Notifier : permet aux pages (ex. sous-titres) de réagir dès que le média flottant est connu,
  /// quel que soit l'ordre dans lequel isVideoFloating / floatingMediaController / média sont posés.
  final ValueNotifier<m.Media?> currentFloatingMediaNotifier =
      ValueNotifier<m.Media?>(null);
  m.Media? get currentFloatingMedia => currentFloatingMediaNotifier.value;
  set currentFloatingMedia(m.Media? value) =>
      currentFloatingMediaNotifier.value = value;

  /// Pilote la lecture (images, suivant/précédent, actions de fin) quand le lecteur est réduit.
  FloatingPlaybackController? floatingController;
  Offset videoWindowOffset = const Offset(100, 100);
  final ValueNotifier<double> floatingWidth = ValueNotifier<double>(250.0);
  final ValueNotifier<bool> isFloatingHovered = ValueNotifier<bool>(false);

  // Position initiale du chronomètre flottant : à droite de la sidebar sur desktop (48px + marge)
  Offset chronoWindowOffset = const Offset(60, 100);
  final ValueNotifier<double> chronoFloatingWidth = ValueNotifier<double>(
    200.0, // Taille initiale plus grande pour une meilleure lisibilité
  );
  bool _chronoIsResizing = false;
  // Position "brute" suivant exactement la souris pendant le drag (non recadrée)
  Offset _chronoDragRaw = Offset.zero;

  bool _popMenuOpen = false;

  final Map<int, List<Widget>> pagesByNavigator = {};
  late final List<List<GlobalKey<State<StatefulWidget>>>> webViewPageKeys = List.generate(
    widget.branchNavigatorKeys.length,
    (_) => [],
  );
  late final List<List<GlobalKey<State<StatefulWidget>>>> videoPageKeys = List.generate(
    widget.branchNavigatorKeys.length,
    (_) => [],
  );

  Orientation orientation = Orientation.portrait;

  @override
  void initState() {
    super.initState();
    Personalization.applyDeviceSettings();
    // Widgets de l'écran d'accueil : envoi des données (texte du jour, réunions, service…)
    HomeWidgetSync().start();
    EverarySettings().showPreachingTab.addListener(_onNavTabsChanged);
    EverarySettings().showSearchTab.addListener(_onNavTabsChanged);
    // On écoute les changements du player flottant pour mettre à jour le contrôleur d'affichage
    floatingMediaController.addListener(() {
      if (floatingMediaController.value != null) {
        // Même VideoController que le second écran quand il est connu
        _mediaKitVideoController =
            floatingController?.videoController ??
            MediaKitSetup.createVideoController(floatingMediaController.value!);
      } else {
        _mediaKitVideoController = null;
      }
    });

    // Onglet de démarrage choisi dans la personnalisation
    final int startTab = Personalization.startTab;
    if (startTab != 0 && (startTab != 4 || EverarySettings().showPreachingTab.value)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.navigationShell.currentIndex == 0) changeNavBarIndex(startTab);
      });
    }

    _checkPendingNotification();
    // « J'aime » et commentaires du forum (après le démarrage : Supabase doit être initialisé)
    Future<void>.delayed(const Duration(seconds: 4), FeedbackNotifier.instance.start);
    // Les mêmes nouvelles sont vérifiées application fermée
    Future<void>.delayed(const Duration(seconds: 8), () async {
      await NotificationService().requestPermissionOnce();
      await BackgroundChecks.schedule();
      // Windows et Linux : la nouvelle version est signalée application fermée
      await DesktopUpdateWatcher.sync(enabled: BackgroundChecks.enabled(BackgroundChecks.updatesKey));
      // Les événements JW Hub sont rappelés dès qu'ils sont lus ou actualisés
      JwHubService.instance.addListener(AgendaNotifications.reschedule);
      await AgendaNotifications.reschedule();
    });

    // Filet de sécurité de la barre du bas (voir _resetStaleTransparency)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        _routerDelegate = GoRouter.of(context).routerDelegate;
        _routerDelegate!.addListener(_onRouterChanged);
      } catch (_) {}
    });
  }

  GoRouterDelegate? _routerDelegate;
  Timer? _staleTransparencyTimer;

  void _onRouterChanged() {
    _staleTransparencyTimer?.cancel();
    _staleTransparencyTimer = Timer(const Duration(milliseconds: 500), _resetStaleTransparency);
  }

  /// Page qui passe sous les barres système (barre du bas transparente) : vidéo, image, audio plein écran…
  static bool _isFullscreenPage(Widget? p) =>
      p is VideoPlayerPage ||
      p is SignLanguageDocumentPage ||
      p is PlaylistPlayerPage ||
      p is FullScreenImagePage ||
      p is FullscreenAudioPage;

  /// Restauration IMMÉDIATE de la barre du bas à la fermeture d'une page plein écran. Ne dépend ni du futur de
  /// showPage() (jamais résolu si la page a été reconstruite par une rotation) ni d'un minuteur.
  /// [remaining] : la page qui reste affichée sous celle qu'on quitte (null = racine de l'onglet).
  void _restoreBarsAfterFullscreen(Widget? remaining) {
    final bool remainingFullscreen = _isFullscreenPage(remaining);
    final bool hideBar =
        remaining is VideoPlayerPage || remaining is SignLanguageDocumentPage;
    toggleNavBarVisibility(!hideBar);
    toggleNavBarTransparent(remainingFullscreen);
  }

  /// Plus aucune page plein écran (vidéo / image) sur la pile alors que la barre du bas est restée transparente :
  /// arrive quand la page a été reconstruite pendant une rotation (portrait -> paysage -> portrait), car le futur de
  /// showPage() qui devait tout restaurer ne revient alors jamais. On rétablit une barre du bas opaque.
  void _resetStaleTransparency() {
    if (!mounted) return;
    final List<bool> list = navBarIsTransparentNotifier.value;
    // Source de vérité : le routeur (« une sous-page est-elle ouverte ? »), comme handleBack. Les pages
    // enregistrées dans pagesByNavigator et les drapeaux de barre peuvent rester périmés après une rotation.
    final bool subPageOpen;
    try {
      subPageOpen = GoRouter.of(context).canPop();
    } catch (_) {
      return;
    }

    final isFullscreenPage = _isFullscreenPage;

    final int i = currentNavigationBottomBarIndex.value;
    final pages = pagesByNavigator[i];

    if (subPageOpen) {
      final Widget? top = (pages == null || pages.isEmpty) ? null : pages.last;
      // Image plein écran : la barre du bas DOIT être transparente (par-dessus l'image). Après une rotation
      // portrait -> paysage -> portrait, la page est reconstruite et le drapeau pouvait être resté à « opaque ».
      // (Vidéo : gérée par le lecteur lui-même, layout empilé opaque inclus.)
      if (top is FullScreenImagePage && i < list.length && !list[i]) {
        final List<bool> newList = List<bool>.from(list);
        newList[i] = true;
        navBarIsTransparentNotifier.value = newList;
        _updateSystemUiMode(controlsVisible.value, false);
      }
      return;
    }

    // Plus aucune sous-page : on retire les pages plein écran restées dans la pile (leur showPage() ne
    // reviendra jamais) et on rétablit la barre du bas (visible et opaque).
    bool stale = list.any((t) => t);
    if (pages != null) {
      while (pages.isNotEmpty && isFullscreenPage(pages.last)) {
        pages.removeLast();
        stale = true;
      }
    }
    if (!stale) {
      // Retour d'une page de document défilée : la page web avait masqué les barres, et rien ne les a remises.
      if (!controlsVisible.value || BarsScroll.instance.progress.value < 1.0) {
        BarsScroll.instance.forceState(true);
        toggleNavBarVisibility(true);
      }
      return;
    }
    navBarIsTransparentNotifier.value = List<bool>.filled(list.length, false);
    toggleNavBarVisibility(true);
    _updateSystemUiMode(true, false);
  }

  AppLifecycleListener? _lifecycle;

  /// Ctrl+K (⌘K sur Mac) : recherche rapide.
  bool _onQuickSearchKey(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.keyK ||
        !(keyboard.isControlPressed || keyboard.isMetaPressed)) {
      return false;
    }
    // Une seule recherche : celle de l'accueil
    changeNavBarIndex(0);
    WidgetsBinding.instance.addPostFrameCallback((_) => SearchFocusService.request());
    return true;
  }

  void _checkPendingNotification() {
    StudyTracker.start();
    HardwareKeyboard.instance.addHandler(_onQuickSearchKey);
    _lifecycle = AppLifecycleListener(
      onHide: AppLock.onPaused,
      onShow: AppLock.onResumed,
      onResume: AutoBackup.runIfDue,
    );
    // Laisse le démarrage se terminer avant de compresser les données
    Future.delayed(const Duration(seconds: 20), AutoBackup.runIfDue);
    // Les rappels déjà programmés gardent l'ancien lien tant qu'ils ne sont pas reprogrammés
    Future.delayed(const Duration(seconds: 4), () {
      final prefs = AppSharedPreferences();
      if (isMobile() && prefs.getBibleReadingNotification()) {
        final time = prefs.getBibleReadingNotificationTime();
        NotificationService().scheduleBibleReadingReminder(hour: time.hour, minute: time.minute, silent: true);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = AppSharedPreferences().sharedPreferences;
      final pendingUrl = prefs.getString('pending_notification_url');
      if (pendingUrl != null && pendingUrl.isNotEmpty) {
        await prefs.remove('pending_notification_url');
        await Future.delayed(const Duration(milliseconds: 500));
        if (pendingUrl == BackgroundChecks.payloadHome) return;
        if (pendingUrl == BackgroundChecks.payloadUpdate) {
          await EveraryAutoUpdater.updateNow();
          return;
        }
        if (pendingUrl.startsWith(NewsLinks.prefix)) {
          NewsLinks.open(pendingUrl);
        } else if (pendingUrl.startsWith(FeedbackNotifier.payloadPrefix)) {
          FeedbackNotifier.instance.open(pendingUrl);
        } else if (pendingUrl.startsWith(EveraryLinks.scheme)) {
          EveraryLinks.open(pendingUrl);
        } else {
          DeeplinkService().processJwOrgUrl(pendingUrl);
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    init();
  }

  void init() {
    final double screenWidth = MediaQuery.of(context).size.width;

    floatingWidth.value = min(600, screenWidth - screenWidth / 3);
    // mettre au centre
    videoWindowOffset = Offset(
      screenWidth / 2 - floatingWidth.value / 2,
      screenWidth / 2 - floatingWidth.value / 2,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) TermsService.ensureAccepted(context);
    });
  }

  @override
  void dispose() {
    EverarySettings().showPreachingTab.removeListener(_onNavTabsChanged);
    EverarySettings().showSearchTab.removeListener(_onNavTabsChanged);
    _resizeDebounce?.cancel();
    _staleTransparencyTimer?.cancel();
    _routerDelegate?.removeListener(_onRouterChanged);
    // 1. On libère le lecteur vidéo s'il y en a un d'actif
    floatingController?.detach();
    if (floatingMediaController.value != null) {
      floatingMediaController.value!.dispose();
    }

    // 3. On libère nos ValueNotifier
    _lifecycle?.dispose();
    HardwareKeyboard.instance.removeHandler(_onQuickSearchKey);
    currentNavigationBottomBarIndex.dispose();
    isVideoFloating.dispose();
    floatingMediaController.dispose();
    currentFloatingMediaNotifier.dispose();
    navBarIsTransparentNotifier.dispose();
    audioWidgetVisible.dispose();
    noteWidgetVisible.dispose();
    controlsVisible.dispose();
    isRailExtended.dispose();
    floatingWidth.dispose();
    isFloatingHovered.dispose();

    super.dispose();
  }

  /// Force un rebuild + une frame : la fenêtre flottante s'affiche tout de suite,
  /// même au-dessus d'une WebView qui ne repeint pas d'elle-même.
  void refreshFloatingWindow() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.scheduleFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void toggleBottomNavBarVisibility(bool isVisible) {
    controlsVisible.value = isVisible;
    // Aligne la position des barres, sauf si la page web les pilote pendant un scroll
    BarsScroll.instance.syncToState(isVisible);
  }

  Future<void> toggleNavBarVisibility(
    bool isVisible, {
    bool hideSystemUi = true,
    bool isWebview = false,
    bool keepSystemBars = false,
  }) async {
    toggleBottomNavBarVisibility(isVisible);
    if (hideSystemUi) {
      await _updateSystemUiMode(
        isVisible,
        isWebview,
        keepSystemBars: keepSystemBars,
      );
    }
  }

  void toggleNavBarTransparent(bool isDisable) {
    final int currentIndex = currentNavigationBottomBarIndex.value;
    final List<bool> currentList = navBarIsTransparentNotifier.value;

    if (currentList[currentIndex] != isDisable) {
      final List<bool> newList = List<bool>.from(currentList);
      newList[currentIndex] = isDisable;

      navBarIsTransparentNotifier.value = newList;
      // Applique tout de suite le mode des barres système (edge-to-edge pour vidéo / image)
      _updateSystemUiMode(controlsVisible.value, false);
    }
  }

  void toggleAudioWidgetVisibility(bool isVisible) {
    audioWidgetVisible.value = isVisible;

    for (var keys
        in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.toggleAudioPlayer(isVisible);
        } else if (state is DailyTextPageState) {
          state.toggleAudioPlayer(isVisible);
        }
      }
    }
  }

  /// Vrai quand la page tout en haut de l'onglet courant est un lecteur vidéo
  /// (le widget de note ne doit pas s'afficher par-dessus).
  bool get isVideoPageOnTop {
    final pages = pagesByNavigator[currentNavigationBottomBarIndex.value];
    if (pages == null || pages.isEmpty) return false;
    final last = pages.last;
    return last is VideoPlayerPage || last is PlaylistPlayerPage;
  }

  void toggleNoteWidgetVisibility(bool isVisible) {
    noteWidgetVisible.value = isVisible;

    for (var keys
        in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;

        if (state is DocumentPageState) {
          state.toggleNoteWidget(isVisible);
        } else if (state is DailyTextPageState) {
          state.toggleNoteWidget(isVisible);
        }
      }
    }
  }

  // À ajouter dans MainPageState
  void setFullscreenMode(bool isFullscreen) {
    isFullScreenMode.value = isFullscreen;
    controlsVisible.value = !isFullscreen;
    BarsScroll.instance.syncToState(!isFullscreen);
  }

  /// Échap (desktop) : quitte le plein écran s'il y en a un (mode plein écran de l'app
  /// ou plein écran du lecteur vidéo). Retourne true si on en est sorti.
  /// Ne ferme JAMAIS la page ni le lecteur flottant.
  Future<bool> exitFullscreenIfAny() async {
    if (isFullScreenMode.value) {
      setFullscreenMode(false);
      return true;
    }

    final int index = widget.navigationShell.currentIndex;
    final pages = pagesByNavigator[currentNavigationBottomBarIndex.value];
    final keys = videoPageKeys[index];
    if (pages != null &&
        pages.isNotEmpty &&
        keys.isNotEmpty &&
        (pages.last is VideoPlayerPage || pages.last is PlaylistPlayerPage)) {
      final state = keys.last.currentState;
      if (state is VideoPlayerCoreState) {
        // Échap : sort seulement du plein écran (le bouton retour, lui, quitte la vidéo)
        return state.exitFullscreenOnly();
      }
    }
    return false;
  }

  /// Vrai quand on est sur la racine de l'onglet Accueil (aucune sous-page ouverte).
  bool get isOnHomeRoot {
    if (widget.navigationShell.currentIndex != 0) return false;
    final NavigatorState? nav = widget.branchNavigatorKeys[0].currentState;
    if (nav != null && nav.canPop()) return false;
    return !GoRouter.of(context).canPop();
  }

  void togglePopMenuOpen(bool isOpen) {
    if (_popMenuOpen != isOpen) {
      _popMenuOpen = isOpen;
    }
  }

  Future<void> _updateSystemUiMode(
    bool isVisible,
    bool isWebview, {
    bool keepSystemBars = false,
  }) async {
    // Écran fractionné : seules les barres de l'app se masquent, on ne touche pas à celles du système
    if (AppDimensions.isSplitWindow()) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
      );
      return;
    }
    // Mode « barres système conservées » (document / texte du jour) : seules l'app bar et la bottom nav se masquent
    // au scroll, les barres système restent visibles (même couleur que l'app bar / la bottom nav, voir _navBarOverlayStyle).
    if (keepSystemBars &&
        isWebview &&
        !EverarySettings().areSystemBarsTransparent) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
      );
      return;
    }
    if (!isVisible || EverarySettings().areSystemBarsTransparent) {
      // Mode plein écran total hors WebView
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else if (_currentTabTransparent) {
      // Vidéo / image : la page passe sous les barres système (transparentes), sans fond d'app gris derrière.
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
      );
    }
  }

  bool get _currentTabTransparent {
    final List<bool> list = navBarIsTransparentNotifier.value;
    final int i = currentNavigationBottomBarIndex.value;
    return i < list.length && list[i];
  }

  Future<void> handleBack<T>(
    BuildContext context, {
    T? result,
    bool isSubPage = true,
  }) async {
    if (_popMenuOpen) {
      togglePopMenuOpen(false);
      if (Navigator.of(context).canPop()) {
        context.pop(result);
      }
      return;
    }

    // 1. Récupération de l'index de l'onglet courant
    final int currentIndex = widget.navigationShell.currentIndex;

    // 2. Vérification de l'historique interne des WebViews de cet onglet spécifique
    final currentPages =
        pagesByNavigator[currentNavigationBottomBarIndex.value];
    final List<GlobalKey<State<StatefulWidget>>> currentTabWebKeys =
        webViewPageKeys[currentIndex];

    if (currentPages != null &&
        currentPages.isNotEmpty &&
        currentTabWebKeys.isNotEmpty) {
      final lastPage = currentPages.last;
      if (currentTabWebKeys.isNotEmpty &&
          (lastPage is DocumentPage || lastPage is DailyTextPage)) {
        final webViewPageState = currentTabWebKeys.last.currentState;

        if (webViewPageState is DocumentPageState) {
          if (!await webViewPageState.handleBackPress(fromPopScope: true)) {
            return;
          }
          currentTabWebKeys.removeLast();
        } else if (webViewPageState is DailyTextPageState) {
          if (!await webViewPageState.handleBackPress(fromPopScope: true)) {
            return;
          }
          currentTabWebKeys.removeLast();
        }
      }
    }

    // Même logique que ci-dessus, mais pour la page vidéo : un retour pendant
    // le plein écran n'en sort que du plein écran, il ne ferme pas la page.
    final List<GlobalKey<State<StatefulWidget>>> currentTabVideoKeys =
        videoPageKeys[currentIndex];

    if (currentPages != null &&
        currentPages.isNotEmpty &&
        currentTabVideoKeys.isNotEmpty) {
      final lastPage = currentPages.last;
      if (currentTabVideoKeys.isNotEmpty &&
          (lastPage is VideoPlayerPage || lastPage is PlaylistPlayerPage)) {
        final videoPageState = currentTabVideoKeys.last.currentState;

        if (videoPageState is VideoPlayerCoreState) {
          if (!await videoPageState.handleBackPress(fromPopScope: true)) {
            return;
          }
          currentTabVideoKeys.removeLast();
        }
      }
    }

    // On récupère le GoRouter complet pour inspecter l'URL actuelle
    final GoRouter router = GoRouter.of(context);

    if (!isWeb() && isDesktop()) {
      // Lecteur réduit en fenêtre flottante : le second écran doit garder la vidéo / l'image.
      if (!isVideoFloating.value) SecondaryDisplayService.resetToText();
      setFullscreenMode(false);

      /*
      if(await MultiWindowManager.current.isFullScreen()) {
        MultiWindowManager.current.setFullScreen(false);
      }
      */
    }

    // ✅ 1. Si nous sommes sur une vraie sous-route GoRouter globale (ex: /home/sub-page)
    if (router.canPop()) {
      // Page quittée / page qui restera dessous (lues AVANT le pop : showPage() ne les retire qu'après coup)
      final List<Widget>? stack =
          pagesByNavigator[currentNavigationBottomBarIndex.value];
      final Widget? leaving = (stack == null || stack.isEmpty) ? null : stack.last;
      final Widget? remaining = (stack == null || stack.length < 2)
          ? null
          : stack[stack.length - 2];

      router.pop(result);
      _updateSystemUiMode(true, false);

      if (_isFullscreenPage(leaving)) {
        // Retirée tout de suite de la pile : sinon, si le futur de showPage() ne revient pas (rotation), le
        // filet de sécurité croirait qu'une image est encore ouverte et remettrait la barre en transparent.
        removePageFromTab(leaving);
        _restoreBarsAfterFullscreen(remaining);
      }
      return;
    }

    // ✅ 2. GESTION DU RETOUR DEPUIS LE NAVIGATEUR IMBRIQUÉ DE L'ONGLET ACTIVE
    // On cible explicitement le Navigator de la branche courante via sa clé
    // dédiée. Utiliser Navigator.of(context) ici est ambigu : le "context"
    // passé peut être celui du shell (au-dessus des navigators de branche)
    // et donc ne pas correspondre au navigator qui a réellement la pile à
    // dépiler, surtout en cas d'appels rapprochés.
    final NavigatorState? localNavigator =
        widget.branchNavigatorKeys[currentIndex].currentState;

    if (localNavigator != null && localNavigator.canPop()) {
      localNavigator.pop(result);
      _updateSystemUiMode(true, false);

      // 🔴 CORRECTION : Différer la mise à jour pour éviter le conflit pendant le layout
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final List<bool> currentList = navBarIsTransparentNotifier.value;
        if (currentList[currentIndex] != false) {
          final List<bool> newList = List<bool>.from(currentList);
          newList[currentIndex] = false;
          navBarIsTransparentNotifier.value = newList;
          _updateSystemUiMode(true, false); // retour aux barres système normales
        }
      });

      return;
    }

    // ✅ 3. RETOUR À L'ONGLET HOME (Si on est au premier niveau d'un onglet secondaire)
    if (currentIndex != 0) {
      changeNavBarIndex(0);
    }
    // Si et SEULEMENT si on est déjà sur l'onglet Home (index 0), on propose de quitter
    else {
      if (isMobile()) {
        if (Personalization.confirmQuit) {
          _showExitConfirmationDialog(context);
        } else {
          await SystemNavigator.pop();
        }
      }
    }
  }

  void _showExitConfirmationDialog(BuildContext context) {
    showAppDialog(
      context: context,
      titleText: i18n().action_quit,
      contentText: i18n().message_quit_app,
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
        ),
        AppDialogButton(
          label: i18n().action_quit.toUpperCase(),
          closeDialog: true,
          onPressed: (_) async {
            await SystemNavigator.pop();
          },
        ),
      ],
    );
  }

  void returnToFirstPage(int index) {
    // 2. On vide le cache des clés Webview de cet onglet
    webViewPageKeys[index].clear();

    // 3. On remet la barre de navigation opaque
    final List<bool> currentList = navBarIsTransparentNotifier.value;
    if (currentList[index] != false) {
      final List<bool> newList = List<bool>.from(currentList);
      newList[index] = false;
      navBarIsTransparentNotifier.value = newList;
    }

    // 4. On réinitialise les sous-onglets internes de tes pages principales
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (index == 1) {
        GlobalKeyService.bibleKey.currentState?.goToTheBooksTab();
      } else if (index == 2) {
        GlobalKeyService.libraryKey.currentState?.goToThePubsTab();
      } else if (index == 3) {
        GlobalKeyService.workShipKey.currentState?.goToTheMeetingsTab();
      }
    });
  }

  void resetAllTabsExceptCurrent() {
    final int currentIndex = widget.navigationShell.currentIndex;

    for (int i = 0; i < widget.branchNavigatorKeys.length; i++) {
      if (i == currentIndex) continue;

      changeNavBarIndex(i, goToFirstPage: true);
    }

    changeNavBarIndex(currentIndex, goToFirstPage: false);
  }

  void changeNavBarIndex(int index, {bool goToFirstPage = false}) {
    if (isRailExtended.value) {
      isRailExtended.value = false;
    }

    currentNavigationBottomBarIndex.value = index;

    if (index == widget.navigationShell.currentIndex || goToFirstPage) {
      widget.navigationShell.goBranch(
        index,
        initialLocation:
            true, // Reset propre seulement au clic sur l'onglet actif
      );

      returnToFirstPage(index);
    } else {
      widget.navigationShell.goBranch(
        index,
        initialLocation:
            false, // Navigation standard, garde la mémoire sans reset !
      );
    }
  }

  void addPageToTab(Widget page) {
    pagesByNavigator.putIfAbsent(
      currentNavigationBottomBarIndex.value,
      () => [],
    );
    pagesByNavigator[currentNavigationBottomBarIndex.value]!.add(page);
  }

  /// Retire [page] de la pile de l'onglet (par identité : sans effet si déjà retirée, ce qui permet à
  /// handleBack ET à showPage() de l'appeler sans retirer une autre page). Sans argument : la dernière.
  void removePageFromTab([Widget? page]) {
    final list = pagesByNavigator[currentNavigationBottomBarIndex.value];
    if (list == null || list.isEmpty) return;
    if (page == null) {
      list.removeLast();
      return;
    }
    final int idx = list.lastIndexWhere((p) => identical(p, page));
    if (idx >= 0) list.removeAt(idx);
  }

  NavigatorState getCurrentState() {
    // Utilise le contexte de la page pour trouver le Navigator de l'onglet actif
    return Navigator.of(context);
  }

  /// Style de la barre de boutons Android : même couleur que la barre du bas de l'app, sur toutes les pages
  /// (sinon elle reste claire sur les pages sans WebView et sombre sur les autres).
  SystemUiOverlayStyle _navBarOverlayStyle(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color =
        theme.bottomNavigationBarTheme.backgroundColor ??
        theme.scaffoldBackgroundColor;
    final bool darkBar =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark;
    // Barres système conservées : la barre de statut prend aussi la couleur de l'app bar
    final bool keepBars =
        isMobile() && WebViewSettingsService().keepSystemBars.value;
    final Color topColor =
        theme.appBarTheme.backgroundColor ?? theme.scaffoldBackgroundColor;
    final bool darkTop =
        ThemeData.estimateBrightnessForColor(topColor) == Brightness.dark;
    // Vidéo / image plein écran : barres système transparentes, la page occupe tout l'écran.
    final int tab = widget.navigationShell.currentIndex;
    final List<bool> transparentTabs = navBarIsTransparentNotifier.value;
    if (tab < transparentTabs.length && transparentTabs[tab]) {
      return const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      );
    }
    return SystemUiOverlayStyle(
      statusBarColor: keepBars ? topColor : null,
      // Toujours précisé : sinon les icônes blanches d'une image ou vidéo restent sur un fond clair
      statusBarIconBrightness: darkTop ? Brightness.light : Brightness.dark,
      statusBarBrightness: darkTop ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: color,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: darkBar
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: WebViewSettingsService().keepSystemBars,
      builder: (context, _, _) => ValueListenableBuilder<List<bool>>(
        valueListenable: navBarIsTransparentNotifier,
        builder: (context, _, _) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: _navBarOverlayStyle(context),
          child: _buildShell(context),
        ),
      ),
    );
  }

  Widget _buildShell(BuildContext context) {
    return PopScope(
      canPop: false, // Bloque la fermeture automatique de l'application
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // Un composant ouvert (ex. recherche dans l'App bar) traite le retour en premier
        if (BackInterceptors.handle()) return;

        // Récupère l'état global de MainPage pour appeler handleBack
        final mainPageState = GlobalKeyService.mainPageKey.currentState;
        if (mainPageState != null) {
          // On utilise mainPageState.context qui est le bon contexte stable du shell
          await mainPageState.handleBack(mainPageState.context, result: result);
        }
      },
      child: DropTarget(
        onDragDone: (details) async {
          List<String> detectedUrls = [];
          List<XFile> realFiles =
              []; // Remplace dynamic par XFile (ou le type de ton package)

          for (final file in details.files) {
            final path = file.path;

            // Cas 1 : Le lien est directement dans le chemin (ex: Android/Web)
            if (path.startsWith('http://') || path.startsWith('https://')) {
              detectedUrls.add(path);
            }
            // Cas 2 : C'est un fichier de raccourci internet (ex: Windows .url)
            else if (path.toLowerCase().endsWith('.url')) {
              try {
                final content = await file.readAsString();
                // Extraction de l'URL à l'intérieur du fichier .url
                final regExp = RegExp(r'URL=(https?://[^\s]+)');
                final match = regExp.firstMatch(content);
                if (match != null) {
                  detectedUrls.add(match.group(1)!);
                }
              } catch (e) {
                print("Erreur lors de la lecture du lien : $e");
              }
            }
            // Cas 3 : C'est un vrai fichier (PDF, Image, etc.)
            else {
              realFiles.add(file);
            }
          }

          // --- Traitement du résultat ---

          // 1. Si des liens ont été trouvés
          if (detectedUrls.isNotEmpty) {
            for (String url in detectedUrls) {
              // On utilise le service de DeepLink pour gérer l'ouverture
              await DeeplinkService().processJwOrgUrl(url);
            }
          }

          // 2. Si de vrais fichiers ont été trouvés en même temps
          if (realFiles.isNotEmpty) {
            importFiles(context, realFiles);
          }
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          extendBody: true,
          extendBodyBehindAppBar: true,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final bool isLargeScreen = AppDimensions.isLargeScreen();
              _checkLayoutClassChanged(isLargeScreen, constraints);
              return isLargeScreen
                  ? Stack(
                      children: [
                        // CONTENU PRINCIPAL
                        Stack(
                          children: [
                            _buildMainContent(),
                            _buildFloatingControls(),

                            // Écoute l'état de la vidéo flottante et extrait l'instance du Player
                            ValueListenableBuilder<bool>(
                              valueListenable: isVideoFloating,
                              builder: (context, isFloating, child) {
                                if (!isFloating) return const SizedBox.shrink();

                                return ValueListenableBuilder<Player?>(
                                  valueListenable: floatingMediaController,
                                  builder: (context, playerInstance, child) {
                                    if (playerInstance == null) {
                                      return const SizedBox.shrink();
                                    }
                                    return _buildFloatingVideoWindow(
                                      playerInstance,
                                    );
                                  },
                                );
                              },
                            ),

                            ValueListenableBuilder<bool>(
                              valueListenable: ChronometerService().isFloating,
                              builder: (context, isFloating, child) {
                                if (!isFloating) return const SizedBox.shrink();
                                return _buildFloatingChronoWindow();
                              },
                            ),
                          ],
                        ),

                        if (isDesktop()) _buildSideBar(context),
                      ],
                    )
                  : Stack(
                      children: [
                        _buildMainContent(),
                        _buildFloatingControls(),

                        // Écoute également ici pour le mode non-LargeScreen
                        ValueListenableBuilder<bool>(
                          valueListenable: isVideoFloating,
                          builder: (context, isFloating, child) {
                            if (!isFloating) return const SizedBox.shrink();

                            return ValueListenableBuilder<Player?>(
                              valueListenable: floatingMediaController,
                              builder: (context, playerInstance, child) {
                                if (playerInstance == null) {
                                  return const SizedBox.shrink();
                                }
                                return _buildFloatingVideoWindow(
                                  playerInstance,
                                );
                              },
                            );
                          },
                        ),

                        ValueListenableBuilder<bool>(
                          valueListenable: ChronometerService().isFloating,
                          builder: (context, isFloating, child) {
                            if (!isFloating) return const SizedBox.shrink();
                            return _buildFloatingChronoWindow();
                          },
                        ),
                      ],
                    );
            },
          ),
        ),
      ),
    );
  }

  // --- REDIMENSIONNEMENT : forcer la mise à jour des widgets « figés » ---
  //
  // AppDimensions.isLargeScreen() / getTopPadding() / itemHeight()... lisent la taille
  // SANS abonner le widget qui les appelle (pas de MediaQuery.of(context) chez lui).
  // Résultat : quand la fenêtre change de catégorie (tablette redimensionnée, split
  // screen, rotation), un widget déjà construit (app bar, pages gardées par GoRouter,
  // widgets passés en `child`...) n'est PAS reconstruit et garde les anciennes tailles.
  // Quand la « classe » de mise en page change, on marque donc tout l'arbre à reconstruire.
  String? _layoutSignature;
  Size? _lastLayoutSize;
  Timer? _resizeDebounce;

  void _checkLayoutClassChanged(
    bool isLargeScreen,
    BoxConstraints constraints,
  ) {
    final bool landscape = constraints.maxWidth > constraints.maxHeight;
    final String signature =
        '$isLargeScreen|$landscape|${constraints.maxWidth >= kSearchResultsScreenWidth}';

    final String? previous = _layoutSignature;
    _layoutSignature = signature;

    // Redimensionnement continu (barre centrale du split-screen, fenêtre flottante) : la
    // taille change sans que la « classe » change. Les widgets qui lisent la taille sans
    // s'abonner (AppDimensions...) gardent alors leurs anciennes valeurs. Quand le
    // redimensionnement s'arrête (150 ms sans nouvelle taille), on reconstruit tout l'arbre.
    final Size size = Size(constraints.maxWidth, constraints.maxHeight);
    final bool sizeChanged = _lastLayoutSize != null && _lastLayoutSize != size;
    _lastLayoutSize = size;
    if (sizeChanged) {
      _resizeDebounce?.cancel();
      _resizeDebounce = Timer(const Duration(milliseconds: 150), () {
        if (mounted) _rebuildEntireTree();
      });
    }

    if (previous == null || previous == signature) return;

    // Changement de classe : reconstruction hors phase de build. Sur mobile (rotation) on attend
    // que la rotation soit terminée (surfaces vidéo / WebView redimensionnées) avant de tout
    // reconstruire : reconstruire pendant la transition laissait un écran gris.
    _resizeDebounce?.cancel();
    _resizeDebounce = Timer(
      isDesktop() ? const Duration(milliseconds: 16) : const Duration(milliseconds: 350),
      () {
        if (mounted) _rebuildEntireTree();
      },
    );
  }

  void _rebuildEntireTree() {
    if (!mounted) return;
    // Jamais pendant une phase de construction / de mise en page : une rotation déclenche
    // plusieurs recalculs et un markNeedsBuild() à ce moment-là lève une assertion (écran rouge
    // en debug, arbre vide). On reporte à la fin du frame courant.
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks ||
        phase == SchedulerPhase.transientCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _rebuildEntireTree());
      return;
    }

    void rebuild(Element element) {
      // Éléments détachés / en cours de démontage pendant la rotation : on les ignore
      if (!element.mounted) return;
      try {
        element.markNeedsBuild();
      } catch (_) {
        return;
      }
      element.visitChildren(rebuild);
    }

    try {
      WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
    } catch (_) {}
    // Après une rotation : la barre du bas ne doit pas rester transparente si plus aucune page plein écran n'est ouverte
    _onRouterChanged();
  }

  // --- 1. LE CONTENU (INDEXEDSTACK) ---
  Widget _buildMainContent() {
    return Positioned.fill(child: widget.navigationShell);
  }

  Widget _buildSideBar(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: isFullScreenMode,
      builder: (context, isFullscreen, _) {
        return isFullscreen
            ? const SizedBox.shrink()
            : ValueListenableBuilder(
                valueListenable: isRailExtended,
                builder: (context, isExtended, _) {
                  return ValueListenableBuilder<int>(
                    valueListenable: currentNavigationBottomBarIndex,
                    builder: (context, currentIndex, _) {
                      final bool isDark =
                          Theme.of(context).brightness == Brightness.dark;
                      return Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start, // Aligne tout à gauche
                        children: [
                          // --- 1. LE BOUTON MENU (TOUJOURS 50px) ---
                          SizedBox(
                            width: kNavigationBarWidth,
                            height: kNavigationBarWidth - 1,
                            child: Material(
                              // On récupère la couleur de fond du thème
                              color: Theme.of(context)
                                  .bottomNavigationBarTheme
                                  .backgroundColor,
                              child: InkWell(
                                onTap: () => isRailExtended.value =
                                    !isRailExtended.value,
                                // splashColor et highlightColor peuvent être personnalisés ici
                                child: Center(
                                  child: Icon(
                                    JwIcons.menu,
                                    color: isDark
                                        ? AppColors.white
                                        : AppColors.black,
                                  ),
                                ),
                              ),
                            ),
                          ), // Fin de SizedBox (La virgule sépare correctement cet élément du Container suivant dans le Column)
                          // --- 2. LE RESTE DU RAIL (QUI PEUT S'ÉTENDRE) ---
                          // On utilise un Container ici pour que le fond et le Divider s'étendent
                          AnimatedContainer(
                            duration: kThemeAnimationDuration,
                            curve: Curves.easeInOut,
                            width: isExtended ? 200 : kNavigationBarWidth,
                            color: Theme.of(context)
                                .bottomNavigationBarTheme
                                .backgroundColor,
                            child: Divider(
                              height: 1,
                              thickness: 1,
                              color: isDark
                                  ? AppColors.grey333333
                                  : AppColors.greyC0C0C0,
                              indent: 0,
                              endIndent: 0,
                            ),
                          ),

                          // Rail "à la Windows" : icônes seules quand il est replié,
                          // icônes + texte quand on clique sur les 3 traits.
                          Expanded(
                            child: AnimatedContainer(
                              duration: kThemeAnimationDuration,
                              curve: Curves.easeInOut,
                              width: isExtended ? 200 : kNavigationBarWidth,
                              color: Theme.of(context)
                                  .bottomNavigationBarTheme
                                  .backgroundColor,
                              child: ClipRect(
                                child: ScrollConfiguration(
                                  behavior: ScrollConfiguration.of(context)
                                      .copyWith(scrollbars: false),
                                  child: SingleChildScrollView(
                                    child: Column(
                                      children: [
                                        const SizedBox(height: 4),
                                        for (final int i in _visibleBranches())
                                          _buildRailItem(
                                            context,
                                            item: _navBarItems()[i],
                                            selected: i == currentIndex,
                                            isDark: isDark,
                                            onTap: () => changeNavBarIndex(i),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              );
      },
    );
  }

  // --- 3. LES CONTRÔLES FLOTTANTS (AUDIO + NAV BAR MOBILE) ---
  Widget _buildFloatingControls() {
    return ValueListenableBuilder<bool>(
      valueListenable: controlsVisible,
      builder: (context, isVisible, _) {
        return IgnorePointer(
          ignoring: !isVisible,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 0),
            opacity: isVisible ? 1.0 : 0.0,
            child: ValueListenableBuilder<List<bool>>(
              valueListenable: navBarIsTransparentNotifier,
              builder: (context, navBarTransparentList, _) {
                // Utilisation de l'index réel fourni par le State de GoRouter
                final int currentIndex = widget.navigationShell.currentIndex;
                final bool isTransparent = navBarTransparentList[currentIndex];
                final double screenWidth = MediaQuery.of(context).size.width;

                // Détermination du format d'affichage (Desktop vs Mobile)
                final bool isLargeScreen =
                    isDesktop() && screenWidth >= kLargeScreenWidth;
                final double startPadding = isLargeScreen
                    ? kNavigationBarWidth
                    : 0;
                final double bottomPadding = isLargeScreen
                    ? 0
                    : AppDimensions.getBottomPadding();

                return Align(
                  alignment: Alignment.bottomCenter,
                  // Suit le scroll de la page : la barre du bas descend hors de l'écran
                  child: BarsScrollTranslate(
                    fromTop: false,
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(start: startPadding),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. COMPOSANT NOTE WIDGET
                          ValueListenableBuilder<bool>(
                            valueListenable: noteWidgetVisible,
                            builder: (context, noteVisible, child) {
                              // Visible même quand la barre de navigation est transparente
                              // (ex. FullScreenImagePage) ; masqué avec le reste via controlsVisible.
                              // Jamais par-dessus une vidéo.
                              if (!noteVisible || isVideoPageOnTop) {
                                return const SizedBox.shrink();
                              }
                              return child!;
                            },
                            child: const NoteWidget(),
                          ),

                          // 2. COMPOSANT AUDIO WIDGET
                          ValueListenableBuilder<bool>(
                            valueListenable: audioWidgetVisible,
                            builder: (context, audioVisible, child) {
                              if (!audioVisible || isTransparent) {
                                return const SizedBox.shrink();
                              }
                              return child!;
                            },
                            child: const MediaPlayerWidget(),
                          ),

                          // 3. BARRE DE NAVIGATION (Uniquement sur écran standard / mobile)
                          if (!isLargeScreen) ...[
                            Container(
                              color: isTransparent
                                  ? Colors.transparent
                                  : Theme.of(context)
                                            .bottomNavigationBarTheme
                                            .backgroundColor ??
                                        Theme.of(context)
                                            .scaffoldBackgroundColor,
                              // Vidéo / image : la zone sous la barre (geste système) est peinte en noir,
                              // sinon le fond gris de l'app transparaît sous les barres système.
                              padding: EdgeInsets.only(
                                bottom: bottomPadding,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  LongPressBottomNavBar(
                                    // Position dans la liste des onglets visibles
                                    currentIndex: _visibleBranches()
                                        .indexOf(currentIndex)
                                        .clamp(
                                          0,
                                          _visibleBranches().length - 1,
                                        ),
                                    type: BottomNavigationBarType.fixed,
                                    backgroundColor: isTransparent
                                        ? Colors.transparent
                                        : Theme.of(context)
                                              .bottomNavigationBarTheme
                                              .backgroundColor,
                                    selectedItemColor: Theme.of(context)
                                        .bottomNavigationBarTheme
                                        .selectedItemColor,
                                    unselectedItemColor: isTransparent
                                        ? AppColors.white
                                        : Theme.of(context)
                                              .bottomNavigationBarTheme
                                              .unselectedItemColor,
                                    selectedLabelStyle: const TextStyle(
                                      fontSize: 9,
                                    ),
                                    unselectedLabelStyle: const TextStyle(
                                      fontSize: 8.0,
                                    ),
                                    onTap: (index) => changeNavBarIndex(
                                      _visibleBranches()[index],
                                    ),
                                    onLongPress: (position) {
                                      // Position visible -> index de branche réel
                                      final int index =
                                          _visibleBranches()[position];
                                      // On change d'onglet via GoRouter si l'utilisateur maintient un autre onglet
                                      if (index != currentIndex) {
                                        changeNavBarIndex(index);
                                      }

                                      HapticFeedback.lightImpact();

                                      // Affichage du dialogue d'historique avec le contexte courant
                                      HistoryDatabase().showHistoryDialog(
                                        context,
                                        bottomBarIndex: index,
                                      );
                                    },
                                    items: [
                                      for (final int i in _visibleBranches())
                                        _navBarItems()[i],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // --- ONGLETS VISIBLES ---
  /// Index de la branche « Prédication » dans la navigation.
  static const int _preachingBranchIndex = 4;

  static const int _searchBranchIndex = 6;

  /// Index des branches affichées dans la barre (les autres sont masquées
  /// par les préférences d'affichage, mais restent présentes dans le router).
  List<int> _visibleBranches() {
    final bool showPreaching = EverarySettings().showPreachingTab.value;
    return [
      for (int i = 0; i < 7; i++)
        if ((showPreaching || i != _preachingBranchIndex) &&
            (i != _searchBranchIndex || EverarySettings().showSearchTab.value))
          i,
    ];
  }

  /// Appelé quand une préférence d'affichage des onglets change.
  void _onNavTabsChanged() {
    if (!mounted) return;
    // Si l'onglet masqué est affiché, on revient à l'accueil.
    if (!_visibleBranches().contains(widget.navigationShell.currentIndex)) {
      changeNavBarIndex(0);
    }
    setState(() {});
  }

  // --- HELPERS POUR LES ITEMS ---
  /// Items de TOUTES les branches (indexés par index de branche).
  List<BottomNavigationBarItem> _navBarItems() {
    return [
      BottomNavigationBarItem(
        icon: const Icon(JwIcons.home),
        activeIcon: const Icon(JwIcons.home__fill),
        label: i18n().navigation_home,
      ),
      BottomNavigationBarItem(
        icon: const Icon(JwIcons.bible),
        activeIcon: const Icon(JwIcons.bible__fill),
        label: i18n().navigation_bible,
      ),
      BottomNavigationBarItem(
        icon: const Icon(JwIcons.publication_video_music),
        activeIcon: const Icon(JwIcons.publication_video_music__fill),
        label: i18n().navigation_library,
      ),
      BottomNavigationBarItem(
        icon: const Icon(JwIcons.speaker_audience),
        activeIcon: const Icon(JwIcons.speaker_audience__fill),
        label: i18n().navigation_workship,
      ),
      BottomNavigationBarItem(
        icon: const Icon(JwIcons.persons_doorstep),
        activeIcon: const Icon(JwIcons.persons_doorstep__fill),
        label: i18n().navigation_predication,
      ),
      BottomNavigationBarItem(
        icon: const Icon(JwIcons.person_studying),
        activeIcon: const Icon(JwIcons.person_studying__fill),
        label: i18n().navigation_personal,
      ),
      BottomNavigationBarItem(
        icon: const Icon(JwIcons.magnifying_glass),
        activeIcon: const Icon(JwIcons.magnifying_glass__fill),
        label: i18n().action_search,
      ),
    ];
  }

  // Un item du rail latéral : icône dans une zone fixe de kNavigationBarWidth,
  // puis le texte (visible seulement quand le rail est déplié, coupé sinon).
  Widget _buildRailItem(
    BuildContext context, {
    required BottomNavigationBarItem item,
    required bool selected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final navTheme = Theme.of(context).bottomNavigationBarTheme;
    final Color selectedColor =
        navTheme.selectedItemColor ?? Theme.of(context).colorScheme.primary;
    final Color unselectedColor =
        navTheme.unselectedItemColor ??
        (isDark ? AppColors.white : AppColors.black);

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 46,
        child: Stack(
          children: [
            if (selected)
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: kNavigationBarWidth,
                  height: 32,
                  child: Material(
                    color: selectedColor,
                    shape: const LeftLineIndicator(),
                  ),
                ),
              ),
            Row(
              children: [
                SizedBox(
                  width: kNavigationBarWidth,
                  child: Center(
                    child: IconTheme(
                      data: IconThemeData(
                        size: 24,
                        color: selected ? selectedColor : unselectedColor,
                      ),
                      child: item.icon,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    item.label ?? '',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? AppColors.white : AppColors.black,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingVideoWindow(Player player) {
    final screenSize = MediaQuery.of(context).size;
    final bool isNavigationBarVisible =
        AppDimensions.isLargeScreen() && isDesktop();

    final controller = _mediaKitVideoController ?? MediaKitSetup.createVideoController(player);

    return ValueListenableBuilder<double>(
      valueListenable: floatingWidth,
      builder: (context, width, _) {
        final height = width / (16 / 9);
        final double scale = (width / 250).clamp(0.8, 1.5);

        return Positioned(
          left: videoWindowOffset.dx,
          top: videoWindowOffset.dy,
          child: MouseRegion(
            onEnter: isDesktop() ? (_) => isFloatingHovered.value = true : null,
            onExit: isDesktop() ? (_) => isFloatingHovered.value = false : null,
            child: GestureDetector(
              onTap: isDesktop()
                  ? null
                  : () => isFloatingHovered.value = !isFloatingHovered.value,
              onPanUpdate: (details) {
                setState(() {
                  final double maxX = screenSize.width - width;
                  final double maxY = screenSize.height - height;
                  final newOffset = videoWindowOffset + details.delta;

                  videoWindowOffset = isNavigationBarVisible
                      ? Offset(
                          newOffset.dx.clamp(0.0 + kNavigationBarWidth, maxX),
                          newOffset.dy.clamp(0.0, maxY),
                        )
                      : Offset(
                          newOffset.dx.clamp(0.0, maxX),
                          newOffset.dy.clamp(
                            isDesktop() ? kNavigationBarWidth : 0,
                            maxY -
                                (isDesktop() ? kBottomNavigationBarHeight : 0),
                          ),
                        );
                });
              },
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: AppColors.black,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  boxShadow: [
                    const BoxShadow(
                      blurRadius: 15,
                      color: AppColors.grey111111,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: floatingController == null
                            ? (currentFloatingMedia is Audio
                                  // Audio : la pochette remplace la vidéo noire
                                  ? _buildFloatingAudioCover(
                                      currentFloatingMedia!,
                                    )
                                  : Video(
                                      controller: _mediaKitVideoController!,
                                      controls: NoVideoControls, // Pas de contrôles natifs encombrants en mode mini
                                    ))
                            : ValueListenableBuilder<VideoPlayerCoreMedia>(
                                valueListenable:
                                    floatingController!.currentNotifier,
                                builder: (context, current, _) {
                                  // Une image de playlist remplace la vidéo dans la fenêtre
                                  if (current.isImage &&
                                      current.imagePath != null) {
                                    return Image.file(
                                      File(current.imagePath!),
                                      fit: BoxFit.contain,
                                    );
                                  }
                                  // Audio : la pochette remplace la vidéo noire
                                  if (current.media is Audio) {
                                    return _buildFloatingAudioCover(
                                      current.media,
                                    );
                                  }
                                  return Video(
                                    controller: _mediaKitVideoController!,
                                    controls: NoVideoControls,
                                  );
                                },
                              ),
                      ),

                      // Overlay contrôles avec IgnorePointer pour bloquer les clics si invisible
                      ValueListenableBuilder<bool>(
                        valueListenable: isFloatingHovered,
                        builder: (context, hovered, _) {
                          return IgnorePointer(
                            ignoring: !hovered, // Bloque les clics si hovered est false
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: hovered ? 1.0 : 0.0,
                              child: Container(
                                color: AppColors.black.withValues(alpha: 0.6),
                                child: Stack(
                                  children: [
                                    // 1. Bouton Fullscreen
                                    Align(
                                      alignment: Alignment.center,
                                      child: IconButton(
                                        icon: Icon(
                                          Icons.fullscreen,
                                          color: AppColors.white,
                                          size: 28 * scale,
                                        ),
                                        onPressed: _reopenVideoPage,
                                      ),
                                    ),

                                    // 2. Contrôles
                                    Align(
                                      alignment: Alignment.bottomCenter,
                                      child: Padding(
                                        padding: EdgeInsets.only(
                                          bottom: 8.0 * scale,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            ..._buildFloatingTransport(
                                              controller,
                                              scale,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    // 3. Bouton Fermer
                                    Positioned(
                                      top: 8,
                                      right: 2,
                                      child: IconButton(
                                        icon: Icon(
                                          JwIcons.x,
                                          color: AppColors.white,
                                          size: 20 * scale,
                                        ),
                                        onPressed: closeFloatingPlayer,
                                      ),
                                    ),

                                    // 4. Poignée Redimensionnement
                                    Positioned(
                                      bottom: -3,
                                      right: -3,
                                      child: GestureDetector(
                                        onPanUpdate: (details) {
                                          double newWidth =
                                              (floatingWidth.value +
                                                      details.delta.dx)
                                                  .clamp(
                                                    175.0,
                                                    min(600, screenSize.width),
                                                  );
                                          floatingWidth.value = newWidth;
                                        },
                                        child: Padding(
                                          padding: EdgeInsets.all(8.0 * scale),
                                          child: Transform.flip(
                                            flipX: true,
                                            child: Icon(
                                              JwIcons.arrows_outward,
                                              color: AppColors.white,
                                              size: 18 * scale,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Pochette d'un audio dans la fenêtre flottante (carré centré, hauteur de la fenêtre).
  Widget _buildFloatingAudioCover(m.Media media) {
    final String? source =
        (media.imagePath != null && media.imagePath!.isNotEmpty)
        ? media.imagePath
        : (media.images?.squareFullSizeImageUrl ??
              media.images?.squareImageUrl ??
              media.images?.extraWideImageUrl ??
              media.images?.wideImageUrl);

    final Widget placeholder = Container(
      color: AppColors.grey292929,
      child: const Center(
        child: Icon(
          JwIcons.headphones__simple,
          color: AppColors.white,
          size: 40,
        ),
      ),
    );

    Widget image;
    if (source == null || source.isEmpty) {
      image = placeholder;
    } else if (source.startsWith('http')) {
      image = Image.network(
        source,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      image = Image.file(
        File(
          source.startsWith('file://')
              ? Uri.parse(source).toFilePath()
              : source,
        ),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }

    return Center(child: AspectRatio(aspectRatio: 1, child: image));
  }

  Widget _buildFloatingChronoWindow() {
    final chronoService = ChronometerService();
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;

    // Même logique que la vidéo flottante : sur desktop grand écran, la barre
    // latérale est visible et le chrono ne doit pas passer dessous.
    final bool isNavigationBarVisible =
        AppDimensions.isLargeScreen() && isDesktop() && !isFullScreenMode.value;
    final double minX = isNavigationBarVisible ? kNavigationBarWidth : 0.0;
    final double minY = (!isNavigationBarVisible && isDesktop())
        ? kNavigationBarWidth
        : 0.0;
    final double bottomReserved = (!isNavigationBarVisible && isDesktop())
        ? kBottomNavigationBarHeight
        : 0.0;

    return ValueListenableBuilder<double>(
      valueListenable: chronoFloatingWidth,
      builder: (context, width, _) {
        // Échelle calculée par rapport à la base de 120
        final double scale = (width / 120.0).clamp(0.8, 2.25);

        // La hauteur et la largeur évoluent en parfaite synchronisation
        final double actualWidth = width;
        final double actualHeight = 25.0 * scale;

        // Recadre aussi la position courante (ex. fenêtre redimensionnée,
        // position initiale, sidebar qui réapparaît).
        final double maxXPos = max(minX, screenSize.width - actualWidth);
        final double maxYPos = max(
          minY,
          screenSize.height - actualHeight - bottomReserved,
        );
        final double posX = chronoWindowOffset.dx.clamp(minX, maxXPos);
        final double posY = chronoWindowOffset.dy.clamp(minY, maxYPos);

        return Positioned(
          left: posX,
          top: posY,
          child: GestureDetector(
            onTap: () async {
              chronoService.isFloating.value = false;
              await showPage(const ChronometerPage());
              chronoService.isFloating.value = true;
            },
            // 1. Détection du début du geste
            onPanStart: (details) {
              final double localX = details.localPosition.dx;
              final double localY = details.localPosition.dy;

              // Détection dans le coin bas-droite (les 25px les plus proches du coin)
              _chronoIsResizing =
                  (localX > (actualWidth - 25 * scale)) &&
                  (localY > (actualHeight - 20 * scale));
              _chronoDragRaw = Offset(posX, posY);
            },
            // 2. Traitement du glissement
            onPanUpdate: (details) {
              if (_chronoIsResizing) {
                // REDIMENSIONNEMENT HOMOTHÉTIQUE (Proportionnel)
                double delta = details.delta.dx != 0
                    ? details.delta.dx
                    : details.delta.dy;

                // Limites de largeur : min 110px, max 280px (ou taille écran)
                double newWidth = (chronoFloatingWidth.value + delta).clamp(
                  120.0,
                  min(270.0, screenSize.width - 20),
                );

                chronoFloatingWidth.value = newWidth;
              } else {
                // DÉPLACEMENT LIBRE (Drag & Drop)
                _chronoDragRaw += details.delta;
                setState(() {
                  final double maxX = max(minX, screenSize.width - actualWidth);
                  final double maxY = max(
                    minY,
                    screenSize.height - actualHeight - bottomReserved,
                  );
                  chronoWindowOffset = Offset(
                    _chronoDragRaw.dx.clamp(minX, maxX),
                    _chronoDragRaw.dy.clamp(minY, maxY),
                  );
                });
              }
            },
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(8 * scale),
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[850]
                  : AppColors.white,
              child: Container(
                width: actualWidth,
                height: actualHeight,
                padding: EdgeInsets.symmetric(
                  horizontal: 5 * scale,
                  vertical: 2 * scale,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8 * scale),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.5),
                    width: 1 * scale,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Icône + Temps (Format mm:ss)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          JwIcons.stopwatch,
                          color: theme.primaryColor,
                          size: 12 * scale,
                        ),
                        SizedBox(width: 3 * scale),
                        ValueListenableBuilder<String>(
                          valueListenable: chronoService.formattedTime,
                          builder: (context, timeText, _) {
                            return Text(
                              timeText,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 11 * scale,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    // Groupe des 3 Boutons d'action
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Reset
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.all(1.5 * scale),
                          tooltip: "Repartir de zéro",
                          icon: Icon(
                            JwIcons.arrow_circular_left,
                            color: theme.hintColor,
                            size: 11 * scale,
                          ),
                          onPressed: () {
                            setState(() {
                              chronoService.reset();
                            });
                          },
                        ),

                        SizedBox(width: 1 * scale),

                        // Play / Pause
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.all(1.5 * scale),
                          icon: Icon(
                            chronoService.stopwatch.isRunning
                                ? JwIcons.pause
                                : JwIcons.play,
                            color: theme.hintColor,
                            size: 12 * scale,
                          ),
                          onPressed: () {
                            setState(() {
                              chronoService.startStop();
                            });
                          },
                        ),

                        SizedBox(width: 1 * scale),

                        // Close
                        IconButton(
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.all(1.5 * scale),
                          icon: Icon(
                            JwIcons.x,
                            size: 11 * scale,
                            color: theme.hintColor,
                          ),
                          onPressed: () {
                            chronoService.isFloating.value = false;
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Boutons précédent / lecture-pause / suivant de la fenêtre flottante.
  List<Widget> _buildFloatingTransport(
    VideoController controller,
    double scale,
  ) {
    final fc = floatingController;

    // Ancien comportement (aucun contrôleur de file de lecture)
    if (fc == null) {
      return [
        IconButton(
          icon: Icon(
            JwIcons.triangle_to_bar_left,
            color: AppColors.white,
            size: 24 * scale,
          ),
          onPressed: () => controller.player.seek(Duration.zero),
        ),
        IconButton(
          icon: Icon(
            controller.player.state.playing ? JwIcons.pause : JwIcons.play,
            color: AppColors.white,
            size: 30 * scale,
          ),
          onPressed: () {
            controller.player.playOrPause();
            setState(() {});
          },
        ),
      ];
    }

    return [
      ValueListenableBuilder<VideoPlayerCoreMedia>(
        valueListenable: fc.currentNotifier,
        builder: (context, _, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  JwIcons.triangle_to_bar_left,
                  color: AppColors.white,
                  size: 24 * scale,
                ),
                onPressed: fc.previous,
              ),
              ValueListenableBuilder<bool>(
                valueListenable: fc.playingNotifier,
                builder: (context, playing, _) => IconButton(
                  icon: Icon(
                    playing ? JwIcons.pause : JwIcons.play,
                    color: AppColors.white,
                    size: 30 * scale,
                  ),
                  onPressed: fc.togglePlay,
                ),
              ),
              IconButton(
                icon: Icon(
                  JwIcons.triangle_to_bar_right,
                  color: fc.hasNext
                      ? AppColors.white
                      : AppColors.white.withValues(alpha: 0.3),
                  size: 24 * scale,
                ),
                onPressed: fc.hasNext ? fc.next : null,
              ),
            ],
          );
        },
      ),
    ];
  }

  /// Ferme la fenêtre flottante : libère la notification, le second écran et le Player.
  Future<void> closeFloatingPlayer() async {
    final player = floatingMediaController.value;

    floatingController?.detach();
    floatingController = null;

    // On relâche proprement la notification AVANT de détruire le player.
    final handler = MediaPlayer().audioHandler;
    if (handler != null && player != null) {
      await handler.stop();
      handler.release(player);
    }

    SecondaryDisplayService.resetToText();

    isVideoFloating.value = false;
    floatingMediaController.value = null;
    currentFloatingMedia = null;

    // Laisse le temps au second écran de retirer son widget Video avant la destruction.
    if (SecondaryDisplayService.isOpen) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    player?.dispose();
  }

  Future<void> _reopenVideoPage() async {
    final player = floatingMediaController.value;
    final media = currentFloatingMedia;
    final fc = floatingController;

    if (player == null || media == null) return;

    isVideoFloating.value = false;

    // Le lecteur plein écran reprend la file de lecture, l'élément courant et le Player sans coupure.
    final VideoPlayerCoreMedia? current = fc?.current;
    final queue = fc?.queue;
    final videoController = fc?.videoController;
    fc?.detach();

    await showPage(
      VideoPlayerPage(
        media: current?.media ?? media,
        initialCoreMedia: current,
        queue: queue,
        existingPlayer: player,
        existingVideoController: videoController,
      ),
    );

    // Si l'utilisateur n'a pas ré-enclenché le mode flottant depuis la page de lecture
    if (!isVideoFloating.value) {
      floatingMediaController.value = null;
      currentFloatingMedia = null;
      floatingController = null;

      MediaPlayer().audioHandler?.release(player);
      Future<void>.delayed(const Duration(milliseconds: 600), player.dispose);
    }
  }
}
