import 'package:everary/features/settings/personalization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/services/config/settings_service.dart';

/// A [BottomNavigationBar] that adds [onLongPress] support.
///
/// Each tab item wraps its icon in a [GestureDetector] so both short taps
/// and long-presses are forwarded with the correct tab index.
///
/// The active icon also receives a subtle glow effect whose colour matches
/// [selectedItemColor] (or the current [ThemeData.primaryColor]).
///
/// Example:
/// ```dart
/// LongPressBottomNavBar(
///   currentIndex: _tab,
///   onTap: (i) => setState(() => _tab = i),
///   onLongPress: (i) => _showTabMenu(i),
///   items: const [
///     BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
///     BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
///   ],
/// )
/// ```
class LongPressBottomNavBar extends StatelessWidget {
  /// The index of the currently active tab.
  final int currentIndex;

  /// Called when the user taps a tab. Receives the tab index.
  final ValueChanged<int> onTap;

  /// Called when the user long-presses a tab. Receives the tab index.
  ///
  /// If `null`, long-press is simply ignored.
  final ValueChanged<int>? onLongPress;

  /// The navigation items to display.
  final List<BottomNavigationBarItem> items;

  // ── Visual options (mirrors BottomNavigationBar) ──────────────────────────

  final BottomNavigationBarType type;
  final Color? backgroundColor;

  /// Colour used for the active icon and label, and for the glow effect.
  final Color? selectedItemColor;
  final Color? unselectedItemColor;
  final TextStyle? selectedLabelStyle;
  final TextStyle? unselectedLabelStyle;
  final bool showSelectedLabels;
  final bool showUnselectedLabels;
  final double? elevation;

  /// Opacity [0–1] of the glow shadow rendered behind the active icon.
  ///
  /// Defaults to `0.8`. Set to `0` to disable the glow entirely.
  final double glowOpacity;

  /// Blur radius of the glow shadow. Defaults to `15`.
  final double glowBlurRadius;

