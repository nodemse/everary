import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/features/settings/personalization.dart';
import 'dart:async';
import 'dart:ui';

import 'package:everary/features/study/prep_reminder.dart';
import 'package:everary/shared/widgets/lock_gate.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/shell/page_transition_override.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:everary/shared/widgets/right_click_region.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations;
import 'package:go_router/go_router.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:provider/provider.dart';

import 'package:everary/app/localization/language_fallback_delegate.dart';
import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/app/services/config/app_settings_controller.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/search_focus_service.dart';
import 'package:everary/app/shell/main_page.dart';
import 'package:everary/app/startup/splash_screen.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_theme.dart';
import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/media_collections_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/pub_collections_database.dart';
import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/app_config.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/features/audio/pages/fullscreen_audio_page.dart';
import 'package:everary/features/bible/pages/bible_page.dart';
import 'package:everary/features/blocked/blocked_page.dart';
import 'package:everary/features/daily_text/pages/daily_text_page.dart';
import 'package:everary/features/document/pages/document_page.dart';
import 'package:everary/features/home/pages/home_page.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/library/pages/library_page.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/personal/pages/personal_page.dart';
import 'package:everary/features/predication/pages/predication_page.dart';
import 'package:everary/features/video/pages/video_player_page.dart';
import 'package:everary/features/workship/pages/workship_page.dart';
import 'package:everary/i18n/localization.dart';

class EveraryApp extends StatefulWidget {
  const EveraryApp({super.key});

  @override
  State<EveraryApp> createState() => EveraryAppState();
}

class EveraryAppState extends State<EveraryApp> with WidgetsBindingObserver {
  final ValueNotifier _initialized = ValueNotifier(false);
  ThemeData _lightTheme = EverarySettings().lightData;
  ThemeData _darkTheme = EverarySettings().darkData;

  final _homeNavKey = GlobalKey<NavigatorState>(debugLabel: 'homeNav');
  final _bibleNavKey = GlobalKey<NavigatorState>(debugLabel: 'bibleNav');
  final _libraryNavKey = GlobalKey<NavigatorState>(debugLabel: 'libraryNav');
  final _worshipNavKey = GlobalKey<NavigatorState>(debugLabel: 'worshipNav');
  final _predicationNavKey = GlobalKey<NavigatorState>(
    debugLabel: 'predicationNav',
  );
  final _personalNavKey = GlobalKey<NavigatorState>(debugLabel: 'personalNav');
  final _searchNavKey = GlobalKey<NavigatorState>(debugLabel: 'search');

  final ValueNotifier<double> globalFixedKeyboardHeight = ValueNotifier<double>(
    0.0,
  );

