import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/study/reading_plan.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

Future<void> _newPlan(BuildContext context) async {
  final choice = await showAppDialog<String>(
    context: context,
    titleText: i18n().rp_new,
    content: Builder(
      builder: (dialogContext) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.6),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final id in ['custom', ...builtInPlans.keys])
              ListTile(title: Text(builtInPlanName(id)), onTap: () => Navigator.pop(dialogContext, id)),
          ],
        ),
      ),
    ),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );
  if (choice == null || !context.mounted) return;

  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final builtIn = builtInPlans[choice];
  final names = BibleCluesInfo().bibleBookNames;
  if (builtIn == null && names.length < 66) {
    showBottomMessage(i18n().rp_no_bible);
    return;
  }
  final books = {for (var i = 0; i < names.length; i++) '${i + 1}': names[i].standardBookName};
  final values = await showEveraryForm(
    context,
    title: builtInPlanName(choice),
    fields: [
      FormFieldSpec('name', i18n().rp_name, initial: builtInPlanName(choice), required: true),
      if (builtIn == null) ...[
        FormFieldSpec('from', i18n().rp_from_book, kind: FieldKind.choice, choices: books, initial: '1'),
        FormFieldSpec('to', i18n().rp_to_book, kind: FieldKind.choice, choices: books, initial: '66'),
      ],
      FormFieldSpec('mode', i18n().rp_mode, kind: FieldKind.choice, choices: {'days': i18n().rp_days, 'chapters': i18n().rp_per_day}, initial: 'days'),
      FormFieldSpec('amount', i18n().rp_amount, kind: FieldKind.number, initial: builtIn?.days ?? 90, required: true),
      FormFieldSpec('start', i18n().rp_start, kind: FieldKind.date, initial: today),
    ],
  );
  if (values == null) return;

  var selected = builtIn?.books ?? <int>[];
  if (builtIn == null) {
    final from = int.tryParse('${values['from']}') ?? 1;
    final to = int.tryParse('${values['to']}') ?? 66;
    selected = [for (var b = from < to ? from : to; b <= (from < to ? to : from); b++) b];
  }
  final days = planDays(selected, perDay: values['mode'] == 'chapters', amount: num.tryParse('${values['amount']}')?.toInt() ?? 90);
  final start = '${values['start']}';
  final plan = await ReadingPlan.create(name: '${values['name']}', books: selected, days: days, start: start.isEmpty ? today : start);
  showPage(ReadingPlanDetailPage(guid: plan.item.guid));
}

/// Choix du verset où commence la lecture personnelle.
Future<void> _setPersonalStart(BuildContext context, BibleRef? current) async {
  final values = await showEveraryForm(
    context,
    title: i18n().rp_personal,
    fields: [FormFieldSpec('ref', i18n().rp_personal_ref, initial: current?.label ?? '', required: true)],
  );
  if (values == null) return;
  final ref = BibleRef.parse('${values['ref']}');
  if (ref == null) {
    showBottomMessage(i18n().rp_personal_invalid);
    return;
  }
  await PersonalReading.startAt(ref);
}

/// Carte « Ma lecture » : où reprendre, sans calendrier.
class _PersonalReadingCard extends StatelessWidget {
  const _PersonalReadingCard();

