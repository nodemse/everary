import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/dialogs/publication_dialogs.dart';
import 'package:everary/shared/widgets/right_click_region.dart';

/// Ajoute à [child] le menu image (enregistrer / partager / playlist) :
/// appui long sur mobile, clic droit instantané sur desktop.
///
/// [source] : chemin local ou URL de l'image. Si null / vide, [child] est rendu tel quel.
class ImageMenuRegion extends StatelessWidget {
  final String? source;
  final Widget child;

  const ImageMenuRegion({super.key, required this.source, required this.child});

  void _show(BuildContext context, Offset position) {
    showFloatingMenuAtPosition(
      context,
      source!,
      position.dx,
      position.dy,
      globalCoordinates: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final src = source;
    if (src == null || src.isEmpty) return child;

    return RightClickRegion(
      onRightClick: (pos) => _show(context, pos),
      // Pas de onTap ici : le tap reste géré par l'enfant
      child: GestureDetector(
        onLongPressStart: (details) {
          HapticFeedback.mediumImpact();
          _show(context, details.globalPosition);
        },
        child: child,
      ),
    );
  }
}
