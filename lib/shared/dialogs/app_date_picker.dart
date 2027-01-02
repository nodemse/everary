import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart'; // showAppDialog / AppDialogButton

// ---------------------------------------------------------------------------
// API publique
// ---------------------------------------------------------------------------

/// Équivalent de [showDatePicker], mais construit sur [showAppDialog] pour
/// s'adapter au style de l'application.
///
/// Fonctionnalités :
///  * mode calendrier (grille du mois, navigation mois précédent/suivant)
///  * sélection de l'année (clic sur le mois/année)
///  * mode saisie au clavier (avec validation et messages d'erreur)
///  * [DatePickerEntryMode.calendar] / [input] / [calendarOnly] / [inputOnly]
///  * [selectableDayPredicate], [firstDate], [lastDate], [currentDate]
///  * textes personnalisables (help, cancel, confirm, erreurs, hint, label)
///  * bouton « Aujourd'hui » (mode calendrier)
///
/// Retourne la date choisie (heure à minuit) ou `null` si annulé.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  DateTime? initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? currentDate,
  DatePickerEntryMode initialEntryMode = DatePickerEntryMode.calendar,
  DatePickerMode initialDatePickerMode = DatePickerMode.day,
  SelectableDayPredicate? selectableDayPredicate,
  String? helpText,
  String? cancelText,
  String? confirmText,
  String? todayText,
  String? errorFormatText,
  String? errorInvalidText,
  String? fieldHintText,
  String? fieldLabelText,
  TextInputType? keyboardType,
  ValueChanged<DatePickerEntryMode>? onDatePickerModeChange,
  bool showTodayButton = true,
  bool barrierDismissible = true,
  double maxWidth = 400,
}) async {
  DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  initialDate = initialDate == null ? null : dateOnly(initialDate);
  firstDate = dateOnly(firstDate);
  lastDate = dateOnly(lastDate);

  assert(!lastDate.isBefore(firstDate), 'lastDate $lastDate must be on or after firstDate $firstDate.');
  assert(initialDate == null || !initialDate.isBefore(firstDate), 'initialDate $initialDate must be on or after firstDate $firstDate.');
  assert(initialDate == null || !initialDate.isAfter(lastDate), 'initialDate $initialDate must be on or before lastDate $lastDate.');
  assert(
    selectableDayPredicate == null || initialDate == null || selectableDayPredicate(initialDate),
    'Provided initialDate $initialDate must satisfy provided selectableDayPredicate.',
  );

  final controller = _AppDatePickerController(
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    currentDate: dateOnly(currentDate ?? DateTime.now()),
    entryMode: initialEntryMode,
    pickerMode: initialDatePickerMode,
    selectableDayPredicate: selectableDayPredicate,
    errorFormatText: errorFormatText,
    errorInvalidText: errorInvalidText,
    onDatePickerModeChange: onDatePickerModeChange,
  );

  final DateTime? result = await showAppDialog<DateTime>(
    context: context,
    maxWidth: maxWidth,
    useHorizontalPadding: true,
    barrierDismissible: barrierDismissible,
    content: _AppDatePickerContent(
      controller: controller,
      helpText: helpText,
      fieldHintText: fieldHintText,
      fieldLabelText: fieldLabelText,
      keyboardType: keyboardType ?? TextInputType.datetime,
    ),
    leftButtons: [
      if (showTodayButton)
        AppDialogButton(
          label: todayText ?? i18n().action_reset_today_uppercase,
          closeDialog: false,
          onPressed: (_) => controller.goToToday(),
        ),
    ],
    buttons: [
      AppDialogButton(
        label: cancelText ?? i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: confirmText ?? i18n().action_ok,
        closeDialog: false,
        enabled: controller.okEnabled,
        onPressed: (buildContext) {
          final DateTime? date = controller.submit(MaterialLocalizations.of(buildContext));
          if (date != null) {
            Navigator.of(buildContext).pop(date);
          }
        },
      ),
    ],
  );

  controller.dispose();
  return result;
}

// ---------------------------------------------------------------------------
// Contrôleur d'état (partagé entre le contenu et les boutons du dialogue)
// ---------------------------------------------------------------------------

