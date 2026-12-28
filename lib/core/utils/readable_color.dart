import 'dart:ui';

/// Assombrit [color] jusqu'à ce qu'un texte blanc reste lisible dessus (contraste d'au moins 4,5),
/// en gardant sa teinte : une pochette claire donnait un fond beige où tout disparaissait.
Color readableBackground(Color color) {
  var result = color.withValues(alpha: 1);
  // Contraste avec le blanc : 1,05 / (luminance + 0,05)
  while (result.computeLuminance() > 1.05 / 4.5 - 0.05) {
    result = Color.lerp(result, const Color(0xFF000000), 0.1)!;
  }
  return result;
}
