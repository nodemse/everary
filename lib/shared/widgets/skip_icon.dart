import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/settings/personalization.dart';

/// Pictogramme d'un saut : celui qui porte le bon nombre, sinon la flèche seule.
IconData skipIcon({required bool forward}) {
  if (forward) return Personalization.seekForward == 15 ? JwIcons.arrow_circular_right_15 : JwIcons.arrow_circular_right;
  return Personalization.seekBack == 5 ? JwIcons.arrow_circular_left_5 : JwIcons.arrow_circular_left;
}

class SkipIcon extends StatelessWidget {
  const SkipIcon({super.key, required this.forward, this.size});

  final bool forward;
  final double? size;

  @override
  Widget build(BuildContext context) => Icon(skipIcon(forward: forward), size: size);
}