class _AppDatePickerController {
  _AppDatePickerController({
    required DateTime? initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.currentDate,
    required DatePickerEntryMode entryMode,
    required DatePickerMode pickerMode,
    required this.selectableDayPredicate,
    required this.errorFormatText,
    required this.errorInvalidText,
    required this.onDatePickerModeChange,
  })  : selectedDate = ValueNotifier<DateTime?>(initialDate),
        displayedMonth = ValueNotifier<DateTime>(_initialMonth(initialDate, currentDate, firstDate, lastDate)),
        entryMode = ValueNotifier<DatePickerEntryMode>(entryMode),
        pickerMode = ValueNotifier<DatePickerMode>(pickerMode),
        okEnabled = ValueNotifier<bool>(true) {
    textController = TextEditingController();
    if (initialDate != null) {
      // Le texte initial est renseigné au premier build (besoin des localizations).
    }
    selectedDate.addListener(_refreshOk);
    this.entryMode.addListener(_refreshOk);
    _refreshOk();
  }

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime currentDate;
  final SelectableDayPredicate? selectableDayPredicate;
  final String? errorFormatText;
  final String? errorInvalidText;
  final ValueChanged<DatePickerEntryMode>? onDatePickerModeChange;

  final ValueNotifier<DateTime?> selectedDate;
  final ValueNotifier<DateTime> displayedMonth;
  final ValueNotifier<DatePickerEntryMode> entryMode;
  final ValueNotifier<DatePickerMode> pickerMode;
  final ValueNotifier<String?> errorText = ValueNotifier<String?>(null);
  final ValueNotifier<bool> okEnabled;
  late final TextEditingController textController;

  bool _textInitialized = false;

  static DateTime _initialMonth(DateTime? initial, DateTime current, DateTime first, DateTime last) {
    DateTime base = initial ?? current;
    if (base.isBefore(first)) base = first;
    if (base.isAfter(last)) base = last;
    return DateTime(base.year, base.month);
  }

  bool get isInputMode =>
      entryMode.value == DatePickerEntryMode.input || entryMode.value == DatePickerEntryMode.inputOnly;

  bool get canToggleMode =>
      entryMode.value == DatePickerEntryMode.calendar || entryMode.value == DatePickerEntryMode.input;

  void _refreshOk() {
    okEnabled.value = isInputMode || selectedDate.value != null;
  }

  bool isSelectable(DateTime day) {
    if (day.isBefore(firstDate) || day.isAfter(lastDate)) return false;
    return selectableDayPredicate?.call(day) ?? true;
  }

  bool get canGoPrevious => DateTime(displayedMonth.value.year, displayedMonth.value.month - 1, 1)
      .isAfter(DateTime(firstDate.year, firstDate.month, 0));

  bool get canGoNext =>
      !DateTime(displayedMonth.value.year, displayedMonth.value.month + 1, 1).isAfter(lastDate);

  void previousMonth() {
    if (canGoPrevious) {
      displayedMonth.value = DateTime(displayedMonth.value.year, displayedMonth.value.month - 1);
    }
  }

  void nextMonth() {
    if (canGoNext) {
      displayedMonth.value = DateTime(displayedMonth.value.year, displayedMonth.value.month + 1);
    }
  }

  void selectYear(int year) {
    DateTime month = DateTime(year, displayedMonth.value.month);
    final DateTime minMonth = DateTime(firstDate.year, firstDate.month);
    final DateTime maxMonth = DateTime(lastDate.year, lastDate.month);
    if (month.isBefore(minMonth)) month = minMonth;
    if (month.isAfter(maxMonth)) month = maxMonth;
    displayedMonth.value = month;
    pickerMode.value = DatePickerMode.day;
  }

  void togglePickerMode() {
    pickerMode.value = pickerMode.value == DatePickerMode.day ? DatePickerMode.year : DatePickerMode.day;
  }

  void goToToday() {
    if (isInputMode) return;
    displayedMonth.value = DateTime(currentDate.year, currentDate.month);
    pickerMode.value = DatePickerMode.day;
    if (isSelectable(currentDate)) {
      selectedDate.value = currentDate;
    }
  }

