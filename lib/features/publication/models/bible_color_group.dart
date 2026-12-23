import 'package:everary/core/ui/everary_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';

class BibleColorGroup {
  static Color getGroupColorAt(int groupId) {
    final bool isDark = Theme.of(GlobalKeyService.mainPageKey.currentContext!).brightness == Brightness.dark;
    final Color bibleColor = (isDark ? EveraryThemes.current.dark : EveraryThemes.current.light).accent ?? EverarySettings().bibleColor;

    // Fonction utilitaire pour ajuster la luminosité
    // Valeur négative pour assombrir
    Color adjustLightness(Color color, double amount) {
      final hsl = HSLColor.fromColor(color);
      return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor().withValues(alpha: isDark ? 0.7 : 0.9);
    }

    switch (groupId) {
      case 0:
      case 3:
      case 4:
      case 7:
      // On assombrit la couleur de 15% (ajuste la valeur selon tes besoins)
        return adjustLightness(bibleColor, isDark ? -0.15 : -0.1);

      case 2:
      case 6:
      // Variante plus claire (20% de luminosité en plus)
        return adjustLightness(bibleColor, isDark ? 0.1 : 0.01);

      case 1:
      case 5:
      // Variante légèrement plus claire (10% de luminosité en plus)
        return adjustLightness(bibleColor, isDark ? 0 : 0.06);

      default:
        return bibleColor;
    }
  }
}
