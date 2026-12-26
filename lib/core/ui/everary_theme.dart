import 'package:everary/features/settings/personalization.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/ui/text_styles.dart';
import 'package:everary/i18n/i18n.dart';

/// Couleurs d'un thème pour un mode (clair ou sombre). null = couleur du style de base.
class ThemeColors {
  const ThemeColors({this.accent, this.background, this.surface, this.bar, this.text});

  final Color? accent;
  final Color? background;
  final Color? surface;

  /// Barre du haut et barre de navigation.
  final Color? bar;
  final Color? text;

  Map<String, dynamic> toJson() => {
    'accent': accent?.toARGB32(),
    'background': background?.toARGB32(),
    'surface': surface?.toARGB32(),
    'bar': bar?.toARGB32(),
    'text': text?.toARGB32(),
  };

  factory ThemeColors.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    Color? color(String key) => map[key] is int ? Color(map[key] as int) : null;
    return ThemeColors(
      accent: color('accent'),
      background: color('background'),
      surface: color('surface'),
      bar: color('bar'),
      text: color('text'),
    );
  }

  /// Copie avec une seule couleur changée (null = couleur du style).
  ThemeColors replace(String key, Color? color) => ThemeColors.fromJson(toJson()..[key] = color?.toARGB32());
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
    'ocean' => i18n().theme_ocean,
    'lavender' => i18n().theme_lavender,
    'sunset' => i18n().theme_sunset,
    'cherry' => i18n().theme_cherry,
    'sand' => i18n().theme_sand,
    'slate' => i18n().theme_slate,
    'coffee' => i18n().theme_coffee,
    'mint' => i18n().theme_mint,
    'night' => i18n().theme_night,
    'contrast' => i18n().theme_contrast,
    'paper' => i18n().theme_paper,
    'graphite' => i18n().theme_graphite,
    _ => name,
  };
}

abstract final class EveraryThemes {
  static const String _prefKey = 'everary_theme';

