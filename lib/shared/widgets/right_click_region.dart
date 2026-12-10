import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Clic droit instantané (desktop) sur [child].
///
/// Par défaut, l'app transforme tout clic droit en appui long simulé (délai ≈ 0,5 s, voir
/// everary_app.dart). Ce widget déclenche [onRightClick] tout de suite et prévient la simulation
/// pour qu'elle ne rouvre pas le même menu une seconde fois.
class RightClickRegion extends StatelessWidget {
  final Widget child;

  /// Reçoit la position globale du clic.
  final void Function(Offset globalPosition) onRightClick;

  const RightClickRegion({super.key, required this.child, required this.onRightClick});

  /// Posé à true par un [RightClickRegion] qui vient de traiter le clic ; lu puis remis à false
  /// par le Listener racine (les événements remontent de l'enfant vers la racine).
  static bool handled = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (PointerDownEvent e) {
        if (e.kind == PointerDeviceKind.mouse && (e.buttons & kSecondaryMouseButton) != 0) {
          handled = true;
          onRightClick(e.position);
        }
      },
      child: child,
    );
  }
}
