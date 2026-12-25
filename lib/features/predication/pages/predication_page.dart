import 'package:material_ui/material_ui.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:intl/intl.dart';

import 'package:everary/features/predication/pages/presentations_page.dart';
import 'package:everary/features/predication/pages/agenda_page.dart';
import 'package:everary/features/predication/pages/preaching_timer_page.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/ministry_goal_status.dart';
import 'package:everary/data/models/userdata/person_status.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/pages/bible_study_page.dart';
import 'package:everary/features/predication/pages/forebears_page.dart';
import 'package:everary/features/predication/pages/letter_and_qr_page.dart';
import 'package:everary/features/predication/pages/monthly_report_page.dart';
import 'package:everary/features/predication/pages/predication_stats_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart';
import 'package:everary/features/predication/pages/visits_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

class PredicationPage extends StatefulWidget {
  const PredicationPage({super.key});

  @override
  PredicationPageState createState() => PredicationPageState();
}

class PredicationPageState extends State<PredicationPage> {
  bool isTimerRunning = false;

  final _repository = PredicationRepository();
  int? _bibleStudyCount;
  int? _newVisitCount;
  MinistryGoalStatus? _ministryStatus;
  double _currentMonthHours = 0.0;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final studies = await _repository.getBibleStudyCount();
    final visits = await _repository.getNewVisitCount();
    final status = await _repository.getMyMinistryStatus();
    final now = DateTime.now();
    final monthHours = await _repository.getMonthlyHours(now.year, now.month);

