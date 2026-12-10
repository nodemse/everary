// lib/core/ui/fluent_theme.dart
//
// Design "Fluent / Windows 11" reproduit à la main (sans fluent_ui).
// Ne s'applique QUE sur desktop : voir AppTheme (isDesktop()).
// Android / iOS ne sont pas touchés.

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Rayons Fluent : 4 = contrôles (boutons, champs), 8 = surfaces flottantes
/// (dialogues, menus, flyouts, cartes).
class FluentRadius {
  static const double control = 4;
  static const double overlay = 8;
}

/// Palette neutre Windows 11. L'accent vient toujours du primaryColor de l'app.
class FluentColors {
  final Color layer; // fond de l'app (Mica)
  final Color card; // cartes / surfaces
  final Color flyout; // menus, popups, suggestions
  final Color dialog; // fond des dialogues
  final Color controlFill;
  final Color controlFillHover;
  final Color controlFillPressed;
  final Color controlFillDisabled;
  final Color focusFill; // fond d'un champ qui a le focus
  final Color stroke; // bordure fine
  final Color strokeStrong; // bord bas des champs, cases à cocher
  final Color subtleHover; // survol d'un élément "transparent"
  final Color subtlePressed;
  final Color text;
  final Color textSecondary;
  final Color textDisabled;
  final Color danger;

  const FluentColors._({
    required this.layer,
    required this.card,
    required this.flyout,
    required this.dialog,
    required this.controlFill,
    required this.controlFillHover,
    required this.controlFillPressed,
    required this.controlFillDisabled,
    required this.focusFill,
    required this.stroke,
    required this.strokeStrong,
    required this.subtleHover,
    required this.subtlePressed,
    required this.text,
    required this.textSecondary,
    required this.textDisabled,
    required this.danger,
  });

  static const FluentColors light = FluentColors._(
    layer: Color(0xFFF3F3F3),
    card: Color(0xFFFFFFFF),
    flyout: Color(0xFFFCFCFC),
    dialog: Color(0xFFF3F3F3),
    controlFill: Color(0xFFFFFFFF),
    controlFillHover: Color(0xFFF6F6F6),
    controlFillPressed: Color(0xFFF0F0F0),
    controlFillDisabled: Color(0xFFF7F7F7),
    focusFill: Color(0xFFFFFFFF),
    stroke: Color(0xFFE5E5E5),
    strokeStrong: Color(0xFF8A8A8A),
    subtleHover: Color(0x0A000000),
    subtlePressed: Color(0x06000000),
    text: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF5E5E5E),
    textDisabled: Color(0xFFA0A0A0),
    danger: Color(0xFFC42B1C),
  );

  static const FluentColors dark = FluentColors._(
    layer: Color(0xFF202020),
    card: Color(0xFF2B2B2B),
    flyout: Color(0xFF2C2C2C),
    dialog: Color(0xFF202020),
    controlFill: Color(0xFF2D2D2D),
    controlFillHover: Color(0xFF323232),
    controlFillPressed: Color(0xFF272727),
    controlFillDisabled: Color(0xFF2A2A2A),
    focusFill: Color(0xFF1F1F1F),
    stroke: Color(0xFF3A3A3A),
    strokeStrong: Color(0xFF9B9B9B),
    subtleHover: Color(0x0FFFFFFF),
    subtlePressed: Color(0x0AFFFFFF),
    text: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFC5C5C5),
    textDisabled: Color(0xFF787878),
    danger: Color(0xFFFF99A4),
  );

  static FluentColors forBrightness(Brightness b) => b == Brightness.dark ? dark : light;

  static FluentColors of(BuildContext context) => forBrightness(Theme.of(context).brightness);
}

/// Bordure de champ Fluent : contour fin arrondi + trait en bas
/// (gris au repos, couleur d'accent de 2px quand le champ a le focus).
class FluentInputBorder extends InputBorder {
  final Color bottomColor;
  final double bottomWidth;
  final double radius;

  const FluentInputBorder({
    super.borderSide = BorderSide.none,
    required this.bottomColor,
    this.bottomWidth = 1,
    this.radius = FluentRadius.control,
  });

  @override
  bool get isOutline => false;

