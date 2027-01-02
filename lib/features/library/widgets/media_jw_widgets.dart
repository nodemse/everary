import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

// Éléments des pages Vidéos / Audios, aux mesures de JW Library (colonne de 760 px).

/// Marge latérale qui centre une colonne de 760 px.
double jwSidePadding(double width) => width > 808 ? (width - 760) / 2 : 24;

/// Ligne d'une catégorie : vignette carrée 64 px et titre bleu.
class JwMediaCategoryRow extends StatelessWidget {
  final MediaCategory category;
  final bool isAudio;
  final VoidCallback onTap;

  /// Vignette d'un des médias, quand la catégorie n'a aucune image (« Enfants » → « Leçons animées »…).
  final String? fallbackImageUrl;

  const JwMediaCategoryRow({super.key, required this.category, required this.isAudio, required this.onTap, this.fallbackImageUrl});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ImageCachedWidget(
              // L'API ne donne souvent qu'une image panoramique pour les catégories : recadrée en carré
              imageUrl: category.images?.squareImageUrl ??
                  category.images?.squareFullSizeImageUrl ??
                  category.images?.extraWideImageUrl ??
                  category.images?.wideImageUrl ??
                  fallbackImageUrl,
              fit: BoxFit.cover,
              icon: isAudio ? JwIcons.headphones__simple : JwIcons.video,
              height: 64,
              width: 64,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category.name ?? '',
                style: TextStyle(fontSize: 16, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bannière sur toute la largeur, grand titre, puis « Lire » et « Lecture aléatoire ».
class JwMediaBanner extends StatelessWidget {
  final String? imageUrl;
  final String title;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  const JwMediaBanner({super.key, this.imageUrl, required this.title, required this.onPlay, required this.onShuffle});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double side = jwSidePadding(constraints.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl != null && imageUrl!.isNotEmpty)
              ImageCachedWidget(
                imageUrl: imageUrl,
                icon: JwIcons.video,
                height: 195,
                width: constraints.maxWidth,
                fit: BoxFit.cover,
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(side, 20, side, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: onPlay,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF4A6DA7),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        icon: const Icon(JwIcons.play, size: 18),
                        label: const Text('Lire'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onShuffle,
                        style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
                        icon: const Icon(JwIcons.arrows_twisted_right, size: 18),
                        label: const Text('Lecture aléatoire'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
