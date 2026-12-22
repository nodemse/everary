import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_links.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/i18n/i18n.dart';

/// Rappels des rendez-vous et des attributions. Tout est reprogrammé à chaque changement.
abstract final class AgendaNotifications {
  static const String enabledKey = 'everary_agenda_notifications';

  /// 'hour', 'evening' ou 'both'.
  static const String leadKey = 'everary_agenda_lead';

  static const int _firstId = 2000;
  static const int _count = 60;

  static bool get enabled => AppSharedPreferences().sharedPreferences.getBool(enabledKey) ?? true;
  static String get lead => AppSharedPreferences().sharedPreferences.getString(leadKey) ?? 'both';

  static DateTime dateTimeOf(EveraryItem item) {
    final day = item.dateTime ?? DateTime.now();
    final parts = item.text('time').split(':');
    return DateTime(
      day.year,
      day.month,
      day.day,
      int.tryParse(parts.first) ?? 9,
      parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  static Future<void> reschedule() async {
    final plugin = NotificationService().notificationPlugin;
    try {
      for (var id = _firstId; id < _firstId + _count; id++) {
        await plugin.cancel(id: id);
      }
      if (!enabled) return;

      final now = DateTime.now();
      final pending = <({DateTime at, String title, String body})>[];
      for (final type in [EveraryTypes.agendaEvent, EveraryTypes.assignment]) {
        for (final item in await EveraryStore.instance.list(type)) {
          if (item.locked || !item.flag('reminder')) continue;
          final date = dateTimeOf(item);
          final time = DateFormat('HH:mm').format(date);
          final assignment = type == EveraryTypes.assignment;
          final title = assignment ? '${item.text('title')} · $time' : '$time · ${item.text('title')}';
          final body = [
            if (assignment) i18n().as_reminder_body(DateFormat('dd/MM').format(date)),
            if (item.text('with').isNotEmpty) i18n().ag_notif_with(item.text('with')),
            if (item.text('place').isNotEmpty) item.text('place'),
          ].join(' · ');
          final when = [
            if (lead != 'evening') date.subtract(const Duration(hours: 1)),
            if (lead != 'hour') DateTime(date.year, date.month, date.day - 1, 19),
          ];
          for (final at in when) {
            if (at.isAfter(now)) pending.add((at: at, title: title, body: body));
          }
        }
      }
      pending.sort((a, b) => a.at.compareTo(b.at));

      for (var i = 0; i < pending.length && i < _count; i++) {
        await plugin.zonedSchedule(
          id: _firstId + i,
          scheduledDate: tz.TZDateTime.from(pending[i].at, tz.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'everary_agenda_channel_id',
              'Agenda',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: pending[i].title,
          body: pending[i].body,
          payload: EveraryLinks.agenda,
        );
      }
    } catch (e) {
      // Plateforme sans notifications programmées (Linux) ou permission refusée
      AppLogger.logger.w('Rappels de l’agenda : $e');
    }
  }
}
