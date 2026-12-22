import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/predication/pages/agenda_notifications.dart';
import 'package:everary/features/workship/pages/meeting_program.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Types d'attribution et durée habituelle en minutes.
Map<String, ({String label, int minutes})> _types() => {
  'reading': (label: i18n().as_reading, minutes: 4),
  'initial': (label: i18n().as_initial, minutes: 3),
  'follow': (label: i18n().as_follow, minutes: 4),
  'disciples': (label: i18n().as_disciples, minutes: 5),
  'beliefs': (label: i18n().as_beliefs, minutes: 4),
  'talk': (label: i18n().as_talk, minutes: 5),
  'other': (label: i18n().as_other, minutes: 10),
};

Future<void> _edit(BuildContext context, {EveraryItem? item, ProgramPart? part}) async {
  final types = _types();
  final values = await showEveraryForm(
    context,
    title: i18n().as_new,
    fields: [
      FormFieldSpec('kind', i18n().as_type, kind: FieldKind.choice, choices: {for (final e in types.entries) e.key: e.value.label}, initial: item?.text('kind') ?? (part == null ? 'reading' : 'other')),
      FormFieldSpec('title', i18n().as_topic, initial: item?.text('title') ?? part?.title),
      FormFieldSpec('date', i18n().as_week, kind: FieldKind.date, initial: item?.date ?? DateFormat('yyyy-MM-dd').format(DateTime.now()), required: true),
      FormFieldSpec('duration', i18n().as_duration, kind: FieldKind.number, initial: item?.integer('duration') ?? part?.minutes ?? ''),
      FormFieldSpec('with', i18n().as_assistant, initial: item?.text('with')),
      FormFieldSpec('lesson', i18n().as_lesson, initial: item?.text('lesson')),
      FormFieldSpec('notes', i18n().as_prep, kind: FieldKind.multiline, initial: item?.text('notes')),
      FormFieldSpec('reminder', i18n().ag_reminder, kind: FieldKind.toggle, initial: item?.flag('reminder') ?? true),
    ],
  );
  if (values == null) return;
  final type = types['${values['kind']}'] ?? types['other']!;
  final assignment = item ?? EveraryItem(type: EveraryTypes.assignment);

  // La date saisie désigne la semaine : on retient le jour et l'heure de la réunion de l'assemblée
  var date = DateTime.tryParse('${values.remove('date')}') ?? DateTime.now();
  final meeting = await midweekMeetingOfWeek(date);
  if (meeting != null) {
    date = meeting;
    values['time'] = DateFormat('HH:mm').format(meeting);
  }
  assignment.date = DateFormat('yyyy-MM-dd').format(date);
  if ('${values['title']}'.trim().isEmpty) values['title'] = type.label;
  values['duration'] = num.tryParse('${values['duration']}')?.toInt() ?? type.minutes;
  if (part != null) values['offset'] = part.offset;
  assignment.data.addAll(values);
  await EveraryStore.instance.save(assignment);
  await AgendaNotifications.reschedule();
}

class AssignmentsPage extends StatelessWidget {
  const AssignmentsPage({super.key});

  Future<void> _fromProgram(BuildContext context) async {
    final parts = await loadMidweekProgram();
    if (!context.mounted) return;
    final part = await showAppDialog<int>(
      context: context,
      titleText: i18n().as_from_program,
      content: Builder(
        builder: (dialogContext) => SizedBox(
          width: 420,
          height: 380,
          child: parts.isEmpty
              ? Center(child: Text(i18n().as_program_none))
              : ListView(
                  children: [
                    for (var i = 0; i < parts.length; i++)
                      ListTile(
                        title: Text(parts[i].title),
                        subtitle: Text(i18n().stats_minutes('${parts[i].minutes}')),
                        onTap: () => Navigator.pop(dialogContext, i),
                      ),
                  ],
                ),
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
    );
    if (part != null && context.mounted) await _edit(context, part: parts[part]);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return EveraryPage(
      title: i18n().as_title,
      subTitle: i18n().as_subtitle,
      onAdd: () => _edit(context),
      body: EveraryListBuilder<({List<EveraryItem> items, DateTime? meeting})>(
        load: () async => (
          items: await EveraryStore.instance.list(EveraryTypes.assignment),
          meeting: await midweekMeetingOfWeek(DateTime.now()),
        ),
        builder: (context, data) {
          final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
          final sorted = [...data.items]..sort((a, b) => '${a.date}'.compareTo('${b.date}'));
          final upcoming = sorted.where((a) => (a.date ?? '').compareTo(today) >= 0).toList();
          final past = sorted.where((a) => (a.date ?? '').compareTo(today) < 0).toList().reversed.toList();

          Widget tile(EveraryItem item) => EveraryTile(
            title: item.text('title'),
            subtitle: [
              i18n().as_time(DateFormat.MMMEd(locale).format(item.dateTime ?? DateTime.now()), item.text('time')),
              i18n().stats_minutes('${item.integer('duration')}'),
              item.text('with'),
            ].where((s) => s.isNotEmpty).join(' · '),
            icon: JwIcons.microphone,
            dense: true,
            onTap: () => showPage(AssignmentViewPage(guid: item.guid)),
          );

          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              if (data.meeting == null)
                EveraryCard(child: Text(i18n().as_no_congregation)),
              EveraryTile(title: i18n().as_from_program, icon: JwIcons.sheep, dense: true, onTap: () => _fromProgram(context)),
              EveraryTile(
                title: i18n().as_program,
                subtitle: i18n().as_program_sub,
                icon: JwIcons.clock,
                dense: true,
                onTap: () => showPage(const MeetingTimetablePage()),
              ),
              if (upcoming.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(i18n().as_empty, textAlign: TextAlign.center)),
              if (upcoming.isNotEmpty) EverarySectionTitle(i18n().ag_upcoming),
              for (final item in upcoming) tile(item),
              if (past.isNotEmpty) EverarySectionTitle(i18n().ag_past),
              for (final item in past) tile(item),
            ],
          );
        },
      ),
    );
  }
}

