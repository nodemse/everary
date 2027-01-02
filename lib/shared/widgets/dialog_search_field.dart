import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

/// Champ de recherche en haut des dialogues (langues, historique, notes...).
/// Style du nouveau design : champ plein à coins de 4 px (fond sombre en thème sombre, blanc avec fine
/// bordure en thème clair), loupe à droite, croix pour effacer quand il y a du texte.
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
    final bool isDark = theme.brightness == Brightness.dark;
    final JwDesignColors c = JwDesignColors.forBrightness(theme.brightness);

    // Sur mobile, le clavier ne s'ouvre pas tout seul : seulement quand on touche le champ.
    final bool mobile = theme.platform == TargetPlatform.android || theme.platform == TargetPlatform.iOS;
    if (mobile && focusNode != null) focusNode!.canRequestFocus = false;

    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(JwDesignRadius.control),
      borderSide: BorderSide(color: isDark ? const Color(0xFF9A9A9A) : c.border),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: useHorizontalPadding ? 20 : 0, vertical: 4),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: mobile ? false : autofocus,
        onTap: () {
          if (mobile && focusNode != null && !focusNode!.canRequestFocus) {
            focusNode!.canRequestFocus = true;
            focusNode!.requestFocus();
          }
        },
        autocorrect: false,
        enableSuggestions: false,
        onChanged: onChanged,
        style: TextStyle(fontSize: 16, color: c.text),
        cursorColor: jwAccentFill(context),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: c.textSubdued, fontSize: 16),
          filled: true,
          fillColor: isDark ? const Color(0xFF121212) : Colors.white,
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          prefixIconConstraints: const BoxConstraints(minHeight: 0, minWidth: 40),
          prefixIcon: Icon(JwIcons.magnifying_glass, size: 20, color: c.textSubdued),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: BorderSide(color: jwAccentFill(context), width: 1.5)),
          suffixIconConstraints: const BoxConstraints(minHeight: 0, minWidth: 0),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value.text.isNotEmpty)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                    padding: EdgeInsets.zero,
                    icon: Icon(JwIcons.x, size: 16, color: c.textSubdued),
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                    },
                  ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