  // --- Saisie texte -------------------------------------------------------

  void ensureTextInitialized(MaterialLocalizations l) {
    if (_textInitialized) return;
    _textInitialized = true;
    final DateTime? d = selectedDate.value;
    textController.text = d == null ? '' : l.formatCompactDate(d);
  }

  DateTime? _parse(MaterialLocalizations l, String? text) {
    final DateTime? parsed = l.parseCompactDate(text);
    return parsed == null ? null : DateTime(parsed.year, parsed.month, parsed.day);
  }

  String? _validate(MaterialLocalizations l, DateTime? date) {
    if (date == null) return errorFormatText ?? l.invalidDateFormatLabel;
    if (!isSelectable(date)) return errorInvalidText ?? l.dateOutOfRangeLabel;
    return null;
  }

  void onTextChanged(MaterialLocalizations l, String text) {
    final DateTime? parsed = _parse(l, text);
    if (parsed != null && isSelectable(parsed)) {
      selectedDate.value = parsed;
      displayedMonth.value = DateTime(parsed.year, parsed.month);
      errorText.value = null;
    } else if (errorText.value != null) {
      errorText.value = _validate(l, parsed);
    }
  }

  void toggleEntryMode(MaterialLocalizations l) {
    switch (entryMode.value) {
      case DatePickerEntryMode.calendar:
        final DateTime? d = selectedDate.value;
        textController.text = d == null ? '' : l.formatCompactDate(d);
        errorText.value = null;
        entryMode.value = DatePickerEntryMode.input;
        break;
      case DatePickerEntryMode.input:
        final DateTime? parsed = _parse(l, textController.text);
        if (parsed != null && isSelectable(parsed)) {
          selectedDate.value = parsed;
          displayedMonth.value = DateTime(parsed.year, parsed.month);
        }
        errorText.value = null;
        pickerMode.value = DatePickerMode.day;
        entryMode.value = DatePickerEntryMode.calendar;
        break;
      case DatePickerEntryMode.calendarOnly:
      case DatePickerEntryMode.inputOnly:
        return;
    }
    onDatePickerModeChange?.call(entryMode.value);
  }

  /// Valide la saisie et retourne la date finale, ou `null` si invalide.
  DateTime? submit(MaterialLocalizations l) {
    if (isInputMode) {
      final DateTime? parsed = _parse(l, textController.text);
      final String? error = _validate(l, parsed);
      if (error != null) {
        errorText.value = error;
        return null;
      }
      selectedDate.value = parsed;
    }
    return selectedDate.value;
  }

  void dispose() {
    selectedDate.dispose();
    displayedMonth.dispose();
    entryMode.dispose();
    pickerMode.dispose();
    errorText.dispose();
    okEnabled.dispose();
    textController.dispose();
  }
}

// ---------------------------------------------------------------------------
// Contenu du dialogue
// ---------------------------------------------------------------------------

class _AppDatePickerContent extends StatelessWidget {
  const _AppDatePickerContent({
    required this.controller,
    required this.helpText,
    required this.fieldHintText,
    required this.fieldLabelText,
    required this.keyboardType,
  });

  final _AppDatePickerController controller;
  final String? helpText;
  final String? fieldHintText;
  final String? fieldLabelText;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    final MaterialLocalizations l = MaterialLocalizations.of(context);
    controller.ensureTextInitialized(l);