class MeetingTimetablePage extends StatelessWidget {
  const MeetingTimetablePage({super.key});

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().as_program,
      body: EveraryListBuilder<({List<ProgramPart> parts, DateTime? meeting})>(
        load: () async => (parts: await loadMidweekProgram(), meeting: await midweekMeetingOfWeek(DateTime.now())),
        builder: (context, data) {
          if (data.parts.isEmpty) return Center(child: Text(i18n().as_program_none));
          final start = data.meeting;
          return ListView(
            children: [
              if (start == null) EveraryCard(child: Text(i18n().as_no_congregation)),
              for (final part in data.parts)
                ListTile(
                  leading: Text(
                    start == null ? '+${part.offset}' : DateFormat('HH:mm').format(start.add(Duration(minutes: part.offset))),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                  ),
                  title: Text(part.title),
                  subtitle: Text(i18n().stats_minutes('${part.minutes}')),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Fiche d'une attribution : heure de passage, notes et minuteur.
class AssignmentViewPage extends StatefulWidget {
  const AssignmentViewPage({super.key, required this.guid});
  final String guid;

  @override
  State<AssignmentViewPage> createState() => _AssignmentViewPageState();
}

class _AssignmentViewPageState extends State<AssignmentViewPage> {
  Timer? _timer;
  int _seconds = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle(int total) {
    if (_timer != null) {
      _timer!.cancel();
      setState(() => _timer = null);
      return;
    }
    setState(() {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => _seconds++);
        if (_seconds == total) HapticFeedback.vibrate();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return EveraryPage(
      title: i18n().as_title,
      body: EveraryListBuilder<EveraryItem?>(
        load: () => EveraryStore.instance.get(widget.guid),
        builder: (context, item) {
          if (item == null) return const SizedBox.shrink();
          final total = item.integer('duration') * 60;
          final remaining = total - _seconds;
          final clock = '${remaining < 0 ? '+' : ''}${remaining.abs() ~/ 60}:${(remaining.abs() % 60).toString().padLeft(2, '0')}';
          final start = item.data['offset'] == null || item.text('time').isEmpty
              ? null
              : AgendaNotifications.dateTimeOf(item).add(Duration(minutes: item.integer('offset')));
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.s16),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(item.text('title'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
                  EveraryMenu(
                    entries: {
                      i18n().action_edit: () => _edit(context, item: item),
                      i18n().action_delete: () async {
                        if (!await confirmDeletion(context, item.text('title'))) return;
                        if (context.mounted) Navigator.of(context).maybePop();
                        await EveraryStore.instance.delete(widget.guid);
                        await AgendaNotifications.reschedule();
                      },
                    },
                  ),
                ],
              ),
              Text(i18n().as_time(DateFormat.yMMMMEEEEd(locale).format(item.dateTime ?? DateTime.now()), item.text('time'))),
              if (start != null)
                Text(i18n().as_around(DateFormat('HH:mm').format(start)), style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold)),
              if (item.text('with').isNotEmpty) Text('${i18n().as_assistant} : ${item.text('with')}'),
              if (item.text('lesson').isNotEmpty) Text('${i18n().as_lesson} : ${item.text('lesson')}'),
              const SizedBox(height: AppSpacing.s20),
              Center(
                child: Text(
                  clock,
                  style: TextStyle(
                    fontSize: 60,
                    fontWeight: FontWeight.w300,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: remaining < 0 ? Colors.red : null,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    icon: Icon(_timer == null ? JwIcons.play : JwIcons.pause),
                    label: Text(i18n().as_timer),
                    onPressed: () => _toggle(total),
                  ),
                  IconButton(icon: const Icon(JwIcons.arrow_circular_left_clock), onPressed: () => setState(() => _seconds = 0)),
                ],
              ),
              if (item.text('notes').isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s20),
                Text(item.text('notes'), style: const TextStyle(fontSize: 17, height: 1.5)),
              ],
            ],
          );
        },
      ),
    );
  }
}