    if (!mounted) return;
    setState(() {
      _bibleStudyCount = studies;
      _newVisitCount = visits;
      _ministryStatus = status;
      _currentMonthHours = monthHours;
    });
  }

  Future<void> _showStatusSelectionDialog(BuildContext context, Color greyColor) async {
    int selectedStatus = _ministryStatus?.statusType ?? 2;
    double auxGoal = 30.0;
    bool isIndefiniteAux = false;
    bool isNextYearPermanent = false;
    DateTime selectedDate = DateTime(DateTime.now().year, DateTime.now().month, 1);

    List<Map<String, dynamic>> futureStatuses = await _repository.getFutureStatuses();

    if (!context.mounted) return;

    final tabController = TabController(length: 2, vsync: Navigator.of(context));

    await showAppDialog(
      context: context,
      title: TabBar(
        controller: tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        tabs: [
          Tab(text: i18n().predication_program_tab),
          Tab(text: i18n().predication_future_statuses),
        ],
      ),
      useHorizontalPadding: true,
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(context).size.height * 0.5,
            child: TabBarView(
              controller: tabController,
              children: [
                SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: AppSpacing.s8),
                      AppDropdownMenu<int>(
                        initialSelection: selectedStatus,
                        enableSearch: false,
                        selectOnly: true,
                        expandedInsets: EdgeInsets.zero,
                        dropdownMenuEntries: [
                          DropdownMenuEntry(value: 2, label: i18n().predication_status_stop_service),
                          DropdownMenuEntry(value: 3, label: i18n().predication_auxiliary_pioneer),
                          DropdownMenuEntry(value: 4, label: i18n().predication_permanent_pioneer),
                          DropdownMenuEntry(value: 5, label: i18n().predication_special_pioneer),
                        ],
                        onSelected: (val) {
                          if (val != null) setDialogState(() => selectedStatus = val);
                        },
                      ),
                      const Divider(),
                      if (selectedStatus != 2) ...[
                        Material(
                          color: Colors.transparent,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(i18n().predication_start_month),
                            subtitle: Text(
                              DateFormat('MMMM yyyy', getSafeLocale()).format(selectedDate).toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            trailing: const Icon(JwIcons.calendar),
                            onTap: () async {
                              final now = DateTime.now();
          
                              final picked = await showAppDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(now.year - 1, 1, 1),
                                lastDate: DateTime(now.year + 10, 12, 31),
                                initialDatePickerMode: DatePickerMode.year,
                              );
                              if (picked != null) {
                                setDialogState(() {
                                  selectedDate = DateTime(picked.year, picked.month, 1);
                                });
                              }
                            },
                          ),
                        ),
                        const Divider(),
                      ],
                      if (selectedStatus == 3) ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(i18n().predication_hours_goal),
                          trailing: AppDropdownMenu<double>(
                            initialSelection: auxGoal,
                            enableSearch: false,
                            selectOnly: true,
                            dropdownMenuEntries: [
                              DropdownMenuEntry(value: 15.0, label: i18n().predication_goal_15h),
                              DropdownMenuEntry(value: 30.0, label: i18n().predication_goal_30h),
                            ],
                            onSelected: (v) {
                              if (v != null) setDialogState(() => auxGoal = v);
                            },
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(i18n().predication_until_further_notice),
                          subtitle: Text(i18n().predication_keep_status),
                          value: isIndefiniteAux,
                          onChanged: (v) {
                            setDialogState(() => isIndefiniteAux = v ?? false);
                          },
                        ),
                      ],
                      if (selectedStatus == 4) ...[
                        RadioGroup<bool>(
                          groupValue: isNextYearPermanent,
                          onChanged: (v) {
                            if (v != null) setDialogState(() => isNextYearPermanent = v);
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Material(
                                color: Colors.transparent,
                                child: RadioListTile<bool>(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(i18n().predication_calculate_prorata),
                                  subtitle: Text(i18n().predication_proportional_adjustment),
                                  value: false,
                                ),
                              ),
                              Material(
                                color: Colors.transparent,
                                child: RadioListTile<bool>(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(i18n().predication_full_year_600h),
                                  value: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                futureStatuses.isEmpty
                    ? Center(
                        child: Text(
                          i18n().predication_no_service_scheduled,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: greyColor),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: futureStatuses.length,
                        itemBuilder: (context, index) {
                          final statusRow = futureStatuses[index];
                          final statusId = statusRow['PersonStatusId'] as int;
                          final type = statusRow['StatusType'] as int;
                          final startDate = DateTime.parse(statusRow['StartDate']);
                          final label = PersonStatus.labelFor(type);
          
                          return Material(
                            color: Colors.transparent,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(i18n().predication_start_date_label(DateFormat('MMMM yyyy', getSafeLocale()).format(startDate))),
                              trailing: IconButton(
                                icon: const Icon(JwIcons.trash),
                                tooltip: i18n().predication_cancel_service,
                                onPressed: () async {
                                  await _repository.deletePersonStatus(statusId);
                                  final updated = await _repository.getFutureStatuses();
                                  setDialogState(() {
                                    futureStatuses = updated;
                                  });
                                },
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          );
        },
      ),
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
        ),
        AppDialogButton(
          label: i18n().action_done_uppercase,
          closeDialog: true,
          onPressed: (context) async {
            await _repository.changeMyStatus(
              selectedStatus,
              goalHours: selectedStatus == 3 ? auxGoal : null,
              effectiveDate: selectedDate,
              isNextServiceYear: isNextYearPermanent,
              isIndefinite: isIndefiniteAux,
            );
          },
        ),
      ],
    );

    tabController.dispose();
    _loadCounts();
  }

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    String locale = getSafeLocale();
    final now = DateTime.now();
    String formattedMonth = DateFormat('MMMM yyyy', locale).format(now).toUpperCase();

    return AppPage(
      appBar: MainAppBar(
        title: i18n().navigation_predication,
        subTitle: toBeginningOfSentenceCase(DateFormat.yMMMM(Localizations.localeOf(context).toString()).format(DateTime.now())),
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.calendar),
            onPressed: (BuildContext context) async {
              final today = DateTime.now();
              final picked = await showAppDatePicker(
                context: context,
                initialDate: today,
                firstDate: DateTime(today.year - 5, 1, 1),
                lastDate: DateTime(today.year + 2, 12, 31),
              );
              if (picked == null) return;
              await showPage(MonthlyReportPage(
                year: picked.year,
                month: picked.month,
                openEditorOn: picked,
              ));
              _loadCounts();
            },
          ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (BuildContext context) => HistoryDatabase().showHistoryDialog(context),
          ),
          IconTextButton(
            icon: const Icon(JwIcons.document_form_pen),
            onPressed: (BuildContext context) => _showStatusSelectionDialog(context, greyColor),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(contentpadding),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: kMaxMenuItemWidth,
            ),
            child: ListenableBuilder(
              listenable: PageLayout.predication.changes,
              builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...PageLayout.predication.arrange({
                'summary': [
                /// 1. RÉSUMÉ : LE MOIS EN HAUT, L'ANNÉE EN BAS
                InkWell(
                  onTap: () async {
                    await showPage(MonthlyReportPage(year: now.year, month: now.month));
                    _loadCounts();
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(JwIcons.calendar, color: theme.primaryColor, size: 40),
                        const SizedBox(width: AppSpacing.s16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // --- BLOC 1 (EN HAUT) : LE MOIS EN COURS ---
                              Text(
                                formattedMonth,
                                style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 1.2),
                              ),
                              Text(
                                _formatHours(_currentMonthHours),
                                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              if (_ministryStatus != null) ...[
                                const SizedBox(height: AppSpacing.s4),
                                Text(
                                  _ministryStatus!.statusLabel,
                                  style: theme.textTheme.labelMedium?.copyWith(color: greyColor),
                                ),
                                // Progression mensuelle si pionnier auxiliaire ou spécial (pas d'objectif annuel global)
                                if (_ministryStatus!.isAnnual != true && _ministryStatus!.hasGoal) ...[
                                  const SizedBox(height: AppSpacing.s8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(AppRadius.r4),
                                    child: LinearProgressIndicator(
                                      value: _ministryStatus!.progress,
                                      minHeight: 8,
                                      valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
                                      backgroundColor: Colors.grey.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.s4),
                                  Text(
                                    _ministryStatus!.isGoalReached
                                        ? '${i18n().predication_goal_reached} (${_formatHours(_ministryStatus!.targetHours!)})'
                                        : i18n().predication_goal_remaining(_formatHours(_ministryStatus!.targetHours!), _formatHours(_ministryStatus!.remainingHours)),
                                    style: theme.textTheme.labelSmall?.copyWith(color: greyColor),
                                  ),
                                ],

                                // Progression mensuelle spécifique si pionnier permanent (objectif annuel divisé par 12)
                                if (_ministryStatus!.isAnnual == true && _ministryStatus!.targetHours != null) ...[
                                  Builder(
                                    builder: (context) {
                                      const totalMonths = 12;
                                      final monthlyTarget = _ministryStatus!.targetHours! / totalMonths;
                                      final monthlyProgress = (monthlyTarget > 0)
                                          ? (_currentMonthHours / monthlyTarget).clamp(0.0, 1.0)
                                          : 0.0;
                                      final monthlyRemaining = monthlyTarget - _currentMonthHours;

                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: AppSpacing.s8),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(AppRadius.r4),
                                            child: LinearProgressIndicator(
                                              value: monthlyProgress,
                                              minHeight: 6,
                                              valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
                                              backgroundColor: Colors.grey.withValues(alpha: 0.2),
                                            ),
                                          ),
                                          const SizedBox(height: AppSpacing.s4),
                                          Text(
                                            monthlyRemaining <= 0
                                                ? '${i18n().predication_goal_reached} (${_formatHours(monthlyTarget)})'
                                                : i18n().predication_monthly_goal_remaining(_formatHours(monthlyTarget), _formatHours(monthlyRemaining)),
                                            style: theme.textTheme.labelSmall?.copyWith(color: greyColor),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],

                                // --- BLOC 2 (EN BAS) : L'ANNÉE DE SERVICE ---
                                if (_ministryStatus!.isAnnual == true && _ministryStatus!.hasGoal) ...[
                                  const SizedBox(height: AppSpacing.s16),
                                  const Divider(height: 1),
                                  const SizedBox(height: AppSpacing.s12),
                                  Text(
                                    i18n().predication_service_year,
                                    style: theme.textTheme.labelMedium?.copyWith(letterSpacing: 1.2, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: AppSpacing.s2),
                                  Text(
                                    _formatHours(_ministryStatus!.achievedHours),
                                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: AppSpacing.s6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(AppRadius.r4),
                                    child: LinearProgressIndicator(
                                      value: _ministryStatus!.progress,
                                      minHeight: 8,
                                      valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor.withValues(alpha: 0.85)),
                                      backgroundColor: Colors.grey.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.s4),
                                  Text(
                                    _ministryStatus!.isGoalReached
                                        ? '${i18n().predication_goal_annual_reached} (${_formatHours(_ministryStatus!.targetHours!)})'
                                        : i18n().predication_annual_goal_remaining(_formatHours(_ministryStatus!.targetHours!), _formatHours(_ministryStatus!.remainingHours)),
                                    style: theme.textTheme.labelSmall?.copyWith(color: greyColor),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                        const Icon(JwIcons.chevron_right, color: Colors.grey, size: 20),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 32, thickness: 0.5, indent: 10, endIndent: 10),

                ],
                'visits': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().predication_new_visits,
                  subtitle: _newVisitCount == null
                      ? '...'
                      : (_newVisitCount == 0 ? i18n().predication_no_visits_in_progress : (_newVisitCount == 1 ? i18n().predication_people_to_revisit_count_one : i18n().predication_people_to_revisit_count_other(_newVisitCount.toString()))),
                  icon: JwIcons.persons_doorstep,
                  onTap: () {
                    showPage(const VisitsPage()).then((_) => _loadCounts());
                  },
                ),],
                'studies': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().predication_bible_studies,
                  subtitle: _bibleStudyCount == null
                      ? '...'
                      : (_bibleStudyCount == 0 ? i18n().predication_no_bible_studies : (_bibleStudyCount == 1 ? i18n().predication_active_bible_studies_count_one : i18n().predication_active_bible_studies_count_other(_bibleStudyCount.toString()))),
                  icon: JwIcons.persons_bible_study,
                  onTap: () {
                    showPage(const BibleStudyPage()).then((_) => _loadCounts());
                  },
                ),],
                'stats': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().predication_stats_menu_title,
                  subtitle: i18n().predication_stats_menu_subtitle,
                  icon: JwIcons.chart_graph,
                  onTap: () {
                    showPage(const PredicationStatsPage());
                  },
                ),],
                'timer': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().tm_title,
                  subtitle: i18n().tm_subtitle,
                  icon: JwIcons.stopwatch,
                  onTap: () {
                    showPage(const PreachingTimerPage());
                  },
                ),],
                'agenda': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().ag_title,
                  subtitle: i18n().ag_subtitle,
                  icon: JwIcons.calendar,
                  onTap: () {
                    showPage(const AgendaPage());
                  },
                ),],
                'presentations': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().pr_title,
                  subtitle: i18n().pr_subtitle,
                  icon: JwIcons.persons,
                  onTap: () {
                    showPage(const PresentationsPage());
                  },
                ),],
                'territories': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().predication_territories_menu_title,
                  subtitle: i18n().predication_add_or_edit_territories,
                  icon: JwIcons.home,
                  onTap: () {
                    showPage(const TerritoryPage()).then((_) => _loadCounts());
                  },
                ),],
                'letters': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().predication_letters_menu_title,
                  subtitle: i18n().predication_letters_menu_subtitle,
                  icon: JwIcons.envelope,
                  onTap: () {
                    showPage(const LettersAndQrPage()).then((_) => _loadCounts());
                  },
                ),],
                'forebears': [_buildSimpleTile(
                  context,
                  greyColor,
                  title: i18n().predication_forebears_menu_title,
                  subtitle: i18n().forebears_subtitle,
                  icon: JwIcons.globe_lands,
                  onTap: () async {
                    if(await hasInternetConnection(context: context)) {
                      showPage(ForebearsPage());
                    }
                  },
                ),
                ],
                }),
                CustomizeLayoutButton(PageLayout.predication),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatHours(double totalHours) {
    final h = totalHours.floor();
    final m = ((totalHours - h) * 60).round();
    return '${h}h${m.toString().padLeft(2, '0')}';
  }

  Widget _buildSimpleTile(BuildContext context, greyColor, {required String title, required String subtitle, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Container(
              width: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : kPredicationCardHeight,
              height: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : kPredicationCardHeight,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.r10),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon, 
                color: Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey111111, 
                size: 36,
              ),
            ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title, 
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle, 
                    style: TextStyle(color: greyColor, fontSize: 13),
                  ),
                ],
              ),
            ),
            Icon(JwIcons.chevron_right, color: greyColor, size: 25),
          ],
        ),
      ),
    );
  }

  void clearPredicationData() {
    setState(() {
      _bibleStudyCount = null;
      _newVisitCount = null;
      _ministryStatus = null;
      _currentMonthHours = 0.0;
    });
  }

  void refreshPredicationData() {
    _loadCounts();
  }
}