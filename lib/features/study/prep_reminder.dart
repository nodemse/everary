import 'package:everary/app/services/congregation/congregation_service.dart';
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:everary/features/study/meeting_prep_page.dart';
import 'package:everary/i18n/i18n.dart';

/// Rappel la veille d'une réunion qui n'est pas entièrement préparée.
abstract final class PrepReminder {
  static const String enabledKey = 'everary_prep_reminder';
  static const int _firstId = 2500;
  static const int _count = 4;

  static bool get enabled => AppSharedPreferences().sharedPreferences.getBool(enabledKey) ?? false;

  static Timer? _timer;
  static AppLifecycleListener? _lifecycle;

  /// Reprogramme au lancement, au retour dans l'application et après chaque préparation.
  static void init() {
    if (_lifecycle != null) return;
    _lifecycle = AppLifecycleListener(onResume: _schedule, onPause: _schedule);
    EveraryStore.instance.addListener(_schedule);
    UserdataDatabase.studyChanges.addListener(_schedule);
    CatalogDatabase().ready.addListener(_schedule);
    _schedule();
  }

  static void _schedule() {
    if (!enabled) return;
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 5), reschedule);
  }

  static Future<void> setEnabled(bool value) async {
    await AppSharedPreferences().sharedPreferences.setBool(enabledKey, value);
    await reschedule();
  }

  /// Faux quand aucun jour de réunion n'est renseigné pour l'assemblée.
  static Future<bool> hasMeetingDays() async {
    final congregation = (await CongregationService.getMine()).firstOrNull;
    return congregation != null &&
        (congregation.getMidweekMeeting(DateTime.now()) != null || congregation.getWeekendMeeting(DateTime.now()) != null);
  }

  static Future<void> reschedule() async {
    final plugin = NotificationService().notificationPlugin;
    try {
      for (var id = _firstId; id < _firstId + _count; id++) {
        await plugin.cancel(id: id);
      }
      if (!enabled || !CatalogDatabase().isReady) return;
      final congregation = (await CongregationService.getMine()).firstOrNull;
      if (congregation == null) return;

      final now = DateTime.now();
      final meetings = <({DateTime date, bool watchtower})>[
        for (var week = 0; week < 2; week++) ...[
          if (congregation.getMidweekMeeting(now.add(Duration(days: 7 * week))) case final date?) (date: date, watchtower: false),
          if (congregation.getWeekendMeeting(now.add(Duration(days: 7 * week))) case final date?) (date: date, watchtower: true),
        ],
      ]..sort((a, b) => a.date.compareTo(b.date));

      var id = _firstId;
      for (final meeting in meetings.take(_count)) {
        final at = DateTime(meeting.date.year, meeting.date.month, meeting.date.day - 1, 19);
        if (!at.isAfter(now)) continue;
        final progress = await _progress(meeting.date, meeting.watchtower);
        if (progress >= 1) continue;
        final title = meeting.watchtower
            ? i18n().navigation_workship_watchtower_study
            : i18n().navigation_workship_life_and_ministry;
        await plugin.zonedSchedule(
          id: id++,
          scheduledDate: tz.TZDateTime.from(at, tz.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails('everary_prep_channel_id', 'Préparation des réunions', importance: Importance.high, priority: Priority.high),
            iOS: DarwinNotificationDetails(),
            macOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: i18n().prep_reminder_title,
          body: i18n().prep_reminder_body(title, '${(progress * 100).round()}'),
          payload: JwOrgUri.meetings(
            wtlocale: EverarySettings().workshipLanguage.value.symbol,
            date: DateFormat('yyyyMMdd').format(meeting.date),
          ).toString(),
        );
      }
    } catch (e) {
      AppLogger.logger.w('Rappel de préparation : $e');
    }
  }

  /// Avancement de la préparation ; 0 tant que la publication n'est pas téléchargée.
  static Future<double> _progress(DateTime date, bool watchtower) async {
    final publications = await CatalogDatabase().getPublicationsForTheDay(EverarySettings().workshipLanguage.value, date: date);
    final publication = publications
        .where((p) => watchtower ? p.keySymbol.contains(RegExp(r'(?<!m)w')) : p.keySymbol.contains('mwb'))
        .firstOrNull;
    if (publication == null || !publication.isDownloadedNotifier.value) return 0;
    final meeting = watchtower ? await fetchWeekendMeeting(publication, date) : await fetchMidWeekMeeting(publication, date);
    final prep = await loadPrepMeeting('', publication, meeting, watchtower: watchtower);
    return prep?.progress ?? 0;
  }
}