  late final GoRouter _router = GoRouter(
    navigatorKey: GlobalKeyService.rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: Listenable.merge([
      _initialized,
      AppConfigService().access,
    ]),
    redirect: (context, state) {
      final String path = state.uri.path;

      if (!_initialized.value) {
        return '/splash';
      }

      // App désactivée / appareil bloqué : aucune autre route n'est accessible.
      if (AppConfigService().access.value != AppAccess.allowed) {
        return path == '/blocked' ? null : '/blocked';
      }

      if (path == '/splash' || path == '/' || path == '/blocked') {
        return '/home';
      }

      return null;
    },
    routes: [
      // Aucune transition : sinon la Home arrive en glissant par le côté par-dessus le splash.
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: '/blocked',
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: const BlockedPage(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) {
          return NoTransitionPage<void>(
            child: MainPage(
              key: GlobalKeyService.mainPageKey,
              navigationShell: navigationShell,
              branchNavigatorKeys: [
                _homeNavKey,
                _bibleNavKey,
                _libraryNavKey,
                _worshipNavKey,
                _predicationNavKey,
                _personalNavKey,
                _searchNavKey,
              ],
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeNavKey,
            routes: [
              _buildMainPageRoute(
                path: '/home',
                pageBuilder: () => HomePage(
                  key: GlobalKeyService.getKey<HomePageState>(PageType.home),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _bibleNavKey,
            routes: [
              _buildMainPageRoute(
                path: '/bible',
                pageBuilder: () => BiblePage(
                  key: GlobalKeyService.getKey<BiblePageState>(PageType.bible),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _libraryNavKey,
            routes: [
              _buildMainPageRoute(
                path: '/library',
                pageBuilder: () => LibraryPage(
                  key: GlobalKeyService.getKey<LibraryPageState>(
                    PageType.library,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _worshipNavKey,
            routes: [
              _buildMainPageRoute(
                path: '/worship',
                pageBuilder: () => WorkShipPage(
                  key: GlobalKeyService.getKey<WorkShipPageState>(
                    PageType.workShip,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _predicationNavKey,
            routes: [
              _buildMainPageRoute(
                path: '/predication',
                pageBuilder: () => PredicationPage(
                  key: GlobalKeyService.getKey<PredicationPageState>(
                    PageType.predication,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _personalNavKey,
            routes: [
              _buildMainPageRoute(
                path: '/personal',
                pageBuilder: () => LockGate(notes: true, child: PersonalPage(
                  key: GlobalKeyService.getKey<PersonalPageState>(
                    PageType.personal,
                  ),
                )),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _searchNavKey,
            routes: [
              _buildMainPageRoute(
                path: '/search',
                pageBuilder: () => const SearchPage(query: '', isTab: true),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  GoRoute _buildMainPageRoute({
    required String path,
    required Widget Function() pageBuilder,
  }) {
    return GoRoute(
      path: path,
      // NoTransitionPage : go_router n'anime plus l'arrivée des pages principales
      // (Home, Bible...) avec la transition Material/Cupertino par défaut.
      pageBuilder: (context, state) {
        return NoTransitionPage<void>(
          key: state.pageKey,
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;
              final mainPageState = GlobalKeyService.mainPageKey.currentState;
              if (mainPageState != null) {
                await mainPageState.handleBack(context, result: result);
              }
            },
            child: pageBuilder(),
          ),
        );
      },
      routes: [_buildSubRoute()],
    );
  }

  /// Dernière page affichée pour chaque entrée de la pile « sub-page » (voir [_buildSubRoute]).
  static final Map<String, Widget> _subPageCache = <String, Widget>{};

  RouteBase _buildSubRoute() {
    return GoRoute(
      path: 'sub-page',
      // Après une rotation (ou une restauration de la route), `extra` (la page à afficher) est perdu :
      // `state.extra as Widget` levait « type 'Null' is not a subtype of type 'Widget' » et vidait
      // tout l'écran. Sans page à afficher, on revient à la page parente.
      redirect: (context, state) {
        if (state.extra is! Widget) {
          final String loc = state.matchedLocation;
          final int i = loc.lastIndexOf('/sub-page');
          return i > 0 ? loc.substring(0, i) : '/';
        }
        return null;
      },
      pageBuilder: (context, state) {
        // `extra` (le widget de la page) peut être perdu quand go_router reconstruit la pile (rotation...) :
        // on garde la dernière page vue pour cette entrée de la pile, au lieu d'afficher une page vide.
        final String subPageKey = state.pageKey.value;
        Widget? resolved = state.extra is Widget ? state.extra as Widget : null;
        if (resolved != null) {
          _subPageCache.remove(subPageKey);
          _subPageCache[subPageKey] = resolved;
          while (_subPageCache.length > 12) {
            _subPageCache.remove(_subPageCache.keys.first);
          }
        } else {
          resolved = _subPageCache[subPageKey];
        }
        final Widget page = resolved ?? const SizedBox.shrink();

        final Widget wrappedPage = PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            final mainPageState = GlobalKeyService.mainPageKey.currentState;
            if (mainPageState != null) {
              await mainPageState.handleBack(context, result: result);
            }
          },
          child: page,
        );

        final bool isBottomTransition =
            page is FullscreenAudioPage ||
            page is NotePage ||
            (page is LockGate && page.child is NotePage) ||
            EverarySettings().pageTransition == 'bottom';
        final bool isRightTransition =
            EverarySettings().pageTransition == 'right';
        final bool isTransparent =
            page is VideoPlayerPage ||
            page is FullScreenImagePage ||
            page is FullscreenAudioPage;

        if (PageTransitionOverride.shouldSuppress(state.pageKey.value)) {
          return CustomTransitionPage<void>(
            child: wrappedPage,
            transitionsBuilder: (context, anim, secAnim, child) => child,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            opaque: !isTransparent,
          );
        }

        // Par défaut : la page apparaît en fondu, comme dans JW Library. Les pages
        // transparentes (lecteurs plein écran) gèrent elles-mêmes leur apparition.
        if (!isBottomTransition && !isRightTransition) {
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: wrappedPage,
            opaque: !isTransparent,
            transitionDuration: isTransparent ? Duration.zero : const Duration(milliseconds: 220),
            reverseTransitionDuration: isTransparent ? Duration.zero : const Duration(milliseconds: 150),
            transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
              opacity: CurveTween(curve: Curves.easeIn).animate(animation),
              child: child,
            ),
          );
        }

        if (isBottomTransition) {
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: wrappedPage,
            opaque: !isTransparent,
            transitionDuration: const Duration(milliseconds: 350),
            reverseTransitionDuration: const Duration(milliseconds: 350),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return SlideTransition(
                    position: animation.drive(
                      Tween<Offset>(
                        begin: const Offset(0.0, 1.0),
                        end: Offset.zero,
                      ).chain(CurveTween(curve: Curves.easeOutCubic)),
                    ),
                    child: child,
                  );
                },
          );
        }

        return CupertinoPage<void>(key: state.pageKey, child: wrappedPage);
      },
    );
  }

  @override
  void initState() {
    super.initState();
    // Cache de l'API (synchrone) : blocage, mémorial, boîte à outils... dispo dès le 1er frame, même hors-ligne.
    AppConfigService().loadFromCache();
    AppConfigService().access.addListener(_onAccessChanged);
    EveraryThemes.changes.addListener(_onNewDesignChanged);
    _loadKnownKeyboardHeights();
    initializeData();
    WidgetsBinding.instance.addObserver(this);
    PrepReminder.init();
    // Défilement animé à la molette (Windows 11)
    if (isDesktop()) SmoothWheelScroll.install();
  }

  /// Changement de thème : reconstruit les deux thèmes et met à jour les pages ouvertes.
  void _onNewDesignChanged() {
    
    final ThemeData light = AppTheme.getLightTheme(EverarySettings().lightPrimaryColor);
    final ThemeData dark = AppTheme.getDarkTheme(EverarySettings().darkPrimaryColor);
    EverarySettings()
      ..lightData = light
      ..darkData = dark;
    if (!mounted) return;
    setState(() {
      _lightTheme = light;
      _darkTheme = dark;
    });
    final pageState = GlobalKeyService.mainPageKey.currentState;
    if (pageState == null) return;
    final css = EveraryThemes.webCss();
    for (var keys in pageState.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;
        if (state is DocumentPageState) {
          state.changeThemeCss(css);
          state.changePrimaryColor(EverarySettings().lightPrimaryColor, EverarySettings().darkPrimaryColor);
        } else if (state is DailyTextPageState) {
          state.changeThemeCss(css);
          state.changePrimaryColor(EverarySettings().lightPrimaryColor, EverarySettings().darkPrimaryColor);
        }
      }
    }
  }

  @override
  void dispose() {
    _keyboardSettleTimer?.cancel();
    AppConfigService().access.removeListener(_onAccessChanged);
    EveraryThemes.changes.removeListener(_onNewDesignChanged);
    _initialized.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Dernière hauteur brute reçue (pour détecter le sens de l'animation),
  // dernière hauteur finale connue du clavier, et timer de stabilisation.
  double _lastRawKeyboardHeight = 0.0;
  double _knownKeyboardHeight = 0.0;        // clavier ouvert par un champ Flutter (dialogs, formulaires)
  double _knownWebViewKeyboardHeight = 0.0; // clavier ouvert par une WebView (note, document) : hauteur différente
  Timer? _keyboardSettleTimer;

  static const String _kbFlutterKey = 'known_keyboard_height_flutter';
  static const String _kbWebViewKey = 'known_keyboard_height_webview';

  /// Recharge les hauteurs mémorisées lors des lancements précédents : la bonne
  /// hauteur est donc appliquée dès la 1re ouverture, même après un redémarrage.
  void _loadKnownKeyboardHeights() {
    try {
      final prefs = AppSharedPreferences().sharedPreferences;
      _knownKeyboardHeight = prefs.getDouble(_kbFlutterKey) ?? 0.0;
      _knownWebViewKeyboardHeight = prefs.getDouble(_kbWebViewKey) ?? 0.0;
    } catch (_) {
      // préférences pas encore prêtes : on retombera sur l'estimation
    }
  }

  void _saveKnownKeyboardHeight(String key, double value) {
    try {
      AppSharedPreferences().sharedPreferences.setDouble(key, value);
    } catch (_) {}
  }

  /// true si le clavier est ouvert par un vrai champ texte Flutter ; false si c'est
  /// une WebView (aucun EditableText ne détient le focus).
  bool _isFlutterTextFocus() {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText || ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  @override
  void didChangeMetrics() {
    final view = mainFlutterView();
    if (view == null) return;
    final double devicePixelRatio = view.devicePixelRatio;
    if (devicePixelRatio == 0) return;

    final double rawHeight = view.viewInsets.bottom / devicePixelRatio;
    final bool isOpening = rawHeight > _lastRawKeyboardHeight;
    final bool isClosing = rawHeight < _lastRawKeyboardHeight;
    _lastRawKeyboardHeight = rawHeight;

    _keyboardSettleTimer?.cancel();

    // Fermeture (ou fermé) : on passe directement à 0, une seule fois.
    final double knownForClose = _isFlutterTextFocus() ? _knownKeyboardHeight : _knownWebViewKeyboardHeight;
    if (rawHeight <= 0.0 || (isClosing && rawHeight <= knownForClose)) {
      if (globalFixedKeyboardHeight.value != 0.0) {
        globalFixedKeyboardHeight.value = 0.0;
      }
      if (rawHeight <= 0.0) return;
    }

    // Ouverture : dès la PREMIÈRE frame de l'animation, on applique déjà la
    // hauteur finale (celle mémorisée lors d'une ouverture précédente, ou une
    // estimation la toute première fois) -> le dialog est à sa bonne taille
    // immédiatement et le clavier monte en dessous sans le déplacer.
    if (isOpening && globalFixedKeyboardHeight.value == 0.0) {
      final bool flutterFocus = _isFlutterTextFocus();
      double known = flutterFocus ? _knownKeyboardHeight : _knownWebViewKeyboardHeight;
      // Jamais ouvert pour ce type : mieux vaut l'autre hauteur connue qu'une estimation à 40 %.
      if (known <= 0.0) known = flutterFocus ? _knownWebViewKeyboardHeight : _knownKeyboardHeight;
      final double estimate = known > 0.0
          ? known
          : (view.physicalSize.height / devicePixelRatio) * 0.4;
      globalFixedKeyboardHeight.value = estimate;
    }

    // Une fois l'animation terminée (100 ms sans changement), on mémorise la
    // vraie hauteur et on corrige uniquement si elle diffère de ce qui est appliqué.
    _keyboardSettleTimer = Timer(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      final double h = _lastRawKeyboardHeight;
      if (h > 150.0) {
        if (_isFlutterTextFocus()) {
          if (h != _knownKeyboardHeight) _saveKnownKeyboardHeight(_kbFlutterKey, h);
          _knownKeyboardHeight = h;
        } else {
          if (h != _knownWebViewKeyboardHeight) _saveKnownKeyboardHeight(_kbWebViewKey, h);
          _knownWebViewKeyboardHeight = h;
        }
        if (h !=globalFixedKeyboardHeight.value) {
          globalFixedKeyboardHeight.value = h;
        }
      }
    });
  }

  @override
  void didChangeDependencies() {
    if (AppSettingsController().themeMode == ThemeMode.system &&
        _initialized.value) {
      final currentResolvedBrightness = MediaQuery.of(context)
          .platformBrightness;
      bool isDark = currentResolvedBrightness == Brightness.dark;
      String theme = isDark ? 'dark' : 'light';

      if (WebViewSettingsService().theme != theme) {
        WebViewSettingsService().updateTheme(isDark);
      }
    }
    super.didChangeDependencies();
  }

  Future<void> togglePrimaryColor(Color color, ThemeMode targetTheme) async {
    final bool isDark = targetTheme == ThemeMode.dark;

    // Conserve l'autre thème intact et met à jour uniquement le concerné
    final newLightTheme = isDark ? _lightTheme : AppTheme.getLightTheme(color);
    final newDarkTheme = isDark ? AppTheme.getDarkTheme(color) : _darkTheme;

    setState(() {
      _lightTheme = newLightTheme;
      _darkTheme = newDarkTheme;
    });

    EverarySettings()
      ..lightData = newLightTheme
      ..darkData = newDarkTheme;

    // Enregistre dans les préférences partagées pour le mode respectif
    await AppSharedPreferences().setPrimaryColor(targetTheme, color);

    // Rafraîchir les pages ouvertes
    for (var keys
        in GlobalKeyService.mainPageKey.currentState!.webViewPageKeys) {
      for (var key in keys) {
        final state = key.currentState;
        if (state is DocumentPageState) {
          state.changePrimaryColor(
            EverarySettings().lightPrimaryColor,
            EverarySettings().darkPrimaryColor,
          );
        } else if (state is DailyTextPageState) {
          state.changePrimaryColor(
            EverarySettings().lightPrimaryColor,
            EverarySettings().darkPrimaryColor,
          );
        }
      }
    }
  }

  Future<void> toggleBibleColor(Color color) async {
    EverarySettings().bibleColor = color;
    await AppSharedPreferences().setBibleColor(color);
    GlobalKeyService.bibleKey.currentState?.refreshColor();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsController()),
        ChangeNotifierProvider(create: (_) => BlockRangesController()),
        // Notes et tags ne sont plus chargés au démarrage : ils servent surtout à la page Personnel
        // et aux documents (qui les demandent à leur ouverture, loadNotes()/loadTags() sont idempotents).
        // La Home les charge en arrière-plan, une fois affichée (voir HomePageState).
        ChangeNotifierProvider(create: (_) => NotesController()),
        ChangeNotifierProvider(create: (_) => TagsController()),
      ],
      child: Consumer<AppSettingsController>(
        builder: (context, settings, child) {
          return MaterialApp.router(
            routerConfig: _router,
            title: Constants.appName,
            debugShowCheckedModeBanner: false,
            // showDialog ouvre sinon une vraie fenêtre native quand l'API
            // multi-fenêtres est activée (isWindowingEnabled = true dans main.dart).
            themeMode: settings.themeMode,
            theme: _lightTheme,
            darkTheme: _darkTheme,
            locale: settings.locale,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              // Remplacez les anciens délégués par les nouveaux équivalents de material_ui et cupertino_ui :
              ...GlobalMaterialLocalizations.delegates,
              FallbackLocalizationDelegate(),
            ],
            // IMPORTANT : passer `shortcuts` REMPLACE les raccourcis par défaut de Flutter
            // (Tab, Entrée/Espace sur les boutons, Échap, flèches, PageHaut/Bas...).
            // On les réinjecte donc avant d'ajouter les nôtres.
            shortcuts: {
              ...WidgetsApp.defaultShortcuts,
              LogicalKeySet(LogicalKeyboardKey.backspace):
                  const BackSpaceIntent(),
              if (isDesktop()) ...{
                // Alt + ← : retour (comme un navigateur / l'explorateur Windows)
                LogicalKeySet(LogicalKeyboardKey.alt, LogicalKeyboardKey.arrowLeft):
                    const BackSpaceIntent(),
                // Ctrl + 1..6 : changer d'onglet (Windows/macOS)
                // Sur Linux, Ctrl+chiffre est souvent capté par le bureau (GNOME/KDE) pour les espaces de travail.
                // On ajoute Alt+1..6 comme alternative qui fonctionne sur toutes les plateformes.
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit1): const GoToTabIntent(0),
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit2): const GoToTabIntent(1),
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit3): const GoToTabIntent(2),
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit4): const GoToTabIntent(3),
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit5): const GoToTabIntent(4),
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit6): const GoToTabIntent(5),
                // Alt + 1..6 : alternative pour Linux (moins de conflits avec le bureau)
                LogicalKeySet(LogicalKeyboardKey.alt, LogicalKeyboardKey.digit1): const GoToTabIntent(0),
                LogicalKeySet(LogicalKeyboardKey.alt, LogicalKeyboardKey.digit2): const GoToTabIntent(1),
                LogicalKeySet(LogicalKeyboardKey.alt, LogicalKeyboardKey.digit3): const GoToTabIntent(2),
                LogicalKeySet(LogicalKeyboardKey.alt, LogicalKeyboardKey.digit4): const GoToTabIntent(3),
                LogicalKeySet(LogicalKeyboardKey.alt, LogicalKeyboardKey.digit5): const GoToTabIntent(4),
                LogicalKeySet(LogicalKeyboardKey.alt, LogicalKeyboardKey.digit6): const GoToTabIntent(5),
                // Ctrl + F : focus sur la recherche de l'accueil
                LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyF): const FocusSearchIntent(),
              },
            },
            actions: {
              BackSpaceIntent: CallbackAction<BackSpaceIntent>(
                onInvoke: (BackSpaceIntent intent) async {
                  final mainPageState =
                      GlobalKeyService.mainPageKey.currentState;
                  if (mainPageState != null) {
                    await mainPageState.handleBack(mainPageState.context);
                  }
                  return null;
                },
              ),
              GoToTabIntent: CallbackAction<GoToTabIntent>(
                onInvoke: (GoToTabIntent intent) {
                  GlobalKeyService.mainPageKey.currentState?.changeNavBarIndex(intent.index);
                  return null;
                },
              ),
              FocusSearchIntent: CallbackAction<FocusSearchIntent>(
                onInvoke: (FocusSearchIntent intent) {
                  final state = GlobalKeyService.mainPageKey.currentState;
                  if (state != null && state.isOnHomeRoot) SearchFocusService.request();
                  return null;
                },
              ),
              // Échap : les dialogues / bottom sheets / menus le gèrent eux-mêmes (plus
              // près du focus). Ici = Échap "libre" : quitter le plein écran (pas le flottant).
              DismissIntent: CallbackAction<DismissIntent>(
                onInvoke: (DismissIntent intent) {
                  if (isDesktop()) {
                    GlobalKeyService.mainPageKey.currentState?.exitFullscreenIfAny();
                  }
                  return null;
                },
              ),
            },
            supportedLocales: AppLocalizations.supportedLocales,
            scrollBehavior: isDesktop() ? DesktopScrollBehavior() : null,
            builder: (context, child) =>
                _buildSharedMediaTree(context, child, isWindows: false),
          );
        },
      ),
    );
  }

  /// Taille du texte de toute l'application : le réglage du système, celui de « Personnalisation »
  /// et celui de « Apparence du texte » (18 par défaut), borné pour ne pas casser les mises en page.
  TextScaler _appTextScaler(TextScaler system) {
    final double reading = (WebViewSettingsService().fontSize / 18).clamp(0.85, 1.35);
    final double factor = Personalization.textScale / 100 * reading;
    return factor == 1 ? system : TextScaler.linear(system.scale(100) / 100 * factor);
  }

  // Évite la duplication du code du constructeur de MediaQuery et Stack

  Widget _buildSharedMediaTree(
    BuildContext context,
    Widget? child, {
    required bool isWindows,
  }) {
    final view = View.of(context);
    final data = MediaQueryData.fromView(view);

    // Haut/bas sont gérés à la main (AppDimensions) ; les CÔTÉS ne l'étaient pas : en paysage,
    // les boutons de navigation Android ou l'encoche passaient par-dessus l'app (vidéo, notes, barre du bas…).
    // On réserve donc ici, une fois pour toutes, la bande gauche/droite occupée par le système.
    final double leftInset = isMobile() ? data.viewPadding.left : 0.0;
    final double rightInset = isMobile() ? data.viewPadding.right : 0.0;
    Widget content = child ?? const SizedBox.shrink();
    if (leftInset > 0 || rightInset > 0) {
      content = ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Padding(
          padding: EdgeInsets.only(left: leftInset, right: rightInset),
          child: content,
        ),
      );
    }

    Widget widgetTree = ValueListenableBuilder<int>(
      valueListenable: Personalization.changes,
      builder: (context, _, child) => MediaQuery(
        data: data.copyWith(
          padding: EdgeInsets.zero,
          viewPadding: EdgeInsets.zero,
          viewInsets: EdgeInsets.zero,
          disableAnimations: Personalization.reduceMotion || data.disableAnimations,
          textScaler: _appTextScaler(data.textScaler),
        ),
        child: child!,
      ),
      child: content,
    );

    // Bouton "précédent" de la souris (bouton latéral) = retour, comme sous Windows.
    if (isDesktop()) {
      final Widget inner = widgetTree;
      widgetTree = Listener(
        onPointerDown: (PointerDownEvent e) {
          const int kBackButton = 0x08; // kBackMouseButton
          if (e.kind == PointerDeviceKind.mouse && (e.buttons & kBackButton) != 0) {
            final state = GlobalKeyService.mainPageKey.currentState;
            if (state != null) state.handleBack(state.context);
          }
          // Clic droit = appui long (menus contextuels) dans toute l'app. Le webview gère déjà
          // le clic droit de son côté (ses événements n'arrivent pas ici).
          if (e.kind == PointerDeviceKind.mouse &&
              (e.buttons & kSecondaryMouseButton) != 0) {
            // Déjà traité instantanément par un RightClickRegion : pas de simulation (double menu)
            if (RightClickRegion.handled) {
              RightClickRegion.handled = false;
            } else {
              _simulateLongPress(e);
            }
          }
        },
        child: inner,
      );
    }

    return isWindows ? Material(child: widgetTree) : widgetTree;
  }

  int _syntheticPointerId = 900000;

  /// Rejoue un clic droit comme un appui long tactile à la même position : les widgets
  /// `onLongPress` / `onLongPressStart` réagissent alors sans code spécifique au desktop.
  void _simulateLongPress(PointerDownEvent source) {
    final int pointer = _syntheticPointerId++;
    final binding = GestureBinding.instance;
    binding.handlePointerEvent(PointerDownEvent(
      viewId: source.viewId,
      pointer: pointer,
      kind: PointerDeviceKind.touch,
      position: source.position,
    ));
    // Relâché juste après le délai de reconnaissance de l'appui long
    Future.delayed(kLongPressTimeout + const Duration(milliseconds: 30), () {
      binding.handlePointerEvent(PointerUpEvent(
        viewId: source.viewId,
        pointer: pointer,
        kind: PointerDeviceKind.touch,
        position: source.position,
      ));
    });
  }

  /// Plusieurs bases sont ouvertes/attachées en parallèle au démarrage et
  /// touchent parfois les mêmes fichiers (mepsunit.db, history.db) depuis des
  /// connexions différentes. Ça déclenche très rarement un SQLITE_BUSY selon
  /// le timing. On absorbe cette contention transitoire avec quelques retries
  /// au lieu de laisser tout l'écran de démarrage planter.
  /// Plusieurs bases sont ouvertes/attachées en parallèle au démarrage et
  /// touchent parfois les mêmes fichiers (mepsunit.db, history.db) depuis des
  /// connexions différentes. Sur certains appareils (notamment MIUI, qui gèle
  /// agressivement les threads en arrière-plan), le verrou SQLite peut tenir
  /// plusieurs secondes, pas juste quelques millisecondes. On réessaie donc
  /// avec un budget plus généreux avant d'abandonner.
  Future<void> _initDbWithRetry(
    Future<void> Function() init, {
    int maxAttempts = 8,
  }) async {
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        await init();
        return;
      } catch (e) {
        final isBusy =
            e.toString().contains('database is locked') ||
            e.toString().contains('SQLITE_BUSY');
        if (!isBusy || attempt == maxAttempts) rethrow;
        // Backoff progressif plafonné, jusqu'à ~2s entre tentatives.
        final delayMs = (300 * attempt).clamp(0, 2000);
        await Future.delayed(Duration(milliseconds: delayMs));
      }
    }
  }

  bool _contentLoadStarted = false;

  /// Charge le contenu de la Home une seule fois, et seulement si l'app est autorisée.
  void _startContentLoad() {
    if (_contentLoadStarted ||
        AppConfigService().access.value != AppAccess.allowed) {
      return;
    }
    _contentLoadStarted = true;
    AppDataService().loadAllContentData().catchError(
      (e) => AppLogger.logger.e("Erreur lors du chargement des données: $e"),
    );
  }

  /// L'app a pu être réactivée (enabled: true) pendant l'utilisation.
  void _onAccessChanged() {
    if (_initialized.value) _startContentLoad();
  }

  Future<void> initializeData() async {
    // L'API unique part TOUT DE SUITE, en parallèle des bases de données :
    // assets, mise à jour et messages démarrent dès sa réponse.
    unawaited(AppConfigService().startFromNetwork());

    PublicationCategory.initialize();
    PublicationAttribute.initialize();

    // IMPORTANT : quoi qu'il arrive dans l'initialisation des bases de
    // données, l'utilisateur ne doit jamais rester bloqué sur l'écran de
    // démarrage. Une erreur ici est dégradée (log + fonctionnalités
    // partiellement indisponibles) plutôt que fatale pour tout le lancement
    // de l'application.
    try {
      await Future.wait([
        _initDbWithRetry(() => PubCollectionsDatabase().initialize()),
        _initDbWithRetry(() => MediaCollectionsDatabase().initialize()),
        _initDbWithRetry(() => HistoryDatabase().initialize()),
        _initDbWithRetry(() => TilesCacheDatabase().initialize()),
        _initDbWithRetry(() => PdfPublicationsDatabase().initialize()),
        _initDbWithRetry(() => UserdataDatabase().ensureInitialized()),
        _initDbWithRetry(() => MediatorDatabase().ensureInitialized()),
      ]);
    } catch (e, stackTrace) {
      AppLogger.logger.e(
        "Erreur lors de l'initialisation des données",
        error: e,
        stackTrace: stackTrace,
      );
      // On continue quand même : mieux vaut un home avec des données
      // partielles/manquantes qu'un écran de démarrage bloqué à vie.
    }

    try {
      WebViewSettingsService().initialize(context);
    } catch (e, stackTrace) {
      AppLogger.logger.e(
        "Erreur lors de l'initialisation du WebView",
        error: e,
        stackTrace: stackTrace,
      );
    }

    // La Home s'affiche TOUT DE SUITE : plus rien de bloquant avant la 1re frame.
    // Son contenu arrive ensuite progressivement (ValueNotifiers remplis étape par étape).
    finishInitialized();

    // Le chargement des données démarre après que la Home a dessiné sa première
    // frame, pour que le mapping des résultats ne vole pas de temps à l'UI.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppConfigService().markUiReady(); // les dialogs (assets, mise à jour, message) peuvent s'ouvrir
      _startContentLoad();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void finishInitialized() {
    _initialized.value = true;
  }
}

class DesktopScrollBehavior extends MaterialScrollBehavior {
  /// Sous Windows on ne fait PAS défiler en glissant avec la souris (ça sélectionne /
  /// on utilise la molette et la scrollbar). Mettre à true pour retrouver l'ancien
  /// comportement (glisser-défiler à la souris).
  static const bool allowMouseDrag = false;

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    if (allowMouseDrag) PointerDeviceKind.mouse,
  };
}

class FocusSearchIntent extends Intent {
  const FocusSearchIntent();
}

class GoToTabIntent extends Intent {
  final int index;
  const GoToTabIntent(this.index);
}

class BackSpaceIntent extends Intent {
  const BackSpaceIntent();
}