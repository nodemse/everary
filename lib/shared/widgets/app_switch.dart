// lib/shared/widgets/app_switch.dart
//
// Interrupteur : Switch Material sur mobile (inchangé), interrupteur Fluent
// (40 x 20, comme Windows 11) sur desktop. Remplace simplement `Switch(` par `AppSwitch(`.

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';

class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;
  final Color? activeTrackColor;
  final Color? inactiveThumbColor;
  final Color? inactiveTrackColor;

  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.activeTrackColor,
    this.inactiveThumbColor,
    this.inactiveTrackColor,
  });

  @override
  Widget build(BuildContext context) {
    if (isDesktop()) {
      return FluentSwitch(
        value: value,
        onChanged: onChanged,
        activeColor: activeColor ?? activeTrackColor,
        inactiveThumbColor: inactiveThumbColor,
        inactiveTrackColor: inactiveTrackColor,
      );
    }
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: activeColor,
      activeTrackColor: activeTrackColor,
      inactiveThumbColor: inactiveThumbColor,
      inactiveTrackColor: inactiveTrackColor,
    );
  }
}

class FluentSwitch extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;
  final Color? inactiveThumbColor;
  final Color? inactiveTrackColor;

  const FluentSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveThumbColor,
    this.inactiveTrackColor,
  });

  @override
  State<FluentSwitch> createState() => _FluentSwitchState();
}

class _FluentSwitchState extends State<FluentSwitch> {
  bool _hover = false;
  bool _pressed = false;
  bool _focus = false;

  bool get _enabled => widget.onChanged != null;

  void _toggle() {
    if (_enabled) widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final FluentColors c = FluentColors.of(context);
    final Color accent = widget.activeColor ?? Theme.of(context).primaryColor;
    final Color onAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark ? Colors.white : Colors.black;
    final bool on = widget.value;
    final bool enabled = _enabled;

    final Color trackColor = on ? (enabled ? accent : c.textDisabled) : (widget.inactiveTrackColor ?? Colors.transparent);
    final Color borderColor = on ? trackColor : (enabled ? c.strokeStrong : c.textDisabled);
    final Color thumbColor = on ? (enabled ? onAccent : c.controlFillDisabled) : (enabled ? (widget.inactiveThumbColor ?? c.textSecondary) : c.textDisabled);

    // Pouce Fluent : 12px au repos, 14px au survol, étiré (17x14) à l'appui.
    final double thumbW = enabled && _pressed ? 17 : (enabled && _hover ? 14 : 12);
    final double thumbH = enabled && (_pressed || _hover) ? 14 : 12;

    return Semantics(
      toggled: on,
      enabled: enabled,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hover = v),
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
            _toggle();
            return null;
          }),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _focus ? c.text : Colors.transparent, width: 1.5),
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 167),
              curve: Curves.easeOutCubic,
              width: 40,
              height: 22,
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 167),
                curve: Curves.easeOutCubic,
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    width: thumbW,
                    height: thumbH,
                    decoration: BoxDecoration(color: thumbColor, borderRadius: BorderRadius.circular(thumbH / 2)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}