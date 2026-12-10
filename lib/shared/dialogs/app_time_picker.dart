import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart'; // showAppDialog / AppDialogButton

// ---------------------------------------------------------------------------
// API publique
// ---------------------------------------------------------------------------

/// Équivalent de [showTimePicker], mais construit sur [showAppDialog] pour
/// s'adapter au style de l'application.
///
/// Fonctionnalités :
///  * mode cadran (clic/glissement sur l'horloge : heures puis minutes)
///  * mode saisie au clavier (avec validation)
///  * [TimePickerEntryMode.dial] / [input] / [dialOnly] / [inputOnly]
///  * format 12h (AM/PM) ou 24h (double anneau 00-11 / 12-23), selon la
///    locale ou [use24HourFormat]
///  * textes personnalisables (help, cancel, confirm, erreur, labels)
///  * [emptyInitialInput] pour démarrer avec des champs vides en saisie
///
/// Retourne l'heure choisie ou `null` si annulé.
Future<TimeOfDay?> showAppTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  TimePickerEntryMode initialEntryMode = TimePickerEntryMode.dial,
  String? helpText,
  String? cancelText,
  String? confirmText,
  String? errorInvalidText,
  String? hourLabelText,
  String? minuteLabelText,
  ValueChanged<TimePickerEntryMode>? onEntryModeChanged,
  bool emptyInitialInput = false,
  bool? use24HourFormat,
  bool barrierDismissible = true,
  double maxWidth = 360,
}) async {
  assert(debugCheckHasMaterialLocalizations(context));

  final MaterialLocalizations l = MaterialLocalizations.of(context);
  final bool alwaysUse24 = use24HourFormat ?? MediaQuery.alwaysUse24HourFormatOf(context);

  final controller = _AppTimePickerController(
    initialTime: initialTime,
    entryMode: initialEntryMode,
    timeOfDayFormat: l.timeOfDayFormat(alwaysUse24HourFormat: alwaysUse24),
    alwaysUse24HourFormat: alwaysUse24,
    emptyInitialInput: emptyInitialInput,
    onEntryModeChanged: onEntryModeChanged,
  );

  final TimeOfDay? result = await showAppDialog<TimeOfDay>(
    context: context,
    maxWidth: maxWidth,
    useHorizontalPadding: true,
    barrierDismissible: barrierDismissible,
    content: _AppTimePickerContent(
      controller: controller,
      helpText: helpText,
      hourLabelText: hourLabelText,
      minuteLabelText: minuteLabelText,
      errorInvalidText: errorInvalidText,
    ),
    buttons: [
      AppDialogButton(
        label: cancelText ?? i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: confirmText ?? i18n().action_ok,
        closeDialog: false,
        onPressed: (buildContext) {
          final TimeOfDay? time = controller.submit();
          if (time != null) {
            Navigator.of(buildContext).pop(time);
          }
        },
      ),
    ],
  );

  controller.dispose();
  return result;
}

// ---------------------------------------------------------------------------
// Contrôleur d'état
// ---------------------------------------------------------------------------

enum _HourMinuteMode { hour, minute }

const double _kDialSize = 256;
const double _kDialPadding = 28; // distance bord → anneau extérieur des chiffres
const double _kInnerRingOffset = 28; // distance entre les deux anneaux (24h)
const double _kDotRadius = 24;

class _AppTimePickerController {
  _AppTimePickerController({
    required TimeOfDay initialTime,
    required TimePickerEntryMode entryMode,
    required this.timeOfDayFormat,
    required this.alwaysUse24HourFormat,
    required this.emptyInitialInput,
    required this.onEntryModeChanged,
  })  : selectedTime = ValueNotifier<TimeOfDay>(initialTime),
        entryMode = ValueNotifier<TimePickerEntryMode>(entryMode) {
    _textsInitialized = false;
  }

  final TimeOfDayFormat timeOfDayFormat;
  final bool alwaysUse24HourFormat;
  final bool emptyInitialInput;
  final ValueChanged<TimePickerEntryMode>? onEntryModeChanged;

  final ValueNotifier<TimeOfDay> selectedTime;
  final ValueNotifier<TimePickerEntryMode> entryMode;
  final ValueNotifier<_HourMinuteMode> hourMinuteMode = ValueNotifier(_HourMinuteMode.hour);
  final ValueNotifier<bool> hasError = ValueNotifier(false);

  final TextEditingController hourController = TextEditingController();
  final TextEditingController minuteController = TextEditingController();
  final FocusNode hourFocus = FocusNode();
  final FocusNode minuteFocus = FocusNode();