  const LongPressBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onLongPress,
    required this.items,
    this.type = BottomNavigationBarType.fixed,
    this.backgroundColor,
    this.selectedItemColor,
    this.unselectedItemColor,
    this.selectedLabelStyle,
    this.unselectedLabelStyle,
    this.showSelectedLabels = true,
    this.showUnselectedLabels = true,
    this.elevation,
    this.glowOpacity = 0.8,
    this.glowBlurRadius = 15,
  }) : assert(
          currentIndex >= 0 && currentIndex < items.length,
          'currentIndex must be a valid index into items',
        );

  /// Taille des libellés selon la place laissée à chaque icône : le plus long (« Prédication ») tient en entier.
  double _labelSize(BuildContext context, double width, double preferred) {
    var widest = 0.0;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.0);
    for (final item in items) {
      final painter = TextPainter(
        text: TextSpan(
            text: item.label,
            style: DefaultTextStyle.of(context).style.copyWith(fontSize: preferred, fontWeight: FontWeight.bold)),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    final room = width / items.length - 4;
    return widest <= room || widest == 0 ? preferred : (preferred * room / widest).clamp(7.5, preferred);
  }

  Widget _buildJw(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _jwBar(context, _labelSize(context, box.maxWidth, 11)));

  Widget _jwBar(BuildContext context, double labelSize) {
    // Barre transparente (vidéo / image plein écran) : icônes claires, comme en thème sombre.
    final bool overMedia = backgroundColor != null && backgroundColor!.a == 0;
    final bool isDark = overMedia || Theme.of(context).brightness == Brightness.dark;
    // Par-dessus une image ou une vidéo, les couleurs du thème seraient illisibles : icônes blanches.
    final ThemeColors colors = overMedia ? const ThemeColors() : EveraryThemes.colorsFor(Theme.of(context).brightness);
    final Color active = colors.accent ?? colors.text ?? (isDark ? Colors.white : const Color(0xFF121212));
    final Color inactive = colors.text?.withValues(alpha: 0.7) ?? (isDark ? const Color(0xFFC0C0C0) : const Color(0xFF626262));
    final Color border = isDark ? const Color(0xFF3C3C3C) : const Color(0xFFD8D8D8);
    final Color bg = backgroundColor ?? colors.bar ?? Theme.of(context).scaffoldBackgroundColor;

    // Colonne + trait (et non une bordure de DecoratedBox, qui serait recouverte par la barre).
    return ColoredBox(
      color: bg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Trait de séparation en haut, sauf quand la barre est transparente (vidéo / image).
          if (!overMedia) Divider(height: 1, thickness: 1, color: border),
          BottomNavigationBar(
        currentIndex: currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: bg,
        selectedItemColor: active,
        unselectedItemColor: inactive,
        selectedLabelStyle: TextStyle(fontSize: labelSize, fontWeight: FontWeight.bold),
        unselectedLabelStyle: TextStyle(fontSize: labelSize),
        showSelectedLabels: Personalization.navLabels,
        showUnselectedLabels: Personalization.navLabels,
        elevation: 0,
        landscapeLayout: BottomNavigationBarLandscapeLayout.linear,
        onTap: onTap,
        items: List.generate(items.length, (index) {
          final item = items[index];
          return BottomNavigationBarItem(
            label: item.label,
            tooltip: item.tooltip,
            icon: _Tappable(index: index, onTap: onTap, onLongPress: onLongPress, child: item.icon),
            activeIcon: _Tappable(index: index, onTap: onTap, onLongPress: onLongPress, child: item.activeIcon),
          );
        }),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Nouveau design : séparation fine en haut, libellé actif en gras (sans halo),
    // icônes et libellés neutres (noir/blanc, gris pour les inactifs).
    if (EverarySettings().isNewDesign) return _buildJw(context);
    return LayoutBuilder(builder: (context, box) => _classicBar(context, _labelSize(context, box.maxWidth, 12)));
  }

  Widget _classicBar(BuildContext context, double labelSize) {
    final Color glowColor =
        selectedItemColor ?? Theme.of(context).primaryColor;

    // Selected label inherits caller style but always shows the glow colour
    // and a matching text shadow.
    final TextStyle finalSelectedLabelStyle =
        (selectedLabelStyle ?? const TextStyle(fontSize: 12.0)).copyWith(
      fontSize: labelSize,
      color: selectedItemColor,
      shadows: [
        Shadow(
          color: glowColor.withValues(alpha: glowOpacity),
          blurRadius: 5.0,
          offset: Offset.zero,
        ),
      ],
    );

    return BottomNavigationBar(
      currentIndex: currentIndex,
      type: type,
      backgroundColor: backgroundColor,
      selectedItemColor: selectedItemColor,
      unselectedItemColor: unselectedItemColor,
      selectedLabelStyle: finalSelectedLabelStyle,
      unselectedLabelStyle: (unselectedLabelStyle ?? const TextStyle()).copyWith(fontSize: labelSize),
      showSelectedLabels: showSelectedLabels && Personalization.navLabels,
      showUnselectedLabels: showUnselectedLabels && Personalization.navLabels,
      elevation: elevation ?? 0.0,
      landscapeLayout: BottomNavigationBarLandscapeLayout.linear,
      // onTap is still wired so keyboard / accessibility navigation works.
      onTap: onTap,
      items: List.generate(items.length, (index) {
        final item = items[index];
        return BottomNavigationBarItem(
          label: item.label,
          tooltip: item.tooltip,
          backgroundColor: item.backgroundColor,

          // ── Inactive icon ────────────────────────────────────────────────
          icon: _Tappable(
            index: index,
            onTap: onTap,
            onLongPress: onLongPress,
            child: item.icon,
          ),

          // ── Active icon (with glow) ──────────────────────────────────────
          activeIcon: _Tappable(
            index: index,
            onTap: onTap,
            onLongPress: onLongPress,
            child: item.activeIcon,
          ),
        );
      }),
    );
  }
}

// ── Private helper ────────────────────────────────────────────────────────────

/// Wraps a child with [GestureDetector] for tap + long-press forwarding.
class _Tappable extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final ValueChanged<int>? onLongPress;
  final Widget child;

  const _Tappable({
    required this.index,
    required this.onTap,
    required this.onLongPress,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      onLongPress: onLongPress != null ? () => onLongPress!(index) : null,
      child: child,
    );
  }
}
