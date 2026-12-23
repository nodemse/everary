import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/ui/text_styles.dart';
import 'package:everary/core/utils/platform_utils.dart';

class AppTheme {
  /// Mode classique : boutons, cases, puces et curseurs suivent la couleur choisie, et non le violet
  /// par défaut de Material.
  static ThemeData _tinted(ThemeData theme, Color primary) {
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.dark ? Colors.white : Colors.black;
    final seed = ColorScheme.fromSeed(seedColor: primary, brightness: theme.brightness);
    return theme.copyWith(
      colorScheme: theme.colorScheme.copyWith(
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primary,
        onPrimaryContainer: onPrimary,
        secondary: primary,
        onSecondary: onPrimary,
        secondaryContainer: seed.secondaryContainer,
        onSecondaryContainer: seed.onSecondaryContainer,
        tertiary: primary,
        onTertiary: onPrimary,
        surfaceTint: Colors.transparent,
      ),
    );
  }

  static ThemeData getLightTheme(Color primaryColor, {bool newDesign = false}) {
    // Desktop : seuls les widgets de base (boutons, dialogues, menus...) passent en Fluent,
    // via FluentDesktopTheme.apply() en bas. Les couleurs de l'app ne changent pas.
    final bool desktop = isDesktop();
    Color backgroundColor = AppColors.greyF1F1F1;
    Color subTitleColor = AppColors.grey5B5B5B;
    Color containerColor = AppColors.white;
    Color otherColor = AppColors.grey333333;
    Color selectedColor = AppColors.selectedColorLight;
    Color handleColor = AppColors.handleColorLight;

    final ThemeData theme = ThemeData(
      fontFamily: 'NotoSans',
      brightness: Brightness.light,
      cardColor: AppColors.greyF1F1F1,
      canvasColor: containerColor,
      primaryColor: primaryColor,
      secondaryHeaderColor: AppColors.black,
      scaffoldBackgroundColor: backgroundColor,
      extensions: <ThemeExtension<dynamic>>[
        EveraryThemeStyles(
            appBarTitle: TextStyle(fontSize: isDesktop() ? 15.0 : 19.0, fontWeight: FontWeight.bold, color: AppColors.black),
            appBarSubTitle: TextStyle(fontSize: isDesktop() ? 13.0 : 14.0, color: subTitleColor),
            squareTitle: const TextStyle(fontSize: 9, color: AppColors.black, height: 1.2),
            rectanglePublicationTitle: const TextStyle(fontSize: 14.0, color: AppColors.black, height: 1.1),
            rectanglePublicationContext: TextStyle(fontSize: 11.0, color: subTitleColor, height: 1.2),
            rectanglePublicationSubtitle: TextStyle(fontSize: 11.0, color: subTitleColor, height: 1.2),
            rectangleMediaItemTitle: const TextStyle(fontSize: 10.0, color: AppColors.black, height: 1.1),
            rectangleMediaItemSubTitle: TextStyle(fontSize: 10.0, color: subTitleColor, height: 1.1),
            rectangleMediaItemLargeTitle: const TextStyle(fontSize: 11.5, color: AppColors.black, height: 1),
            categoryTitle: const TextStyle(fontSize: 12.0, fontStyle: FontStyle.italic, color: Colors.grey),
            labelTitle: const TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold, color: AppColors.black),
            containerColor: containerColor,
            otherColor: otherColor
        ),
      ],
      iconTheme: IconThemeData(color: primaryColor),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
            iconColor: WidgetStateProperty.all(primaryColor),
            visualDensity: VisualDensity.compact,
            minimumSize: WidgetStateProperty.all(Size.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      appBarTheme: const AppBarThemeData(
        backgroundColor: AppColors.greyD8D8D8,
        scrolledUnderElevation: 0
      ),
      tabBarTheme: TabBarThemeData(
        tabAlignment: TabAlignment.start,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 15, letterSpacing: 1.0, fontWeight: FontWeight.bold),
        unselectedLabelStyle: const TextStyle(fontSize: 15, letterSpacing: 1.0),
        labelColor: primaryColor,
        unselectedLabelColor: AppColors.grey5B5B5B,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(
            color: primaryColor,
            width: 2,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: containerColor,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r20))),
        ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.greyD8D8D8,
        selectedItemColor: primaryColor,
        unselectedItemColor: AppColors.grey5B5B5B,
      ),
      cardTheme: CardThemeData(
        color: containerColor,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: AppColors.white,
        shape: const CircleBorder(),
        elevation: 0,
        hoverElevation: 0,
        disabledElevation: 0,
      ),
      switchTheme: SwitchThemeData(
        padding: EdgeInsets.zero,
        trackOutlineWidth: WidgetStateProperty.all(0),
        thumbColor: WidgetStateProperty.all(AppColors.white),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        trackColor: WidgetStateProperty.all(primaryColor),
        trackOutlineColor: WidgetStateProperty.all(primaryColor),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return primaryColor;
          }
          return otherColor;
        }),
        overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return primaryColor.withValues(alpha: 0.12);
          }
          return otherColor.withValues(alpha: 0.12);
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return primaryColor;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(AppColors.white),
        side: BorderSide(color: otherColor, width: 2.0),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primaryColor,
        linearTrackColor: AppColors.greyD8D8D8,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStateProperty.all(containerColor),
          shape: WidgetStateProperty.all(const RoundedRectangleBorder(borderRadius: BorderRadius.zero)),
          elevation: WidgetStateProperty.all(8),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Colors.black, width: 1.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Colors.black, width: 1.0),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Colors.black, width: 1.5),
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 12.0),
          // Flèche en noir en mode clair
          suffixIconColor: Colors.black,
        ),
        textStyle: const TextStyle(fontFamily: 'NotoSans', color: AppColors.grey212121, fontSize: 15),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: containerColor,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(0.0))),
        titleTextStyle: const TextStyle(fontFamily: 'NotoSans', color: AppColors.grey212121, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStateProperty.all(containerColor),
        shape: WidgetStateProperty.all(
          const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(0.0)),
          ),
        ),
      ),
      searchViewTheme: SearchViewThemeData(
        backgroundColor: containerColor,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.r8)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primaryColor,
        inactiveTrackColor: AppColors.greyD8D8D8,
        thumbColor: primaryColor,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.all(primaryColor),
          side: WidgetStateProperty.all(
            BorderSide(
              color: primaryColor,
              width: 1.0,
            ),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(0.0),
            ),
          ),
          visualDensity: VisualDensity.compact,
          minimumSize: WidgetStateProperty.all(Size.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.all(primaryColor),
          overlayColor: WidgetStateProperty.all(primaryColor.withAlpha(40)),
          visualDensity: VisualDensity.compact,
          minimumSize: WidgetStateProperty.all(Size.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.all(primaryColor),
          foregroundColor: WidgetStateProperty.all(AppColors.white),
          overlayColor: WidgetStateProperty.all(primaryColor.withAlpha(40)),
          visualDensity: VisualDensity.compact,
          minimumSize: WidgetStateProperty.all(Size.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r8)),
        backgroundColor: Colors.transparent,
        labelStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.black),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: handleColor,
        selectionColor: selectedColor,
        selectionHandleColor: handleColor,
      ),
      inputDecorationTheme: InputDecorationTheme(
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: primaryColor, width: 2.0),
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.grey, width: 1.0),
        ),
        floatingLabelStyle: TextStyle(color: primaryColor),
        prefixIconColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return primaryColor;
          }
          return Colors.grey;
        }),
      ),
      useMaterial3: true,
    );

    // Nouveau design (option Paramètres > Affichage) : remplace aussi la couche Fluent.
    if (newDesign) return EveraryThemes.overlay(JwDesignTheme.apply(theme, primary: primaryColor));
    // Les menus contextuels gardent toujours le style du nouveau design (même option désactivée).
    final ThemeData legacy = desktop ? FluentDesktopTheme.apply(theme, primary: primaryColor) : theme;
    return EveraryThemes.overlay(_tinted(legacy, primaryColor).copyWith(popupMenuTheme: JwDesignTheme.popupMenuThemeFor(legacy)));
  }

  static ThemeData getDarkTheme(Color primaryColor, {bool newDesign = false}) {
    final bool desktop = isDesktop();
    Color subTitleColor = AppColors.greyC0C0C0;
    Color containerColor = AppColors.grey282828;
    Color searchBarColor = AppColors.grey1F1F1F;
    Color otherColor = AppColors.grey333333;
    Color selectedColor = AppColors.selectedColorDark;
    Color handleColor = AppColors.handleColorDark;

    final ThemeData theme = ThemeData(
        fontFamily: 'NotoSans',
        brightness: Brightness.dark,
        primaryColor: primaryColor,
        secondaryHeaderColor: AppColors.white,
        scaffoldBackgroundColor: AppColors.grey121212,
        extensions: <ThemeExtension<dynamic>>[
          EveraryThemeStyles(
            appBarTitle: TextStyle(fontSize: isDesktop() ? 15.0 : 19.0, fontWeight: FontWeight.bold, color: AppColors.white),
            appBarSubTitle: TextStyle(fontSize: isDesktop() ? 13.0 : 14.0, color: subTitleColor),
            squareTitle: const TextStyle(fontSize: 9, color: AppColors.white, height: 1.2, fontWeight: FontWeight.w400),
            rectanglePublicationTitle: const TextStyle(fontSize: 14.0, color: AppColors.white, height: 1.1),
            rectanglePublicationContext: TextStyle(fontSize: 11.0, color: subTitleColor, height: 1.2),
            rectanglePublicationSubtitle: TextStyle(fontSize: 11.0, color: subTitleColor, height: 1.2),
            rectangleMediaItemTitle: const TextStyle(fontSize: 10.0, color: AppColors.white, height: 1.1),
            rectangleMediaItemSubTitle: TextStyle(fontSize: 10.0, color: subTitleColor, height: 1.1),
            rectangleMediaItemLargeTitle: const TextStyle(fontSize: 11.5, color: AppColors.white, height: 1),
            categoryTitle: const TextStyle(fontSize: 12.0, fontStyle: FontStyle.italic, color: Colors.grey),
            labelTitle: const TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold, color: AppColors.white),
            containerColor: containerColor,
            otherColor: otherColor
          ),
        ],
        cardColor: containerColor,
        canvasColor: otherColor,
        iconTheme: IconThemeData(color: primaryColor),
        iconButtonTheme: IconButtonThemeData(
          style: ButtonStyle(
              iconColor: WidgetStateProperty.all(primaryColor),
              visualDensity: VisualDensity.compact,
              minimumSize: WidgetStateProperty.all(Size.zero),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        appBarTheme: AppBarThemeData(
          backgroundColor: containerColor,
          scrolledUnderElevation: 0,
          actionsPadding: const EdgeInsets.all(0),
        ),
        tabBarTheme: TabBarThemeData(
          tabAlignment: TabAlignment.start,
          indicatorSize: TabBarIndicatorSize.tab,
          labelStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 15, letterSpacing: 1.0, fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontSize: 15, letterSpacing: 1.0),
          labelColor: primaryColor,
          unselectedLabelColor: AppColors.white,
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(
              color: primaryColor,
              width: 2,
            ),
          ),
        ),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: containerColor,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r20))),
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: containerColor,
          selectedItemColor: primaryColor,
          unselectedItemColor: AppColors.greyC0C0C0,
        ),
        cardTheme: CardThemeData(
          color: containerColor,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: primaryColor,
          foregroundColor: AppColors.grey333333,
          shape: const CircleBorder(),
          elevation: 0,
          hoverElevation: 0,
          disabledElevation: 0,
        ),
        switchTheme: SwitchThemeData(
          padding: EdgeInsets.zero,
          trackOutlineWidth: WidgetStateProperty.all(0),
          thumbColor: WidgetStateProperty.all(AppColors.white),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          trackColor: WidgetStateProperty.all(primaryColor),
          trackOutlineColor: WidgetStateProperty.all(primaryColor),
        ),
        radioTheme: RadioThemeData(
          fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.selected)) {
              return primaryColor;
            }
            return otherColor;
          }),
          overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.selected)) {
              return primaryColor.withValues(alpha: 0.12);
            }
            return otherColor.withValues(alpha: 0.12);
          }),
          side: const BorderSide(
            color: AppColors.greyC0C0C0,
            width: 2.0,
          ),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.selected)) {
              return primaryColor;
            }
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(AppColors.white),
          side: const BorderSide(
            color: AppColors.greyC0C0C0,
            width: 2.0,
          ),
        ),
        progressIndicatorTheme: ProgressIndicatorThemeData(
          color: primaryColor,
          linearTrackColor: otherColor,
        ),
        dropdownMenuTheme: DropdownMenuThemeData(
          menuStyle: MenuStyle(
            backgroundColor: WidgetStateProperty.all(otherColor),
            shape: WidgetStateProperty.all(const RoundedRectangleBorder(borderRadius: BorderRadius.zero)),
            elevation: WidgetStateProperty.all(8),
            // Optionnel : restreindre la taille du menu qui s'ouvre
            // minimumSize: WidgetStateProperty.all(const Size(100, 30)),
          ),
          inputDecorationTheme: InputDecorationTheme(
            isDense: true,
            filled: true,
            fillColor: containerColor,
            // Réduire les marges internes au minimum pour baisser la hauteur
            contentPadding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
            // Forcer une hauteur plus compacte pour le champ
            constraints: const BoxConstraints(
              minHeight: 30.0,
              maxHeight: 40.0,
              // maxWidth: 150.0, // Décommentez et ajustez si vous voulez restreindre la largeur
            ),
            suffixIconColor: AppColors.white,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: otherColor,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(0.0))),
          titleTextStyle: const TextStyle(fontFamily: 'NotoSans', color: AppColors.white, fontSize: 20, fontWeight: FontWeight.bold),
        ),
        searchBarTheme: SearchBarThemeData(
          backgroundColor: WidgetStateProperty.all(searchBarColor),
          shape: WidgetStateProperty.all(
            const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(0.0)),
            ),
          ),
          elevation: WidgetStateProperty.all(0),
          constraints: const BoxConstraints(maxHeight: 48, minHeight: 48),
          padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: AppSpacing.s10)),
          textStyle: WidgetStateProperty.all(const TextStyle(fontFamily: 'NotoSans', color: AppColors.white, decoration: TextDecoration.none)),
          hintStyle: WidgetStateProperty.all(const TextStyle(fontFamily: 'NotoSans', color: AppColors.greyC0C0C0, decoration: TextDecoration.none)),
        ),
        searchViewTheme: SearchViewThemeData(
          backgroundColor: containerColor,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.r8)),
          ),
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: primaryColor,
          inactiveTrackColor: AppColors.greyD8D8D8,
          thumbColor: primaryColor,
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.all(primaryColor),
            side: WidgetStateProperty.all(
              BorderSide(
                color: primaryColor,
                width: 1.0,
              ),
            ),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(0.0),
              ),
            ),
            visualDensity: VisualDensity.compact,
            minimumSize: WidgetStateProperty.all(Size.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.all(primaryColor),
            visualDensity: VisualDensity.compact,
            minimumSize: WidgetStateProperty.all(Size.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.all(primaryColor),
            foregroundColor: WidgetStateProperty.all(AppColors.white),
            overlayColor: WidgetStateProperty.all(primaryColor.withAlpha(40)),
            visualDensity: VisualDensity.compact,
            minimumSize: WidgetStateProperty.all(Size.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        chipTheme: ChipThemeData(
      selectedColor: primaryColor,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r8)),
      backgroundColor: Colors.transparent,
      labelStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.white),
    ),
        textSelectionTheme: TextSelectionThemeData(
          cursorColor: handleColor,
          selectionColor: selectedColor,
          selectionHandleColor: handleColor,
        ),
        inputDecorationTheme: InputDecorationTheme(
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: primaryColor, width: 2.0),
          ),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.grey, width: 1.0),
          ),
          floatingLabelStyle: TextStyle(color: primaryColor),
          prefixIconColor: WidgetStateColor.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return primaryColor;
            }
            return Colors.grey;
          }),
        ),
        useMaterial3: true,
    );

    // Nouveau design (option Paramètres > Affichage) : remplace aussi la couche Fluent.
    if (newDesign) return EveraryThemes.overlay(JwDesignTheme.apply(theme, primary: primaryColor));
    // Les menus contextuels gardent toujours le style du nouveau design (même option désactivée).
    final ThemeData legacy = desktop ? FluentDesktopTheme.apply(theme, primary: primaryColor) : theme;
    return EveraryThemes.overlay(_tinted(legacy, primaryColor).copyWith(popupMenuTheme: JwDesignTheme.popupMenuThemeFor(legacy)));
  }

  static Color getWebviewBackgroundColor(bool isDark, {bool isWhite = true}) {
    return (isDark ? EveraryThemes.current.dark : EveraryThemes.current.light).background ??
        Color(isDark ? 0xFF121212 : isWhite ? 0xFFFFFFFF : 0xFFF1F1F1);
  }
}