  static const List<EveraryTheme> builtIn = [
    // Couleurs de JW Library : violet, fond noir et barres gris foncé en mode sombre
    EveraryTheme(
      id: 'classic',
      newDesign: false,
      light: ThemeColors(accent: Color(0xFF5B3C88)),
      dark: ThemeColors(accent: Color(0xFFBCA8DD), background: Color(0xFF000000), surface: Color(0xFF292929), bar: Color(0xFF292929)),
    ),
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
      light: ThemeColors(accent: Color(0xFF2D4F8E), background: Color(0xFFF2F5FB), surface: Color(0xFFF2F5FB)),
      dark: ThemeColors(accent: Color(0xFF9DBBF0), background: Color(0xFF0E1526), surface: Color(0xFF1A2339)),
    ),
    EveraryTheme(
      id: 'forest',
      light: ThemeColors(accent: Color(0xFF2F6B45), background: Color(0xFFF2F7F2), surface: Color(0xFFF2F7F2)),
      dark: ThemeColors(accent: Color(0xFF8FCDA3), background: Color(0xFF0F1712), surface: Color(0xFF1B261F)),
    ),
    EveraryTheme(
      id: 'rose',
      light: ThemeColors(accent: Color(0xFF9C4668), background: Color(0xFFFBF2F4), surface: Color(0xFFFBF2F4)),
      dark: ThemeColors(accent: Color(0xFFEBA9C0), background: Color(0xFF1B1215), surface: Color(0xFF2A1D22)),
    ),
    EveraryTheme(
      id: 'ocean',
      light: ThemeColors(accent: Color(0xFF006C84), background: Color(0xFFEFF7F9), surface: Color(0xFFEFF7F9), bar: Color(0xFFDCEEF2)),
      dark: ThemeColors(accent: Color(0xFF6FD3E8), background: Color(0xFF07171C), surface: Color(0xFF10252C), bar: Color(0xFF0B1F26)),
    ),
    EveraryTheme(
      id: 'lavender',
      light: ThemeColors(accent: Color(0xFF6A4FA3), background: Color(0xFFF6F3FB), surface: Color(0xFFF6F3FB), bar: Color(0xFFEAE3F6)),
      dark: ThemeColors(accent: Color(0xFFC3AEF0), background: Color(0xFF14101D), surface: Color(0xFF211B2F), bar: Color(0xFF1A1527)),
    ),
    EveraryTheme(
      id: 'sunset',
      light: ThemeColors(accent: Color(0xFFB4501E), background: Color(0xFFFFF5EE), surface: Color(0xFFFFF5EE), bar: Color(0xFFFFE4D3)),
      dark: ThemeColors(accent: Color(0xFFFFAE7A), background: Color(0xFF1C110C), surface: Color(0xFF2B1C14), bar: Color(0xFF24160F)),
    ),
    EveraryTheme(
      id: 'cherry',
      light: ThemeColors(accent: Color(0xFFA8203A), background: Color(0xFFFFF4F4), surface: Color(0xFFFFF4F4), bar: Color(0xFFFBE0E3)),
      dark: ThemeColors(accent: Color(0xFFFF8FA0), background: Color(0xFF1A0D10), surface: Color(0xFF2A171B), bar: Color(0xFF220F14)),
    ),
    EveraryTheme(
      id: 'sand',
      light: ThemeColors(accent: Color(0xFF7A6328), background: Color(0xFFF3ECDD), surface: Color(0xFFFBF7ED), bar: Color(0xFFE8DCC0), text: Color(0xFF3A3222)),
      dark: ThemeColors(accent: Color(0xFFDCC277), background: Color(0xFF1A1710), surface: Color(0xFF262117), bar: Color(0xFF211C12), text: Color(0xFFEDE6D5)),
    ),
    EveraryTheme(
      id: 'slate',
      light: ThemeColors(accent: Color(0xFF3D5A73), background: Color(0xFFEEF1F4), surface: Color(0xFFEEF1F4), bar: Color(0xFFDDE3E9)),
      dark: ThemeColors(accent: Color(0xFFA6C3DE), background: Color(0xFF15191E), surface: Color(0xFF20262D), bar: Color(0xFF1B2027)),
    ),
    EveraryTheme(
      id: 'coffee',
      light: ThemeColors(accent: Color(0xFF6F4730), background: Color(0xFFF5EDE6), surface: Color(0xFFFCF7F2), bar: Color(0xFFE9D9CC), text: Color(0xFF3B2A20)),
      dark: ThemeColors(accent: Color(0xFFD7A98C), background: Color(0xFF17100C), surface: Color(0xFF251B15), bar: Color(0xFF1F1611), text: Color(0xFFEFE3DA)),
    ),
    EveraryTheme(
      id: 'mint',
      light: ThemeColors(accent: Color(0xFF0F766E), background: Color(0xFFEFFAF6), surface: Color(0xFFEFFAF6), bar: Color(0xFFD8F3E9)),
      dark: ThemeColors(accent: Color(0xFF5EEAD4), background: Color(0xFF081512), surface: Color(0xFF11231F), bar: Color(0xFF0D1D19)),
    ),
    EveraryTheme(
      id: 'night',
      light: ThemeColors(accent: Color(0xFF8A6A00), background: Color(0xFFF7F8FC), surface: Color(0xFFF7F8FC), bar: Color(0xFFE6E9F5)),
      dark: ThemeColors(accent: Color(0xFFF2C94C), background: Color(0xFF0B1022), surface: Color(0xFF161D36), bar: Color(0xFF111830)),
    ),
    EveraryTheme(
      id: 'contrast',
      light: ThemeColors(accent: Color(0xFF0033CC), background: Color(0xFFFFFFFF), surface: Color(0xFFFFFFFF), bar: Color(0xFFFFFFFF), text: Color(0xFF000000)),
      dark: ThemeColors(accent: Color(0xFFFFD500), background: Color(0xFF000000), surface: Color(0xFF0D0D0D), bar: Color(0xFF000000), text: Color(0xFFFFFFFF)),
    ),
    EveraryTheme(
      id: 'paper',
      light: ThemeColors(accent: Color(0xFF333333), background: Color(0xFFFAF7F0), surface: Color(0xFFFFFDF8), bar: Color(0xFFF1ECE0), text: Color(0xFF222222)),
      dark: ThemeColors(accent: Color(0xFFE0D8C8), background: Color(0xFF131210), surface: Color(0xFF1E1C19), bar: Color(0xFF191815), text: Color(0xFFE8E3D8)),
    ),
    EveraryTheme(
      id: 'graphite',
      light: ThemeColors(accent: Color(0xFF444A52), background: Color(0xFFECEDEF), surface: Color(0xFFECEDEF), bar: Color(0xFFDFE1E4)),
      dark: ThemeColors(accent: Color(0xFFC9CED6), background: Color(0xFF1A1B1E), surface: Color(0xFF26282C), bar: Color(0xFF202225)),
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
      if (raw != null) {
        final saved = EveraryTheme.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        return _current = builtIn.firstWhere((t) => t.id == saved.id, orElse: () => saved);
      }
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

  /// Couleurs du thème courant pour la luminosité d'un ThemeData.
  static ThemeColors colorsFor(Brightness brightness) {
    final colors = brightness == Brightness.dark ? current.dark : current.light;
    final accent = Personalization.accentColor;
    return accent == null ? colors : colors.replace('accent', accent);
  }

  /// Applique le thème courant (couleurs) sur un ThemeData déjà construit.
  static ThemeData overlay(ThemeData base) {
    final colors = colorsFor(base.brightness);
    var theme = base;
    final chosenAccent = Personalization.accentColor;
    if (chosenAccent != null) {
      theme = theme.copyWith(
        primaryColor: chosenAccent,
        colorScheme: theme.colorScheme.copyWith(primary: chosenAccent),
        progressIndicatorTheme: theme.progressIndicatorTheme.copyWith(color: chosenAccent),
      );
    }
    final background = colors.background;
    final surface = colors.surface;
    final bar = colors.bar ?? background;
    if (background != null || surface != null || bar != null) {
      theme = theme.copyWith(
        scaffoldBackgroundColor: background,
        canvasColor: background,
        cardColor: surface,
        appBarTheme: theme.appBarTheme.copyWith(backgroundColor: bar),
        bottomNavigationBarTheme: theme.bottomNavigationBarTheme.copyWith(backgroundColor: colors.bar ?? surface ?? background),
        cardTheme: theme.cardTheme.copyWith(color: surface),
        dialogTheme: theme.dialogTheme.copyWith(backgroundColor: surface),
        popupMenuTheme: theme.popupMenuTheme.copyWith(color: surface),
        bottomSheetTheme: theme.bottomSheetTheme.copyWith(backgroundColor: surface),
        colorScheme: theme.colorScheme.copyWith(surface: surface ?? background),
      );
    }

    // Cartes « maison » (assemblée locale...) : elles lisent leur fond dans les styles, pas dans cardTheme
    final container = surface ?? colors.bar;
    final containerStyles = theme.extension<EveraryThemeStyles>();
    if (container != null && containerStyles != null) {
      theme = theme.copyWith(extensions: [containerStyles.copyWith(containerColor: container)]);
    }

    final accent = colors.accent;
    if (accent != null) {
      theme = theme.copyWith(
        chipTheme: theme.chipTheme.copyWith(selectedColor: accent.withValues(alpha: 0.25), checkmarkColor: accent),
      );
    }
    if (accent != null && current.newDesign) {
      theme = theme.copyWith(
        switchTheme: theme.switchTheme.copyWith(
          thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? theme.scaffoldBackgroundColor : accent),
          trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : Colors.transparent),
          trackOutlineColor: WidgetStatePropertyAll(accent),
        ),
      );
    }

