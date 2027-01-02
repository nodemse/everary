import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';


import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/i18n/i18n.dart';

/// Titre d'une section de l'accueil.
/// Ancien design : « Titre > ». Nouveau design : titre en gras à gauche et « Tout voir > » à droite.
class HomeSectionTitleRow extends StatelessWidget {
  final String text;

  const HomeSectionTitleRow({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final Color iconColor = jwAccentFill(context);

    

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Widget title = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.appStyles.labelTitle.copyWith(fontSize: 19),
    );
    final Widget seeAll = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          i18n().action_see_all,
          style: TextStyle(fontSize: 15, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight),
        ),
        const SizedBox(width: 2),
        Icon(JwIcons.chevron_right, color: iconColor, size: 22),
      ],
    );

    // Selon le parent (Row sans largeur imposée, ex. à côté d'un bouton de langue),
    // « Tout voir » est poussé à droite (largeur bornée) ou collé au titre (non bornée).
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!constraints.hasBoundedWidth) {
            return Row(mainAxisSize: MainAxisSize.min, children: [title, const SizedBox(width: 8), seeAll]);
          }
          return Row(children: [Expanded(child: title), seeAll]);
        },
      ),
    );
  }
}

/// En-tête de section d'Étude individuelle : titre, actions, « Tout voir > ».
class TabSectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;
  final List<Widget> actions;

  const TabSectionHeader({super.key, required this.title, required this.onSeeAll, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tabSectionTitleStyle(context))),
          ...actions,
          const SizedBox(width: 12),
          TextButton.icon(
            onPressed: onSeeAll,
            iconAlignment: IconAlignment.end,
            icon: Icon(JwIcons.chevron_right, color: jwAccentFill(context), size: 22),
            label: Text(i18n().action_see_all, style: TextStyle(fontSize: 16, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight)),
          ),
        ],
      ),
    );
  }
}

/// Section vide : le message centré et le bouton bleu qui crée le premier élément.
class EmptySection extends StatelessWidget {
  final String message;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const EmptySection({super.key, required this.message, required this.label, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: subduedColor(context))),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: jwAccentFill(context),
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            icon: Icon(icon, size: 20),
            label: Text(label, style: const TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

/// En-têtes des autres onglets : mêmes titres que l'accueil avec le nouveau design.
TextStyle tabSectionTitleStyle(BuildContext context) => context.appStyles.labelTitle.copyWith(fontSize: 19);

Color tabSectionChevronColor(BuildContext context) => jwAccentFill(context);
