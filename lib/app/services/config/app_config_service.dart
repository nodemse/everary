// lib/core/app_data/app_config_service.dart
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/config/terms_service.dart';
import 'package:everary/app/services/config/whats_new_dialog_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/startup/assets_downloader.dart';
import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/models/app_config.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// L'API unique de l'application (app_config.json).
///
/// Cycle de vie :
///  1. [loadFromCache]   : synchrone, avant le 1er frame → blocage / mémorial /
///                         boîte à outils / bannière disponibles instantanément, même hors-ligne.
///  2. [startFromNetwork]: lancé tout de suite au démarrage (en parallèle des bases de données).
///                         Met à jour le cache puis déclenche : assets → mise à jour → message dialog.
class AppConfigService {
  static final AppConfigService _instance = AppConfigService._internal();
  factory AppConfigService() => _instance;
  AppConfigService._internal();

  static const String _configFile = 'app_config.json';
  /// Requête en arrière-plan (le cache est déjà chargé) : on peut attendre une connexion lente.
  static const Duration _timeout = Duration(seconds: 20);

  final ValueNotifier<AppConfig?> config = ValueNotifier<AppConfig?>(null);

  /// Tant que ce n'est pas [AppAccess.allowed], l'app est inutilisable
  /// (seul l'export des données utilisateur reste possible).
  final ValueNotifier<AppAccess> access = ValueNotifier<AppAccess>(AppAccess.allowed);

  /// Bannière d'information (null = masquée).
  final ValueNotifier<BannerMessage?> banner = ValueNotifier<BannerMessage?>(null);

  final Completer<void> _uiReady = Completer<void>();
  Future<AppConfig?>? _refreshing;

  // ── Accès rapides (toujours valides : cache ou valeurs par défaut) ───────
  Map<int, DateTime> get memorials => config.value?.memorials ?? const <int, DateTime>{};
  DateTime? memorialDate(int year) => memorials[year];
  List<int> get toolboxOrder => config.value?.toolboxOrder ?? AppConfig.defaultToolboxOrder;
  List<int> get tractsOrder => config.value?.tractsOrder ?? AppConfig.defaultTractsOrder;

  /// Message affiché quand l'app est désactivée (app.disabledMessage).
  String get disabledMessage => config.value?.app.disabledMessage ?? '';

  /// Identifiant de l'appareil comparé à `blacklistedDevices`.
  /// ⚠️ Utilise ici l'identifiant que tu veux (actuellement le userId des préférences).
  String? get deviceId => AppSharedPreferences().getUserId();