    final text = colors.text;
    if (text != null) {
      final styles = theme.extension<EveraryThemeStyles>();
      TextStyle style(TextStyle s) => s.copyWith(color: text);
      theme = theme.copyWith(
        textTheme: theme.textTheme.apply(bodyColor: text, displayColor: text),
        extensions: [
          if (styles != null)
            styles.copyWith(
              appBarTitle: style(styles.appBarTitle),
              squareTitle: style(styles.squareTitle),
              rectanglePublicationTitle: style(styles.rectanglePublicationTitle),
              rectangleMediaItemTitle: style(styles.rectangleMediaItemTitle),
              rectangleMediaItemLargeTitle: style(styles.rectangleMediaItemLargeTitle),
              labelTitle: style(styles.labelTitle),
            ),
        ],
      );
    }
    if (text != null) {
      theme = theme.copyWith(
        // Sans couleur d'accent, les icônes et titres de l'app suivent la couleur du texte
        primaryColor: colors.accent == null && current.newDesign ? text : null,
        secondaryHeaderColor: text,
        iconTheme: theme.iconTheme.copyWith(color: colors.accent ?? text),
        listTileTheme: theme.listTileTheme.copyWith(textColor: text),
        appBarTheme: theme.appBarTheme.copyWith(
          foregroundColor: text,
          iconTheme: IconThemeData(color: text),
          actionsIconTheme: IconThemeData(color: text),
        ),
      );
    }

