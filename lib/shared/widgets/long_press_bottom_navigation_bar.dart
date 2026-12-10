import 'package:material_ui/material_ui.dart';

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

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final Color glowColor =
        selectedItemColor ?? Theme.of(context).primaryColor;

    // Selected label inherits caller style but always shows the glow colour
    // and a matching text shadow.
    final TextStyle finalSelectedLabelStyle =
        (selectedLabelStyle ?? const TextStyle(fontSize: 12.0)).copyWith(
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
      unselectedLabelStyle: unselectedLabelStyle,
      showSelectedLabels: showSelectedLabels,
      showUnselectedLabels: showUnselectedLabels,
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
