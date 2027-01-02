import 'package:everary/i18n/i18n.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';

/// Réglage à montrer (trouvé par la recherche) : sa tuile défile jusqu'à l'écran et clignote.
class SettingsHighlight extends InheritedWidget {
  const SettingsHighlight({super.key, required this.title, required super.child});

  final String? title;

  static Widget wrap(BuildContext context, String title, Widget tile) =>
      context.dependOnInheritedWidgetOfExactType<SettingsHighlight>()?.title == title ? _Flash(child: tile) : tile;

  @override
  bool updateShouldNotify(SettingsHighlight oldWidget) => oldWidget.title != title;
}

class _Flash extends StatefulWidget {
  const _Flash({required this.child});

  final Widget child;

  @override
  State<_Flash> createState() => _FlashState();
}

class _FlashState extends State<_Flash> {
  bool _lit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Scrollable.ensureVisible(context, alignment: 0.4, duration: const Duration(milliseconds: 400));
      if (!mounted) return;
      setState(() => _lit = true);
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) setState(() => _lit = false);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        color: _lit ? Theme.of(context).primaryColor.withValues(alpha: 0.18) : Colors.transparent,
        child: widget.child,
      );
}

/// Titre de section comme JW Library : un filet, puis le titre en gras (en minuscules).
class SettingsSectionHeader extends StatelessWidget {
  final String title;
  final bool divider;

  const SettingsSectionHeader(this.title, {super.key, this.divider = true});

  /// « ÉCRAN ARRIÈRE » → « Écran arrière » (les titres traduits sont en majuscules).
  static String sentenceCase(String title) {
    if (title.length < 2 || title != title.toUpperCase()) return title;
    return (title[0] + title.substring(1).toLowerCase()).replaceAll(RegExp(r'\bjw\b', caseSensitive: false), 'JW');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (divider) const Divider(height: 33),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
          child: Text(sentenceCase(title), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class SettingsTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Renseigné quand le réglage a été changé : un bouton le remet à sa valeur d'origine.
  final VoidCallback? onReset;

  const SettingsTile({
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.onReset,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final textStyleSubtitle = TextStyle(
      fontSize: 14,
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.greyC0C0C0
          : AppColors.grey5B5B5B,
    );

    return SettingsHighlight.wrap(context, title, Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? () {},
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: Row(
            // On force le centrage vertical pour toute la ligne (titre + trailing)
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16)),
                    if (subtitle != null)
                      Text(subtitle!, style: textStyleSubtitle),
                  ],
                ),
              ),
              if (onReset != null) SettingsResetButton(onReset!),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.s8),
                Center(child: trailing!),
              ],
            ],
          ),
        ),
      ),
    ));
  }
}

/// Bouton « Réinitialiser » d'un réglage.
class SettingsResetButton extends StatelessWidget {
  const SettingsResetButton(this.onReset, {super.key});
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: i18n().common_reset,
    visualDensity: VisualDensity.compact,
    icon: const Icon(JwIcons.arrows_circular, size: 18),
    onPressed: onReset,
  );
}

class SettingsColorTile extends StatelessWidget {
  final String title;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onReset;

  const SettingsColorTile({
    required this.title,
    required this.color,
    required this.onTap,
    this.onReset,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SettingsHighlight.wrap(context, title, Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(title, style: const TextStyle(fontSize: 16))),
                  if (onReset != null) SettingsResetButton(onReset!),
                ],
              ),
              const SizedBox(height: AppSpacing.s4),
              ColoredBox(
                color: color,
                child: Container(height: 50),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}
