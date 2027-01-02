import 'dart:async';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';
import 'dart:ui' show FlutterView;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:everary/data/everary/app_lock.dart';
import 'package:everary/core/ui/linux_smooth_wheel.dart';
import 'package:everary/core/utils/linux_desktop_integration.dart';
import 'package:flutter/src/foundation/_features.dart' show isWindowingEnabled;
import 'package:flutter_chrome_cast/_google_cast_context/google_cast_context.dart';
import 'package:flutter_chrome_cast/entities/cast_options.dart';
import 'package:flutter_chrome_cast/entities/discovery_criteria.dart';
import 'package:flutter_chrome_cast/models/android/android_cast_options.dart';
import 'package:flutter_chrome_cast/models/ios/ios_cast_options.dart';
import 'package:media_kit/media_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/utils/user_activity.dart';
import 'package:everary/app/everary_app.dart';
import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/platform/web_database.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/secondary_display/secondary_display_screen.dart';
import 'package:everary/features/rear_display/rear_display_app.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/i18n/localization.dart';

const String _kSharedPrefsPrefix = 'everary.';
WebViewEnvironment? webViewEnvironment;

Future<void> main(List<String> args) async {
  // Doit être activé AVANT l'initialisation du binding : la stable n'a pas
  // `flutter config --enable-windowing`, on active l'API multi-fenêtres nous-mêmes.
  if (isDesktop()) {
    isWindowingEnabled = true;
  }

  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) installWebDatabase(); // avant tout accès à un fichier
  LinuxSmoothWheel.install(); // molette douce (Linux uniquement)
  unawaited(LinuxDesktopIntegration.ensureInstalled()); // icône + entrée de menu (AppImage Linux)

  // Vérifier si on est lancé comme écran arrière mobile (presentation_displays)
  // Le plugin passe la route initiale au nouveau moteur Flutter
  final String initialRoute = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  final bool isRearDisplayEngine = initialRoute == 'rearDisplay' || initialRoute == '/rearDisplay';

  if (isRearDisplayEngine) {
    // Moteur Flutter secondaire pour l'écran arrière mobile
    runApp(const RearDisplayApp());
    return;
  }

  // ── Application principale ──
  MediaKit.ensureInitialized();

  // Uniquement l'indispensable avant la 1re frame.
  await _initializeServices(true);
  await _handleNotificationLaunch();

  // Windows / Linux : fichier .jwpub / .jwlibrary / .jwlplaylist / .everary ouvert avec l'app (double-clic, « Ouvrir avec »)
  final fileArgs = args.where((a) => a != '--new-window').toList();
  if (isDesktop() && fileArgs.isNotEmpty) DeeplinkService().handleLaunchArguments(fileArgs);

  // SecondaryDisplayHost affiche la fenêtre du second écran (même moteur / même isolate).
  final Widget app = SecondaryDisplayHost(child: EveraryApp(key: GlobalKeyService.everaryAppKey));
  if (!kIsWeb && Platform.isMacOS) {
    // macOS : le moteur est en mode multi-vues (voir MainFlutterWindow.swift).
    // La vue implicite (id 0) existe mais n'est attachée à AUCUNE fenêtre :
    // la fenêtre principale est la 1re vue ajoutée par le natif (id 1).
    // runApp dessinerait dans la vue 0, donc rien ne s'afficherait.
    runWidget(_MacMainViewHost(child: app));
  } else {
    runApp(app);
  }

  // Tout le reste démarre APRÈS la première frame, par ordre de priorité.
  WidgetsBinding.instance.addPostFrameCallback((_) => _startBackgroundWork());
}

