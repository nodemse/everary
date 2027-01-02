import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

Widget getLoadingWidget(Color color, {double? size = 56, double? strokeWidth = 3}) {
  final double box = size ?? 56;
  final Widget spinner = Center(
    child: JwSpinner(color: color, size: box > 64 ? 56 : box, strokeWidth: strokeWidth ?? 3),
  );
  // Une grande taille réserve la hauteur (fenêtres de dialogue) sans grossir l'arc
  return box > 64 ? SizedBox(height: box, child: spinner) : spinner;
}

/// L'indicateur de chargement de JW Library : un arc fin, presque fermé, qui tourne.
class JwSpinner extends StatefulWidget {
  const JwSpinner({super.key, this.color, this.size = 56, this.strokeWidth = 3});

  final Color? color;
  final double size;
  final double strokeWidth;

  @override
  State<JwSpinner> createState() => _JwSpinnerState();
}

class _JwSpinnerState extends State<JwSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // La couleur « principale » (texte) devient le bleu des liens du thème
    final Color color = widget.color == null || widget.color == Theme.of(context).primaryColor
        ? jwAccentFill(context)
        : widget.color!;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      // Le RepaintBoundary crée une couche (layer) séparée sur le GPU
      child: RepaintBoundary(
        child: RotationTransition(
          turns: _turn,
          child: CircularProgressIndicator(value: 0.8, color: color, strokeWidth: widget.strokeWidth, strokeCap: StrokeCap.round),
        ),
      ),
    );
  }
}

Widget emptyStateWidget(String title, IconData icon) {
  return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 100,
              color: Colors.grey.withValues(alpha: 0.3),
            ),
            const SizedBox(height: AppSpacing.s20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
}