  @override
  FluentInputBorder copyWith({
    BorderSide? borderSide,
    Color? bottomColor,
    double? bottomWidth,
    double? radius,
  }) {
    return FluentInputBorder(
      borderSide: borderSide ?? this.borderSide,
      bottomColor: bottomColor ?? this.bottomColor,
      bottomWidth: bottomWidth ?? this.bottomWidth,
      radius: radius ?? this.radius,
    );
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  ShapeBorder scale(double t) {
    return FluentInputBorder(
      borderSide: borderSide.scale(t),
      bottomColor: bottomColor,
      bottomWidth: bottomWidth * t,
      radius: radius * t,
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..addRRect(RRect.fromRectAndRadius(rect.deflate(borderSide.width), Radius.circular(radius)));
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    final RRect rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    if (borderSide.style != BorderStyle.none && borderSide.width > 0) {
      canvas.drawRRect(rrect.deflate(borderSide.width / 2), borderSide.toPaint());
    }

    if (bottomWidth > 0) {
      canvas.save();
      canvas.clipRRect(rrect);
      final Paint p = Paint()
        ..color = bottomColor
        ..strokeWidth = bottomWidth
        ..style = PaintingStyle.stroke;
      final double y = rect.bottom - bottomWidth / 2;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), p);
      canvas.restore();
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FluentInputBorder &&
        other.borderSide == borderSide &&
        other.bottomColor == bottomColor &&
        other.bottomWidth == bottomWidth &&
        other.radius == radius;
  }

  @override
  int get hashCode => Object.hash(borderSide, bottomColor, bottomWidth, radius);
}

/// Zone qui se teinte légèrement au survol de la souris (comme les items
/// de liste / de menu Windows 11).
class FluentHoverBox extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  const FluentHoverBox({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<FluentHoverBox> createState() => _FluentHoverBoxState();
}

class _FluentHoverBoxState extends State<FluentHoverBox> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final FluentColors c = FluentColors.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 83),
        margin: widget.margin,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: _hovered ? c.subtleHover : Colors.transparent,
          borderRadius: BorderRadius.circular(FluentRadius.control),
        ),
        child: widget.child,
      ),
    );
  }
}

class FluentDesktopTheme {
  /// Transforme un ThemeData existant en thème Fluent (desktop).
  static ThemeData apply(ThemeData base, {required Color primary}) {
    final bool isDark = base.brightness == Brightness.dark;
    final FluentColors c = FluentColors.forBrightness(base.brightness);

    final Color onAccent = ThemeData.estimateBrightnessForColor(primary) == Brightness.dark
        ? Colors.white
        : Colors.black;
    final Color accentDisabled = isDark ? const Color(0x28FFFFFF) : const Color(0x37000000);
    const Color shadow = Color(0x4D000000);

    final BorderRadius r4 = BorderRadius.circular(FluentRadius.control);
    final BorderRadius r8 = BorderRadius.circular(FluentRadius.overlay);
    final BorderSide stroke = BorderSide(color: c.stroke);
    final RoundedRectangleBorder controlShape = RoundedRectangleBorder(borderRadius: r4);
    final RoundedRectangleBorder flyoutShape = RoundedRectangleBorder(borderRadius: r8, side: stroke);

    const TextStyle buttonText = TextStyle(fontSize: 14, fontWeight: FontWeight.w400);
    const EdgeInsets buttonPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 5);
    const Size buttonMinSize = Size(0, 32);

    final WidgetStateProperty<Color?> noOverlay = WidgetStateProperty.all<Color?>(Colors.transparent);

    WidgetStateProperty<Color?> fill(Color normal, Color hover, Color pressed, Color disabled) {
      return WidgetStateProperty.resolveWith<Color?>((s) {
        if (s.contains(WidgetState.disabled)) return disabled;
        if (s.contains(WidgetState.pressed)) return pressed;
        if (s.contains(WidgetState.hovered)) return hover;
        return normal;
      });
    }

    WidgetStateProperty<Color?> foreground(Color normal, {Color? pressed}) {
      return WidgetStateProperty.resolveWith<Color?>((s) {
        if (s.contains(WidgetState.disabled)) return c.textDisabled;
        if (s.contains(WidgetState.pressed)) return pressed ?? normal;
        return normal;
      });
    }