/// Travaux non critiques lancés après la première frame, pour ne pas retarder
/// l'affichage de l'application.
void _startBackgroundWork() {
  // Le lecteur média n'est pas nécessaire avant que l'utilisateur lance un média.
  unawaited(Future.delayed(const Duration(milliseconds: 1200), () => MediaPlayer().initialize()).catchError((Object e, StackTrace s) {
    AppLogger.logger.e('Erreur MediaPlayer.initialize', error: e, stackTrace: s);
  }));

  if (!kIsWeb) unawaited(_warmUpWebViews()); // sur le web, l’iframe préchargée couvrirait l’écran
  unawaited(_initDeferredServices());

  // Ouverture automatique au démarrage si configuré (Desktop)
  if (isDesktop() && EverarySettings().showDisplaySecondaryScreen) {
    Future.delayed(const Duration(milliseconds: 600), () {
      SecondaryDisplayService.openSecondaryDisplay(
        EverarySettings().yearTextLanguage.value.symbol,
        screenId: AppSharedPreferences().getSecondaryDisplayId(),
      );
    });
  }

  // Initialisation de l'écran arrière mobile (Xiaomi 18 Pro, etc.)
  if (isMobile()) {
    unawaited(Future.delayed(const Duration(milliseconds: 800), () async {
      try {
        final hasRearDisplay = await RearDisplayService.instance.initialize();
        if (hasRearDisplay) {
          AppLogger.logger.i('Écran arrière mobile détecté et initialisé');
        }
      } catch (e, s) {
        AppLogger.logger.e('Erreur RearDisplayService.initialize', error: e, stackTrace: s);
      }
    }));
  }
}

/// Pré-chauffage des WebViews : 2 instances. On attend que la webapp soit
/// copiée et on laisse d'abord la Home se remplir : créer des moteurs WebView
/// est coûteux sur le thread UI.
///
/// Android : une des deux instances sert ensuite à PRÉCHARGER la page de
/// lecture (DocumentView.html, son JS et son CSS déjà chargés). Le premier
/// document / texte du jour / sous-titres / paroles ouvert adopte cette page
/// instantanément ; la seconde instance reste en réserve pendant que le plugin
/// en recharge une autre pour la page suivante.
Future<void> _warmUpWebViews() async {
  // Chromium est déjà démarré en arrière-plan par le plugin (startUpWebView) et le pool est
  // construit une WebView par temps mort du thread UI : on peut donc commencer tôt, sans saccade.
  // Le moteur (pool Android, contrôleur WebView2 de réserve, processus WebKit) n'a pas besoin de la
  // webapp : on ne l'attend pas, pour qu'il soit prêt le plus tôt possible.
  await Future.delayed(const Duration(milliseconds: 600));
  // Pas pendant que l'utilisateur fait défiler l'accueil (sinon le défilement saccade)
  await UserActivity.waitForScrollIdle();
  await WebviewPlusPreloader.warmUp(count: 2);
  // Seul le préchargement de la page de lecture a besoin de la webapp copiée.
  await CopyAssets.webAppReady;
  await UserActivity.waitForScrollIdle();
  await preloadDocumentWebview();
}

/// Services dont personne n'a besoin pour la première frame.
Future<void> _initDeferredServices() async {
  await Future.delayed(const Duration(seconds: 2));

  try {
    EverarySettings().appLocalesMeps = await Future.wait(
      AppLocalizations.supportedLocales.map((locale) async {
        final i18n = await i18nLocale(locale);
        return MapEntry(locale, i18n.meps_language);
      }),
    );
  }
  catch (e, s) {
    AppLogger.logger.e('Erreur appLocalesMeps', error: e, stackTrace: s);
  }

  try {
    await FeedbackService.initialize();
  }
  catch (e, s) {
    AppLogger.logger.e('Erreur FeedbackService.initialize', error: e, stackTrace: s);
  }
}

