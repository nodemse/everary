import 'package:flutter/services.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:flutter_contacts/flutter_contacts.dart' show Contact;
import 'package:intl/intl.dart';
import 'package:everary/shared/dialogs/app_time_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:everary/features/predication/nw_publisher.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/widgets/popup_menu_item_row.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/workship/pages/contact_multi_picker_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:everary/shared/widgets/app_safe_area.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Heure de début stockée dans la date de l'entrée (minuit = pas d'heure).
TimeOfDay? _timeFromIso(String? iso) {
  final d = DateTime.tryParse(iso ?? '');
  if (d == null || (d.hour == 0 && d.minute == 0)) return null;
  return TimeOfDay(hour: d.hour, minute: d.minute);
}

String _fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}h${t.minute.toString().padLeft(2, '0')}';

/// "08h30 · " si une heure de début est connue, sinon chaîne vide.
String _timePrefix(String? iso) {
  final t = _timeFromIso(iso);
  return t == null ? '' : '${_fmtTime(t)} · ';
}

class MonthlyReportPage extends StatefulWidget {
  final int year;
  final int month;

  /// Si renseigné, l'éditeur de période s'ouvre directement sur ce jour.
  final DateTime? openEditorOn;

  const MonthlyReportPage({super.key, required this.year, required this.month, this.openEditorOn});

  @override
  MonthlyReportPageState createState() => MonthlyReportPageState();
}

