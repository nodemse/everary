import 'package:share_plus/share_plus.dart';
import 'package:everary/features/predication/widgets/persons_picker_dialog.dart';
import 'package:everary/data/services/calendar_export.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/jwhub/jwhub_event_dialog.dart';
import 'package:everary/features/jwhub/jwhub_page.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/predication/pages/agenda_notifications.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/dot_calendar.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

Map<String, String> _kinds() => {
  'outing': i18n().ag_outing,
  'visit': i18n().ag_visit,
  'study': i18n().ag_study,
  'other': i18n().ag_other,
};

const Map<String, IconData> _icons = {
  'outing': JwIcons.persons,
  'visit': JwIcons.home,
  'study': JwIcons.bible,
  'other': JwIcons.calendar,
};

/// Même sélecteur que dans le rapport mensuel ; renvoie les noms séparés par des virgules.
Future<String?> _pickPersons(BuildContext context, String current) async {
  final repository = PredicationRepository();
  String fullName(Map<String, dynamic> p) => '${p['FirstName'] ?? ''} ${p['LastName'] ?? ''}'.trim();
  final persons = List<Map<String, dynamic>>.from(await repository.getPersonsDirectory());
  if (!context.mounted) return null;
  final names = current.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  final selected = <int>[];
  var free = 0;
  for (final name in names) {
    final known = persons.where((p) => fullName(p) == name).firstOrNull;
    // Un nom saisi librement auparavant reste proposé, coché
    if (known == null) persons.add({'PersonId': --free, 'FirstName': name, 'LastName': ''});
    selected.add(known?['PersonId'] as int? ?? free);
  }
  final ids = await showPersonsPickerDialog(context, repository: repository, allPersons: persons, selected: selected);
  if (ids == null) return null;
  return [for (final p in persons) if (ids.contains(p['PersonId'])) fullName(p)].join(', ');
}

Future<void> editEvent(BuildContext context, {EveraryItem? item, DateTime? day}) async {
  final event = item ?? EveraryItem(type: EveraryTypes.agendaEvent, data: {'reminder': true});
  final values = await showEveraryForm(
    context,
    title: i18n().ag_new,
    fields: [
      FormFieldSpec('kind', i18n().ag_kind, kind: FieldKind.choice, choices: _kinds(), initial: item?.text('kind') ?? 'outing'),
      FormFieldSpec('title', i18n().ag_name, initial: item?.text('title') ?? i18n().ag_outing, required: true),
      FormFieldSpec('date', i18n().ag_date, kind: FieldKind.date, initial: item?.date ?? DateFormat('yyyy-MM-dd').format(day ?? DateTime.now()), required: true),
      FormFieldSpec('time', i18n().ag_time, kind: FieldKind.time, initial: item?.text('time') ?? '09:30'),
      FormFieldSpec('with', i18n().ag_with, kind: FieldKind.pick, initial: item?.text('with'), onPick: _pickPersons),
      FormFieldSpec('place', i18n().ag_place, initial: item?.text('place')),
      FormFieldSpec('notes', i18n().ag_notes, kind: FieldKind.multiline, initial: item?.text('notes')),
      FormFieldSpec('reminder', i18n().ag_reminder, kind: FieldKind.toggle, initial: event.flag('reminder')),
    ],
  );
  if (values == null) return;
  event.date = '${values.remove('date')}';
  event.data.addAll(values);
  await EveraryStore.instance.save(event);
  await AgendaNotifications.reschedule();
}

class AgendaPage extends StatefulWidget {
  const AgendaPage({super.key});

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  DateTime _selected = DateTime.now();

  Widget _tile(BuildContext context, EveraryItem event) {
    final date = event.dateTime ?? DateTime.now();
    final locale = Localizations.localeOf(context).toString();
    return EveraryTile(
      title: event.locked ? '•••' : event.text('title'),
      subtitle: [
        '${DateFormat.MMMEd(locale).format(date)} ${event.text('time')}',
        if (event.text('with').isNotEmpty) i18n().ag_notif_with(event.text('with')),
        event.text('place'),
      ].where((s) => s.isNotEmpty).join(' · '),
      icon: _icons[event.text('kind')] ?? JwIcons.calendar,
      dense: true,
      onTap: () => editEvent(context, item: event),
      trailing: EveraryMenu(
        entries: {
          if (!event.locked)
            i18n().cal_add: () => exportToCalendar([
              (
                uid: event.guid,
                title: event.text('title'),
                start: AgendaNotifications.dateTimeOf(event),
                duration: const Duration(hours: 1),
                location: event.text('place'),
                weekly: false,
              ),
            ]),
          if (!event.locked)
            i18n().action_share: () => SharePlus.instance.share(
              ShareParams(
                text: [
                  event.text('title'),
                  '${DateFormat.yMMMMEEEEd(locale).format(date)} ${event.text('time')}',
                  event.text('place'),
                ].where((s) => s.trim().isNotEmpty).join('\n'),
              ),
            ),
          i18n().action_delete: () async {
            await EveraryStore.instance.delete(event.guid);
            await AgendaNotifications.reschedule();
          },
        },
      ),
    );
  }