  late bool _textsInitialized;

  /// Vrai si l'affichage est en 24h (pas de AM/PM).
  bool get is24 =>
      timeOfDayFormat != TimeOfDayFormat.h_colon_mm_space_a &&
      timeOfDayFormat != TimeOfDayFormat.a_space_h_colon_mm;

  bool get periodFirst => timeOfDayFormat == TimeOfDayFormat.a_space_h_colon_mm;

  String get separator => switch (timeOfDayFormat) {
        TimeOfDayFormat.HH_dot_mm => '.',
        TimeOfDayFormat.frenchCanadian => 'h',
        _ => ':',
      };

  bool get isInputMode =>
      entryMode.value == TimePickerEntryMode.input || entryMode.value == TimePickerEntryMode.inputOnly;

  bool get canToggleMode =>
      entryMode.value == TimePickerEntryMode.dial || entryMode.value == TimePickerEntryMode.input;

  Listenable get listenable => Listenable.merge([selectedTime, entryMode, hourMinuteMode, hasError]);

  // --- Cadran -------------------------------------------------------------

  void setHourMinuteMode(_HourMinuteMode mode) => hourMinuteMode.value = mode;

  void setPeriod(DayPeriod period) {
    final TimeOfDay t = selectedTime.value;
    if (t.period == period) return;
    selectedTime.value = t.replacing(hour: (t.hour + 12) % 24);
  }

  /// Met à jour l'heure ou les minutes depuis une position sur le cadran.
  void updateFromDial(Offset position, {bool round = false}) {
    final double half = _kDialSize / 2;
    final double dx = position.dx - half;
    final double dy = position.dy - half;
    double angle = math.atan2(dx, -dy); // 0 = haut, sens horaire
    if (angle < 0) angle += 2 * math.pi;
    final double fraction = angle / (2 * math.pi);
    final double distance = math.sqrt(dx * dx + dy * dy);

    final TimeOfDay t = selectedTime.value;
    if (hourMinuteMode.value == _HourMinuteMode.hour) {
      final int h12 = (fraction * 12).round() % 12;
      int hour;
      if (is24) {
        final double labelR = half - _kDialPadding;
        final double innerR = labelR - _kInnerRingOffset;
        final bool inner = distance < (labelR + innerR) / 2;
        hour = h12 + (inner ? 12 : 0);
      } else {
        hour = h12 + t.periodOffset;
      }
      selectedTime.value = t.replacing(hour: hour);
    } else {
      int minute = (fraction * 60).round() % 60;
      if (round) {
        minute = ((minute + 2) ~/ 5 * 5) % 60;
      }
      selectedTime.value = t.replacing(minute: minute);
    }
  }

  /// Fin d'un geste : après le choix de l'heure, on passe aux minutes.
  void finishDialGesture() {
    if (hourMinuteMode.value == _HourMinuteMode.hour) {
      hourMinuteMode.value = _HourMinuteMode.minute;
    }
  }

  // --- Saisie -------------------------------------------------------------

  void ensureTextsInitialized(MaterialLocalizations l) {
    if (_textsInitialized) return;
    _textsInitialized = true;
    if (!emptyInitialInput) _syncTextsFromTime(l);
  }

  void _syncTextsFromTime(MaterialLocalizations l) {
    final TimeOfDay t = selectedTime.value;
    hourController.text = l.formatHour(t, alwaysUse24HourFormat: is24);
    minuteController.text = l.formatMinute(t);
  }

  int? parseHour(String text) {
    final int? h = int.tryParse(text);
    if (h == null) return null;
    if (is24) {
      return (h >= 0 && h < 24) ? h : null;
    }
    if (h > 0 && h < 13) {
      final DayPeriod period = selectedTime.value.period;
      if ((period == DayPeriod.pm && h != 12) || (period == DayPeriod.am && h == 12)) {
        return (h + 12) % 24;
      }
      return h;
    }
    return null;
  }

  int? parseMinute(String text) {
    final int? m = int.tryParse(text);
    return (m != null && m >= 0 && m < 60) ? m : null;
  }

  void onHourTextChanged(String text) {
    hasError.value = false;
    if (text.length == 2 && parseHour(text) != null) {
      minuteFocus.requestFocus();
    }
  }

  void onMinuteTextChanged(String text) {
    hasError.value = false;
  }