    // ---- Boutons ---------------------------------------------------------
    // Bouton d'accent (Elevated / Filled)
    final ButtonStyle accentButton = ButtonStyle(
      elevation: WidgetStateProperty.all(0),
      shadowColor: WidgetStateProperty.all(Colors.transparent),
      surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
      backgroundColor: fill(
        primary,
        primary.withValues(alpha: 0.9),
        primary.withValues(alpha: 0.8),
        accentDisabled,
      ),
      foregroundColor: foreground(onAccent, pressed: onAccent.withValues(alpha: 0.7)),
      overlayColor: noOverlay,
      minimumSize: WidgetStateProperty.all(buttonMinSize),
      padding: WidgetStateProperty.all(buttonPadding),
      shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
      textStyle: WidgetStateProperty.all(buttonText),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    // Bouton standard (Outlined) : fond neutre + contour fin
    final ButtonStyle standardButton = ButtonStyle(
      elevation: WidgetStateProperty.all(0),
      backgroundColor: fill(c.controlFill, c.controlFillHover, c.controlFillPressed, c.controlFillDisabled),
      foregroundColor: foreground(c.text, pressed: c.textSecondary),
      overlayColor: noOverlay,
      side: WidgetStateProperty.all(stroke),
      minimumSize: WidgetStateProperty.all(buttonMinSize),
      padding: WidgetStateProperty.all(buttonPadding),
      shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
      textStyle: WidgetStateProperty.all(buttonText),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    // Bouton "texte" : transparent, teinte au survol
    final ButtonStyle subtleButton = ButtonStyle(
      backgroundColor: fill(Colors.transparent, c.subtleHover, c.subtlePressed, Colors.transparent),
      foregroundColor: foreground(primary, pressed: primary.withValues(alpha: 0.8)),
      overlayColor: noOverlay,
      minimumSize: WidgetStateProperty.all(Size.zero),
      padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 8, vertical: 5)),
      shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
      textStyle: WidgetStateProperty.all(buttonText),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final ButtonStyle iconButton = ButtonStyle(
      backgroundColor: fill(Colors.transparent, c.subtleHover, c.subtlePressed, Colors.transparent),
      iconColor: foreground(primary, pressed: primary.withValues(alpha: 0.8)),
      overlayColor: noOverlay,
      minimumSize: WidgetStateProperty.all(Size.zero),
      shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    // ---- Champs de saisie ------------------------------------------------
    FluentInputBorder inputBorder(Color bottom, double bottomWidth) => FluentInputBorder(
          borderSide: stroke,
          bottomColor: bottom,
          bottomWidth: bottomWidth,
        );

    final InputDecorationTheme inputTheme = InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: c.controlFill,
      hoverColor: c.controlFillHover,
      focusColor: c.focusFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      border: inputBorder(c.strokeStrong, 1),
      enabledBorder: inputBorder(c.strokeStrong, 1),
      disabledBorder: inputBorder(c.stroke, 1),
      focusedBorder: inputBorder(primary, 2),
      errorBorder: inputBorder(c.danger, 2),
      focusedErrorBorder: inputBorder(c.danger, 2),
      labelStyle: TextStyle(color: c.textSecondary, fontSize: 14),
      hintStyle: TextStyle(color: c.textSecondary, fontSize: 14),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith((s) {
        return TextStyle(color: s.contains(WidgetState.focused) ? primary : c.textSecondary);
      }),
      prefixIconColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.focused) ? primary : c.textSecondary,
      ),
      suffixIconColor: c.textSecondary,
    );

    // ---- Menus / flyouts -------------------------------------------------
    final MenuStyle flyoutMenuStyle = MenuStyle(
      backgroundColor: WidgetStateProperty.all(c.flyout),
      surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
      shadowColor: WidgetStateProperty.all(shadow),
      elevation: WidgetStateProperty.all(8),
      shape: WidgetStateProperty.all<OutlinedBorder>(flyoutShape),
      padding: WidgetStateProperty.all(const EdgeInsets.symmetric(vertical: 4)),
    );

    // ---- Police : Segoe UI Variable sur Windows uniquement --------------
    final bool isWindows = defaultTargetPlatform == TargetPlatform.windows;
    TextTheme font(TextTheme t) => isWindows
        ? t.apply(fontFamily: 'Segoe UI Variable', fontFamilyFallback: const ['Segoe UI', 'Roboto'])
        : t;

    return base.copyWith(
      // Couleurs générales
      colorScheme: base.colorScheme.copyWith(
        primary: primary,
        onPrimary: onAccent,
        outline: c.strokeStrong,
        outlineVariant: c.stroke,
        surfaceTint: Colors.transparent,
      ),
      textTheme: font(base.textTheme),
      primaryTextTheme: font(base.primaryTextTheme),

      // Pas d'ondulation Material : Fluent = simple teinte au survol
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      hoverColor: c.subtleHover,

      // Boutons
      elevatedButtonTheme: ElevatedButtonThemeData(style: accentButton),
      filledButtonTheme: FilledButtonThemeData(style: accentButton),
      outlinedButtonTheme: OutlinedButtonThemeData(style: standardButton),
      textButtonTheme: TextButtonThemeData(style: subtleButton),
      iconButtonTheme: IconButtonThemeData(style: iconButton),
      // Forme et couleurs du FAB : celles de votre thème d'origine (rond). Seule l'ombre est aplatie.
      floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
        elevation: 0,
        hoverElevation: 0,
        focusElevation: 0,
        highlightElevation: 0,
      ),

      // Champs
      inputDecorationTheme: inputTheme,
      dropdownMenuTheme: base.dropdownMenuTheme.copyWith(
        menuStyle: flyoutMenuStyle,
        inputDecorationTheme: inputTheme,
        textStyle: TextStyle(color: c.text, fontSize: 14),
      ),
      searchBarTheme: base.searchBarTheme.copyWith(
        backgroundColor: WidgetStateProperty.all(c.controlFill),
        surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
        elevation: WidgetStateProperty.all(0),
        shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
        side: WidgetStateProperty.all(stroke),
      ),
      searchViewTheme: base.searchViewTheme.copyWith(
        backgroundColor: c.flyout,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: flyoutShape,
      ),

      // Menus
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: c.flyout,
        surfaceTintColor: Colors.transparent,
        shadowColor: shadow,
        elevation: 8,
        shape: flyoutShape,
        menuPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(color: c.text, fontSize: 14)),
      ),
      menuTheme: MenuThemeData(style: flyoutMenuStyle),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          backgroundColor: fill(Colors.transparent, c.subtleHover, c.subtlePressed, Colors.transparent),
          foregroundColor: foreground(c.text),
          overlayColor: noOverlay,
          // Éléments de menu / liste déroulante compacts (32px) comme sous Windows
          minimumSize: WidgetStateProperty.all(const Size(0, 32)),
          padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 12)),
          shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
          textStyle: WidgetStateProperty.all(const TextStyle(fontSize: 14)),
        ),
      ),

      // Surfaces
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: c.dialog,
        surfaceTintColor: Colors.transparent,
        shadowColor: shadow,
        elevation: 16,
        shape: flyoutShape,
        titleTextStyle: TextStyle(color: c.text, fontSize: 20, fontWeight: FontWeight.w600),
        contentTextStyle: TextStyle(color: c.text, fontSize: 14),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: c.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        shape: flyoutShape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        showDragHandle: false,
        constraints: const BoxConstraints(maxWidth: 640),
        backgroundColor: c.flyout,
        modalBackgroundColor: c.flyout,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(FluentRadius.overlay)),
          side: stroke,
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: c.layer,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.flyout,
        actionTextColor: primary,
        contentTextStyle: TextStyle(color: c.text, fontSize: 14),
        elevation: 8,
        shape: flyoutShape,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 500),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        textStyle: TextStyle(color: c.text, fontSize: 12),
        decoration: BoxDecoration(
          color: c.flyout,
          borderRadius: r4,
          border: Border.fromBorderSide(stroke),
          boxShadow: const [BoxShadow(color: shadow, blurRadius: 8, offset: Offset(0, 2))],
        ),
      ),

      // Barre d'app / onglets (Pivot Fluent : trait d'accent de 3px)
      // Couleur d'AppBar : lue par AppPage. En sombre desktop = #121212 (sinon inchangée).
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: isDark ? const Color(0xFF121212) : null,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      tabBarTheme: base.tabBarTheme.copyWith(
        tabAlignment: TabAlignment.start,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        dividerHeight: 0,
        labelColor: c.text,
        unselectedLabelColor: c.textSecondary,
        labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
        labelPadding: const EdgeInsets.symmetric(horizontal: 16),
        overlayColor: WidgetStateProperty.resolveWith<Color?>(
          (s) => s.contains(WidgetState.hovered) ? c.subtleHover : Colors.transparent,
        ),
        splashFactory: NoSplash.splashFactory,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(color: primary, width: 3),
          borderRadius: BorderRadius.circular(2),
        ),
      ),

      // Listes / séparateurs
      listTileTheme: ListTileThemeData(
        shape: controlShape,
        selectedTileColor: c.subtleHover,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      dividerTheme: DividerThemeData(color: c.stroke, thickness: 1, space: 1),

      // Contrôles
      checkboxTheme: CheckboxThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashRadius: 0,
        overlayColor: noOverlay,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        fillColor: WidgetStateProperty.resolveWith<Color?>((s) {
          if (s.contains(WidgetState.selected)) {
            return s.contains(WidgetState.disabled) ? accentDisabled : primary;
          }
          return s.contains(WidgetState.hovered) ? c.subtleHover : c.controlFill.withValues(alpha: 0.0);
        }),
        checkColor: WidgetStateProperty.all(onAccent),
        side: WidgetStateBorderSide.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return BorderSide(color: primary, width: 1);
          return BorderSide(
            color: s.contains(WidgetState.disabled) ? c.textDisabled : c.strokeStrong,
            width: 1,
          );
        }),
      ),
      radioTheme: RadioThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashRadius: 0,
        overlayColor: noOverlay,
        fillColor: WidgetStateProperty.resolveWith<Color?>((s) {
          if (s.contains(WidgetState.disabled)) return c.textDisabled;
          return s.contains(WidgetState.selected) ? primary : c.strokeStrong;
        }),
      ),
      switchTheme: SwitchThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashRadius: 0,
        overlayColor: noOverlay,
        trackOutlineWidth: WidgetStateProperty.all(1),
        thumbColor: WidgetStateProperty.resolveWith<Color?>((s) {
          if (s.contains(WidgetState.disabled)) return c.textDisabled;
          return s.contains(WidgetState.selected) ? onAccent : c.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color?>((s) {
          if (s.contains(WidgetState.selected)) {
            return s.contains(WidgetState.disabled) ? accentDisabled : primary;
          }
          return Colors.transparent;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((s) {
          if (s.contains(WidgetState.selected)) return Colors.transparent;
          return s.contains(WidgetState.disabled) ? c.textDisabled : c.strokeStrong;
        }),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        trackHeight: 4,
        activeTrackColor: primary,
        inactiveTrackColor: c.strokeStrong.withValues(alpha: 0.5),
        thumbColor: primary,
        overlayColor: Colors.transparent,
        overlayShape: SliderComponentShape.noOverlay,
        trackShape: const RoundedRectSliderTrackShape(),
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 8,
          elevation: 0,
          pressedElevation: 0,
        ),
      ),
      progressIndicatorTheme: base.progressIndicatorTheme.copyWith(
        color: primary,
        linearTrackColor: c.strokeStrong.withValues(alpha: 0.4),
        circularTrackColor: Colors.transparent,
        linearMinHeight: 3,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: controlShape,
        side: stroke,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      scrollbarTheme: ScrollbarThemeData(
        interactive: true,
        radius: const Radius.circular(4),
        crossAxisMargin: 2,
        thickness: WidgetStateProperty.resolveWith<double?>(
          (s) => s.contains(WidgetState.hovered) ? 6 : 3,
        ),
        thumbColor: WidgetStateProperty.all(
          isDark ? const Color(0x9BFFFFFF) : const Color(0x72000000),
        ),
      ),
    );
  }
}


/// Décoration d'un `TextField` de recherche, identique au champ de l'appbar (desktop) :
/// bordure / fond / focus viennent du thème, loupe à droite.
/// Usage : `decoration: isDesktop() ? fluentSearchDecoration(context, hint: '...', icon: JwIcons.magnifying_glass) : ...`
/// (pense aussi à `style: TextStyle(fontSize: 14)` sur le TextField).
InputDecoration fluentSearchDecoration(BuildContext context, {String? hint, IconData? icon}) {
  final FluentColors c = FluentColors.of(context);
  return InputDecoration(
    hintText: hint,
    isDense: true,
    contentPadding: const EdgeInsets.only(left: 12, right: 0, top: 7, bottom: 7),
    suffixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 30, maxHeight: 30),
    suffixIcon: icon == null ? null : Icon(icon, size: 12, color: c.textSecondary),
  );
}