class MonthlyReportPageState extends State<MonthlyReportPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _entries = [];
  List<Map<String, dynamic>> _allPersons = [];
  List<Map<String, dynamic>> _allBibleStudents = [];
  int? selectedBibleStudentId;
  Map<String, dynamic>? _mePerson;
  int? _selectedPersonId;
  bool _loading = true;

  late int _currentYear;
  late int _currentMonth;
  late int _selectedDay;

  /// Initiales des jours (lundi → dimanche) selon la langue courante.
  List<String> get _weekDaysHeader {
    final locale = getSafeLocale();
    // 2024-01-01 est un lundi
    return List.generate(
      7,
      (i) => DateFormat('EEEEE', locale).format(DateTime(2024, 1, 1 + i)),
    );
  }

  @override
  void initState() {
    super.initState();
    _currentYear = widget.year;
    _currentMonth = widget.month;
    final now = DateTime.now();
    final open = widget.openEditorOn;
    _selectedDay = open != null
        ? open.day
        : ((now.year == _currentYear && now.month == _currentMonth) ? now.day : 1);
    _loadInitialData().then((_) {
      if (open != null && mounted) {
        _openEntryEditor(entry: null, targetDate: DateTime(open.year, open.month, open.day));
      }
    });
  }

  Future<void> _loadInitialData() async {
    final me = await _repository.getOrCreateMePerson();
    final persons = await _repository.getPersonsDirectory();
    final bibleStudents = await _repository.getBibleStudentsDirectory();
    if (!mounted) return;
    setState(() {
      _mePerson = {
        'PersonId': me.personId,
        'FirstName': me.firstName,
        'LastName': me.lastName,
      };
      _selectedPersonId = me.personId;
      // rawQuery renvoie des listes en lecture seule : on copie pour pouvoir
      // y ajouter à la volée une personne créée depuis le dialog de sélection.
      _allPersons = List<Map<String, dynamic>>.of(persons);
      _allBibleStudents = List<Map<String, dynamic>>.of(bibleStudents);
    });
    await _loadEntries();
  }

  Future<void> _loadEntries() async {
    setState(() => _loading = true);
    final entries = await _repository.getMinistryEntriesForMonth(
      _currentYear,
      _currentMonth,
      personId: _selectedPersonId,
    );
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  double get _totalHours {
    final ticks = _entries.fold<int>(
      0,
      (sum, e) => sum + ((e['DurationTicks'] as int?) ?? 0),
    );
    final credits = _entries.fold<int>(
      0,
      (sum, e) => sum + ((e['CreditTicks'] as int?) ?? 0),
    );
    return PredicationRepository.ticksToHours(ticks + credits);
  }

  List<Map<String, dynamic>> _getEntriesForDay(int day) {
    return _entries.where((entry) {
      final entryDate = DateTime.tryParse(entry['Date'] as String? ?? '');
      return entryDate != null &&
          entryDate.year == _currentYear &&
          entryDate.month == _currentMonth &&
          entryDate.day == day;
    }).toList();
  }

  /// Total (prédication + crédit) d'une liste de périodes, en heures.
  double _sumEntriesHours(List<Map<String, dynamic>> entries) {
    final ticks = entries.fold<int>(
      0,
      (sum, e) => sum + ((e['DurationTicks'] as int?) ?? 0),
    );
    final credits = entries.fold<int>(
      0,
      (sum, e) => sum + ((e['CreditTicks'] as int?) ?? 0),
    );
    return PredicationRepository.ticksToHours(ticks + credits);
  }

  /// Total des heures pour une semaine (liste de jours du mois courant,
  /// `null` pour les cases vides en dehors du mois).
  double _getWeekTotalHours(List<int?> week) {
    double total = 0;
    for (final day in week) {
      if (day == null) continue;
      total += _sumEntriesHours(_getEntriesForDay(day));
    }
    return total;
  }

  /// Formatte un nombre d'heures décimal en "XhYY".
  String _formatHoursMinutes(double hours) {
    final totalMinutes = (hours * 60).round();
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return '${h}h${m.toString().padLeft(2, '0')}';
  }

  void _openEntryEditor({
    Map<String, dynamic>? entry,
    required DateTime targetDate,
  }) async {
    List<int> selectedCompanions = [];
    int? initialBibleStudentId;
    if (entry != null) {
      final entryId = entry['MinistryTimeEntryId'] as int;
      selectedCompanions = await _repository.getCompanionsForEntry(entryId);
      initialBibleStudentId = await _repository.getBibleStudentForEntry(
        entryId,
      );
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r20)),
      ),
      builder: (ctx) {
        return _ActivityEditorBottomSheet(
          entry: entry,
          targetDate: targetDate,
          personId: _selectedPersonId,
          allPersons: _allPersons,
          allBibleStudents: _allBibleStudents,
          initialCompanions: selectedCompanions,
          initialBibleStudentId: initialBibleStudentId,
          repository: _repository,
          onSave: _loadEntries,
        );
      },
    );
  }

  /// Choix d'un jour (par défaut aujourd'hui) puis ouverture de l'éditeur.
  Future<void> _pickDayAndOpenEditor() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    if (picked.year != _currentYear || picked.month != _currentMonth) {
      setState(() {
        _currentYear = picked.year;
        _currentMonth = picked.month;
      });
    }
    setState(() => _selectedDay = picked.day);
    await _loadEntries();
    if (!mounted) return;
    _openEntryEditor(entry: null, targetDate: DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _showShareMenu(BuildContext anchorContext) async {
    final button = anchorContext.findRenderObject() as RenderBox;
    final overlay = Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      ),
      items: [
        AppPopupMenuItem(value: 'nwp', child: menuRow(JwIcons.globe_lands, const Text('NW Publisher'))),
        AppPopupMenuItem(value: 'hourglass', child: menuRow(JwIcons.clock, const Text('Hourglass'))),
        AppPopupMenuItem(value: 'text', child: menuRow(JwIcons.share, Text(i18n().action_share))),
        AppPopupMenuItem(value: 'copy', child: menuRow(JwIcons.document_stack, Text(i18n().action_copy))),
      ],
    );
    if (choice == null || !mounted) return;

    // Des minutes en trop : on demande dans quel sens arrondir avant d'envoyer
    bool? roundUp;
    final time = await _repository.getMonthlyReportTime(_currentYear, _currentMonth);
    final hasExtraMinutes = time.minutes % 60 != 0 || time.creditMinutes % 60 != 0;
    // Les applications de rapports ne reçoivent les heures que des pionniers
    if (hasExtraMinutes && (choice == 'text' || choice == 'copy' || time.pioneer)) {
      roundUp = await _askRounding(time.minutes, time.creditMinutes);
      if (roundUp == null) return;
    }

    if (choice == 'nwp') {
      final sent = await NwPublisher.send(await _repository.buildNwPublisherReport(_currentYear, _currentMonth, roundUp: roundUp));
      if (!sent) showBottomMessage(i18n().report_nwp_missing);
    } else if (choice == 'hourglass') {
      final url = await _repository.buildHourglassReportUrl(_currentYear, _currentMonth, roundUp: roundUp);
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else if (choice == 'text') {
      final text = await _repository.buildMonthlyReportText(_currentYear, _currentMonth, roundUp: roundUp);
      await SharePlus.instance.share(ShareParams(text: text));
    } else if (choice == 'copy') {
      final text = await _repository.buildMonthlyReportText(_currentYear, _currentMonth, roundUp: roundUp);
      await Clipboard.setData(ClipboardData(text: text));
      showBottomMessage(i18n().col_copied);
    }
  }

  /// Vrai : heure supérieure. Faux : heure inférieure. Null : envoi annulé.
  Future<bool?> _askRounding(int minutes, int creditMinutes) {
    if (!mounted) return Future.value();
    String exact(int m) => _formatHoursMinutes(m / 60);
    String rounded(int Function(int) round) =>
        [round(minutes), if (creditMinutes > 0) round(creditMinutes)].map((h) => '${h}h').join(' + ');
    return showAppDialog<bool>(
      context: context,
      titleText: [exact(minutes), if (creditMinutes > 0) exact(creditMinutes)].join(' + '),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase),
        AppDialogButton(label: '↓ ${rounded((m) => m ~/ 60)}', result: false),
        AppDialogButton(label: '↑ ${rounded((m) => (m + 59) ~/ 60)}', result: true),
      ],
    );
  }

  Future<void> _deleteEntry({
    required Map<String, dynamic> entry,
    required DateTime targetDate,
  }) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_activity_title,
      contentText: i18n().predication_delete_activity_content,
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );

    if (confirmed == true) {
      final entryId = entry['MinistryTimeEntryId'] as int?;
      if (entryId != null) {
        await _repository.deleteMinistryTimeEntry(entryId);
        await _loadEntries();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalMinutes = (_totalHours * 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    final dayEntries = _getEntriesForDay(_selectedDay);
    final selectedDate = DateTime(_currentYear, _currentMonth, _selectedDay);

    return AppPage(
      appBar: MainAppBar(
        title: i18n().predication_activity_title,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.calendar),
            onPressed: (context) => _pickDayAndOpenEditor(),
          ),
          IconTextButton(
            icon: const Icon(JwIcons.share),
            onPressed: _showShareMenu,
          ),
        ],
      ),
      // FAB unique, utilisé aussi bien en grand écran qu'en écran étroit,
      // à la place du bouton texte "Ajouter une période".
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            _openEntryEditor(entry: null, targetDate: selectedDate),
        child: const Icon(JwIcons.plus),
      ),
      body: _loading && _mePerson == null
          ? getLoadingWidget(Theme.of(context).primaryColor)
          : LayoutBuilder(
              builder: (context, constraints) {
                final isLarge = AppDimensions.isLargeScreen();

                if (isLarge) {
                  return Column(
                    children: [
                      _buildHeader(hours, minutes),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: SingleChildScrollView(
                                child: _buildCalendarGrid(isLargeScreen: true),
                              ),
                            ),
                            const VerticalDivider(width: 1),
                            Expanded(
                              flex: 4,
                              child: _LandscapeEditorPanel(
                                key: ValueKey(
                                  'editor_${_selectedPersonId}_$_currentYear-$_currentMonth-$_selectedDay',
                                ),
                                dayEntries: dayEntries,
                                targetDate: selectedDate,
                                personId: _selectedPersonId,
                                allPersons: _allPersons,
                                allBibleStudents: _allBibleStudents,
                                bibleStudentId: selectedBibleStudentId,
                                repository: _repository,
                                onSave: _loadEntries,
                                onOpenEditor: (entry) => _openEntryEditor(
                                  entry: entry,
                                  targetDate: selectedDate,
                                ),
                                onDeleteEntry: (entry) => _deleteEntry(
                                  entry: entry,
                                  targetDate: selectedDate,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                // Mode écran étroit (< 600px / Portrait) : Permet de scroller l'ensemble sans déformer le calendrier
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildHeader(hours, minutes),
                      _buildCalendarGrid(isLargeScreen: false),
                      const Divider(height: 1),
                      _buildDetailsPanel(dayEntries, selectedDate),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildHeader(int hours, int minutes) {
    final monthDate = DateTime(_currentYear, _currentMonth);
    final locale = getSafeLocale();
    final monthYearFormatted = DateFormat.yMMMM(locale).format(monthDate);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10, horizontal: AppSpacing.s16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(JwIcons.chevron_left),
                onPressed: () {
                  setState(() {
                    if (_currentMonth == 1) {
                      _currentMonth = 12;
                      _currentYear--;
                    } else {
                      _currentMonth--;
                    }
                  });
                  _loadEntries();
                },
              ),
              Text(
                i18n().predication_month_total(
                  '${monthYearFormatted[0].toUpperCase()}${monthYearFormatted.substring(1)}',
                  '${hours}h${minutes.toString().padLeft(2, '0')}',
                ),
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontSize: 15,
                ),
              ),
              IconButton(
                icon: const Icon(JwIcons.chevron_right),
                onPressed: () {
                  setState(() {
                    if (_currentMonth == 12) {
                      _currentMonth = 1;
                      _currentYear++;
                    } else {
                      _currentMonth++;
                    }
                  });
                  _loadEntries();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid({required bool isLargeScreen}) {
    final daysInMonth = DateTime(_currentYear, _currentMonth + 1, 0).day;
    final firstWeekdayOffset =
        DateTime(_currentYear, _currentMonth, 1).weekday - 1;
    final totalCells = daysInMonth + firstWeekdayOffset;
    final rowCount = (totalCells / 7).ceil();

    // On regroupe les jours semaine par semaine (null = case vide, hors mois)
    // pour pouvoir afficher un total à la fin de chaque ligne.
    final List<List<int?>> weeks = List.generate(rowCount, (row) {
      return List.generate(7, (col) {
        final index = row * 7 + col;
        if (index < firstWeekdayOffset || index >= totalCells) return null;
        return index - firstWeekdayOffset + 1;
      });
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppSpacing.s4),
        Row(
          children: [
            ..._weekDaysHeader.map(
              (d) => Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            // Colonne d'en-tête pour le total hebdomadaire
            SizedBox(
              width: 48,
              child: Center(
                child: Text(
                  i18n().predication_week_short,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
          child: Column(
            children: weeks.map((week) {
              final weekTotal = _getWeekTotalHours(week);

              return SizedBox(
                height: isLargeScreen ? 64 : 56,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ...week.map((day) {
                      if (day == null) {
                        return const Expanded(child: SizedBox.shrink());
                      }

                      final dayEntries = _getEntriesForDay(day);
                      final isSelected = day == _selectedDay;

                      return Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _selectedDay = day),
                          customBorder: const CircleBorder(),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Chiffre centré dans un cercle adapté à la grille
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                            .withValues(alpha: 0.2)
                                      : Colors.transparent,
                                  border: isSelected
                                      ? Border.all(
                                          color: Theme.of(context).primaryColor,
                                          width: 1.5,
                                        )
                                      : null,
                                ),
                                child: Text(
                                  '$day',
                                  style: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s6),
                              // Ronds alignés sur UNE seule ligne horizontale en dessous
                              SizedBox(
                                height: 5,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: dayEntries.map((e) {
                                    return Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1,
                                      ),
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Theme.of(context).primaryColor,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    // Total de la semaine, affiché à droite de chaque ligne.
                    SizedBox(
                      width: 48,
                      child: Center(
                        child: Text(
                          weekTotal > 0 ? _formatHoursMinutes(weekTotal) : '–',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: weekTotal > 0
                                ? Theme.of(context).primaryColor
                                : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsPanel(
    List<Map<String, dynamic>> dayEntries,
    DateTime selectedDate,
  ) {
    final String locale = getSafeLocale();
    final formattedDate = DateFormat(
      'EEEE d MMMM yyyy',
      locale,
    ).format(selectedDate);

    if (dayEntries.isEmpty) {
      // État vide : la date et le message sont centrés ensemble, sous forme
      // de bloc, plutôt que collés à gauche.
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s32, horizontal: AppSpacing.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              formattedDate,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              i18n().predication_no_activity_today,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            // Espace pour que le FloatingActionButton ne cache jamais le contenu.
            const SizedBox(height: 96),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formattedDate,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              if (dayEntries.length > 1)
                Text(
                  i18n().predication_total_value(_formatHoursMinutes(_sumEntriesHours(dayEntries))),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Column(
            children: dayEntries.map((entry) {
              final predHours = PredicationRepository.ticksToHours(
                entry['DurationTicks'] as int? ?? 0,
              );
              final creditHours = PredicationRepository.ticksToHours(
                entry['CreditTicks'] as int? ?? 0,
              );

              return Card(
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                child: ListTile(
                  dense: true,
                  onTap: () => _openEntryEditor(
                    entry: entry,
                    targetDate: selectedDate,
                  ),
                  title: Text(
                    '${_timePrefix(entry['Date'] as String?)}${i18n().predication_entry_summary('${creditHours.toStringAsFixed(1)}h', '${predHours.toStringAsFixed(1)}h')}',
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (entry['Notes'] != null &&
                          (entry['Notes'] as String).isNotEmpty)
                        Text(entry['Notes'] as String),
                      _EntryCompanionsLine(
                        entryId: entry['MinistryTimeEntryId'] as int,
                        isBibleStudy: false,
                        repository: _repository,
                        allPersons: _allPersons,
                      ),
                      _EntryBibleStudentLine(
                        entryId: entry['MinistryTimeEntryId'] as int,
                        repository: _repository,
                        allBibleStudents: _allBibleStudents,
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(JwIcons.trash, size: 20),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => _deleteEntry(
                          entry: entry,
                          targetDate: selectedDate,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          // Espace pour que le FloatingActionButton ne cache jamais la
          // dernière période de la liste.
          const SizedBox(height: 96),
        ],
      ),
    );
  }
}

/// Panneau d'édition direct affiché à droite en mode Paysage / Grand écran
class _LandscapeEditorPanel extends StatelessWidget {
  final List<Map<String, dynamic>> dayEntries;
  final DateTime targetDate;
  final int? personId;
  final List<Map<String, dynamic>> allPersons;
  final List<Map<String, dynamic>> allBibleStudents;
  final int? bibleStudentId;
  final PredicationRepository repository;
  final VoidCallback onSave;
  final Function(Map<String, dynamic>?) onOpenEditor;
  final Function(Map<String, dynamic>) onDeleteEntry;

  const _LandscapeEditorPanel({
    super.key,
    required this.dayEntries,
    required this.targetDate,
    required this.personId,
    required this.allPersons,
    required this.allBibleStudents,
    required this.bibleStudentId,
    required this.repository,
    required this.onSave,
    required this.onOpenEditor,
    required this.onDeleteEntry,
  });

  /// Total (prédication + crédit) de toutes les périodes du jour, formatté en "XhYY".
  String _formatDayTotal(List<Map<String, dynamic>> entries) {
    final ticks = entries.fold<int>(
      0,
      (sum, e) => sum + ((e['DurationTicks'] as int?) ?? 0),
    );
    final credits = entries.fold<int>(
      0,
      (sum, e) => sum + ((e['CreditTicks'] as int?) ?? 0),
    );
    final totalHours = PredicationRepository.ticksToHours(ticks + credits);
    final totalMinutes = (totalHours * 60).round();
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    return '${h}h${m.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final locale = getSafeLocale();
    final formattedDate = DateFormat(
      'EEEE d MMMM yyyy',
      locale,
    ).format(targetDate);

    if (dayEntries.isEmpty) {
      // État vide : la date et le message sont centrés ensemble.
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  formattedDate,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  i18n().predication_no_period_today,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  formattedDate,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (dayEntries.length > 1) ...[
                const SizedBox(width: AppSpacing.s8),
                Text(
                  i18n().predication_total_value(_formatDayTotal(dayEntries)),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ],
          ),
          const Divider(),
          const SizedBox(height: AppSpacing.s8),

          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: dayEntries.length,
            itemBuilder: (context, index) {
              final entry = dayEntries[index];
              final predHours = PredicationRepository.ticksToHours(
                entry['DurationTicks'] as int? ?? 0,
              );
              final creditHours = PredicationRepository.ticksToHours(
                entry['CreditTicks'] as int? ?? 0,
              );

              return Card(
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(0)),
                ),
                child: ListTile(
                  onTap: () => onOpenEditor(entry),
                  title: Text(
                    '${_timePrefix(entry['Date'] as String?)}${i18n().predication_period_title('${predHours.toStringAsFixed(1)}h', (index + 1).toString())}',
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry['Notes'] != null && (entry['Notes'] as String).isNotEmpty
                            ? i18n().predication_credit_line_with_notes('${creditHours.toStringAsFixed(1)}h', entry['Notes'] as String)
                            : i18n().predication_credit_line('${creditHours.toStringAsFixed(1)}h'),
                      ),
                      _EntryCompanionsLine(
                        entryId: entry['MinistryTimeEntryId'] as int,
                        isBibleStudy: false,
                        repository: repository,
                        allPersons: allPersons,
                      ),
                      _EntryBibleStudentLine(
                        entryId: entry['MinistryTimeEntryId'] as int,
                        repository: repository,
                        allBibleStudents: allBibleStudents,
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(JwIcons.trash),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => onDeleteEntry(entry),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          // Espace pour que le FloatingActionButton ne cache jamais la
          // dernière période de la liste.
          const SizedBox(height: 96),
        ],
      ),
    );
  }
}

/// Formulaire d'édition sous forme de Bottom Sheet
class _ActivityEditorBottomSheet extends StatefulWidget {
  final Map<String, dynamic>? entry;
  final DateTime targetDate;
  final int? personId;
  final List<Map<String, dynamic>> allPersons;
  final List<Map<String, dynamic>> allBibleStudents;
  final List<int> initialCompanions;
  final int? initialBibleStudentId;
  final PredicationRepository repository;
  final VoidCallback onSave;

  const _ActivityEditorBottomSheet({
    this.entry,
    required this.targetDate,
    required this.personId,
    required this.allPersons,
    required this.allBibleStudents,
    required this.initialCompanions,
    required this.initialBibleStudentId,
    required this.repository,
    required this.onSave,
  });

  @override
  State<_ActivityEditorBottomSheet> createState() =>
      _ActivityEditorBottomSheetState();
}

class _ActivityEditorBottomSheetState
    extends State<_ActivityEditorBottomSheet> {
  int hours = 0;
  int minutes = 0;
  int creditHours = 0;
  int creditMinutes = 0;
  int? selectedBibleStudentId;
  late List<int> selectedCompanions;
  final TextEditingController _notesController = TextEditingController();
  int? _currentEntryId;
  TimeOfDay? _startTime; // optionnel : sans heure, la période est à la journée

  DateTime get _effectiveDate {
    final d = widget.targetDate;
    final t = _startTime;
    return t == null
        ? DateTime(d.year, d.month, d.day)
        : DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<void> _pickStartTime() async {
    final picked = await showAppTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: i18n().predication_start_time,
    );
    if (picked == null) return;
    setState(() => _startTime = picked);
    _autoSave();
  }

  @override
  void initState() {
    super.initState();
    selectedCompanions = List.from(widget.initialCompanions);
    _startTime = _timeFromIso(widget.entry?['Date'] as String?);
    // Vient de MinistryTimeEntryBibleStudent (chargé par _openEntryEditor),
    // pas de la ligne MinistryTimeEntry elle-même qui n'a pas cette colonne.
    selectedBibleStudentId = widget.initialBibleStudentId;
    if (widget.entry != null) {
      _currentEntryId = widget.entry!['MinistryTimeEntryId'] as int;
      final ticks = widget.entry!['DurationTicks'] as int? ?? 0;
      final totalMinutes = (ticks / 10000000 / 60).round();
      hours = totalMinutes ~/ 60;
      minutes = totalMinutes % 60;

      final cTicks = widget.entry!['CreditTicks'] as int? ?? 0;
      final cTotalMinutes = (cTicks / 10000000 / 60).round();
      creditHours = cTotalMinutes ~/ 60;
      creditMinutes = cTotalMinutes % 60;

      _notesController.text = (widget.entry!['Notes'] as String?) ?? '';
    }
  }

  /// 60 minutes deviennent 1 heure, une fois la saisie terminée.
  void _carryMinutes() {
    if (!mounted || (minutes < 60 && creditMinutes < 60)) return;
    setState(() {
      hours += minutes ~/ 60;
      minutes %= 60;
      creditHours += creditMinutes ~/ 60;
      creditMinutes %= 60;
    });
    _autoSave();
  }

  Future<void> _saving = Future.value();

  Future<void> _autoSave() => _saving = _saving.then((_) => _save(), onError: (_) => _save());

  Future<void> _save() async {
    if (_currentEntryId != null) {
      await widget.repository.updateMinistryTimeEntry(
        ministryTimeEntryId: _currentEntryId!,
        date: _effectiveDate,
        hours: hours,
        minutes: minutes,
        creditHours: creditHours,
        creditMinutes: creditMinutes,
        bibleStudentId: selectedBibleStudentId,
        companionPersonIds: selectedCompanions,
        notes: _notesController.text,
      );
    } else {
      final newId = await widget.repository.addMinistryTimeEntry(
        date: _effectiveDate,
        hours: hours,
        minutes: minutes,
        creditHours: creditHours,
        creditMinutes: creditMinutes,
        bibleStudentId: selectedBibleStudentId,
        companionPersonIds: selectedCompanions,
        notes: _notesController.text,
        personId: widget.personId,
      );
      _currentEntryId = newId;
    }
    widget.onSave();
  }

  @override
  Widget build(BuildContext context) {
    final locale = getSafeLocale();
    final formattedDate = DateFormat(
      'EEEE d MMMM yyyy',
      locale,
    ).format(widget.targetDate);

    // On écoute la hauteur "fixe" du clavier gérée par l'app (comme sur les
    // autres écrans) plutôt que MediaQuery.viewInsets.bottom, qui saute /
    // se réajuste mal pendant l'animation d'ouverture du clavier. Ça permet
    // au bottomSheet de "monter" proprement au-dessus du clavier dès qu'on
    // se met à écrire, sans que le reste du contenu soit masqué.
    return ValueListenableBuilder(
      valueListenable:
          GlobalKeyService.everaryAppKey.currentState!.globalFixedKeyboardHeight,
      builder: (context, keyboardBottom, child) {
        return AppSafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: keyboardBottom + 16,
              top: AppSpacing.s16,
              left: AppSpacing.s16,
              right: AppSpacing.s16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(AppRadius.r2),
                      ),
                    ),
                  ),
                  Text(
                    formattedDate,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  const SizedBox(height: AppSpacing.s8),

                  Text(
                    i18n().predication_start_time_optional_uppercase,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(JwIcons.clock, size: 18),
                          label: Text(_startTime == null
                              ? i18n().predication_all_day
                              : _fmtTime(_startTime!)),
                          onPressed: _pickStartTime,
                        ),
                      ),
                      if (_startTime != null)
                        IconButton(
                          icon: const Icon(JwIcons.x),
                          tooltip: i18n().predication_remove_time,
                          onPressed: () {
                            setState(() => _startTime = null);
                            _autoSave();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Text(
                    i18n().predication_preaching_time_uppercase,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    children: [
                      Expanded(
                        child: _NumberStepperField(
                          label: i18n().predication_hours,
                          value: hours,
                          onChanged: (v) {
                            setState(() => hours = v);
                            _autoSave();
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: _NumberStepperField(
                          label: i18n().predication_minutes_short,
                          value: minutes,
                          onChanged: (v) {
                            setState(() => minutes = v);
                            _autoSave();
                          },
                          onEditingDone: _carryMinutes,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.s16),
                  Text(
                    i18n().predication_credit_uppercase,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  Row(
                    children: [
                      Expanded(
                        child: _NumberStepperField(
                          label: i18n().predication_credit_hours,
                          value: creditHours,
                          onChanged: (v) {
                            setState(() => creditHours = v);
                            _autoSave();
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: _NumberStepperField(
                          label: i18n().predication_credit_minutes,
                          value: creditMinutes,
                          onChanged: (v) {
                            setState(() => creditMinutes = v);
                            _autoSave();
                          },
                          onEditingDone: _carryMinutes,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.s12),
                  Text(
                    i18n().predication_bible_studies.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),

                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: jwAccentFill(context),
                      foregroundColor: AppColors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s20,
                        vertical: 14,
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(JwIcons.person_studying__fill, size: 20),
                    label: Text(
                      i18n().predication_select_student_hint,
                      style: const TextStyle(color: AppColors.white, fontSize: 15),
                    ),
                    onPressed: _showBibleStudentDialog,
                  ),

                  const SizedBox(height: AppSpacing.s8),

                  if (selectedBibleStudentId != null) ...[
                    Builder(
                      builder: (context) {
                        final student = widget.allBibleStudents.firstWhere(
                          (p) => p['PersonId'] == selectedBibleStudentId,
                          orElse: () => {
                            'FirstName': i18n().predication_unknown,
                            'LastName': '',
                          },
                        );
                        final name =
                            '${student['FirstName']} ${student['LastName']}'
                                .trim();

                        return InputChip(
                          label: Text(
                            name,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onDeleted: () {
                            setState(() {
                              selectedBibleStudentId = null;
                            });
                            _autoSave();
                          },
                        );
                      },
                    ),
                  ] else
                    Text(
                      i18n().predication_no_student_selected,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),

                  const SizedBox(height: AppSpacing.s12),
                  Text(
                    i18n().predication_companions_uppercase,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s8),

                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: jwAccentFill(context),
                      foregroundColor: AppColors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s20,
                        vertical: 14,
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(JwIcons.persons__fill, size: 20),
                    label: Text(
                      i18n().predication_add_companion,
                      style: const TextStyle(fontSize: 15, color: AppColors.white),
                    ),
                    onPressed: _showPersonsDialog,
                  ),

                  const SizedBox(height: AppSpacing.s8),

                  if (selectedCompanions.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: selectedCompanions.map((id) {
                        final person = widget.allPersons.firstWhere(
                          (p) => p['PersonId'] == id,
                          orElse: () => {
                            'FirstName': i18n().predication_unknown,
                            'LastName': '',
                          },
                        );
                        final name =
                            '${person['FirstName']} ${person['LastName']}'
                                .trim();

                        return InputChip(
                          label: Text(
                            name,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onDeleted: () {
                            setState(() {
                              selectedCompanions.remove(id);
                            });
                            _autoSave();
                          },
                        );
                      }).toList(),
                    )
                  else
                    Text(
                      i18n().predication_no_companion_selected,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),

                  const SizedBox(height: AppSpacing.s12),
                  TextField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      labelText: i18n().predication_notes_remarks,
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.s12,
                        vertical: 14,
                      ),
                    ),
                    style: const TextStyle(fontSize: 15),
                    maxLines: 3,
                    minLines: 2,
                    onChanged: (val) => _autoSave(),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showBibleStudentDialog() async {
    int? tempSelectedId = selectedBibleStudentId;
    final TextEditingController searchController = TextEditingController();
    List<Map<String, dynamic>> filteredStudents = List.from(
      widget.allBibleStudents,
    );

    final int? result = await showAppDialog<int>(
      context: context,
      titleText: i18n().predication_select_student,
      maxWidth: kMaxDialogWidth,
      content: StatefulBuilder(
        builder: (context, localSetState) {
          bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
          final Color dividerColor = isDarkMode
              ? AppColors.black
              : AppColors.greyF1F1F1;

          final double screenHeight = MediaQuery.of(context).size.height;

          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenHeight * 0.75),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Barre de recherche
                DialogSearchField(controller: searchController, hintText: i18n().search_hint, onChanged: (value) {
                            localSetState(() {
                              final keyword = value.toLowerCase().trim();
                              filteredStudents = widget.allBibleStudents.where((
                                student,
                              ) {
                                final firstName = (student['FirstName'] ?? '')
                                    .toString()
                                    .toLowerCase();
                                final lastName = (student['LastName'] ?? '')
                                    .toString()
                                    .toLowerCase();
                                return '$firstName $lastName'.contains(keyword);
                              }).toList();
                            });
                          }),

                Divider(color: dividerColor),

                // Liste des étudiants scrollable
                Flexible(
                  child: filteredStudents.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.s20),
                            child: Text(i18n().predication_no_student_found),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          separatorBuilder: (context, index) =>
                              Divider(color: dividerColor, height: 0),
                          itemCount: filteredStudents.length,
                          itemBuilder: (context, index) {
                            final student = filteredStudents[index];
                            final id = student['PersonId'] as int;
                            final name =
                                '${student['FirstName']} ${student['LastName']}'
                                    .trim();

                            return Material(
                              color: Colors.transparent, // Résout l'erreur des effets du RadioListTile
                              child: RadioListTile<int>(
                                title: Text(
                                  name,
                                  style: TextStyle(
                                    color: isDarkMode
                                        ? AppColors.linkBlueDark
                                        : AppColors.linkBlueLight,
                                    fontSize: 16.0,
                                  ),
                                ),
                                value: id,
                                groupValue: tempSelectedId,
                                activeColor: Theme.of(context).primaryColor,
                                onChanged: (int? value) {
                                  localSetState(() {
                                    tempSelectedId = value;
                                  });
                                },
                              ),
                            );
                          },
                        ),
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
          closeDialog: false, // On gère manuellement pour renvoyer la valeur actualisée de tempSelectedId
          onPressed: (buildContext) {
            Navigator.of(buildContext).pop(tempSelectedId);
          },
        ),
      ],
    );

    if (result != null) {
      setState(() {
        selectedBibleStudentId = result;
      });
      _autoSave();
    }
  }

  /// Recherche un contact du téléphone qui n'est pas encore dans l'annuaire
  /// et l'ajoute à la volée comme "compagnon" possible, sans quitter le dialog
  /// de sélection : la nouvelle personne est insérée en base, ajoutée à
  /// widget.allPersons (donc disponible pour les prochaines ouvertures de ce
  /// dialog) et directement cochée comme sélectionnée.
  ///
  /// Même mécanisme que l'import utilisé dans "Frères et sœurs"
  /// (voir PredicationRepository.importSinglePersonFromDeviceContact), donc
  /// réutilisable tel quel dans n'importe quel autre sélecteur de personnes.
  Future<void> _addCompanionFromContacts({
    required BuildContext dialogContext,
    required String query,
    required void Function(void Function()) localSetState,
    required List<int> tempSelectedIds,
    required Future<void> Function(int newPersonId) onPersonAdded,
  }) async {
    final alreadyLinkedDeviceIds = widget.allPersons
        .map((p) => p['DeviceContactId'] as String?)
        .whereType<String>()
        .toSet();

    final selected = await Navigator.push<List<Contact>>(
      dialogContext,
      MaterialPageRoute(
        builder: (_) => ContactMultiPickerPage(
          singleSelection: true,
          initialQuery: query,
          excludeContactIds: alreadyLinkedDeviceIds,
        ),
      ),
    );
    if (selected == null || selected.isEmpty) return;

    final contact = selected.first;
    final displayName = contact.displayName ?? '';
    final parts = displayName.split(' ');

    int? newPersonId;
    try {
      final newPerson = await widget.repository
          .importSinglePersonFromDeviceContact(
            deviceContactId: contact.id ?? '',
            firstName: parts.isNotEmpty ? parts.first : displayName,
            lastName: parts.length > 1 ? parts.sublist(1).join(' ') : '',
            phoneNumber: contact.phones.isNotEmpty
                ? contact.phones.first.number
                : null,
            setDefaultStatus: true,
          );
      newPersonId = newPerson['PersonId'] as int?;
    } catch (e, stack) {
      AppLogger.logger.e('Erreur import contact depuis le dialog de sélection', error: e, stackTrace: stack);
    }

    // Pas de test `mounted` ici : onPersonAdded recharge l'annuaire depuis la
    // base et met à jour le dialog (localSetState ignore un dialog déjà fermé).
    // Même en cas d'erreur, on relit la base : la personne a pu être insérée
    // avant l'échec et doit apparaître dans la liste sans recharger la page.
    await onPersonAdded(newPersonId ?? -1);
    if (newPersonId != null && dialogContext.mounted) {
      Navigator.of(dialogContext).pop(tempSelectedIds);
    }
  }

  /// Crée une personne à partir d'un simple nom tapé dans la recherche
  /// (elle n'existe ni dans l'annuaire ni dans les contacts du téléphone).
  Future<void> _createCompanionFromName({
    required String name,
    required void Function(void Function()) localSetState,
    required List<int> tempSelectedIds,
    required Future<void> Function(int newPersonId) onPersonAdded,
  }) async {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return;
    final firstName = parts.first;
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    final personId = await widget.repository.insertPerson(
      Person(firstName: firstName, lastName: lastName),
    );
    await widget.repository.ensureDefaultStatus(personId);

    final newPerson = <String, dynamic>{
      'PersonId': personId,
      'FirstName': firstName,
      'LastName': lastName,
      'PhoneNumber': null,
      'Email': null,
      'Address': null,
      'CongregationName': null,
      'DeviceContactId': null,
    };

    if (!mounted) return;
    await onPersonAdded(newPerson['PersonId'] as int);
  }

  Future<void> _showPersonsDialog() async {
    List<int> tempSelectedIds = List<int>.from(selectedCompanions);
    final TextEditingController searchController = TextEditingController();
    List<Map<String, dynamic>> filteredPersons = List.from(widget.allPersons);

    final List<int>? result = await showAppDialog<List<int>>(
      context: context,
      titleText: i18n().predication_select_people,
      maxWidth: kMaxDialogWidth,
      content: StatefulBuilder(
        builder: (context, localSetState) {
          /// Recharge l'annuaire depuis la base (source de vérité), coche la
          /// nouvelle personne et réaffiche toute la liste dans le dialog.
          Future<void> onPersonAdded(int newId) async {
            final fresh = await widget.repository.getPersonsDirectory();
            widget.allPersons
              ..clear()
              ..addAll(fresh);
            searchController.clear();
            if (newId >= 0 && !tempSelectedIds.contains(newId)) tempSelectedIds.add(newId);
            // La personne ajoutée est aussi sélectionnée tout de suite dans l'activité (pas seulement cochée dans
            // le dialog) : elle y reste même si le dialog est fermé / annulé ensuite.
            if (newId >= 0 && mounted && !selectedCompanions.contains(newId)) {
              setState(() => selectedCompanions = [...selectedCompanions, newId]);
              _autoSave();
            }
            localSetState(() {
              filteredPersons = List.from(widget.allPersons);
            });
          }

          bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
          final Color dividerColor = isDarkMode
              ? AppColors.black
              : AppColors.greyF1F1F1;

          final double screenHeight = MediaQuery.of(context).size.height;

          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenHeight * 0.75),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Barre de recherche et bouton d'ajout rapide
                DialogSearchField(controller: searchController, hintText: i18n().search_hint, onChanged: (value) {
                            localSetState(() {
                              final keyword = value.toLowerCase().trim();
                              filteredPersons = widget.allPersons.where((p) {
                                final name =
                                    '${p['FirstName']} ${p['LastName']}'
                                        .toLowerCase();
                                return name.contains(keyword);
                              }).toList();
                            });
                          }),

                Divider(color: dividerColor),

                // Liste des personnes scrollable
                Flexible(
                  child: filteredPersons.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.s20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(i18n().predication_no_person_found),
                                const SizedBox(height: AppSpacing.s8),
                                if (searchController.text.trim().isNotEmpty)
                                  TextButton.icon(
                                    icon: const Icon(JwIcons.person_plus),
                                    label: Text(i18n().predication_create_named(searchController.text.trim())),
                                    onPressed: () => _createCompanionFromName(
                                      name: searchController.text,
                                      localSetState: localSetState,
                                      tempSelectedIds: tempSelectedIds,
                                      onPersonAdded: onPersonAdded,
                                    ),
                                  ),
                                if (supportsDeviceContacts())
                                TextButton.icon(
                                  icon: const Icon(JwIcons.contact_card),
                                  label: Text(
                                    i18n().predication_add_from_contacts,
                                  ),
                                  onPressed: () => _addCompanionFromContacts(
                                    dialogContext: context,
                                    query: searchController.text,
                                    localSetState: localSetState,
                                    tempSelectedIds: tempSelectedIds,
                                    onPersonAdded: onPersonAdded,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          separatorBuilder: (context, index) =>
                              Divider(color: dividerColor, height: 0),
                          itemCount: filteredPersons.length,
                          itemBuilder: (context, index) {
                            final person = filteredPersons[index];
                            final id = person['PersonId'] as int;
                            final name =
                                '${person['FirstName']} ${person['LastName']}'
                                    .trim();
                            final isSelected = tempSelectedIds.contains(id);

                            return Material(
                              color: Colors.transparent, // Résout l'erreur des effets du CheckboxListTile
                              child: CheckboxListTile(
                                title: Text(
                                  name,
                                  style: TextStyle(
                                    color: isDarkMode
                                        ? AppColors.linkBlueDark
                                        : AppColors.linkBlueLight,
                                    fontSize: 16.0,
                                  ),
                                ),
                                value: isSelected,
                                activeColor: Theme.of(context).primaryColor,
                                onChanged: (bool? checked) {
                                  localSetState(() {
                                    if (checked == true) {
                                      tempSelectedIds.add(id);
                                    } else {
                                      tempSelectedIds.remove(id);
                                    }
                                  });
                                },
                              ),
                            );
                          },
                        ),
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
          closeDialog:
              false, // Géré manuellement pour renvoyer la liste modifiée
          onPressed: (buildContext) {
            Navigator.of(buildContext).pop(tempSelectedIds);
          },
        ),
      ],
    );

    if (result != null) {
      setState(() {
        selectedCompanions = result;
      });
      _autoSave();
    }
  }
}

/// Champ numérique interactif : saisie directe au clavier ET boutons +/-
/// larges, pensés pour le doigt (48x48). Le texte tapé est aussitôt
/// répercuté vers [onChanged] (donc vers l'auto-sauvegarde), sans attendre
/// que l'utilisateur ferme le clavier.
class _NumberStepperField extends StatefulWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final VoidCallback? onEditingDone;
  final int min;
  final int max;

  const _NumberStepperField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.onEditingDone,
  }) : min = 0,
       max = 999;

  @override
  State<_NumberStepperField> createState() => _NumberStepperFieldState();
}

class _NumberStepperFieldState extends State<_NumberStepperField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value.toString());
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      // Quand le champ perd le focus, on réaffiche une valeur propre
      // (au cas où l'utilisateur aurait laissé le champ vide ou invalide).
      if (!_focusNode.hasFocus) {
        _syncControllerToValue();
        widget.onEditingDone?.call();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _NumberStepperField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // On ne touche pas au texte pendant que l'utilisateur est en train
    // d'écrire dedans, sinon le curseur saute.
    if (!_focusNode.hasFocus && widget.value != oldWidget.value) {
      _controller.text = widget.value.toString();
    }
  }

  void _syncControllerToValue() {
    _controller.text = widget.value.toString();
    _controller.selection = TextSelection.collapsed(
      offset: _controller.text.length,
    );
  }

  void _step(int delta) {
    final newValue = (widget.value + delta).clamp(widget.min, widget.max);
    widget.onChanged(newValue);
    widget.onEditingDone?.call();
  }

  void _handleTyped(String text) {
    if (text.isEmpty) return;
    final parsed = int.tryParse(text);
    if (parsed != null) {
      widget.onChanged(parsed.clamp(widget.min, widget.max));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: AppSpacing.s6),
        Row(
          children: [
            _StepperButton(
              icon: JwIcons.minus,
              onPressed: widget.value > widget.min ? () => _step(-1) : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6),
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.r10),
                    ),
                  ),
                  onChanged: _handleTyped,
                  onSubmitted: (_) => _syncControllerToValue(),
                  onTapOutside: (_) => _focusNode.unfocus(),
                ),
              ),
            ),
            _StepperButton(
              icon: JwIcons.plus,
              onPressed: widget.value < widget.max ? () => _step(1) : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// Bouton +/- avec une grande zone tactile (48x48), plus facile à toucher
/// avec le doigt que les petites icônes d'origine.
class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;

  const _StepperButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).primaryColor;
    final enabled = onPressed != null;
    return Material(
      color: enabled
          ? color.withValues(alpha: 0.12)
          : Colors.grey.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.r10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.r10),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: enabled ? color : Colors.grey, size: 24),
        ),
      ),
    );
  }
}

/// Affiche "Prédication avec : Nom1, Nom2" (ou "Cours biblique avec : ..."
/// si l'activité était un cours biblique) sous chaque période, en allant
/// chercher les compagnons associés à l'activité.
///
/// Volontairement "stateless" et sans cache : à chaque fois que la liste
/// parente se reconstruit (typiquement juste après un enregistrement, via
/// `onSave` -> `_loadEntries` -> `setState`), ce widget relance la requête
/// et affiche les compagnons à jour, au lieu de garder l'ancienne réponse.
/// Affiche "Cours biblique avec : Nom" sous la période, en allant chercher
/// l'étudiant associé à l'activité. Même principe que [_EntryCompanionsLine] :
/// pas de cache, la requête est relancée à chaque build pour rester à jour
/// juste après un enregistrement.
class _EntryBibleStudentLine extends StatelessWidget {
  final int entryId;
  final PredicationRepository repository;
  final List<Map<String, dynamic>> allBibleStudents;

  const _EntryBibleStudentLine({
    required this.entryId,
    required this.repository,
    required this.allBibleStudents,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int?>(
      future: repository.getBibleStudentForEntry(entryId),
      builder: (context, snapshot) {
        final studentId = snapshot.data;
        if (studentId == null) return const SizedBox.shrink();

        final student = allBibleStudents.firstWhere(
          (p) => p['PersonId'] == studentId,
          orElse: () => {'FirstName': i18n().predication_unknown, 'LastName': ''},
        );
        final name = '${student['FirstName']} ${student['LastName']}'.trim();

        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s2),
          child: Text(
            i18n().predication_bible_study_with(name),
            style: const TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: Colors.grey,
            ),
          ),
        );
      },
    );
  }
}

class _EntryCompanionsLine extends StatelessWidget {
  final int entryId;
  final bool isBibleStudy;
  final PredicationRepository repository;
  final List<Map<String, dynamic>> allPersons;

  const _EntryCompanionsLine({
    required this.entryId,
    required this.isBibleStudy,
    required this.repository,
    required this.allPersons,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<int>>(
      // Nouvelle requête à chaque build : pas de cache qui pourrait
      // afficher une liste de compagnons périmée après une modification.
      future: repository.getCompanionsForEntry(entryId),
      builder: (context, snapshot) {
        final ids = snapshot.data;
        if (ids == null || ids.isEmpty) return const SizedBox.shrink();

        final names = ids
            .map((id) {
              final person = allPersons.firstWhere(
                (p) => p['PersonId'] == id,
                orElse: () => {'FirstName': i18n().predication_unknown, 'LastName': ''},
              );
              return '${person['FirstName']} ${person['LastName']}'.trim();
            })
            .join(', ');

        final label = isBibleStudy
            ? i18n().predication_bible_study_with_prefix
            : i18n().predication_preaching_with;

        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s2),
          child: Text(
            '$label : $names',
            style: const TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: Colors.grey,
            ),
          ),
        );
      },
    );
  }
}