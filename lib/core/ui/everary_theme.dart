import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/i18n/i18n.dart';

/// Couleurs d'un thème pour un mode (clair ou sombre). null = couleur du style de base.
class ThemeColors {
  const ThemeColors({this.accent, this.background, this.surface});

  final Color? accent;
  final Color? background;
  final Color? surface;

  Map<String, dynamic> toJson() => {
    'accent': accent?.toARGB32(),
    'background': background?.toARGB32(),
    'surface': surface?.toARGB32(),
  };

  factory ThemeColors.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    Color? color(String key) => map[key] is int ? Color(map[key] as int) : null;
    return ThemeColors(accent: color('accent'), background: color('background'), surface: color('surface'));
  }
}

class EveraryTheme {
  const EveraryTheme({
    required this.id,
    this.name = '',
    this.newDesign = true,
    this.light = const ThemeColors(),
    this.dark = const ThemeColors(),
  });

  final String id;
  final String name;

  /// Style de base : nouveau design ou classique.
  final bool newDesign;
  final ThemeColors light;
  final ThemeColors dark;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'newDesign': newDesign,
    'light': light.toJson(),
    'dark': dark.toJson(),
  };

  factory EveraryTheme.fromJson(Map<String, dynamic> json) => EveraryTheme(
    id: json['id']?.toString() ?? 'custom',
    name: json['name']?.toString() ?? '',
    newDesign: json['newDesign'] != false,
    light: ThemeColors.fromJson(json['light']),
    dark: ThemeColors.fromJson(json['dark']),
  );

  String get label => switch (id) {
    'classic' => i18n().theme_classic,
    'new' => i18n().theme_new,
    'sepia' => i18n().theme_sepia,
    'oled' => i18n().theme_oled,
    'midnight' => i18n().theme_midnight,
    'forest' => i18n().theme_forest,
    'rose' => i18n().theme_rose,
    _ => name,
  };
}

abstract final class EveraryThemes {
  static const String _prefKey = 'everary_theme';

  static const List<EveraryTheme> builtIn = [
    EveraryTheme(id: 'classic', newDesign: false),
    EveraryTheme(id: 'new'),
    EveraryTheme(
      id: 'sepia',
      light: ThemeColors(accent: Color(0xFF8A5A2B), background: Color(0xFFF6EEDC), surface: Color(0xFFFBF5E8)),
      dark: ThemeColors(accent: Color(0xFFD9B382), background: Color(0xFF1E1912), surface: Color(0xFF2B241A)),
    ),
    EveraryTheme(
      id: 'oled',
      dark: ThemeColors(background: Color(0xFF000000), surface: Color(0xFF111111)),
    ),
    EveraryTheme(
      id: 'midnight',
      light: ThemeColors(accent: Color(0xFF2D4F8E), background: Color(0xFFF2F5FB), surface: Color(0xFFFFFFFF)),
      dark: ThemeColors(accent: Color(0xFF9DBBF0), background: Color(0xFF0E1526), surface: Color(0xFF1A2339)),
    ),
    EveraryTheme(
      id: 'forest',
      light: ThemeColors(accent: Color(0xFF2F6B45), background: Color(0xFFF2F7F2), surface: Color(0xFFFFFFFF)),
      dark: ThemeColors(accent: Color(0xFF8FCDA3), background: Color(0xFF0F1712), surface: Color(0xFF1B261F)),
    ),
    EveraryTheme(
      id: 'rose',
      light: ThemeColors(accent: Color(0xFF9C4668), background: Color(0xFFFBF2F4), surface: Color(0xFFFFFFFF)),
      dark: ThemeColors(accent: Color(0xFFEBA9C0), background: Color(0xFF1B1215), surface: Color(0xFF2A1D22)),
    ),
  ];

  static EveraryTheme? _current;

  /// Incrémenté à chaque changement de thème.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static EveraryTheme get current {
    final cached = _current;
    if (cached != null) return cached;
    try {
      final raw = AppSharedPreferences().sharedPreferences.getString(_prefKey);
      if (raw != null) return _current = EveraryTheme.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return _current = builtIn[AppSharedPreferences().getNewDesign() ? 1 : 0];
    } catch (_) {
      return builtIn[0];
    }
  }

  static Future<void> select(EveraryTheme theme) async {
    _current = theme;
    await AppSharedPreferences().sharedPreferences.setString(_prefKey, jsonEncode(theme.toJson()));
    await AppSharedPreferences().setNewDesign(theme.newDesign);
  }

  /// Applique les fonds et surfaces du thème courant sur un ThemeData déjà construit.
  static ThemeData overlay(ThemeData base) {
    final colors = base.brightness == Brightness.dark ? current.dark : current.light;
    final background = colors.background;
    final surface = colors.surface;
    if (background == null && surface == null) return base;
    return base.copyWith(
      scaffoldBackgroundColor: background,
      canvasColor: background,
      cardColor: surface,
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: background),
      bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(backgroundColor: surface ?? background),
      cardTheme: base.cardTheme.copyWith(color: surface),
      dialogTheme: base.dialogTheme.copyWith(backgroundColor: surface),
      popupMenuTheme: base.popupMenuTheme.copyWith(color: surface),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(backgroundColor: surface),
      colorScheme: base.colorScheme.copyWith(surface: surface ?? background),
    );
  }

  static String hex(Color color) => '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  /// Fond de page du thème courant, ou [fallback] si le style de base s'applique.
  static Color pageBackground(BuildContext context, Color fallback) =>
      (Theme.of(context).brightness == Brightness.dark ? current.dark : current.light).background ?? fallback;

  /// Fond de page des WebViews pour un mode donné.
  static String webBackground(bool isDark) {
    final color = (isDark ? current.dark : current.light).background;
    return color == null ? (isDark ? '#121212' : '#ffffff') : hex(color);
  }

  /// Règles CSS qui reportent le thème dans les documents (lecteur, texte du jour, fenêtres).
  static String webCss() {
    final css = StringBuffer();
    for (final (mode, colors) in [('light', current.light), ('dark', current.dark)]) {
      final selector = 'body.cc-theme--$mode';
      final background = colors.background;
      final surface = colors.surface;
      if (background != null) {
        css.write('$selector{background-color:${hex(background)} !important;--verse-tab-bar-bg:${hex(background)} !important;}');
        // La feuille des publications peint aussi l'article : il laisse voir le fond du thème
        css.write('$selector .page article{background-color:transparent !important;}');
      }
      if (surface != null) {
        css.write('$selector{--dialog-bg:${hex(surface)} !important;--dialog-header-bg:${hex(surface)} !important;}');
      }
    }
    return css.toString();
  }
}