  Widget _settings(BuildContext context) {
    return EveraryCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
      child: Column(
        children: [
          SwitchListTile(
            title: Text(i18n().ag_notifications),
            subtitle: Text(i18n().ag_notifications_sub),
            value: AgendaNotifications.enabled,
            onChanged: (value) async {
              await AgendaNotifications.setEnabled(value);
              if (mounted) setState(() {});
            },
          ),
          if (AgendaNotifications.enabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Wrap(
                spacing: AppSpacing.s8,
                children: [
                  for (final (lead, label) in AgendaNotifications.leads)
                    FilterChip(
                      label: Text(label),
                      selected: AgendaNotifications.hasLead(lead),
                      onSelected: (value) async {
                        await AgendaNotifications.setLead(lead, value);
                        if (mounted) setState(() {});
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _hubTile(BuildContext context, JwHubEvent event) => EveraryTile(
    title: event.label,
    subtitle: [formatJwHubEventDates(event), event.location].where((s) => s.isNotEmpty).join(' · '),
    icon: event.isAssembly ? JwIcons.arena : JwIcons.calendar,
    dense: true,
    onTap: () => showHubEventDialog(context, event, buttons: [
      AppDialogButton(label: i18n().agenda_open_hub.toUpperCase(), onPressed: (_) => showPage(const JwHubPage())),
    ]),
  );


  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().ag_title,
      subTitle: i18n().ag_subtitle,
      onAdd: () => editEvent(context, day: _selected),
      body: EveraryListBuilder<List<EveraryItem>>(
        load: () => EveraryStore.instance.list(EveraryTypes.agendaEvent),
        builder: (context, events) {
          final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
          final day = DateFormat('yyyy-MM-dd').format(_selected);
          int order(EveraryItem a, EveraryItem b) => '${a.date} ${a.text('time')}'.compareTo('${b.date} ${b.text('time')}');
          final sorted = [...events]..sort(order);
          final ofDay = sorted.where((e) => e.date == day).toList();
          final upcoming = sorted.where((e) => (e.date ?? '').compareTo(today) >= 0 && e.date != day).toList();
          final past = sorted.where((e) => (e.date ?? '').compareTo(today) < 0 && e.date != day).toList().reversed.take(20).toList();
          return ListenableBuilder(
            listenable: JwHubService.instance,
            builder: (context, _) {
              final selected = DateUtils.dateOnly(_selected);
              final hub = JwHubService.instance.upcomingEvents;
              bool covers(JwHubEvent e) =>
                  !selected.isBefore(DateUtils.dateOnly(e.start)) && !selected.isAfter(DateUtils.dateOnly(e.end));
              return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              DotCalendar(
                selected: _selected,
                marked: {
                  for (final event in sorted)
                    if (DateTime.tryParse(event.date ?? '') case final date?) DateUtils.dateOnly(date),
                  for (final event in hub) ...DotCalendar.daysBetween(event.start, event.end),
                },
                onChanged: (date) => setState(() => _selected = date),
              ),
              for (final event in ofDay) _tile(context, event),
              for (final event in hub.where(covers)) _hubTile(context, event),
              if (events.isEmpty && hub.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(i18n().ag_empty, textAlign: TextAlign.center)),
              if (upcoming.isNotEmpty) EverarySectionTitle(i18n().ag_upcoming),
              for (final event in upcoming) _tile(context, event),
              if (hub.isNotEmpty) const EverarySectionTitle('JW Hub'),
              for (final event in hub.where((e) => !covers(e))) _hubTile(context, event),
              if (past.isNotEmpty) EverarySectionTitle(i18n().ag_past),
              for (final event in past) _tile(context, event),
              _settings(context),
            ],
              );
            },
          );
        },
      ),
    );
  }
}