    // Tous les boutons ont la même forme (celle d'« Importer une publication »)
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(JwDesignRadius.control));
    ButtonStyle squared(ButtonStyle? style) =>
        (style ?? const ButtonStyle()).copyWith(shape: WidgetStatePropertyAll<OutlinedBorder>(shape));
    final outlined = outlinedStyle(theme);
    theme = theme.copyWith(
      elevatedButtonTheme: ElevatedButtonThemeData(style: squared(theme.elevatedButtonTheme.style)),
      // Un bouton plein a exactement les dimensions d'un bouton à contour : côte à côte, ils sont égaux
      filledButtonTheme: FilledButtonThemeData(
        style: squared(theme.filledButtonTheme.style).copyWith(
          shape: outlined.shape,
          minimumSize: outlined.minimumSize,
          padding: outlined.padding,
          textStyle: outlined.textStyle,
          iconSize: outlined.iconSize,
          visualDensity: outlined.visualDensity,
          tapTargetSize: outlined.tapTargetSize,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlined),
      textButtonTheme: TextButtonThemeData(style: squared(theme.textButtonTheme.style)),
    );
    return _harmonized(theme);
  }

  /// Contours, sélections et fonds teintés de tous les composants Material à la couleur du thème :
  /// sans cela, segments, puces et curseurs gardent le violet d'origine de Material.
  static ThemeData _harmonized(ThemeData theme) {
    final dark = theme.brightness == Brightness.dark;
    final accent = linkColor(dark) ?? theme.colorScheme.primary;
    final surface = theme.colorScheme.surface;
    Color tint(double alpha) => Color.alphaBlend(accent.withValues(alpha: alpha), surface);
    final onSurface = theme.colorScheme.onSurface;
    final outline = Color.alphaBlend(accent.withValues(alpha: 0.6), surface);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(outlinedRadius));
    return theme.copyWith(
      colorScheme: theme.colorScheme.copyWith(
        secondary: accent,
        tertiary: accent,
        secondaryContainer: tint(0.25),
        onSecondaryContainer: onSurface,
        tertiaryContainer: tint(0.25),
        onTertiaryContainer: onSurface,
        outline: outline,
        outlineVariant: tint(0.25),
        surfaceTint: Colors.transparent,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(shape),
          side: WidgetStatePropertyAll(BorderSide(color: outline)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? tint(0.25) : Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? onSurface : accent),
          minimumSize: const WidgetStatePropertyAll(Size(64, outlinedHeight)),
        ),
      ),
      chipTheme: theme.chipTheme.copyWith(shape: shape, side: BorderSide(color: outline)),
    );
  }

  /// Le seul style de bouton à contour de l'application (celui de « Plus de résultats » sur docs.jw.org) :
  /// contour fin et texte à la couleur des liens, petits coins, même hauteur partout.
  static ButtonStyle outlinedStyle(ThemeData theme, {Color? color}) {
    final dark = theme.brightness == Brightness.dark;
    final main = color ?? linkColor(dark) ?? theme.primaryColor;
    Color dimmed(Set<WidgetState> states, Color value) =>
        states.contains(WidgetState.disabled) ? theme.disabledColor : value;
    return ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith((s) => dimmed(s, main)),
      iconColor: WidgetStateProperty.resolveWith((s) => dimmed(s, main)),
      side: WidgetStateProperty.resolveWith((s) => BorderSide(color: dimmed(s, main.withValues(alpha: 0.6)))),
      overlayColor: WidgetStatePropertyAll(main.withValues(alpha: 0.08)),
      elevation: const WidgetStatePropertyAll(0),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(outlinedRadius))),
      minimumSize: const WidgetStatePropertyAll(Size(64, outlinedHeight)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
      textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'NotoSans', fontSize: 14, fontWeight: FontWeight.w400)),
      iconSize: const WidgetStatePropertyAll(18),
      visualDensity: VisualDensity.standard,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  static const double outlinedHeight = 38;
  static const double outlinedRadius = 5;

  /// Couleur des liens (renvois, numéros de versets, titres) du thème courant : toujours colorée, donc distincte
  /// du texte, et assez contrastée avec le fond. null = thème sans couleurs, les liens gardent le style de base.
  static Color? linkColor(bool dark) => linkFor(colorsFor(dark ? Brightness.dark : Brightness.light), dark);

  static Color? linkFor(ThemeColors colors, bool dark) {
    if (colors.accent == null && colors.background == null && colors.text == null) return null;
    final background = colors.background ?? (dark ? const Color(0xFF121212) : const Color(0xFFFFFFFF));
    final darkBackground = background.computeLuminance() < 0.3;
    var hsl = HSLColor.fromColor(colors.accent ?? const Color(0xFF4A7FD6));
    // Un accent gris se confondrait avec le texte : on garde sa teinte si elle existe, sinon bleu
    if (hsl.saturation < 0.35) hsl = hsl.withHue(hsl.saturation < 0.08 ? 212 : hsl.hue).withSaturation(0.65);
    var lightness = hsl.lightness.clamp(darkBackground ? 0.6 : 0.22, darkBackground ? 0.76 : 0.45);
    double contrast(Color color) {
      final a = color.computeLuminance() + 0.05, b = background.computeLuminance() + 0.05;
      return a > b ? a / b : b / a;
    }

    while (contrast(hsl.withLightness(lightness).toColor()) < 4.5 && lightness > 0.05 && lightness < 0.95) {
      lightness += darkBackground ? 0.02 : -0.02;
    }
    return hsl.withLightness(lightness).toColor();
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

  /// Script qui pose le thème dans les WebViews simples (plan d'un livre, textes HTML), hors lecteur.
  static String webScript(bool isDark) => """
    (function () {
      var style = document.getElementById('everary-theme');
      if (!style) {
        style = document.createElement('style');
        style.id = 'everary-theme';
        document.head.appendChild(style);
      }
      style.textContent = ${jsonEncode(webCss())};
      document.body.classList.remove('cc-theme--dark', 'cc-theme--light');
      document.body.classList.add('cc-theme--${isDark ? 'dark' : 'light'}');
    })();
  """;

  /// Règles CSS qui reportent le thème dans les documents (lecteur, texte du jour, fenêtres).
  static String webCss() {
    final css = StringBuffer();
    for (final (mode, colors) in [('light', colorsFor(Brightness.light)), ('dark', colorsFor(Brightness.dark))]) {
      final body = 'body.cc-theme--$mode';
      final background = colors.background;
      final surface = colors.surface ?? background;
      final bar = colors.bar ?? surface;
      final text = colors.text;
      // Les éléments qui portent eux-mêmes la classe de mode redéfinissent les variables : on les vise aussi
      // La feuille du bas redéfinit ces variables sur elle-même : elle est visée aussi
      final scopes = '$body,$body .cc-theme--$mode,$body .universal-dialog-window';
      if (text != null) {
        css.write('$body,$body .page article,$body .universal-dialog-window article{color:${hex(text)} !important;}');
        css.write('$scopes{--title-color:${hex(text)} !important;}');
      }
      // Extraits : la feuille du nouveau design fixe ses propres couleurs sur la publication citée
      if (text != null) {
        css.write('$body .article-header-bar-subtitle,$body .article-dialog,$body .article-dialog p{color:${hex(text)} !important;}');
      }
      final link = linkFor(colors, mode == 'dark');
      if (link != null) {
        css.write('$body .page article a,$body .universal-dialog-window article a,$body .article-dialog a,$body article.jwac a,'
            '$body .article-dialog a *,$body.jw-new-design .article-header-bar-title,$body .article-header-bar-title,'
            // Numéros de chapitre et de verset, renvois, notes et ligne « Renvois »
            '$body .jwac .vl:not(.tt),$body .jwac .cl:not(.tt),$body .jwac .verseNum a,$body .jwac .chapterNum a,'
            '$body .jwac a.fn,$body .jwac a.b,$body .jwac a.m,$body .jwac .m:not(.tt),$body .jwac .xrefLink,'
            '$body #verse-dialog .m,$body #verse-dialog .fn,$body .bibleCitation .m,$body .bibleCitation .fn,'
            '$body .base-link,$body .tag-name,$body .base-guide-row .base-guide-icon'
            '{color:${hex(link)} !important;}');
        css.write('$scopes{--ds-link-color:${hex(link)} !important;--du-color--blue-500:${hex(link)} !important;}');
      }
      if (background != null) {
        css.write('$body{background-color:${hex(background)} !important;}');
        // La feuille des publications peint aussi l'article : il laisse voir le fond du thème
        css.write('$body .page article,$body .universal-dialog-window article,$body #simple-page article'
            '{background-color:transparent !important;}');
        css.write('$scopes{--verse-tab-bar-bg:${hex(background)} !important;--dialog-bg:${hex(background)} !important;'
            '--color-surface:${hex(background)} !important;}');
      }
      if (bar != null) {
        css.write('$scopes{--dialog-header-bg:${hex(bar)} !important;--dialog-header-bg-active:${hex(bar)} !important;'
            '--article-header-bg:${hex(bar)} !important;--verse-guide-row-bg:${hex(bar)} !important;'
            '--verse-xref-bg:${hex(bar)} !important;}');
      }
    }
    css.write(Personalization.readerCss());
    return css.toString();
  }
}
