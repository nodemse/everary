import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart'; // Assurez-vous que intl est bien importé

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/ministry_goal_status.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';

class PredicationStatsPage extends StatefulWidget {
  const PredicationStatsPage({super.key});

  @override
  State<PredicationStatsPage> createState() => _PredicationStatsPageState();
}

class _PredicationStatsPageState extends State<PredicationStatsPage> {
  static const int _ticksPerHour = 36000000000;

  final _repo = PredicationRepository();

  bool _loading = true;
  bool _allTime = false;

  late DateTime _yearStart;
  late DateTime _yearEnd;
  MinistryGoalStatus? _goal;
  List _months = [];
  List _companionsYear = [];
  List _companionsAll = [];
  int _studyCount = 0;
  int _visitCount = 0;
  int _studyTicks = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (start, end) = _repo.getServiceYearBounds();
    _yearStart = start;
    _yearEnd = end;

    final goal = await _repo.getMyMinistryStatus();
    final months = await _repo.getMonthlyBreakdown(start, end);
    final cYear = await _repo.getCompanionStats(start: start, end: end);
    final cAll = await _repo.getCompanionStats();
    final studies = await _repo.getBibleStudyCount();
    final visits = await _repo.getNewVisitCount();
    final studyTicks = await _repo.getBibleStudyMinistryTicks(start, end);

