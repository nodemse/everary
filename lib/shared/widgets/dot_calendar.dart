import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';

/// Calendrier d'un mois avec un point sous les jours où il y a quelque chose.
class DotCalendar extends StatefulWidget {
  const DotCalendar({super.key, required this.selected, required this.marked, required this.onChanged});

  final DateTime selected;
  /// Jours marqués, sans heure.
  final Set<DateTime> marked;
  final ValueChanged<DateTime> onChanged;

  /// Tous les jours de [start] à [end] compris, sans heure.
  static Iterable<DateTime> daysBetween(DateTime start, DateTime end) sync* {
    var day = DateUtils.dateOnly(start);
    final last = DateUtils.dateOnly(end);
    // Un an au plus : une date de fin aberrante ne doit pas bloquer l'écran
    for (var i = 0; i < 366 && !day.isAfter(last); i++) {
      yield day;
      day = DateUtils.addDaysToDate(day, 1);
    }
  }

  @override
  State<DotCalendar> createState() => _DotCalendarState();
}

class _DotCalendarState extends State<DotCalendar> {
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  @override
  void didUpdateWidget(DotCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateUtils.isSameDay(oldWidget.selected, widget.selected)) {
      _month = DateTime(widget.selected.year, widget.selected.month);
    }
  }

  void _move(int months) => setState(() => _month = DateTime(_month.year, _month.month + months));

  Future<void> _pickDate() async {
    final date = await showDatePicker(context: context, initialDate: widget.selected, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (date != null) widget.onChanged(date);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final offset = DateUtils.firstDayOffset(_month.year, _month.month, localizations);
    final count = DateUtils.getDaysInMonth(_month.year, _month.month);
    final today = DateUtils.dateOnly(DateTime.now());

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: GestureDetector(
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity.abs() < 200) return;
            final forward = (velocity < 0) != (Directionality.of(context) == TextDirection.rtl);
            _move(forward ? 1 : -1);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(onPressed: _pickDate, child: Text(localizations.formatMonthYear(_month))),
                      ),
                    ),
                    IconButton(tooltip: localizations.previousMonthTooltip, onPressed: () => _move(-1), icon: Icon(JwIcons.chevron_left, color: jwAccentFill(context))),
                    IconButton(tooltip: localizations.nextMonthTooltip, onPressed: () => _move(1), icon: Icon(JwIcons.chevron_right, color: jwAccentFill(context))),
                  ],
                ),
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Center(
                          child: Text(localizations.narrowWeekdays[(localizations.firstDayOfWeekIndex + i) % 7], style: theme.textTheme.bodySmall),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                for (var row = 0; row * 7 < offset + count; row++)
                  Row(
                    children: [
                      for (var column = 0; column < 7; column++)
                        Expanded(child: _day(theme, row * 7 + column - offset + 1, count, today)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _day(ThemeData theme, int number, int count, DateTime today) {
    if (number < 1 || number > count) return const SizedBox(height: 46);
    final date = DateTime(_month.year, _month.month, number);
    final selected = DateUtils.isSameDay(date, widget.selected);
    final marked = widget.marked.contains(date);
    final color = theme.colorScheme.primary;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => widget.onChanged(date),
      child: Semantics(
        selected: selected,
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? color : null,
                  border: !selected && date == today ? Border.all(color: color) : null,
                ),
                child: Text('$number', style: TextStyle(color: selected ? theme.colorScheme.onPrimary : null)),
              ),
              const SizedBox(height: 2),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: marked ? color : Colors.transparent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
