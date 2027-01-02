// lib/core/ui/jw_design_theme.dart
//
// "Nouveau design" de l'application (option Paramètres > Affichage).
// Les valeurs viennent des feuilles de style du site (client-components.css) :
//   - fond clair #FFFFFF / sombre #121212
//   - surfaces sombres #292929, éléments en relief #3C3C3C
//   - bordure : rgba(18,18,18,.1) en clair, #A7A7A7 en sombre
//   - texte : #121212 / blanc, texte discret #626262 / #C0C0C0
//   - accent #4A6DA7 (liens en #9FB9E3 sur fond sombre)
//   - coins : 4 px (contrôles), 16 px (dialogues)
//
// Quand l'option est désactivée, ce fichier n'est jamais appelé : l'ancien design
// reste strictement inchangé.

import 'package:everary/core/ui/everary_theme.dart';
import 'package:material_ui/material_ui.dart';


class JwDesignColors {
  final Color background;
  final Color surface; // dialogues, menus, cartes
  final Color emphasized; // survol / éléments en relief
  final Color border;
  final Color text;
  final Color textSubdued;
  final Color link; // liens / texte interactif
  final Color tint; // voile de survol

  const JwDesignColors._({
    required this.background,
    required this.surface,
    required this.emphasized,
    required this.border,
    required this.text,
    required this.textSubdued,
    required this.link,
    required this.tint,
  });

  static const JwDesignColors light = JwDesignColors._(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    emphasized: Color(0xFFF1F1F1),
    border: Color(0x1A121212),
    text: Color(0xFF121212),
    textSubdued: Color(0xFF626262),
    link: Color(0xFF4A6DA7),
    tint: Color(0x1A121212),
  );

  static const JwDesignColors dark = JwDesignColors._(
    background: Color(0xFF121212),
    surface: Color(0xFF292929),
    emphasized: Color(0xFF3C3C3C),
    border: Color(0xFFA7A7A7),
    text: Color(0xFFFFFFFF),
    textSubdued: Color(0xFFC0C0C0),
    link: Color(0xFF9FB9E3),
    tint: Color(0x1AFFFFFF),
  );

  static JwDesignColors forBrightness(Brightness b) => b == Brightness.dark ? dark : light;
}

class JwDesignRadius {
  static const double control = 4;
  static const double dialog = 20;
}

