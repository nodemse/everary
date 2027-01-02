import 'package:material_ui/material_ui.dart';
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
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/jw_card_grid.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
      body: CenteredMaxWidth(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(contentpadding),
          child: ListenableBuilder(
            listenable: PageLayout.predication.changes,
            builder: (context, _) {
              // « Rapport » occupe toute la ligne, les rubriques se rangent en grille
              final Widget summary = _buildSummary(context, greyColor, formattedMonth);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  JwCardGrid(
                    fullWidth: {summary},
                    children: PageLayout.predication.arrange({
                  'summary': [summary],
                  'visits': [JwMenuCard(
                    icon: JwIcons.persons_doorstep,
                    title: i18n().predication_new_visits,
                    subtitle: _newVisitCount == null
                      ? '...'
                      : (_newVisitCount == 0 ? i18n().predication_no_visits_in_progress : (_newVisitCount == 1 ? i18n().predication_people_to_revisit_count_one : i18n().predication_people_to_revisit_count_other(_newVisitCount.toString()))),
                    onTap: () {
                    showPage(const VisitsPage()).then((_) => _loadCounts());
                  },
                  )],
                  'studies': [JwMenuCard(
                    icon: JwIcons.persons_bible_study,
                    title: i18n().predication_bible_studies,
                    subtitle: _bibleStudyCount == null
                      ? '...'
                      : (_bibleStudyCount == 0 ? i18n().predication_no_bible_studies : (_bibleStudyCount == 1 ? i18n().predication_active_bible_studies_count_one : i18n().predication_active_bible_studies_count_other(_bibleStudyCount.toString()))),
                    onTap: () {
                    showPage(const BibleStudyPage()).then((_) => _loadCounts());
                  },
                  )],
                  'stats': [JwMenuCard(
                    icon: JwIcons.chart_graph,
                    title: i18n().predication_stats_menu_title,
                    subtitle: i18n().predication_stats_menu_subtitle,
                    onTap: () {
                    showPage(const PredicationStatsPage());
                  },
                  )],
                  'timer': [JwMenuCard(
                    icon: JwIcons.stopwatch,
                    title: i18n().tm_title,
                    subtitle: i18n().tm_subtitle,
                    onTap: () {
                    showPage(const PreachingTimerPage());
                  },
                  )],
                  'agenda': [JwMenuCard(
                    icon: JwIcons.calendar,
                    title: i18n().ag_title,
                    subtitle: i18n().ag_subtitle,
                    onTap: () {
                    showPage(const AgendaPage());
                  },
                  )],
                  'presentations': [JwMenuCard(
                    icon: JwIcons.persons,
                    title: i18n().pr_title,
                    subtitle: i18n().pr_subtitle,
                    onTap: () {
                    showPage(const PresentationsPage());
                  },
                  )],
                  'territories': [JwMenuCard(
                    icon: JwIcons.home,
                    title: i18n().predication_territories_menu_title,
                    subtitle: i18n().predication_add_or_edit_territories,
                    onTap: () {
                    showPage(const TerritoryPage()).then((_) => _loadCounts());
                  },
                  )],
                  'letters': [JwMenuCard(
                    icon: JwIcons.envelope,
                    title: i18n().predication_letters_menu_title,
                    subtitle: i18n().predication_letters_menu_subtitle,
                    onTap: () {
                    showPage(const LettersAndQrPage()).then((_) => _loadCounts());
                  },
                  )],
                  'forebears': [JwMenuCard(
                    icon: JwIcons.globe_lands,
                    title: i18n().predication_forebears_menu_title,
                    subtitle: i18n().forebears_subtitle,
                    onTap: () async {
                    if(await hasInternetConnection(context: context)) {
                      showPage(ForebearsPage());
                    }
                  },
                  )],
                    }),
                  ),
                  CustomizeLayoutButton(PageLayout.predication),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// En-tête « Rapport », puis une carte pour le mois et une pour l'année de service.
  Widget _buildSummary(BuildContext context, Color greyColor, String formattedMonth) {
    final now = DateTime.now();
    final status = _ministryStatus;
    final small = TextStyle(fontSize: 13, color: greyColor);

    Future<void> openReport() async {
      await showPage(MonthlyReportPage(year: now.year, month: now.month));
      _loadCounts();
    }

    Widget card(String label, String hours, String? detail, double? progress, String? goal) => JwOutlineCard(
      onTap: openReport,
      child: SizedBox(
        height: 112,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
            Text(hours, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            if (detail != null) Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
            const Spacer(),
            if (progress != null) ...[
              LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                backgroundColor: Colors.grey.withValues(alpha: 0.2),
              ),
              const SizedBox(height: AppSpacing.s6),
              Text(goal ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
            ],
          ],
        ),
      ),
    );

    // Pionnier permanent : l'objectif du mois est le douzième de l'objectif annuel
    final double? monthTarget = status == null || !status.hasGoal || status.targetHours == null
        ? null
        : (status.isAnnual == true ? status.targetHours! / 12 : status.targetHours!);
    String? monthGoal;
    double? monthProgress;
    if (monthTarget != null && monthTarget > 0) {
      monthProgress = (_currentMonthHours / monthTarget).clamp(0.0, 1.0);
      final remaining = monthTarget - _currentMonthHours;
      monthGoal = remaining <= 0
          ? '${i18n().predication_goal_reached} (${_formatHours(monthTarget)})'
          : i18n().predication_monthly_goal_remaining(_formatHours(remaining), _formatHours(monthTarget));
    }

    final Widget month = card(formattedMonth, _formatHours(_currentMonthHours), status?.statusLabel, monthProgress, monthGoal);
    final bool annual = status != null && status.isAnnual == true && status.hasGoal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabSectionHeader(title: 'Rapport', onSeeAll: openReport),
        const SizedBox(height: AppSpacing.s8),
        if (!annual)
          month
        else
          JwCardGrid(
            children: [
              month,
              card(
                i18n().predication_service_year,
                _formatHours(status.achievedHours),
                null,
                status.progress,
                status.isGoalReached
                    ? '${i18n().predication_goal_annual_reached} (${_formatHours(status.targetHours!)})'
                    : i18n().predication_annual_goal_remaining(_formatHours(status.remainingHours), _formatHours(status.targetHours!)),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.s16),
      ],
    );
  }

  String _formatHours(double totalHours) {
    final h = totalHours.floor();
    final m = ((totalHours - h) * 60).round();
    return '${h}h${m.toString().padLeft(2, '0')}';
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