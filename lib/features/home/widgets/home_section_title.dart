import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';

import 'package:everary/features/home/widgets/home_section_title.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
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
    final Color iconColor = Theme.of(context).secondaryHeaderColor;

    if (!EverarySettings().isNewDesign) {
      return Row(
        children: [
          Text(text, style: context.appStyles.labelTitle),
          const SizedBox(width: kSpacingTitle),
          Icon(JwIcons.chevron_right, color: iconColor, size: 24),
        ],
      );
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Widget title = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.appStyles.labelTitle.copyWith(fontSize: 20),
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

/// En-têtes des autres onglets : mêmes titres que l'accueil avec le nouveau design.
TextStyle tabSectionTitleStyle(BuildContext context) => EverarySettings().isNewDesign
    ? context.appStyles.labelTitle.copyWith(fontSize: 20)
    : TextStyle(color: Theme.of(context).primaryColor, fontSize: 23, fontWeight: FontWeight.bold);

Color tabSectionChevronColor(BuildContext context) =>
    EverarySettings().isNewDesign ? Theme.of(context).secondaryHeaderColor : Theme.of(context).primaryColor;
