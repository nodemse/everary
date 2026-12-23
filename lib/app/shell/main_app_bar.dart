import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final String? subTitle;
  final Widget? subTitleWidget;
  final List<IconTextButton>? actions;
  final Widget? desktopSearchWidget;
  final Function()? handleBackPress;
  final bool? canPop;
  final Color? iconsColor;
  final Color? backgroundColor;
  final PreferredSizeWidget? bottom;

  /// Si non null : un chevron vers le bas est affiché à côté du titre et un appui sur le titre appelle cette fonction
  /// (sélecteur de semaine / de chapitre et verset).
  final VoidCallback? onTitleTap;

  /// Si non null : peint en cette couleur tous les pixels du bouton retour, du titre et des
  /// actions (ColorFilter srcIn). Le champ de recherche desktop n'est jamais teinté.
  final Color? foregroundTint;

  const MainAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.subTitle,
    this.subTitleWidget,
    this.handleBackPress,
    this.actions,
    this.canPop,
    this.iconsColor,
    this.backgroundColor,
    this.desktopSearchWidget,
    this.bottom,
    this.foregroundTint,
    this.onTitleTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool canPopState =
        (canPop ?? Navigator.of(context).canPop()) || handleBackPress != null;
    final bool isDark = theme.brightness == Brightness.dark;

    final textStyleTitle = context.appStyles.appBarTitle;
    final textStyleSubtitle = context.appStyles.appBarSubTitle;

    // Couleur de fond avec repli explicite : on ne laisse jamais `null`,
    // sinon Material 3 applique colorScheme.surface (blanc en thème clair).
    final Color bgColor = backgroundColor ??
        EveraryThemes.colorsFor(theme.brightness).bar ??
        (isDesktop()
            ? (isDark ? AppColors.grey121212 : AppColors.greyF1F1F1)
            : (theme.appBarTheme.backgroundColor ??
                theme.scaffoldBackgroundColor));

    Widget tint(Widget w) => foregroundTint == null
        ? w
        : ColorFiltered(
            colorFilter: ColorFilter.mode(foregroundTint!, BlendMode.srcIn),
            child: w,
          );

    final bool noActions = actions == null || actions!.isEmpty;
    final bool hasSub = subTitle != null || subTitleWidget != null;
    final Widget? titleW;
    if (titleWidget != null) {
      titleW = tint(Padding(
        padding: const EdgeInsets.only(right: AppSpacing.s8),
        child: titleWidget,
      ));
    } else if (title != null && title!.isEmpty && hasSub) {
      titleW = tint(subTitleWidget ?? Text(subTitle!, style: textStyleSubtitle));
    } else if (hasSub) {
      titleW = tint(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title ?? '', style: textStyleTitle),
          subTitleWidget ?? Text(subTitle!, style: textStyleSubtitle),
        ],
      ));
    } else if (desktopSearchWidget != null && noActions) {
      titleW = desktopSearchWidget; // jamais teinté
    } else {
      titleW = tint(Text(title ?? '', style: textStyleTitle));
    }

    // Titre cliquable avec chevron (sélecteur) : seulement pour un titre texte (pas de widget de titre / de recherche desktop)
    final Widget? titleShown = (onTitleTap != null && titleW != null && titleWidget == null && desktopSearchWidget == null)
        ? InkWell(
            onTap: onTitleTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: titleW),
                const SizedBox(width: AppSpacing.s4),
                tint(Icon(JwIcons.chevron_down, size: 18, color: iconsColor ?? theme.iconTheme.color)),
              ],
            ),
          )
        : titleW;

    return AppBar(
      toolbarHeight: AppDimensions.getAppBarHeight(),
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      centerTitle: desktopSearchWidget != null &&
          (actions == null || actions!.isEmpty),
      // Nouveau design : fine séparation sous la barre, sur mobile comme sur desktop.
      shape: (isDesktop() || EverarySettings().isNewDesign) && iconsColor == null
          ? Border(
              bottom: BorderSide(
                color: EverarySettings().isNewDesign
                    ? (isDark ? const Color(0xFF3C3C3C) : const Color(0xFFD8D8D8))
                    : (isDark ? AppColors.grey333333 : AppColors.greyC0C0C0),
                width: 1,
              ),
            )
          : null,
      scrolledUnderElevation: 0,
      actionsPadding:
          const EdgeInsets.only(left: AppSpacing.s10, right: AppSpacing.s5),
      leading: canPopState
          ? tint(IconButton(
              icon: Icon(
                JwIcons.chevron_left,
                color: iconsColor ?? theme.iconTheme.color,
              ),
              onPressed: () {
                handleBackPress?.call() ??
                    GlobalKeyService.mainPageKey.currentState
                        ?.handleBack(context);
              },
            ))
          : null,
      title: titleShown,
      titleSpacing: canPopState ? 0.0 : null,
      actions: [
        // La recherche desktop se place AVANT les boutons
        if (desktopSearchWidget != null &&
            (actions != null && actions!.isNotEmpty))
          desktopSearchWidget!,
        if (actions != null)
          tint(ResponsiveAppBarActions(
            allActions: actions!,
            canPop: canPopState,
            iconsColor: iconsColor,
            withSearchBar: desktopSearchWidget != null,
          )),
      ],
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
        (isDesktop() ? kNavigationBarWidth : kToolbarHeight) +
            (bottom?.preferredSize.height ?? 0.0),
      );
}