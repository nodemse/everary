// lib/shared/widgets/app_popup_menu_item.dart
//
// Item de PopupMenu "icône + texte".
//  - Mobile : exactement l'ancien rendu (PopupMenuItem + ListTile).
//  - Desktop : item compact Fluent (32px), survol arrondi inséré dans le menu.
//
// Usage : remplace
//   PopupMenuItem(onTap: ..., child: ListTile(leading: Icon(x), title: Text('..'), contentPadding: EdgeInsets.zero))
// par
//   appPopupMenuItem<String>(icon: x, title: '..', onTap: ...)

import 'package:everary/core/ui/app_dimens.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';

PopupMenuEntry<T> appPopupMenuItem<T>({
  Key? key,
  IconData? icon,
  Color? iconColor,
  required String title,
  VoidCallback? onTap,
  T? value,
  bool enabled = true,
}) {
  if (isDesktop()) {
    return FluentPopupMenuItem<T>(
      key: key,
      value: value,
      onTap: onTap,
      enabled: enabled,
      icon: icon,
      iconColor: iconColor,
      title: title,
    );
  }
  // Même mise en page (et même espacement) que les menus des publications et des médias
  return AppPopupMenuItem<T>(
    key: key,
    value: value,
    onTap: onTap,
    enabled: enabled,
    child: Row(
      children: [
        if (icon != null) ...[Icon(icon, color: iconColor), const SizedBox(width: AppSpacing.s8)],
        Flexible(child: Text(title)),
      ],
    ),
  );
}

class FluentPopupMenuItem<T> extends PopupMenuEntry<T> {
  final T? value;
  final VoidCallback? onTap;
  final bool enabled;
  final IconData? icon;
  final Color? iconColor;
  final String title;

  const FluentPopupMenuItem({
    super.key,
    this.value,
    this.onTap,
    this.enabled = true,
    this.icon,
    this.iconColor,
    required this.title,
  });

  @override
  double get height => 32;

  @override
  bool represents(T? value) => value == this.value;

  @override
  State<FluentPopupMenuItem<T>> createState() => _FluentPopupMenuItemState<T>();
}

class _FluentPopupMenuItemState<T> extends State<FluentPopupMenuItem<T>> {
  bool _hovered = false;
  bool _focused = false;

  void _handleTap() {
    widget.onTap?.call();
    Navigator.pop<T>(context, widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final FluentColors c = FluentColors.of(context);
    final Color iconColor = widget.iconColor ?? Theme.of(context).primaryColor;
    final bool highlighted = widget.enabled && (_hovered || _focused);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          // L'InkWell ne dessine RIEN (il ne sert qu'au tap, au survol et au clavier) :
          // le survol est dessiné une seule fois, ci-dessous, sur toute la largeur de l'élément.
          overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          splashFactory: NoSplash.splashFactory,
          borderRadius: BorderRadius.circular(FluentRadius.control),
          onHover: (value) => setState(() => _hovered = value),
          onFocusChange: (value) => setState(() => _focused = value),
          onTap: widget.enabled ? _handleTap : null,
          child: Container(
            // double.infinity : toute la largeur du menu, même si un autre élément est plus large
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 30),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: highlighted ? Theme.of(context).hoverColor : Colors.transparent,
              borderRadius: BorderRadius.circular(FluentRadius.control),
            ),
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 16, color: widget.enabled ? iconColor : c.textDisabled),
                  const SizedBox(width: 12),
                ],
                Flexible(
                  child: Text(
                    widget.title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: widget.enabled ? c.text : c.textDisabled),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Remplaçant direct de `PopupMenuItem` (mêmes paramètres) :
///  - mobile : strictement identique à PopupMenuItem ;
///  - desktop : hauteur 32px, marges réduites, et si l'enfant est un ListTile (icône + texte),
///    il est compacté (icône 16px, texte 14px, hauteur 32px).
class AppPopupMenuItem<T> extends PopupMenuItem<T> {
  AppPopupMenuItem({
    super.key,
    super.value,
    super.onTap,
    super.enabled,
    super.mouseCursor,
    super.textStyle,
    super.labelTextStyle,
    double? height,
    EdgeInsets? padding,
    required Widget? child,
  }) : super(
          height: height ?? (isDesktop() ? 32 : kMinInteractiveDimension),
          padding: padding ?? (isDesktop() ? const EdgeInsets.symmetric(horizontal: 12) : null),
          child: child == null ? null : (isDesktop() ? _compactMenuChild(child) : child),
        );
}

Widget _compactMenuChild(Widget child) {
  return IconTheme.merge(
    data: const IconThemeData(size: 16),
    child: ListTileTheme(
      data: const ListTileThemeData(
        dense: true,
        minTileHeight: 32,
        minVerticalPadding: 0,
        minLeadingWidth: 16,
        horizontalTitleGap: 12,
        contentPadding: EdgeInsets.zero,
        titleTextStyle: TextStyle(fontSize: 14),
      ),
      child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 14), child: child),
    ),
  );
}