  void toggleEntryMode(MaterialLocalizations l) {
    switch (entryMode.value) {
      case TimePickerEntryMode.dial:
        if (!(emptyInitialInput && !_textsInitializedOnce)) {
          _syncTextsFromTime(l);
        }
        _textsInitializedOnce = true;
        hasError.value = false;
        entryMode.value = TimePickerEntryMode.input;
        break;
      case TimePickerEntryMode.input:
        final int? h = parseHour(hourController.text);
        final int? m = parseMinute(minuteController.text);
        selectedTime.value = selectedTime.value.replacing(
          hour: h ?? selectedTime.value.hour,
          minute: m ?? selectedTime.value.minute,
        );
        hasError.value = false;
        hourMinuteMode.value = _HourMinuteMode.hour;
        entryMode.value = TimePickerEntryMode.dial;
        break;
      case TimePickerEntryMode.dialOnly:
      case TimePickerEntryMode.inputOnly:
        return;
    }
    onEntryModeChanged?.call(entryMode.value);
  }

  bool _textsInitializedOnce = false;

  /// Retourne l'heure finale, ou `null` si la saisie est invalide.
  TimeOfDay? submit() {
    if (isInputMode) {
      final int? h = parseHour(hourController.text);
      final int? m = parseMinute(minuteController.text);
      if (h == null || m == null) {
        hasError.value = true;
        return null;
      }
      selectedTime.value = TimeOfDay(hour: h, minute: m);
    }
    return selectedTime.value;
  }

  void dispose() {
    selectedTime.dispose();
    entryMode.dispose();
    hourMinuteMode.dispose();
    hasError.dispose();
    hourController.dispose();
    minuteController.dispose();
    hourFocus.dispose();
    minuteFocus.dispose();
  }
}

// ---------------------------------------------------------------------------
// Contenu du dialogue
// ---------------------------------------------------------------------------

class _AppTimePickerContent extends StatelessWidget {
  const _AppTimePickerContent({
    required this.controller,
    required this.helpText,
    required this.hourLabelText,
    required this.minuteLabelText,
    required this.errorInvalidText,
  });

  final _AppTimePickerController controller;
  final String? helpText;
  final String? hourLabelText;
  final String? minuteLabelText;
  final String? errorInvalidText;