Future<void> _initializeServices(bool isMainWindow) async {
  if (!isWeb() && isMobile()) {
    //WebviewPlusController.setWebContentsDebuggingEnabled(kDebugMode);
  }
  await PathService().initialize(isMainWindow);

  FlutterError.onError = (FlutterErrorDetails details) {
    AppLogger.logger.e('Flutter Error: ${details.exceptionAsString()}', error: details.exception, stackTrace: details.stack);
  };
  // En release, Flutter remplace un widget en erreur par un rectangle gris sans aucune info.
  // On affiche le texte de l'erreur (court) pour pouvoir la rapporter, et on la journalise.
  if (!kDebugMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      final String msg = details.exceptionAsString();
      final String where = (details.stack?.toString().split('\n').take(4).join('\n')) ?? '';
      return Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFF202020),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Text(
              '${msg.length > 400 ? msg.substring(0, 400) : msg}\n$where',
              style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 10, decoration: TextDecoration.none),
            ),
          ),
        ),
      );
    };
  }
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.logger.e('Platform Dispatcher:', error: error, stackTrace: stack);
    return true;
  };

  // La création de l'environnement WebView2 (Windows) est lente : on la lance
  // tout de suite, elle s'exécute pendant les autres initialisations.
  Future<void> windowsWebViewEnvironment = Future.value();
  if (!kIsWeb && isDesktop()) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    if (Platform.isWindows && isMainWindow) {
      windowsWebViewEnvironment = WebViewEnvironment.create(
        settings: WebViewEnvironmentSettings(userDataFolder: PathService().appDirectory.path),
      ).then((env) => webViewEnvironment = env);
    }
  }

  if (isMobile()) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);
  }

  SharedPreferences.setPrefix(_kSharedPrefsPrefix);
  await AppSharedPreferences().initialize();
  AppLock.init();

  if (isMainWindow) {
    // N'attend plus que la base MEPS : la webapp et le thumbnail sont copiés en arrière-plan.
    await CopyAssets.copy();
  }

  await Future.wait([
    NotificationService().initNotification(),
    if (!isWeb()) DeeplinkService().initialize(),
    EverarySettings().initialize(),
    windowsWebViewEnvironment,
    if (isMainWindow) _preloadJwHubAccount(),
  ]);
}

/// La bannière de la page Personnel affiche ainsi la photo dès sa première image.
Future<void> _preloadJwHubAccount() async {
  await JwHubService.instance.ready;
  final photo = JwHubService.instance.photoFile;
  if (photo != null) FileImage(photo).resolve(ImageConfiguration.empty);
}

Future<void> _handleNotificationLaunch() async {
  final plugin = NotificationService().notificationPlugin;
  if (!isWeb() && Platform.isLinux) return;
  final launchDetails = await plugin.getNotificationAppLaunchDetails();
  String? payload = launchDetails?.notificationResponse?.payload;
  final prefs = AppSharedPreferences().sharedPreferences;
  if (prefs.containsKey('pending_notification_url')) {
    payload = prefs.getString('pending_notification_url');
    await prefs.remove('pending_notification_url');
  }
  if (payload != null && payload.isNotEmpty) {
    await prefs.setString('pending_notification_url', payload);
  }
}

Future<void> initGoogleCast() async {
  const appId = GoogleCastDiscoveryCriteria.kDefaultApplicationId;
  GoogleCastOptions? options;
  if (Platform.isIOS) {
    options = IOSGoogleCastOptions(GoogleCastDiscoveryCriteriaInitialize.initWithApplicationID(appId), stopCastingOnAppTerminated: true);
  } else if (Platform.isAndroid) {
    options = GoogleCastOptionsAndroid(appId: appId, stopCastingOnAppTerminated: true);
  }
  GoogleCastContext.instance.setSharedInstanceWithOptions(options!);
}

/// Affiche l'app dans la fenêtre principale macOS (1re vue non implicite, ajoutée
/// par MainFlutterWindow.swift), en attendant qu'elle soit enregistrée côté Dart si besoin.
class _MacMainViewHost extends StatefulWidget {
  final Widget child;
  const _MacMainViewHost({required this.child});

  @override
  State<_MacMainViewHost> createState() => _MacMainViewHostState();
}

class _MacMainViewHostState extends State<_MacMainViewHost> with WidgetsBindingObserver {
  FlutterView? _view;

  @override
  void initState() {
    super.initState();
    _view = _firstView();
    if (_view == null) WidgetsBinding.instance.addObserver(this);
  }

  FlutterView? _firstView() {
    return mainFlutterView();
  }

  @override
  void didChangeMetrics() {
    final view = _firstView();
    if (view != null && _view == null) {
      WidgetsBinding.instance.removeObserver(this);
      setState(() => _view = view);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    if (view == null) return const ViewCollection(views: []);
    return View(view: view, child: widget.child);
  }
}
