import 'package:everary/core/platform/platform.dart';
import 'dart:convert';
import 'dart:ui';

import 'package:dio/dio.dart';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:workmanager/workmanager.dart';

import 'package:everary/app/services/cloud/feedback_notifier.dart';
import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/app/services/system/news_links.dart';
import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/models/app_config.dart';
import 'package:everary/data/services/articles_service.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/i18n/i18n.dart';

/// Vérifications faites par Android même quand l'application est fermée (toutes les 15 minutes
/// environ, selon l'économie d'énergie du téléphone) : mise à jour, forum, alertes jw.org et nouveautés.
class BackgroundChecks {
  static const String _task = 'everary_checks';
  static const String alertsKey = 'notify_alerts';
  static const String newsKey = 'notify_news';
  static const String forumKey = 'notify_forum';
  static const String updatesKey = 'notify_updates';
  static const String _lastRunKey = 'background_last_run';
  static const String _notifiedUpdate = 'notified_update';
  static const String payloadHome = 'everary-home';
  /// Toucher cette notification lance directement la mise à jour.
  static const String payloadUpdate = 'everary-update';
  static const String _seenAlerts = 'seen_alerts';
  static const String _seenNews = 'seen_news';

  static bool enabled(String key) => AppSharedPreferences().sharedPreferences.getBool(key) ?? true;

  static Future<void> setEnabled(String key, bool value) => AppSharedPreferences().sharedPreferences.setBool(key, value);

  /// Dernier passage de la tâche d'arrière-plan : permet de voir si le téléphone la laisse tourner.
  static DateTime? get lastRun => DateTime.tryParse(AppSharedPreferences().sharedPreferences.getString(_lastRunKey) ?? '');

  /// Demande à ne pas être endormie par l'économie de batterie ; déjà accordé, ouvre la fiche de
  /// l'application (démarrage automatique sur Xiaomi, Oppo, Vivo…).
  static Future<void> allowInBackground() async {
    if (await Permission.ignoreBatteryOptimizations.isGranted) {
      await openAppSettings();
    } else {
      await Permission.ignoreBatteryOptimizations.request();
    }
  }

  /// À appeler au démarrage de l'application (Android seulement).
  static Future<void> schedule() async {
    if (!Platform.isAndroid) return;
    try {
      await Workmanager().initialize(backgroundChecksDispatcher);
      await Workmanager().registerPeriodicTask(
        _task,
        _task,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
        // update : les installations qui avaient l'ancien intervalle prennent le nouveau
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      );
    } catch (e) {
      AppLogger.logger.w('Vérification en arrière-plan indisponible : $e');
    }
  }

  static Future<void> run() async {
    await AppSharedPreferences().initialize();
    final prefs = AppSharedPreferences().sharedPreferences;
    await prefs.reload();
    await prefs.setString(_lastRunKey, DateTime.now().toIso8601String());
    i18nBackground = await i18nLocale(Locale(AppSharedPreferences().getLocale()));
    await FlutterLocalNotificationsPlugin().initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );

