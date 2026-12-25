import 'package:everary/core/ui/everary_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';

/// Palette centralisée de l'application[cite: 2].
///
/// - Les couleurs « brutes » sont classées par famille (grey, blue…) et nommées d'après leur valeur hexadécimale[cite: 2].
/// - La section « Rôles » donne des noms sémantiques aux usages les plus courants : à privilégier dans le nouveau code[cite: 2].
/// - Pour changer une teinte dans toute l'application, il suffit de modifier sa valeur ici[cite: 2].
class AppColors {
  const AppColors._();

  // ---- grey
  static const Color grey0F0F0F = Color(0xFF0F0F0F);
  static const Color grey111111 = Color(0xFF111111);
  static const Color grey121212 = Color(0xFF121212);
  static const Color grey96121212 = Color(0x96121212);
  static const Color grey1E1E1E = Color(0xFF1E1E1E);
  static const Color greyEE1E1E1E = Color(0xEE1E1E1E);
  static const Color grey1F1F1F = Color(0xFF1F1F1F);
  static const Color grey202020 = Color(0xFF202020);
  static const Color grey212121 = Color(0xFF212121);
  static const Color greyDF222222 = Color(0xDF222222);
  static const Color grey282828 = Color(0xFF282828);
  static const Color grey292929 = Color(0xFF292929);

  /// Carré d'une vignette sans image, identique en clair et en foncé (comme sur jw.org).
  static const Color coverPlaceholder = Color(0xFFA7A7A7);
  static const Color grey4F4F4F = Color(0xFF4F4F4F);

  static const Color grey333333 = Color(0xFF333333);

  static const Color grey5B5B5B = Color(0xFF5B5B5B);

  static const Color greyA7A7A7 = Color(0xFFA7A7A7);

  static const Color grey757575 = Color(0xFF757575);

  static const Color grey8E8E8E = Color(0xFF8E8E8E);
  
  static const Color grey9D9D9D = Color(0xFF9D9D9D);

  static const Color grey626262 = Color(0xFF626262);
  
  static const Color greyC0C0C0 = Color(0xFFC0C0C0);

  static const Color grey3C3C3C = Color(0xFF3C3C3C);
  
  static const Color greyD8D8D8 = Color(0xFFD8D8D8);
  static const Color greyDADAD9 = Color(0xFFDADAD9);
  static const Color greyF1F1F1 = Color(0xFFF1F1F1);
  static const Color greyF3F3F3 = Color(0xFFF3F3F3);
  
  // ---- white
  static const Color white = Color(0xFFFFFFFF);

  // ---- black
  static const Color black = Color(0xFF000000);
  // ---- blue
  static const Color blue143368 = Color(0xFF0A224B);
  static const Color bluee8effb = Color(0xFFE8EFFB);

  static const Color blue345996 = Color(0xFF345996);

  // -- JW-ORG
  static const Color blue4a6da7 = Color(0xFF4A6DA7);

  // ---- blue app
  /// Couleur des liens. Nouveau design : celle du site (#4A6DA7 clair / #9FB9E3 sombre).
  static Color get linkBlueLight => EveraryThemes.linkColor(false) ?? (EverarySettings().isNewDesign ? const Color(0xFF4A6DA7) : const Color(0xFF2F5FA5));
  static Color get linkBlueDark => EveraryThemes.linkColor(true) ?? (EverarySettings().isNewDesign ? const Color(0xFF9FB9E3) : const Color(0xFF8DA9D9));

  // ---- Selected color / Handle color
  static const Color handleColorLight = Color(0xFF4A6DA7);
  static const Color selectedColorLight = Color(0x674A6DA7);
  static const Color handleColorDark = Color(0xFFA0B9E2);
  static const Color selectedColorDark = Color(0x67A0B9E2);

  // ---- yellow
  static const Color yellow86761E = Color(0xFF86761E);
  static const Color yellowF8D587 = Color(0xFFF8D587);
  static const Color yellowFFF9BB = Color(0xFFFFF9BB);

  // ---- orange
  static const Color orangeD85D2A = Color(0xFFD85D2A);
  static const Color orangeE88B3A = Color(0xFFE88B3A);
  static const Color orangeF2B05E = Color(0xFFF2B05E);

  // ---- red
  static const Color redB41D21 = Color(0xFFB41D21);

