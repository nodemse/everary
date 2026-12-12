import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Image carrée présentée dans un cadre rectangulaire (nouveau design de l'accueil).
///
/// Fond : la même image, zoomée, floutée et assombrie. Devant : l'image carrée entière, centrée,
/// sans recadrage. Évite d'étirer ou de rogner une vignette carrée dans une tuile 2:1.
class BlurredBackdropImage extends StatelessWidget {
  final String? imageUrl;
  final IconData? icon;
  final double width;
  final double height;

  /// Intensité du flou du fond.
  final double blurSigma;

  /// Opacité du voile noir posé sur le fond (0 = pas d'assombrissement).
  final double darkness;

  const BlurredBackdropImage({
    super.key,
    required this.imageUrl,
    required this.width,
    required this.height,
    this.icon,
    this.blurSigma = 8,
    this.darkness = 0.45,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Fond : même image, zoomée (cover + scale), floutée puis assombrie
          ClipRect(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma, tileMode: TileMode.clamp),
              child: Transform.scale(
                scale: 1.6,
                child: ImageCachedWidget(
                  imageUrl: imageUrl,
                  icon: icon,
                  width: width,
                  height: height,
                  animation: false,
                ),
              ),
            ),
          ),
          ColoredBox(color: Colors.black.withValues(alpha: darkness)),

          // 2. Image carrée entière, centrée
          Center(
            child: ImageCachedWidget(
              imageUrl: imageUrl,
              icon: icon,
              width: height,
              height: height,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }
}