  // ── 1. Cache ─────────────────────────────────────────────────────────────
  void loadFromCache() {
    try {
      final raw = AppSharedPreferences().getAppConfigCache();
      if (raw.isEmpty) return;
      _publish(AppConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Cache de la config illisible', error: e, stackTrace: stackTrace);
    }
  }

  // ── 2. Réseau ────────────────────────────────────────────────────────────
  /// Télécharge la config (une seule requête à la fois). Retourne null en cas d'échec :
  /// le cache reste alors en vigueur.
  Future<AppConfig?> refresh() {
    return _refreshing ??= _fetch().whenComplete(() => _refreshing = null);
  }

  Future<AppConfig?> _fetch() async {
    try {
      final url = '${ApiService.githubApi}$_configFile?v=${DateTime.now().millisecondsSinceEpoch}';
      final response = await JwApi.httpGet(url, responseType: ResponseType.plain).timeout(_timeout);
      if (response.statusCode != 200) return null;

      final Map<String, dynamic> json = jsonDecode(response.data as String) as Map<String, dynamic>;
      final fresh = AppConfig.fromJson(json);

      await AppSharedPreferences().setAppConfigCache(jsonEncode(json));
      _publish(fresh);
      return fresh;
    }
    on TimeoutException {
      // Réseau lent ou absent : cas normal, le cache reste en vigueur.
      AppLogger.logger.w('Config non récupérée en ${_timeout.inSeconds} s (réseau lent ?) : cache conservé');
      return null;
    }
    on DioException catch (e) {
      AppLogger.logger.w('Config non récupérée (${e.type.name}) : cache conservé');
      return null;
    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Impossible de récupérer la config (cache conservé)', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Appelé UNE fois au démarrage.
  Future<void> startFromNetwork() async {
    final fresh = await refresh();
    if (fresh == null || access.value != AppAccess.allowed) return;

    // L'ordre compte : la file de dialogs affiche dans cet ordre.
    // 1. What's New (nouveautés de la version actuelle, si c'est une nouvelle version)
    // 2. Assets (téléchargement des polices, démarré en parallèle)
    // 3. Mise à jour (si disponible)
    // 4. Message de l'API (si présent)
    unawaited(WhatsNewDialogService().showIfNewVersion());
    final fonts = fresh.resources.fonts;
    if (fonts != null) unawaited(AssetsDownload.ensure(fonts));
    unawaited(EveraryAutoUpdater.promptIfNewer(fresh.app));
    unawaited(_showMessageDialog(fresh.dialog));

    // Filet de sécurité : si l'app reste bloquée au démarrage (splash / Home qui n'apparaît pas, file de
    // dialogs coincée par un bug), la mise à jour doit quand même pouvoir se faire. Au bout de 12 s sans
    // dialog de mise à jour affiché, on l'ouvre directement, sans attendre la file ni la page principale.
    Timer(const Duration(seconds: 12), () {
      unawaited(EveraryAutoUpdater.promptIfNewer(fresh.app, urgent: true));
    });
  }

  /// Applique tout de suite la configuration que l'administrateur vient de publier.
  void applyLocal(Map<String, dynamic> json) => _publish(AppConfig.fromJson(json));

  void _publish(AppConfig c) {
    config.value = c;
    banner.value = c.banner.isVisible ? c.banner : null;
    access.value = _computeAccess(c);
  }

  AppAccess _computeAccess(AppConfig c) {
    // L'administrateur garde toujours l'accès : c'est lui qui peut réactiver l'application
    if (EverarySettings().isAdmin) return AppAccess.allowed;
    if (!c.app.enabled) return AppAccess.disabled;

    final id = deviceId?.trim().toLowerCase();
    if (id != null && id.isNotEmpty && c.app.blacklistedDevices.any((d) => d.toLowerCase() == id)) {
      return AppAccess.blacklisted;
    }
    return AppAccess.allowed;
  }

  // ── Messages ─────────────────────────────────────────────────────────────
  Future<void> _showMessageDialog(DialogMessage d) async {
    if (!d.enabled || d.content.trim().isEmpty) return;

    final prefs = AppSharedPreferences();
    if (d.id.isNotEmpty && prefs.getLastSeenMessageDialogId() == d.id) return; // déjà vu

    // Le titre est ajouté en tête du contenu HTML.
    final html = d.title.trim().isEmpty ? d.content : '<h2>${d.title}</h2>${d.content}';

    await AppDialogQueue.run((context) async {
      await showMessageHtml(context, d.title, html);
      if (d.id.isNotEmpty) await prefs.setLastSeenMessageDialogId(d.id);
    });
  }

  /// Dialog HTML (même rendu que les conditions d'utilisation).
  Future<void> showMessageHtml(BuildContext context, String title, String html) => showHtmlMessageDialog(context,title, html);

  // ── Synchronisation avec l'UI ────────────────────────────────────────────
  /// Appelé par EveraryApp quand la Home est affichée : les dialogs peuvent alors s'ouvrir.
  void markUiReady() {
    if (!_uiReady.isCompleted) _uiReady.complete();
  }

  /// Contexte utilisable pour ouvrir un dialog MÊME si la page principale n'est jamais apparue
  /// (démarrage bloqué sur le splash / la Home) : celui de l'overlay du navigateur racine.
  BuildContext? urgentContext() {
    final main = GlobalKeyService.mainPageKey.currentContext;
    if (main != null && main.mounted) return main;
    final overlay = GlobalKeyService.rootNavigatorKey.currentState?.overlay?.context;
    return (overlay != null && overlay.mounted) ? overlay : null;
  }

  Future<BuildContext?> waitForContext() async {
    await _uiReady.future;
    for (int i = 0; i < 30; i++) {
      final ctx = GlobalKeyService.mainPageKey.currentContext;
      if (ctx != null && ctx.mounted) return ctx;
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return null;
  }
}

/// File d'attente : les dialogs (assets, mise à jour, message) s'affichent l'un
/// après l'autre, jamais empilés.
class AppDialogQueue {
  static Future<void> _tail = Future.value();

  /// Comme [run] mais sans attendre la file ni que la page principale soit prête.
  static Future<void> runUrgent(Future<void> Function(BuildContext context) job) async {
    for (int i = 0; i < 50; i++) {
      final context = AppConfigService().urgentContext();
      if (context != null) {
        try {
          await job(context);
        }
        catch (e, stackTrace) {
          AppLogger.logger.e('Erreur dans le dialog urgent', error: e, stackTrace: stackTrace);
        }
        return;
      }
      await Future.delayed(const Duration(milliseconds: 200));
    }
  }

  static Future<void> run(Future<void> Function(BuildContext context) job) {
    final completer = Completer<void>();
    _tail = _tail.then((_) async {
      try {
        final context = await AppConfigService().waitForContext();
        if (context != null) await job(context);
      }
      catch (e, stackTrace) {
        AppLogger.logger.e('Erreur dans la file de dialogs', error: e, stackTrace: stackTrace);
      }
      completer.complete();
    });
    return completer.future;
  }
}

/// Dialog HTML générique (messages de l'API) : même rendu que les conditions d'utilisation.
Future<void> showHtmlMessageDialog(BuildContext context, String titleText, String contentHtml) async {
  await CopyAssets.webAppReady;
  if (!context.mounted) return;

  await showAppDialog<void>(
    context: context,
    barrierDismissible: true,
    useHorizontalPadding: true,
    titleText: titleText,
    content: DialogContentHtmlView(html: '<div style="padding:0 16px;">$contentHtml</div>'),
    buttons: [
      AppDialogButton(
        label: i18n().action_ok,
        closeDialog: true,
        onPressed: (_) {},
      ),
    ],
  );
}