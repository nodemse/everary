import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/shared/widgets/app_switch.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class ResponsiveAppBarActions extends StatelessWidget {
  final List<IconTextButton> allActions;
  final bool canPop;
  final Color? iconsColor;
  final bool withSearchBar;

  const ResponsiveAppBarActions({
    super.key,
    required this.allActions,
    this.canPop = true,
    this.iconsColor,
    this.withSearchBar = false,
  });

  Icon _cloneIconWithColor(Icon icon, Color? color) {
    return Icon(
      icon.icon,
      size: icon.size,
      color: color,
      semanticLabel: icon.semanticLabel,
      textDirection: icon.textDirection,
      key: icon.key,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    int baseVisibleCount = canPop ? 2 : 3;
    if (withSearchBar) {
      baseVisibleCount = canPop ? 1 : 2;
      if (screenWidth > 950) {
        baseVisibleCount = canPop ? 5 : 6;
      } else if (screenWidth > 900) {
        baseVisibleCount = canPop ? 4 : 5;
      } else if (screenWidth > 850) {
        baseVisibleCount = canPop ? 3 : 4;
      } else if (screenWidth > 800) {
        baseVisibleCount = canPop ? 2 : 3;
      }
    } else {
      if (screenWidth > 800) {
        baseVisibleCount = canPop ? 5 : 6;
      }
      if (screenWidth > 750) {
        baseVisibleCount = canPop ? 4 : 5;
      } else if (screenWidth > 650) {
        baseVisibleCount = canPop ? 3 : 4;
      } else if (screenWidth > 600) {
        baseVisibleCount = canPop ? 2 : 3;
      }
    }

    // Les actions « inMenu » restent dans le menu ⋯, quelle que soit la largeur
    final barActions = allActions.where((a) => !a.inMenu).toList();
    final finalVisibleCount = baseVisibleCount.clamp(0, barActions.length);

    if (finalVisibleCount >= allActions.length) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: allActions
            .map((action) => Builder(
                  builder: (anchorContext) => IconButton(
                    onPressed: () => action.onPressed?.call(anchorContext),
                    icon: _cloneIconWithColor(action.icon, iconsColor),
                    visualDensity: VisualDensity.compact,
                  ),
                ))
            .toList(),
      );
    }

    final visibleIcons = barActions.take(finalVisibleCount).toList();
    final menuItems = [
      ...barActions.take(finalVisibleCount).where((a) => a.alsoInMenu),
      ...barActions.skip(finalVisibleCount),
      ...allActions.where((a) => a.inMenu),
    ];

    // Tri stable : [IconTextButton.menuOrder], puis l'ordre de la page
    final indexed = menuItems.indexed.toList()
      ..sort((a, b) => a.$2.menuOrder != b.$2.menuOrder ? a.$2.menuOrder.compareTo(b.$2.menuOrder) : a.$1.compareTo(b.$1));
    final sortedItems = [for (final entry in indexed) entry.$2];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...visibleIcons.map((action) => Builder(
              builder: (anchorContext) => IconButton(
                onPressed: () => action.onPressed?.call(anchorContext),
                visualDensity: VisualDensity.compact,
                icon: _cloneIconWithColor(action.icon, iconsColor),
              ),
            )),
        if (menuItems.isNotEmpty)
          RepaintBoundary(
            child: PopupMenuButton<IconTextButton>(
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              useRootNavigator: true,
              popUpAnimationStyle: AnimationStyle(
                  curve: Curves.easeInExpo,
                  duration: const Duration(milliseconds: 200)),
              icon: Icon(JwIcons.three_dots_horizontal, color: iconsColor),
              onOpened: () => GlobalKeyService.mainPageKey.currentState
                  ?.togglePopMenuOpen(true),
              onCanceled: () => GlobalKeyService.mainPageKey.currentState
                  ?.togglePopMenuOpen(false),
              itemBuilder: (menuContext) => sortedItems.expand<PopupMenuEntry<IconTextButton>>((action) {
                bool switchValue = action.isSwitch ?? false;

                return [
                if (action.dividerBefore && action != sortedItems.first) const PopupMenuDivider(height: 9),
                AppPopupMenuItem<IconTextButton>(
                  padding: EdgeInsets.zero,
                  // On garde un onTap nul sur le AppPopupMenuItem pour contrôler la fermeture nous-mêmes
                  child: StatefulBuilder(
                    builder: (itemContext, setMenuState) {
                      final isDark = Theme.of(itemContext).brightness == Brightness.dark;
                      return ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                        iconColor: isDark ? Colors.white : Colors.black87,
                        textColor: isDark ? Colors.white : Colors.black87,
                        leading: _cloneIconWithColor(
                            action.icon, isDark ? Colors.white : Colors.black87),
                        title: Text(action.text ?? ''),
                        trailing: action.onSwitchChange != null &&
                                action.isSwitch != null
                            ? AppSwitch(
                                value: switchValue,
                                onChanged: (newValue) {
                                  setMenuState(() {
                                    switchValue = newValue;
                                  });
                                  action.onSwitchChange?.call(newValue);
                                },
                              )
                            : null,
                        onTap: () {
                          // Ferme le menu seulement lors du clic sur le ListTile
                          GlobalKeyService.mainPageKey.currentState
                              ?.togglePopMenuOpen(false);
                          Navigator.of(itemContext).pop();
                          action.onPressed?.call(itemContext);
                        },
                      );
                    },
                  ),
                ),
                ];
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class IconTextButton {
  final String? text;
  final Icon icon;
  final void Function(BuildContext context)? onPressed;
  final bool? isSwitch;
  final ValueChanged<bool>? onSwitchChange;

  /// Toujours rangée dans le menu ⋯.
  final bool inMenu;

  /// Dans la barre, et répétée dans le menu ⋯ (comme JW Library).
  final bool alsoInMenu;

  /// Trait de séparation au-dessus de l'entrée dans le menu ⋯.
  final bool dividerBefore;

  /// Rang dans le menu ⋯ (les égalités gardent l'ordre de la page).
  final int menuOrder;

  /// « Nouvelle fenêtre » : une seconde instance de l'application (Windows, voir windows/runner/main.cpp).
  static bool get canOpenWindow => !kIsWeb && Platform.isWindows;

  static IconTextButton newWindow({int menuOrder = 100, bool dividerBefore = false}) => IconTextButton(
        inMenu: true,
        menuOrder: menuOrder,
        dividerBefore: dividerBefore,
        text: 'Nouvelle fenêtre',
        icon: const Icon(JwIcons.square_arrow_up_right),
        onPressed: (_) => Process.start(Platform.resolvedExecutable, const ['--new-window'], mode: ProcessStartMode.detached),
      );

  const IconTextButton({
    this.dividerBefore = false,
    this.menuOrder = 100,
    this.inMenu = false,
    this.alsoInMenu = false,
    this.text,
    required this.icon,
    this.onPressed,
    this.isSwitch,
    this.onSwitchChange,
  });
}

/// Ouvre un petit dialog listant [actions] (boutons ou interrupteurs).
/// Sert de « sous-menu » pour ranger plusieurs réglages sous une seule entrée.
Future<void> showSubActionsDialog(BuildContext context, String title, List<IconTextButton> actions) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final primary = Theme.of(dialogContext).primaryColor;
      // Valeurs courantes des interrupteurs (l'IconTextButton est immuable).
      final values = <int, bool>{for (var i = 0; i < actions.length; i++) i: actions[i].isSwitch ?? false};
      return StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(title),
          contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(actions.length, (i) {
                final a = actions[i];
                final hasSwitch = a.onSwitchChange != null && a.isSwitch != null;
                return ListTile(
                  dense: true,
                  leading: Icon(a.icon.icon, color: primary),
                  title: Text(a.text ?? ''),
                  trailing: hasSwitch
                      ? AppSwitch(
                          value: values[i] ?? false,
                          onChanged: (v) {
                            values[i] = v;
                            a.onSwitchChange?.call(v);
                            setState(() {});
                          },
                        )
                      : null,
                  onTap: hasSwitch
                      ? null
                      : () {
                          Navigator.of(dialogContext).pop();
                          a.onPressed?.call(dialogContext);
                        },
                );
              }),
            ),
          ),
        ),
      );
    },
  );
}