    return ListenableBuilder(
      listenable: Listenable.merge([controller.entryMode, controller.selectedDate]),
      builder: (context, _) {
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, l),
              const Divider(),
              if (controller.isInputMode)
                _buildInput(context, l)
              else
                _AppCalendarBody(controller: controller),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, MaterialLocalizations l) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String locale = EverarySettings().locale.languageCode;
    final DateTime? selected = controller.selectedDate.value;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                helpText ?? l.datePickerHelpText,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
                ),
              ),
              const SizedBox(height: AppSpacing.s5),
              Text(
                selected == null ? '' : DateFormat.yMMMEd(locale).format(selected),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.white : AppColors.grey212121,
                ),
              ),
            ],
          ),
        ),
        if (controller.canToggleMode)
          IconButton(
            tooltip: controller.isInputMode ? l.calendarModeButtonLabel : l.inputDateModeButtonLabel,
            icon: Icon(controller.isInputMode ? JwIcons.calendar : JwIcons.pencil),
            onPressed: () => controller.toggleEntryMode(l),
          ),
      ],
    );
  }

  Widget _buildInput(BuildContext context, MaterialLocalizations l) {
    return ValueListenableBuilder<String?>(
      valueListenable: controller.errorText,
      builder: (context, error, _) {
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s10, bottom: AppSpacing.s10),
          child: TextField(
            inputFormatters: [DateSeparatorFormatter(MaterialLocalizations.of(context))],
            controller: controller.textController,
            autofocus: true,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: fieldHintText ?? l.dateHelpText,
              labelText: fieldLabelText ?? l.dateInputLabel,
              errorText: error,
            ),
            onChanged: (text) => controller.onTextChanged(l, text),
            onSubmitted: (_) {
              final DateTime? date = controller.submit(l);
              if (date != null) Navigator.of(context).pop(date);
            },
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Corps du calendrier : jours / années
// ---------------------------------------------------------------------------

class _AppCalendarBody extends StatelessWidget {
  const _AppCalendarBody({required this.controller});

  final _AppDatePickerController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 400,
      height: 360,
      child: ListenableBuilder(
        listenable: Listenable.merge([controller.pickerMode, controller.displayedMonth]),
        builder: (context, _) {
          final bool isYearMode = controller.pickerMode.value == DatePickerMode.year;
          final String locale = EverarySettings().locale.languageCode;
          final DateTime month = controller.displayedMonth.value;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // En-tête : mois précédent / mois-année (cliquable) / mois suivant
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(JwIcons.chevron_left, color: jwAccentFill(context)),
                    onPressed: !isYearMode && controller.canGoPrevious ? controller.previousMonth : null,
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.r4),
                    onTap: controller.togglePickerMode,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('MMMM yyyy', locale).format(month),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          Icon(isYearMode ? JwIcons.chevron_up : JwIcons.chevron_down, color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black)
                        ],
                      ),
                    ),
                  ), 
                  IconButton(
                    icon: Icon(JwIcons.chevron_right, color: jwAccentFill(context)),
                    onPressed: !isYearMode && controller.canGoNext ? controller.nextMonth : null,
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: isYearMode
                    ? _AppYearGrid(controller: controller)
                    : _AppDayGrid(controller: controller),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AppDayGrid extends StatelessWidget {
  const _AppDayGrid({required this.controller});

  final _AppDatePickerController controller;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String locale = EverarySettings().locale.languageCode;
    final MaterialLocalizations l = MaterialLocalizations.of(context);
    final int firstDayOfWeek = l.firstDayOfWeekIndex; // 0 = dimanche
    final DateTime month = controller.displayedMonth.value;
    final Color primary = Theme.of(context).primaryColor;

    final int dayOffset = ((DateTime(month.year, month.month, 1).weekday % 7) - firstDayOfWeek + 7) % 7;
    // Toujours 6 semaines : le dialogue garde la même taille quel que soit le mois
    const int weeks = 6;
    // DateTime normalise les jours hors mois (et reste sûr vis-à-vis du DST)
    final List<DateTime> days = List.generate(
      weeks * 7,
      (i) => DateTime(month.year, month.month, 1 - dayOffset + i),
    );

    return Column(
      children: [
        // Noms des jours
        Row(
          children: List.generate(7, (i) {
            final int idx = (firstDayOfWeek + i) % 7;
            // 1er août 2021 = dimanche
            final String name = DateFormat.E(locale).format(DateTime(2021, 8, 1 + idx));
            return Expanded(
              child: Center(
                child: Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.white : AppColors.black,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.s8),
        Expanded(
          child: ValueListenableBuilder<DateTime?>(
            valueListenable: controller.selectedDate,
            builder: (context, selected, _) {
              return LayoutBuilder(builder: (context, constraints) {
              // Hauteur de ligne fixe : l'espace disponible est réparti sur 6 lignes
              const double spacing = 6;
              final double rowExtent = ((constraints.maxHeight - spacing * (weeks - 1)) / weeks)
                  .clamp(24.0, 60.0);
              return GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: days.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: spacing,
                  crossAxisSpacing: spacing,
                  mainAxisExtent: rowExtent,
                ),
                itemBuilder: (context, index) {
                  final DateTime day = days[index];
                  final bool isInMonth = day.month == month.month;
                  final bool isEnabled = isInMonth && controller.isSelectable(day);
                  final bool isSelected = selected != null &&
                      day.year == selected.year &&
                      day.month == selected.month &&
                      day.day == selected.day;
                  final bool isToday = day.year == controller.currentDate.year &&
                      day.month == controller.currentDate.month &&
                      day.day == controller.currentDate.day;

                  final Color baseColor = isDark ? AppColors.white : AppColors.black;
                  final Color textColor = isSelected
                      ? AppColors.black
                      : isEnabled
                          ? baseColor
                          : Colors.grey.withValues(alpha: 0.3);

                  return GestureDetector(
                    onTap: isEnabled ? () => controller.selectedDate.value = day : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: isSelected ? primary : Colors.transparent,
                        border: isToday && !isSelected
                            ? Border.all(color: primary, width: 2)
                            : Border.all(color: Colors.transparent),
                        borderRadius: BorderRadius.circular(AppRadius.r4),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              color: textColor,
                              fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                              fontSize: 15,
                            ),
                          ),
                          if (isToday && isSelected)
                            Container(
                              margin: const EdgeInsets.only(top: AppSpacing.s2),
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: AppColors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
              });
            },
          ),
        ),
      ],
    );
  }
}

class _AppYearGrid extends StatefulWidget {
  const _AppYearGrid({required this.controller});

  final _AppDatePickerController controller;

  @override
  State<_AppYearGrid> createState() => _AppYearGridState();
}

class _AppYearGridState extends State<_AppYearGrid> {
  static const int _columns = 3;
  static const double _rowExtent = 48;
  static const double _spacing = 8;

  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    final int row = (c.displayedMonth.value.year - c.firstDate.year) ~/ _columns;
    final double offset = ((row - 1) * (_rowExtent + _spacing)).clamp(0, double.infinity);
    _scrollController = ScrollController(initialScrollOffset: offset);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = Theme.of(context).primaryColor;
    final int count = c.lastDate.year - c.firstDate.year + 1;
    final int selectedYear = c.displayedMonth.value.year;

    return GridView.builder(
      controller: _scrollController,
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _columns,
        mainAxisExtent: _rowExtent,
        mainAxisSpacing: _spacing,
        crossAxisSpacing: _spacing,
      ),
      itemBuilder: (context, index) {
        final int year = c.firstDate.year + index;
        final bool isSelected = year == selectedYear;
        final bool isCurrent = year == c.currentDate.year;

        return GestureDetector(
          onTap: () => c.selectYear(year),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected ? primary : Colors.transparent,
              border: isCurrent && !isSelected ? Border.all(color: primary, width: 2) : null,
              borderRadius: BorderRadius.circular(AppRadius.r4),
            ),
            alignment: Alignment.center,
            child: Text(
              '$year',
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected || isCurrent ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? AppColors.black
                    : (isDark ? AppColors.white : AppColors.black),
              ),
            ),
          ),
        );
      },
    );
  }
}
/// Le clavier numérique de certains téléphones n'a pas de « / » : les séparateurs du format de la langue
/// s'insèrent pendant la frappe (22112000 devient 22/11/2000). Ceux tapés à la main sont gardés.
class DateSeparatorFormatter extends TextInputFormatter {
  DateSeparatorFormatter(MaterialLocalizations l) : template = l.formatCompactDate(DateTime(2044, 11, 22));

  final String template;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.length <= oldValue.text.length || newValue.selection.end != newValue.text.length) return newValue;
    final digit = RegExp(r'\d');
    final buffer = StringBuffer();
    for (final char in newValue.text.split('')) {
      while (buffer.length < template.length && !digit.hasMatch(template[buffer.length]) && digit.hasMatch(char)) {
        buffer.write(template[buffer.length]);
      }
      buffer.write(char);
    }
    final text = buffer.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