    if (!mounted) return;
    setState(() {
      _goal = goal;
      _months = months;
      _companionsYear = cYear;
      _companionsAll = cAll;
      _studyCount = studies;
      _visitCount = visits;
      _studyTicks = studyTicks;
      _loading = false;
    });
  }

  // ---------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------

  double _h(num? ticks) => (ticks ?? 0) / _ticksPerHour;

  String _fmt(double hours) {
    final total = (hours * 60).round();
    return '${total ~/ 60}h${(total % 60).toString().padLeft(2, '0')}';
  }

  /// Génère le nom du mois localisé dynamiquement via intl (ex: "janv.", "févr.", etc.)
  String _monthLabel(String key) {
    final parts = key.split('-');
    if (parts.length < 2) return key;
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final m = int.tryParse(parts[1]) ?? 1;
    
    // On crée une date pour ce mois et on utilise DateFormat avec la locale courante
    final date = DateTime(year, m, 1);
    return DateFormat('MMM', getSafeLocale()).format(date);
  }

  int get _elapsedMonths {
    final now = DateTime.now();
    final m = (now.year - _yearStart.year) * 12 + (now.month - _yearStart.month) + 1;
    return m.clamp(1, 12);
  }

  int get _remainingMonths => (12 - _elapsedMonths + 1).clamp(1, 12);

  // ---------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(title: i18n().predication_stats_title),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : AppRefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    children: [
                      _goalCard(context),
                      const SizedBox(height: AppSpacing.s16),
                      _yearCard(context),
                      const SizedBox(height: AppSpacing.s16),
                      _monthsCard(context),
                      const SizedBox(height: AppSpacing.s16),
                      _companionsCard(context),
                      const SizedBox(height: AppSpacing.s16),
                      _studiesCard(context),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context,
      {required IconData icon, required String title, required List<Widget> children, Widget? trailing}) {
    final primary = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _kv(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _goalCard(BuildContext context) {
    final g = _goal!;
    final now = DateTime.now();
    final periodEnd = g.periodEnd;
    final daysLeft = periodEnd.difference(DateTime(now.year, now.month, now.day)).inDays.clamp(1, 400);

    if (!g.hasGoal) {
      return _card(
        context,
        icon: JwIcons.target_arrow,
        title: i18n().label_overview,
        children: [
          _kv(i18n().predication_status, g.statusLabel),
          _kv(i18n().predication_this_month, _fmt(g.achievedHours), bold: true),
          Text(i18n().predication_no_hours_goal,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      );
    }

    final remaining = g.remainingHours;
    final perDay = remaining / daysLeft;
    final monthsLeft = g.isAnnual ? _remainingMonths : 1;
    final perMonth = remaining / monthsLeft;

    return _card(
      context,
      icon: JwIcons.target_arrow,
      title: g.isAnnual ? i18n().predication_goal_annual : i18n().predication_goal_monthly,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: g.progress.clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: Colors.grey.withValues(alpha: 0.2),
          ),
        ),
        const SizedBox(height: 10),
        _kv(i18n().predication_status, g.statusLabel),
        _kv(i18n().predication_goal, _fmt(g.targetHours!)),
        _kv(i18n().predication_achieved, _fmt(g.achievedHours), bold: true),
        _kv(g.isGoalReached ? i18n().predication_exceeded : i18n().predication_remaining_for_me,
            _fmt(g.isGoalReached ? g.achievedHours - g.targetHours! : remaining),
            bold: true),
        if (!g.isGoalReached) ...[
          const Divider(height: 20),
          _kv(i18n().predication_days_left, '$daysLeft'),
          _kv(i18n().predication_per_day, _fmt(perDay)),
          if (g.isAnnual) _kv(i18n().predication_per_month, _fmt(perMonth)),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(i18n().predication_goal_reached, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }

  Widget _yearCard(BuildContext context) {
    double ticks = 0, credit = 0;
    int outings = 0, days = 0;
    for (final m in _months) {
      ticks += (m['Ticks'] as num?) ?? 0;
      credit += (m['Credit'] as num?) ?? 0;
      outings += (m['Outings'] as int?) ?? 0;
      days += (m['Days'] as int?) ?? 0;
    }
    final preach = _h(ticks);
    final cred = _h(credit);
    final total = preach + cred;
    final avgMonth = total / _elapsedMonths;
    final avgOuting = outings == 0 ? 0.0 : preach / outings;
    final projection = avgMonth * 12;

    return _card(
      context,
      icon: JwIcons.speedometer,
      title: i18n().predication_service_year_title(_yearStart.year.toString(), _yearEnd.year.toString()),
      children: [
        _kv(i18n().predication_total_preaching_credit, _fmt(total), bold: true),
        _kv('Prédication', _fmt(preach)),
        _kv('Crédit', _fmt(cred)),
        const Divider(height: 20),
        _kv(i18n().predication_monthly_average, _fmt(avgMonth), bold: true),
        _kv(i18n().predication_outing_average, _fmt(avgOuting)),
        _kv(i18n().predication_outings_count, '$outings'),
        _kv(i18n().predication_preaching_days_count, '$days'),
        _kv(i18n().predication_annual_projection, _fmt(projection)),
        if (_goal != null && _goal!.hasGoal && _goal!.isAnnual)
          _kv(i18n().predication_required_monthly_average, _fmt(_goal!.isGoalReached ? 0 : _goal!.remainingHours / _remainingMonths)),
      ],
    );
  }

  Widget _monthsCard(BuildContext context) {
    final byMonth = <String, double>{};
    for (final m in _months) {
      byMonth[m['Month'] as String] = _h(m['Ticks'] as num?) + _h(m['Credit'] as num?);
    }
    final rows = <MapEntry<String, double>>[];
    for (int i = 0; i < 12; i++) {
      final d = DateTime(_yearStart.year, _yearStart.month + i, 1);
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      rows.add(MapEntry(key, byMonth[key] ?? 0));
    }
    final maxV = rows.fold<double>(0, (a, b) => b.value > a ? b.value : a);
    final primary = Theme.of(context).primaryColor;

    return _card(
      context,
      icon: JwIcons.chart_graph,
      title: i18n().predication_monthly_hours_title,
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(width: 48, child: Text(_monthLabel(r.key), style: const TextStyle(fontSize: 13))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maxV == 0 ? 0 : r.value / maxV,
                      minHeight: 12,
                      color: primary,
                      backgroundColor: Colors.grey.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 52,
                  child: Text(_fmt(r.value), textAlign: TextAlign.right, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _companionsCard(BuildContext context) {
    final list = _allTime ? _companionsAll : _companionsYear;
    final primary = Theme.of(context).primaryColor;

    final toggle = SegmentedButton<bool>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        ButtonSegment(value: false, label: Text(i18n().predication_companions_tab_year)),
        ButtonSegment(value: true, label: Text(i18n().predication_companions_tab_total)),
      ],
      selected: {_allTime},
      onSelectionChanged: (s) => setState(() => _allTime = s.first),
    );

    final children = <Widget>[];
    if (list.isEmpty) {
      children.add(Text(i18n().predication_no_companions_recorded,
          style: const TextStyle(color: Colors.grey)));
    } else {
      final maxTicks = _h(list.first['TotalTicks'] as num?);
      for (int i = 0; i < list.length; i++) {
        final c = list[i];
        final name = '${c['FirstName'] ?? ''} ${c['LastName'] ?? ''}'.trim();
        final hours = _h(c['TotalTicks'] as num?);
        final outings = (c['Outings'] as int?) ?? 0;
        final isStudent = ((c['IsStudent'] as int?) ?? 0) == 1;
        final last = (c['LastDate'] as String?)?.split('T').first;
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 26,
                      child: i == 0
                          ? Icon(JwIcons.star__fill, size: 18, color: primary)
                          : Text('${i + 1}.', style: const TextStyle(color: Colors.grey)),
                    ),
                    Expanded(
                      child: Text(
                        name.isEmpty ? i18n().predication_no_name : name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: i == 0 ? FontWeight.w700 : FontWeight.w500),
                      ),
                    ),
                    if (isStudent)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Icon(JwIcons.persons_bible_study, size: 16, color: Colors.grey.shade600),
                      ),
                    Text(_fmt(hours), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 26),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maxTicks == 0 ? 0 : hours / maxTicks,
                      minHeight: 6,
                      color: primary,
                      backgroundColor: Colors.grey.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 26, top: 2),
                  child: Text(
                    '${outings == 1 ? i18n().predication_outing_count_one : i18n().predication_outing_count_other(outings.toString())}'
                    '${last != null ? i18n().predication_last_outing_suffix(last) : ''}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    return _card(
      context,
      icon: JwIcons.persons,
      title: i18n().predication_companions_title,
      trailing: toggle,
      children: children,
    );
  }

  Widget _studiesCard(BuildContext context) {
    return _card(
      context,
      icon: JwIcons.persons_bible_study,
      title: i18n().predication_bible_studies_and_visits_title,
      children: [
        _kv(i18n().predication_active_bible_studies, '$_studyCount', bold: true),
        _kv(i18n().predication_people_to_revisit, '$_visitCount', bold: true),
        _kv(i18n().predication_study_hours_annual, _fmt(_h(_studyTicks))),
      ],
    );
  }
}