class JwDesignTheme {
  /// Style des menus contextuels (PopupMenuButton) du nouveau design.
  /// Appliqué en permanence, que l'option « Nouveau design » soit active ou non.
  static PopupMenuThemeData popupMenuThemeFor(ThemeData base) {
    final JwDesignColors c = JwDesignColors.forBrightness(base.brightness);
    return PopupMenuThemeData(
      position: PopupMenuPosition.under,
      iconColor: c.text,
      color: c.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(fontFamily: 'NotoSans', color: c.text, fontSize: 16),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: 'NotoSans', color: c.text, fontSize: 16)),
      menuPadding: const EdgeInsets.symmetric(vertical: 8),
    );
  }

  /// Style des champs de texte DANS les dialogues : celui du champ de recherche des langues
  /// (fond plein, coins de 4 px, bordure fine en clair, bleu au focus). Appliqué à tous les dialogues.
  static ThemeData dialogInputTheme(ThemeData base) {
    final bool isDark = base.brightness == Brightness.dark;
    final JwDesignColors c = JwDesignColors.forBrightness(base.brightness);
    final ThemeColors own = EveraryThemes.colorsFor(base.brightness);
    final Color link = own.accent ?? c.link;
    OutlineInputBorder border(BorderSide side) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(JwDesignRadius.control), borderSide: side);
    final BorderSide normal = isDark ? BorderSide.none : BorderSide(color: c.border);
    return base.copyWith(
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: own.background ?? (isDark ? const Color(0xFF121212) : Colors.white),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        hintStyle: TextStyle(fontFamily: 'NotoSans', color: c.textSubdued, fontSize: 16),
        border: border(normal),
        enabledBorder: border(normal),
        disabledBorder: border(normal),
        focusedBorder: border(BorderSide(color: link, width: 1.5)),
        errorBorder: border(const BorderSide(color: Color(0xFFD32F2F))),
        focusedErrorBorder: border(const BorderSide(color: Color(0xFFD32F2F), width: 1.5)),
      ),
      textSelectionTheme: base.textSelectionTheme.copyWith(cursorColor: link),
    );
  }

  /// Transforme un ThemeData existant en thème "nouveau design".
  /// La couleur d'accent choisie par l'utilisateur est ignorée : le nouveau design utilise partout
  /// le bleu « lien » (boutons, cases, progression...).
  static ThemeData apply(ThemeData base, {required Color primary}) {
    // Un thème qui définit sa couleur d'accent l'emporte sur le bleu du design
    final theme = base.brightness == Brightness.dark ? EveraryThemes.current.dark : EveraryThemes.current.light;
    return _build(base, theme.accent ?? JwDesignColors.forBrightness(base.brightness).link, tinted: theme.accent != null);
  }

  static ThemeData _build(ThemeData base, Color primary, {bool tinted = false}) {
    final bool isDark = base.brightness == Brightness.dark;
    final JwDesignColors c = JwDesignColors.forBrightness(base.brightness);
    final Color onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.dark ? Colors.white : Colors.black;
    final Color accent = isDark && !tinted ? c.link : primary;
    // Boutons pleins : le bleu de JW Library, sauf avec une couleur choisie par l'utilisateur
    final Color fill = tinted ? primary : const Color(0xFF4A6DA7);
    final Color onFill = tinted ? onPrimary : Colors.white;

    final RoundedRectangleBorder controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(JwDesignRadius.control),
    );
    final BorderSide hairline = BorderSide(color: c.border, width: 1);

    WidgetStateProperty<Color?> hoverFill(Color normal) => WidgetStateProperty.resolveWith<Color?>((s) {
          if (s.contains(WidgetState.hovered) || s.contains(WidgetState.pressed)) return c.tint;
          return normal;
        });

    return base.copyWith(
      // Toute l'app lit `Theme.of(context).primaryColor` pour ses icônes et ses libellés :
      // en nouveau design ils deviennent noirs (clair) / blancs (sombre).
      // La couleur d'accent choisie par l'utilisateur reste dans colorScheme.primary.
      primaryColor: tinted ? primary : c.text,
      colorScheme: base.colorScheme.copyWith(
        primary: primary,
        onPrimary: onPrimary,
        secondary: primary,
        onSecondary: onPrimary,
        tertiary: primary,
        onTertiary: onPrimary,
        surface: c.background,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          iconColor: WidgetStateProperty.all(c.text),
          visualDensity: VisualDensity.compact,
          minimumSize: WidgetStateProperty.all(Size.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      scaffoldBackgroundColor: c.background,
      canvasColor: c.surface,
      cardColor: c.surface,
      dividerColor: c.border,
      dividerTheme: DividerThemeData(color: isDark ? const Color(0xFF3C3C3C) : c.border, thickness: 1, space: 1),

      // Barre d'application : fond de page, aucun relief
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: c.text,
        iconTheme: IconThemeData(color: c.text),
        actionsIconTheme: IconThemeData(color: c.text),
      ),

      // Barre de navigation du bas : icône + libellé, sans pastille
      bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(
        backgroundColor: c.background,
        selectedItemColor: tinted ? primary : c.text,
        unselectedItemColor: c.textSubdued,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
      ),
      navigationBarTheme: base.navigationBarTheme.copyWith(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
      ),

      // Dialogues : 16 px, fond sombre #292929, titre en gras
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JwDesignRadius.dialog),
          side: BorderSide(color: base.brightness == Brightness.dark ? const Color(0xFF3F3F3F) : const Color(0xFFD8D8D8)),
        ),
        titleTextStyle: TextStyle(fontFamily: 'NotoSans', color: c.text, fontSize: 20, fontWeight: FontWeight.bold),
        contentTextStyle: TextStyle(fontFamily: 'NotoSans', color: c.textSubdued, fontSize: 16),
      ),
      popupMenuTheme: popupMenuThemeFor(base),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(JwDesignRadius.dialog)),
        ),
      ),

      // Boutons : coins 4 px
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          elevation: WidgetStateProperty.all(0),
          backgroundColor: WidgetStateProperty.all(fill),
          foregroundColor: WidgetStateProperty.all(onFill),
          shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
          // Même taille que l'ancien design (sans zone de toucher de 48 px autour des boutons/tags)
          visualDensity: VisualDensity.compact,
          minimumSize: WidgetStateProperty.all(Size.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          elevation: WidgetStateProperty.all(0),
          backgroundColor: WidgetStateProperty.all(fill),
          foregroundColor: WidgetStateProperty.all(onFill),
          shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.all(c.text),
          side: WidgetStateProperty.all(hairline),
          backgroundColor: hoverFill(Colors.transparent),
          shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.all(accent),
          backgroundColor: hoverFill(Colors.transparent),
          shape: WidgetStateProperty.all<OutlinedBorder>(controlShape),
        ),
      ),

      // Champs de saisie : cadre fin sur les 4 côtés, coins 4 px (cf. champ de recherche)
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: c.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JwDesignRadius.control),
          borderSide: hairline,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JwDesignRadius.control),
          borderSide: hairline,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JwDesignRadius.control),
          borderSide: BorderSide(color: c.text, width: 2),
        ),
        hintStyle: TextStyle(fontFamily: 'NotoSans', color: c.textSubdued),
        floatingLabelStyle: TextStyle(color: accent),
        prefixIconColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.focused) ? accent : c.textSubdued),
      ),
      textSelectionTheme: base.textSelectionTheme.copyWith(
        cursorColor: accent,
        selectionColor: accent.withValues(alpha: 0.3),
        selectionHandleColor: accent,
      ),

      // Onglets : soulignement fin, texte discret
      // Onglets façon jw.org : texte normal (ni majuscules ni espacement), onglet actif en bleu lien
      // avec un trait de la largeur du libellé, filet fin sur toute la largeur dessous.
      tabBarTheme: base.tabBarTheme.copyWith(
        tabAlignment: TabAlignment.start,
        indicatorSize: TabBarIndicatorSize.label,
        // Onglet actif en gras (noir/blanc) avec trait bleu dessous ; seule la recherche garde le texte bleu.
        labelStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0),
        unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, letterSpacing: 0),
        labelColor: c.text,
        unselectedLabelColor: c.text,
        indicatorColor: tinted ? primary : c.link,
        indicator: UnderlineTabIndicator(borderSide: BorderSide(color: tinted ? primary : c.link, width: 2)),
        dividerColor: isDark ? const Color(0xFF3C3C3C) : const Color(0xFFD8D8D8),
        dividerHeight: 1,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),

      listTileTheme: base.listTileTheme.copyWith(
        textColor: c.text,
        iconColor: c.textSubdued,
        subtitleTextStyle: TextStyle(fontFamily: 'NotoSans', color: c.textSubdued, fontSize: 14),
      ),

      // Cases, interrupteurs et radios : accent unique
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (s) => s.contains(WidgetState.selected) ? primary : c.text,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
        side: BorderSide(color: c.text, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (s) => s.contains(WidgetState.selected) ? primary : Colors.transparent,
        ),
        checkColor: WidgetStateProperty.all(onPrimary),
      ),
      // Interrupteurs et boutons flottants : noir et blanc (pas de bleu)
      switchTheme: SwitchThemeData(
        padding: EdgeInsets.zero,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (s) => s.contains(WidgetState.selected) ? c.background : c.text,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (s) => s.contains(WidgetState.selected) ? c.text : Colors.transparent,
        ),
        trackOutlineColor: WidgetStateProperty.all(c.text),
        trackOutlineWidth: WidgetStateProperty.all(1.5),
      ),
      floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
        backgroundColor: tinted ? primary : const Color(0xFF4A6DA7),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
        hoverElevation: 0,
        disabledElevation: 0,
      ),
      iconTheme: IconThemeData(color: c.text),
      // Barre de progression : couleur d'accent sur une piste grise visible en clair comme en sombre
      // (sans piste explicite, Flutter dessine sa piste rose / lavande par défaut ; sans couleur, la barre
      // pouvait être blanche sur fond quasi blanc).
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        strokeWidth: 3,
        linearTrackColor: isDark ? const Color(0xFF3C3C3C) : const Color(0xFFD8D8D8),
        circularTrackColor: Colors.transparent,
      ),
    );
  }
}

/// Couleur d'accentuation pour les FONDS (boutons, pastilles) : en nouveau design
/// `primaryColor` devient noir/blanc (icônes), l'accent reste dans colorScheme.primary.
Color jwAccentFill(BuildContext context) {
  final ThemeData t = Theme.of(context);
  return EveraryThemes.colorsFor(t.brightness).accent ?? JwDesignColors.forBrightness(t.brightness).link;
}

/// Gris des « ••• » et des petites icônes de liste, dans les deux designs : la couleur principale les
/// faisait prendre le dessus sur les titres.
Color jwIconColor(BuildContext context, Color oldColor) => Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF8E8E8E)
    : const Color(0xFF757575);
