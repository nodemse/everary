import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/text_styles.dart';

extension BuildContextThemeExt on BuildContext {
  EveraryThemeStyles get appStyles {
    final materialExt = Theme.of(this).extension<EveraryThemeStyles>();
    if (materialExt != null) return materialExt;

    // Si EveraryThemeStyles n'a pas de constructeur "fallback",
    // retournez une instance par défaut : EveraryThemeStyles(...)
    throw Exception("EveraryThemeStyles non trouvé dans le context.");
  }
}