  // ---- pink
  static const Color pink9E5177 = Color(0xFF9E5177);
  static const Color pinkAA6191 = Color(0xFFAA6191);
  static const Color pinkBA71A1 = Color(0xFFBA71A1);

  // ---- Bookmarks
  /// Light
  static const Color bookmarkLight0 = Color(0xFF8A4363);
  static const Color bookmarkLight1 = Color(0xFF756598);
  static const Color bookmarkLight2 = Color(0xFF6A7FAD);
  static const Color bookmarkLight3 = Color(0xFF66B0B1);
  static const Color bookmarkLight4 = Color(0xFF5F8D64);
  static const Color bookmarkLight5 = Color(0xFF7DBC7A);
  static const Color bookmarkLight6 = Color(0xFFCACE76);
  static const Color bookmarkLight7 = Color(0xFFC78455);
  static const Color bookmarkLight8 = Color(0xFFC26350);
  static const Color bookmarkLight9 = Color(0xFF8E6343);
  
  /// Dark
  static const Color bookmarkDark0 = Color(0xFFB72B6B);
  static const Color bookmarkDark1 = Color(0xFF7956A8);
  static const Color bookmarkDark2 = Color(0xFF5A81C2);
  static const Color bookmarkDark3 = Color(0xFF46B3BE);
  static const Color bookmarkDark4 = Color(0xFF1FA356);
  static const Color bookmarkDark5 = Color(0xFF5CD293);
  static const Color bookmarkDark6 = Color(0xFFC8E253);
  static const Color bookmarkDark7 = Color(0xFFDA7B50);
  static const Color bookmarkDark8 = Color(0xFFC25856);
  static const Color bookmarkDark9 = Color(0xFFA35E00);

  // ---- Note
  /// Light
  static const Color noteLight0 = Color(0xFFF1F1F1);
  static const Color noteLight1 = Color(0xFFFFFCE6);
  static const Color noteLight2 = Color(0xFFEFFBE6);
  static const Color noteLight3 = Color(0xFFE6F7FF);
  static const Color noteLight4 = Color(0xFFFFE6F0);
  static const Color noteLight5 = Color(0xFFFFF0E6);
  static const Color noteLight6 = Color(0xFFF1EAFA);
  static const Color noteLight7 = Color(0xFFFED6D6);
  static const Color noteLight8 = Color(0xFFF1E0CE);
  
  /// Dark
  static const Color noteDark0 = Color(0xFF292929);
  static const Color noteDark1 = Color(0xFF49400E);
  static const Color noteDark2 = Color(0xFF233315);
  static const Color noteDark3 = Color(0xFF203646);
  static const Color noteDark4 = Color(0xFF401F2C);
  static const Color noteDark5 = Color(0xFF49290E);
  static const Color noteDark6 = Color(0xFF2D2438);
  static const Color noteDark7 = Color(0xFF441A1B);
  static const Color noteDark8 = Color(0xFF382B18);

  // ---- Note Indicator
  /// Light
  static const Color noteIndicatorLight0 = Color(0xFFC0C0C0);
  static const Color noteIndicatorLight1 = Color(0xFFFFF37A);
  static const Color noteIndicatorLight2 = Color(0xFFB7E492);
  static const Color noteIndicatorLight3 = Color(0xFF98D8FF);
  static const Color noteIndicatorLight4 = Color(0xFFF698BC);
  static const Color noteIndicatorLight5 = Color(0xFFFFBA8A);
  static const Color noteIndicatorLight6 = Color(0xFFC1A7E2);
  static const Color noteIndicatorLight7 = Color(0xFFB95E5E);
  static const Color noteIndicatorLight8 = Color(0xFF92714F);
  
  /// Dark
  static const Color noteIndicatorDark0 = Color(0xFF626262);
  static const Color noteIndicatorDark1 = Color(0xFFE9C600);
  static const Color noteIndicatorDark2 = Color(0xFF66A333);
  static const Color noteIndicatorDark3 = Color(0xFF4AA1DD);
  static const Color noteIndicatorDark4 = Color(0xFFC64677);
  static const Color noteIndicatorDark5 = Color(0xFFE96D00);
  static const Color noteIndicatorDark6 = Color(0xFF7B57A7);
  static const Color noteIndicatorDark7 = Color(0xFF861B1D);
  static const Color noteIndicatorDark8 = Color(0xFF443319);
}