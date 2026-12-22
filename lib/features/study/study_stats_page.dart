import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

class StudyStatsPage extends StatefulWidget {
  const StudyStatsPage({super.key});

  @override
  State<StudyStatsPage> createState() => _StudyStatsPageState();
}

class _StudyStatsPageState extends State<StudyStatsPage> {
  static const String _goalKey = 'everary_study_goal';
  int _goal = AppSharedPreferences().sharedPreferences.getInt(_goalKey) ?? 15;

  String _key(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  Widget _figure(BuildContext context, String label, String value) => Expanded(
    child: EveraryCard(
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
          const SizedBox(height: AppSpacing.s4),
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: subduedColor(context))),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().stats_title,
      subTitle: i18n().stats_subtitle,
      body: EveraryListBuilder<List<EveraryItem>>(
        load: () => EveraryStore.instance.list(EveraryTypes.studyDay),
        builder: (context, items) {
          final minutes = {for (final item in items) item.date ?? '': item.integer('seconds') ~/ 60};
          final now = DateTime.now();
          DateTime ago(int i) => DateTime(now.year, now.month, now.day - i);
          int of(int i) => minutes[_key(ago(i))] ?? 0;
          int sum(int days) => [for (var i = 0; i < days; i++) of(i)].fold(0, (a, b) => a + b);

          // La journée en cours ne casse pas la série tant qu'elle n'est pas finie
          var streak = 0;
          for (var i = of(0) > 0 ? 0 : 1; of(i) > 0; i++) {
            streak++;
          }
          var best = 0;
          var run = 0;
          DateTime? previous;
          for (final day in (minutes.entries.where((e) => e.value > 0).map((e) => e.key).toList()..sort())) {
            final date = DateTime.parse('${day}T12:00:00Z');
            run = previous != null && date.difference(previous).inDays == 1 ? run + 1 : 1;
            best = max(best, run);
            previous = date;
          }

          String min(int n) => i18n().stats_minutes('$n');
          final chart = [for (var i = 29; i >= 0; i--) of(i)];
          final top = max(_goal, chart.fold(0, max));

          return ListView(
            padding: const EdgeInsets.only(bottom: 30),
            children: [
              EveraryCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i18n().stats_today} : ${min(of(0))}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: AppSpacing.s8),
                    EveraryProgress(value: of(0) / _goal, label: '${i18n().stats_goal} : ${min(_goal)}'),
                    Slider(
                      min: 5,
                      max: 120,
                      divisions: 23,
                      value: _goal.toDouble().clamp(5, 120),
                      label: min(_goal),
                      onChanged: (v) => setState(() => _goal = v.round()),
                      onChangeEnd: (v) => AppSharedPreferences().sharedPreferences.setInt(_goalKey, v.round()),
                    ),
                  ],
                ),
              ),
              Row(children: [_figure(context, i18n().stats_week, min(sum(7))), _figure(context, i18n().stats_month, min(sum(30)))]),
              Row(
                children: [
                  _figure(context, i18n().stats_streak, i18n().stats_days('$streak')),
                  _figure(context, i18n().stats_best, i18n().stats_days('$best')),
                ],
              ),
              EverarySectionTitle(i18n().stats_month),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                child: SizedBox(
                  height: 140,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < chart.length; i++)
                        Expanded(
                          child: Tooltip(
                            message: '${DateFormat.MMMd(Localizations.localeOf(context).toString()).format(ago(29 - i))} · ${min(chart[i])}',
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              height: chart[i] == 0 ? 2 : 4 + 136 * chart[i] / top,
                              decoration: BoxDecoration(
                                color: chart[i] >= _goal
                                    ? Theme.of(context).primaryColor
                                    : Theme.of(context).primaryColor.withValues(alpha: 0.4),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
