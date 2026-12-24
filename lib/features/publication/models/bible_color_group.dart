import 'package:everary/core/ui/everary_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';

class BibleColorGroup {
  static Color getGroupColorAt(int groupId) {
    final bool isDark = Theme.of(GlobalKeyService.mainPageKey.currentContext!).brightness == Brightness.dark;
    final accent = (isDark ? EveraryThemes.current.dark : EveraryThemes.current.light).accent;
    return colorFor(accent, EverarySettings().bibleColor, groupId, isDark);
  }

  /// Sans accent de thème : la couleur choisie dans les réglages, éclaircie ou assombrie comme avant. Avec un
  /// thème : sa teinte seule, en tuiles profondes (texte blanc lisible) dont les groupes diffèrent nettement.
  static Color colorFor(Color? accent, Color chosen, int groupId, bool isDark) {
    // 0 : les deux groupes de référence ; 1 et 2 : de plus en plus clairs
    final step = switch (groupId) { 1 || 5 => 1, 2 || 6 => 2, _ => 0 };
    if (accent == null) {
      final hsl = HSLColor.fromColor(chosen);
      final amount = (isDark ? const [-0.15, 0.0, 0.1] : const [-0.1, 0.06, 0.01])[step];
      return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor().withValues(alpha: isDark ? 0.7 : 0.9);
    }
    final hsl = HSLColor.fromColor(accent);
    // Les accents gris restent gris ; les autres sont ramenés à une saturation douce
    final saturation = hsl.saturation < 0.12 ? hsl.saturation : hsl.saturation.clamp(0.30, 0.48);
    final lightness = (isDark ? const [0.22, 0.28, 0.34] : const [0.30, 0.37, 0.44])[step];
    return HSLColor.fromAHSL(1, hsl.hue, saturation, lightness).toColor();
  }
}