    // Chaque source est indépendante : une panne n'empêche pas les autres
    if (enabled(updatesKey)) await _guard('mise à jour', _update);
    if (enabled(forumKey)) await _guard('forum', _forum);
    if (enabled(alertsKey)) await _guard('alertes', _alerts);
    if (enabled(newsKey)) await _guard('nouveautés', _news);
  }

  static Future<void> _guard(String label, Future<void> Function() check) async {
    try {
      await check().timeout(const Duration(seconds: 90));
    } catch (e) {
      AppLogger.logger.w('Vérification $label : $e');
    }
  }

  /// Nouvelle version d'Everary : signalée une seule fois par version.
  static Future<void> _update() async {
    final response = await JwApi.httpGet('${ApiService.githubApi}app_config.json', responseType: ResponseType.plain);
    final app = AppConfig.fromJson(jsonDecode(response.data as String) as Map<String, dynamic>).app;
    if (app.adminOnlyUpdate || app.currentPlatformDownloads == null) return;
    final current = (await PackageInfo.fromPlatform()).version;
    final prefs = AppSharedPreferences().sharedPreferences;
    if (!EveraryAutoUpdater.isNewerVersion(app.lastVersion, current) || prefs.getString(_notifiedUpdate) == app.lastVersion) return;
    await FlutterLocalNotificationsPlugin().show(
      id: 'update'.hashCode & 0x7fffffff,
      title: i18n().notif_update_title,
      body: i18n().notif_update_body(app.lastVersion),
      payload: payloadUpdate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('updates_channel_id', 'Mises à jour', importance: Importance.high, priority: Priority.high),
      ),
    );
    await prefs.setString(_notifiedUpdate, app.lastVersion);
  }

  static Future<void> _forum() async {
    if ((AppSharedPreferences().getUserId() ?? '').isEmpty) return;
    await FeedbackService.initialize(background: true);
    await FeedbackNotifier.instance.checkOnce();
  }

  static Future<void> _alerts() async {
    final alerts = await JwApi.fetchAlerts(i18nBackground!.meps_language);
    await _notifyNew(
      key: _seenAlerts,
      channel: const AndroidNotificationDetails('alerts_channel_id', 'Alertes', importance: Importance.high, priority: Priority.high),
      title: i18n().notif_alert_title,
      items: {
        for (final alert in alerts) '${alert['guid'] ?? alert['title']}': (body: _plain('${alert['title'] ?? ''}'), payload: payloadHome),
      },
    );
  }

  static const AndroidNotificationDetails _newsChannel = AndroidNotificationDetails('news_channel_id', 'Nouveautés');

  /// Nouveautés de jw.org, vidéos et musiques, puis article de l'accueil. Chaque source a sa propre
  /// mémoire : une nouvelle source ne notifie pas tout son contenu d'un coup.
  static Future<void> _news() async {
    final stored = AppSharedPreferences().sharedPreferences.get('libraryLanguage');
    final symbol = stored is String ? stored : (stored is List && stored.length > 1 ? '${stored[1]}' : i18nBackground!.meps_language);

    await _guard('nouveautés jw.org', () async {
      await _notifyNew(
        key: '${_seenNews}_$symbol',
        channel: _newsChannel,
        title: i18n().notif_news_title,
        items: {
          for (final notice in await fetchWhatsNewNotices(symbol))
            notice.id: (
              body: notice.item.title,
              payload: NewsLinks.document(
                language: symbol,
                title: notice.item.title,
                keySymbol: notice.item.keySymbol,
                issueTagNumber: notice.item.issueTagNumber,
                docId: notice.item.mepsDocumentId,
                type: notice.item.type,
              ),
            ),
        },
      );
    });
    for (final category in const ['LatestVideos', 'AudioInternationalMusic', 'AudioOriginalSongs']) {
      await _guard(category, () => _medias(symbol, category));
    }
    await _guard('article de l\'accueil', () => _billboard(symbol));
  }

  static Future<void> _medias(String symbol, String category) async {
    final response = await JwApi.httpGet('${JwApi.getMediasInCategories(symbol, category)}?detailed=0', responseType: ResponseType.json);
    if (response.statusCode != 200) return;
    final media = response.data['category']?['media'];
    if (media is! List) return;
    await _notifyNew(
      key: 'seen_media_${category}_$symbol',
      channel: _newsChannel,
      title: i18n().notif_news_title,
      items: {
        for (final item in media.whereType<Map>())
          if (item['languageAgnosticNaturalKey'] case final String key)
            key: (body: '${item['title'] ?? ''}', payload: NewsLinks.media(language: symbol, naturalKey: key)),
      },
    );
  }

  static Future<void> _billboard(String symbol) async {
    final fields = await fetchBillboardFields(symbol);
    if (fields == null) return;
    final title = fields['title'] as String;
    final docId = fields['mepsDocumentId'] as int?;
    await _notifyNew(
      key: 'seen_billboard_$symbol',
      channel: _newsChannel,
      title: i18n().notif_article_title,
      items: {
        '${docId ?? title}': (
          body: title,
          payload: NewsLinks.document(
            language: symbol,
            title: title,
            keySymbol: fields['keySymbol'] as String? ?? '',
            issueTagNumber: fields['issueTagNumber'] as int? ?? 0,
            docId: docId,
            type: fields['type'] as String? ?? '',
          ),
        ),
      },
    );
  }

  /// Signale les éléments jamais vus ; le premier passage ne fait que les mémoriser.
  static Future<void> _notifyNew({
    required String key,
    required AndroidNotificationDetails channel,
    required String title,
    required Map<String, ({String body, String payload})> items,
  }) async {
    if (items.isEmpty) return;
    final prefs = AppSharedPreferences().sharedPreferences;
    final seen = prefs.getStringList(key);
    // Les anciens identifiants sont gardés : un élément retiré puis remis ne notifie pas deux fois
    final kept = {...items.keys, ...?seen}.take(400).toList();
    await prefs.setStringList(key, kept);
    if (seen == null) return;
    final known = seen.toSet();
    for (final entry in items.entries.where((e) => !known.contains(e.key)).take(4)) {
      await FlutterLocalNotificationsPlugin().show(
        id: entry.key.hashCode & 0x7fffffff,
        title: title,
        body: entry.value.body,
        payload: entry.value.payload,
        notificationDetails: NotificationDetails(android: channel),
      );
    }
  }

  static String _plain(String html) => html.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', ' ').trim();
}

@pragma('vm:entry-point')
void backgroundChecksDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    await BackgroundChecks._guard('en arrière-plan', BackgroundChecks.run);
    return true;
  });
}
