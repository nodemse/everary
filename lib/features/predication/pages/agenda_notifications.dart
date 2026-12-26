import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_links.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/jwhub/jwhub_page.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/i18n/i18n.dart';

enum ReminderLead { hour, day, week }

/// Rappels des rendez-vous et des attributions. Tout est reprogrammé à chaque changement.
abstract final class AgendaNotifications {
  static const String enabledKey = 'everary_agenda_notifications';

  /// Ancien réglage unique ('hour', 'evening' ou 'both'), lu pour les nouveaux interrupteurs.
  static const String _oldLeadKey = 'everary_agenda_lead';

  static const int _firstId = 2000;
  static const int _count = 60;

  static bool get enabled => AppSharedPreferences().sharedPreferences.getBool(enabledKey) ?? true;

  /// Délais des rappels, avec leur libellé ; plusieurs peuvent être actifs.
  static List<(ReminderLead, String)> get leads => [
    (ReminderLead.hour, i18n().ag_lead_hour),
    (ReminderLead.day, i18n().ag_lead_day),
    (ReminderLead.week, i18n().ag_lead_week),
  ];

  static bool hasLead(ReminderLead lead) {
    final prefs = AppSharedPreferences().sharedPreferences;
    final stored = prefs.getBool('everary_agenda_${lead.name}');
    if (stored != null) return stored;
    final old = prefs.getString(_oldLeadKey);
    return switch (lead) {
      ReminderLead.hour => old != 'evening',
      ReminderLead.day => old != 'hour',
      ReminderLead.week => true,
    };
  }

  static Future<void> setLead(ReminderLead lead, bool value) async {
    await AppSharedPreferences().sharedPreferences.setBool('everary_agenda_${lead.name}', value);
    await reschedule();
  }

  static Future<void> setEnabled(bool value) async {
    await AppSharedPreferences().sharedPreferences.setBool(enabledKey, value);
    await reschedule();
  }

  static List<DateTime> _momentsFor(DateTime date) => [
    if (hasLead(ReminderLead.hour)) date.subtract(const Duration(hours: 1)),
    // Par jours de calendrier : l'heure reste la même au changement d'heure
    if (hasLead(ReminderLead.day)) DateTime(date.year, date.month, date.day - 1, date.hour, date.minute),
    if (hasLead(ReminderLead.week)) DateTime(date.year, date.month, date.day - 7, date.hour, date.minute),
  ];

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
          for (final at in _momentsFor(date)) {
            if (at.isAfter(now)) pending.add((at: at, title: title, body: body));
          }
        }
      }
      // Événements du compte JW Hub (assemblées, visite du responsable de circonscription...)
      await JwHubService.instance.ready;
      for (final event in JwHubService.instance.upcomingEvents) {
        final date = event.isAllDay ? DateTime(event.start.year, event.start.month, event.start.day, 9) : event.start;
        final body = [formatJwHubEventDates(event), event.location].where((s) => s.isNotEmpty).join(' · ');
        for (final at in _momentsFor(date)) {
          if (at.isAfter(now)) pending.add((at: at, title: event.label, body: body));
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
