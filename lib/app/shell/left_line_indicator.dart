import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';

/// Barre verticale arrondie dessinée sur le bord gauche d'un item de navigation.
///
/// - Reste dessinée à x = 0 (bord gauche de la sidebar), comme avant.
/// - La largeur est bornée par `rect.width` : pas de débordement quand la
///   sidebar est réduite ou en pleine animation d'ouverture/fermeture.
class LeftLineIndicator extends ShapeBorder {
  const LeftLineIndicator({this.width = 4.5});

  final double width;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final double barWidth = math.min(width, rect.width);

    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, rect.top, barWidth, rect.height),
          const Radius.circular(AppRadius.r10),
        ),
      );
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => LeftLineIndicator(width: width * t);
}