  @override
  Widget build(BuildContext context) {
    return EveraryListBuilder<({PersonalReading? reading})>(
      load: () async => (reading: await PersonalReading.load()),
      builder: (context, data) {
        final next = data.reading?.next;
        return EveraryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(i18n().rp_personal, style: TextStyle(color: subduedColor(context))),
              const SizedBox(height: AppSpacing.s4),
              Text(
                next == null ? i18n().rp_personal_hint : i18n().rp_personal_next(next.label),
                style: TextStyle(fontSize: next == null ? 14 : 20, fontWeight: next == null ? null : FontWeight.bold),
              ),
              const SizedBox(height: AppSpacing.s12),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  if (next != null)
                    FilledButton.icon(
                      icon: const Icon(JwIcons.bible),
                      label: Text(i18n().rp_read),
                      onPressed: () async {
                        if (!await next.open()) showBottomMessage(i18n().rp_no_bible);
                      },
                    ),
                  OutlinedButton(onPressed: () => _setPersonalStart(context, next), child: Text(i18n().rp_personal_choose)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class ReadingPlanPage extends StatelessWidget {
  const ReadingPlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().rp_title,
      subTitle: i18n().rp_subtitle,
      onAdd: () => _newPlan(context),
      body: EveraryListBuilder<List<ReadingPlan>>(
        load: ReadingPlan.all,
        builder: (context, plans) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              const _PersonalReadingCard(),
              if (plans.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s20),
                  child: Column(
                    children: [
                      Text(i18n().rp_empty, textAlign: TextAlign.center, style: TextStyle(color: subduedColor(context))),
                      const SizedBox(height: AppSpacing.s16),
                      FilledButton(onPressed: () => _newPlan(context), child: Text(i18n().rp_new)),
                    ],
                  ),
                ),
              for (final plan in plans)
                EveraryCard(
                  onTap: () => showPage(ReadingPlanDetailPage(guid: plan.item.guid)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      if (plan.active) Text(i18n().rp_active, style: TextStyle(fontSize: 12, color: Theme.of(context).primaryColor)),
                      const SizedBox(height: AppSpacing.s8),
                      EveraryProgress(value: plan.done.length / plan.days, label: i18n().rp_progress(plan.done.length.toString(), plan.days.toString())),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class ReadingPlanDetailPage extends StatelessWidget {
  const ReadingPlanDetailPage({super.key, required this.guid});
  final String guid;

  Future<ReadingPlan?> _load() async {
    final item = await EveraryStore.instance.get(guid);
    return item == null ? null : ReadingPlan(item);
  }

  Widget _today(BuildContext context, ReadingPlan plan) {
    final next = plan.nextDay;
    if (next == null) return EveraryCard(child: Text(i18n().rp_done, style: const TextStyle(fontSize: 18)));
    final balance = plan.balance;
    return EveraryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${i18n().rp_today} · ${i18n().rp_day('${next + 1}')}', style: TextStyle(color: subduedColor(context))),
          const SizedBox(height: AppSpacing.s4),
          Text(plan.label(next), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              FilledButton.icon(
                icon: const Icon(JwIcons.bible),
                label: Text(i18n().rp_read),
                onPressed: () async {
                  if (!await plan.openDay(next)) showBottomMessage(i18n().rp_no_bible);
                },
              ),
              OutlinedButton.icon(icon: const Icon(JwIcons.check), label: Text(i18n().rp_mark), onPressed: () => plan.toggle(next, true)),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          EveraryProgress(
            value: plan.done.length / plan.days,
            label: '${i18n().rp_progress(plan.done.length.toString(), plan.days.toString())} · '
                '${balance == 0 ? i18n().rp_on_time : balance > 0 ? i18n().rp_ahead('$balance') : i18n().rp_late('${-balance}')}',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().rp_title,
      body: EveraryListBuilder<ReadingPlan?>(
        load: _load,
        builder: (context, plan) {
          if (plan == null) return const SizedBox.shrink();
          final done = plan.done;
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 30),
            itemCount: plan.days + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EverarySectionTitle(
                      plan.name,
                      trailing: EveraryMenu(
                        entries: {
                          if (!plan.active) i18n().rp_set_active: plan.activate,
                          i18n().rp_restart: () async {
                            plan.item.data['done'] = <int>[];
                            plan.item.date = DateFormat('yyyy-MM-dd').format(DateTime.now());
                            await EveraryStore.instance.save(plan.item);
                          },
                          i18n().action_delete: () async {
                            if (!await confirmDeletion(context, plan.name)) return;
                            if (context.mounted) Navigator.of(context).maybePop();
                            await EveraryStore.instance.delete(plan.item.guid);
                          },
                        },
                      ),
                    ),
                    _today(context, plan),
                  ],
                );
              }
              final day = index - 1;
              // La ligne ouvre la Bible ; seule la case marque le jour comme lu
              return ListTile(
                leading: const Icon(JwIcons.bible),
                title: Text(plan.label(day)),
                subtitle: Text(i18n().rp_day('${day + 1}')),
                trailing: Checkbox(value: done.contains(day), onChanged: (value) => plan.toggle(day, value ?? false)),
                onTap: () async {
                  if (!await plan.openDay(day)) showBottomMessage(i18n().rp_no_bible);
                },
              );
            },
          );
        },
      ),
    );
  }
}
