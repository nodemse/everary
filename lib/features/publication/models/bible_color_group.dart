import 'package:everary/core/constants/constants.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';

class BibleColorGroup {
  /// Les bleus de JW Library : Pentateuque, prophètes et Évangiles ; livres historiques ; livres poétiques.
  static const List<Color> _jwBlues = [Color(0xFF0A224B), Color(0xFF345996), Color(0xFF224680)];

  /// Ancienne couleur par défaut (rose) : enregistrée par « Par défaut », elle vaut « pas de choix ».
  static const int _oldDefault = 0xFF9E5177;

  static Color getGroupColorAt(int groupId) {
    final bool isDark = Theme.of(GlobalKeyService.mainPageKey.currentContext!).brightness == Brightness.dark;
    return colorFor(EverarySettings().bibleColor, groupId, isDark);
  }

  /// Bleus de JW Library par défaut, quel que soit le thème ; sinon la couleur choisie dans les réglages.
  static Color colorFor(Color chosen, int groupId, bool isDark) {
    // 0 : les deux groupes de référence ; 1 et 2 : de plus en plus clairs
    final step = switch (groupId) { 1 || 5 => 1, 2 || 6 => 2, _ => 0 };
    final argb = chosen.toARGB32();
    if (argb == Constants.defaultBibleColor.toARGB32() || argb == _oldDefault) return _jwBlues[step];

    final hsl = HSLColor.fromColor(chosen);
    final amount = (isDark ? const [-0.15, 0.0, 0.1] : const [-0.1, 0.06, 0.01])[step];
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor().withValues(alpha: isDark ? 0.7 : 0.9);
  }
}