  @override
  Widget build(BuildContext context) {
    final MaterialLocalizations l = MaterialLocalizations.of(context);
    controller.ensureTextsInitialized(l);

    return ListenableBuilder(
      listenable: controller.listenable,
      builder: (context, _) {
        final bool input = controller.isInputMode;
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(context, l, input),
              const SizedBox(height: AppSpacing.s10),
              _buildTimeRow(context, l, input),
              if (input) _buildInputFooter(context, l),
              if (!input) ...[
                const SizedBox(height: AppSpacing.s20),
                Center(child: _AppDial(controller: controller)),
                const SizedBox(height: AppSpacing.s10),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, MaterialLocalizations l, bool input) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String text = helpText ?? (input ? l.timePickerInputHelpText : l.timePickerDialHelpText);

    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
            ),
          ),
        ),
        if (controller.canToggleMode)
          IconButton(
            tooltip: input ? l.dialModeButtonLabel : l.inputTimeModeButtonLabel,
            icon: Icon(input ? JwIcons.clock : JwIcons.caption),
            onPressed: () => controller.toggleEntryMode(l),
          ),
      ],
    );
  }

  Widget _buildTimeRow(BuildContext context, MaterialLocalizations l, bool input) {
    final TimeOfDay time = controller.selectedTime.value;
    final double boxHeight = input ? 72 : 80;

    final Widget hour = input
        ? _AppTimeTextField(
            controller: controller.hourController,
            focusNode: controller.hourFocus,
            height: boxHeight,
            autofocus: true,
            hasError: controller.hasError.value,
            hint: l.formatHour(time, alwaysUse24HourFormat: controller.is24),
            action: TextInputAction.next,
            onChanged: controller.onHourTextChanged,
          )
        : _AppTimeBox(
            text: l.formatHour(time, alwaysUse24HourFormat: controller.is24),
            height: boxHeight,
            selected: controller.hourMinuteMode.value == _HourMinuteMode.hour,
            onTap: () => controller.setHourMinuteMode(_HourMinuteMode.hour),
          );

    final Widget minute = input
        ? _AppTimeTextField(
            controller: controller.minuteController,
            focusNode: controller.minuteFocus,
            height: boxHeight,
            autofocus: false,
            hasError: controller.hasError.value,
            hint: l.formatMinute(time),
            action: TextInputAction.done,
            onChanged: controller.onMinuteTextChanged,
            onSubmitted: (_) => controller.submit(),
          )
        : _AppTimeBox(
            text: l.formatMinute(time),
            height: boxHeight,
            selected: controller.hourMinuteMode.value == _HourMinuteMode.minute,
            onTap: () => controller.setHourMinuteMode(_HourMinuteMode.minute),
          );

    final Widget hourColumn = input
        ? _withLabel(context, hour, hourLabelText ?? l.timePickerHourLabel)
        : hour;
    final Widget minuteColumn = input
        ? _withLabel(context, minute, minuteLabelText ?? l.timePickerMinuteLabel)
        : minute;

    final Widget? period = controller.is24
        ? null
        : _AppDayPeriodControl(
            time: time,
            height: boxHeight,
            amLabel: l.anteMeridiemAbbreviation,
            pmLabel: l.postMeridiemAbbreviation,
            onChanged: controller.setPeriod,
          );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (period != null && controller.periodFirst) ...[period, const SizedBox(width: 12)],
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            // Heures/minutes ne changent pas de place en RTL
            textDirection: TextDirection.ltr,
            children: [
              Expanded(child: hourColumn),
              SizedBox(
                width: controller.separator == 'h' ? 28 : 18,
                height: boxHeight,
                child: Center(
                  child: Text(
                    controller.separator,
                    style: TextStyle(
                      fontSize: 44,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.white
                          : AppColors.black,
                    ),
                  ),
                ),
              ),
              Expanded(child: minuteColumn),
            ],
          ),
        ),
        if (period != null && !controller.periodFirst) ...[const SizedBox(width: 12), period],
      ],
    );
  }

  Widget _withLabel(BuildContext context, Widget field, String label) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        field,
        const SizedBox(height: AppSpacing.s5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
          ),
        ),
      ],
    );
  }

  Widget _buildInputFooter(BuildContext context, MaterialLocalizations l) {
    if (!controller.hasError.value) {
      return const SizedBox(height: AppSpacing.s10);
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s5, bottom: AppSpacing.s5),
      child: Text(
        errorInvalidText ?? l.invalidTimeLabel,
        style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 14),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Boîtes heure / minute, champs de saisie, AM/PM
// ---------------------------------------------------------------------------

class _AppTimeBox extends StatelessWidget {
  const _AppTimeBox({
    required this.text,
    required this.height,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final double height;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = Theme.of(context).primaryColor;

    return SizedBox(
      height: height,
      child: Material(
        color: selected
            ? primary
            : (isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.08)),
        borderRadius: BorderRadius.circular(AppRadius.r4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              text,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 48,
                color: selected
                    ? AppColors.black
                    : (isDark ? AppColors.white : AppColors.black),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppTimeTextField extends StatelessWidget {
  const _AppTimeTextField({
    required this.controller,
    required this.focusNode,
    required this.height,
    required this.autofocus,
    required this.hasError,
    required this.hint,
    required this.action,
    required this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final double height;
  final bool autofocus;
  final bool hasError;
  final String hint;
  final TextInputAction action;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = Theme.of(context).primaryColor;
    final Color error = Theme.of(context).colorScheme.error;
    final Color textColor = isDark ? AppColors.white : AppColors.black;

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.r4),
          borderSide: BorderSide(color: color, width: width),
        );

    return SizedBox(
      height: height,
      child: MediaQuery.withNoTextScaling(
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          expands: true,
          maxLines: null,
          textAlign: TextAlign.center,
          textInputAction: action,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          style: TextStyle(fontSize: 44, color: textColor),
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            contentPadding: EdgeInsets.zero,
            filled: true,
            fillColor: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.08),
            hintText: hint,
            hintStyle: TextStyle(fontSize: 44, color: textColor.withValues(alpha: 0.36)),
            enabledBorder: hasError ? border(error, 2) : border(Colors.transparent, 0),
            focusedBorder: border(hasError ? error : primary, 2),
          ),
        ),
      ),
    );
  }
}

class _AppDayPeriodControl extends StatelessWidget {
  const _AppDayPeriodControl({
    required this.time,
    required this.height,
    required this.amLabel,
    required this.pmLabel,
    required this.onChanged,
  });

  final TimeOfDay time;
  final double height;
  final String amLabel;
  final String pmLabel;
  final ValueChanged<DayPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = Theme.of(context).primaryColor;
    final Color border = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    Widget button(String label, DayPeriod period, BorderRadius radius) {
      final bool selected = time.period == period;
      return Expanded(
        child: Material(
          color: selected ? primary : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onChanged(period),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.black
                      : (isDark ? AppColors.white : AppColors.black),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 52,
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: border.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(AppRadius.r4),
      ),
      child: Column(
        children: [
          button(amLabel, DayPeriod.am,
              BorderRadius.vertical(top: Radius.circular(AppRadius.r4))),
          Divider(height: 1, color: border.withValues(alpha: 0.6)),
          button(pmLabel, DayPeriod.pm,
              BorderRadius.vertical(bottom: Radius.circular(AppRadius.r4))),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cadran
// ---------------------------------------------------------------------------

class _AppDial extends StatelessWidget {
  const _AppDial({required this.controller});

  final _AppTimePickerController controller;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox.square(
      dimension: _kDialSize,
      child: GestureDetector(
        onPanStart: (d) => controller.updateFromDial(d.localPosition),
        onPanUpdate: (d) => controller.updateFromDial(d.localPosition),
        onPanEnd: (_) => controller.finishDialGesture(),
        onTapUp: (d) {
          controller.updateFromDial(d.localPosition, round: true);
          controller.finishDialGesture();
        },
        child: CustomPaint(
          painter: _AppDialPainter(
            mode: controller.hourMinuteMode.value,
            time: controller.selectedTime.value,
            is24: controller.is24,
            backgroundColor:
                isDark ? Colors.white.withValues(alpha: 0.10) : Colors.black.withValues(alpha: 0.07),
            handColor: Theme.of(context).primaryColor,
            textColor: isDark ? AppColors.white : AppColors.black,
            selectedTextColor: AppColors.black,
          ),
        ),
      ),
    );
  }
}

class _AppDialPainter extends CustomPainter {
  _AppDialPainter({
    required this.mode,
    required this.time,
    required this.is24,
    required this.backgroundColor,
    required this.handColor,
    required this.textColor,
    required this.selectedTextColor,
  });

  final _HourMinuteMode mode;
  final TimeOfDay time;
  final bool is24;
  final Color backgroundColor;
  final Color handColor;
  final Color textColor;
  final Color selectedTextColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double dialRadius = size.shortestSide / 2;
    final double labelRadius = dialRadius - _kDialPadding;
    final double innerRadius = labelRadius - _kInnerRingOffset;

    Offset at(double angle, double radius) =>
        center + Offset(radius * math.sin(angle), -radius * math.cos(angle));

    canvas.drawCircle(center, dialRadius, Paint()..color = backgroundColor);

    // --- Aiguille -----------------------------------------------------------
    final double handAngle;
    final double handRadius;
    if (mode == _HourMinuteMode.hour) {
      handAngle = (time.hour % 12) / 12 * 2 * math.pi;
      handRadius = (is24 && time.hour >= 12) ? innerRadius : labelRadius;
    } else {
      handAngle = time.minute / 60 * 2 * math.pi;
      handRadius = labelRadius;
    }
    final Offset handEnd = at(handAngle, handRadius);
    final Paint handPaint = Paint()
      ..color = handColor
      ..strokeWidth = 2;
    canvas.drawLine(center, handEnd, handPaint);
    canvas.drawCircle(center, 4, handPaint);
    canvas.drawCircle(handEnd, _kDotRadius, handPaint..style = PaintingStyle.fill);

    // Petit point au centre de la pastille quand la minute n'est pas sur un chiffre
    if (mode == _HourMinuteMode.minute && time.minute % 5 != 0) {
      canvas.drawCircle(handEnd, 2, Paint()..color = selectedTextColor);
    }

    // --- Chiffres -----------------------------------------------------------
    void drawLabel(String text, Offset position, bool selected) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontSize: 16,
            color: selected ? selectedTextColor : textColor,
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      tp.paint(canvas, position - Offset(tp.width / 2, tp.height / 2));
    }

    for (int i = 0; i < 12; i++) {
      final double angle = i / 12 * 2 * math.pi;

      if (mode == _HourMinuteMode.hour) {
        if (is24) {
          // Anneau extérieur : 00..11, anneau intérieur : 12..23
          drawLabel(i == 0 ? '00' : '$i', at(angle, labelRadius), time.hour == i);
          drawLabel('${12 + i}', at(angle, innerRadius), time.hour == 12 + i);
        } else {
          drawLabel(i == 0 ? '12' : '$i', at(angle, labelRadius), time.hourOfPeriod == i);
        }
      } else {
        final int minute = i * 5;
        drawLabel(minute.toString().padLeft(2, '0'), at(angle, labelRadius), time.minute == minute);
      }
    }
  }

  @override
  bool shouldRepaint(_AppDialPainter old) =>
      old.mode != mode ||
      old.time != time ||
      old.is24 != is24 ||
      old.backgroundColor != backgroundColor ||
      old.handColor != handColor ||
      old.textColor != textColor;
}
