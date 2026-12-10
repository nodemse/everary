import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';

/// Champ de recherche en haut des dialogues de langues.
/// Mobile : loupe + champ simple (sans ouverture auto du clavier).
/// Desktop : champ au style Fluent, comme les autres champs de recherche.
class DialogSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool autofocus;
  final bool useHorizontalPadding;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  const DialogSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    this.autofocus = false,
    this.useHorizontalPadding = true,
    this.onChanged,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mobile = isMobile();

    // Si on est sur mobile et qu'un focusNode est passé par le parent,
    // on empêche l'ouverture automatique du clavier si le parent appelle requestFocus().
    if (mobile && focusNode != null) {
      focusNode!.canRequestFocus = false;
    }

    if (isDesktop()) {
      final c = FluentColors.of(context);
      final accent = theme.primaryColor;

      FluentInputBorder border(Color bottom, double width) => FluentInputBorder(
            borderSide: BorderSide(color: c.stroke),
            bottomColor: bottom,
            bottomWidth: width,
          );

      final double windowsHorizontalPadding = useHorizontalPadding ? 16 : 0;

      return Padding(
        padding: EdgeInsets.fromLTRB(windowsHorizontalPadding, 4, windowsHorizontalPadding, 6),
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: onChanged,
          style: TextStyle(fontSize: 14, color: c.text),
          cursorColor: accent,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(color: c.textSecondary, fontSize: 14),
            isDense: true,
            filled: true,
            fillColor: c.controlFill,
            hoverColor: c.controlFillHover,
            focusColor: c.focusFill,
            contentPadding: const EdgeInsets.only(left: 12, right: 0, top: 7, bottom: 7),
            border: border(c.strokeStrong, 1),
            enabledBorder: border(c.strokeStrong, 1),
            focusedBorder: border(accent, 2),
            suffixIconConstraints: const BoxConstraints(minHeight: 30, maxHeight: 30),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value.text.isNotEmpty)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                      padding: EdgeInsets.zero,
                      icon: Icon(JwIcons.x, size: 12, color: c.textSecondary),
                      onPressed: () {
                        controller.clear();
                        onChanged?.call('');
                      },
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8, left: 4),
                    child: Icon(JwIcons.magnifying_glass, size: 12, color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final double horizontalPadding = useHorizontalPadding ? AppSpacing.s20 : 0;

    final hintColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: AppSpacing.s8),
      child: Row(
        children: [
          Icon(JwIcons.magnifying_glass, color: hintColor),
          const SizedBox(width: AppSpacing.s16),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: mobile ? false : autofocus,
              // Réautorise le focus uniquement quand l'utilisateur tape explicitement sur le champ
              onTap: () {
                if (mobile && focusNode != null && !focusNode!.canRequestFocus) {
                  focusNode!.canRequestFocus = true;
                  focusNode!.requestFocus();
                }
              },
              autocorrect: false,
              enableSuggestions: false,
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(color: hintColor, fontSize: 16),
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              style: TextStyle(fontSize: 16, color: theme.textTheme.bodyLarge?.color),
            ),
          ),
        ],
      ),
    );
  }
}