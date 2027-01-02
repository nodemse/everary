import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/media.dart';

/// Anneau de progression avec une croix au centre : le toucher annule le téléchargement.
class DownloadCancelSpinner extends StatelessWidget {
  final Media media;
  final Color color;

  const DownloadCancelSpinner({super.key, required this.media, required this.color});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: media.progressNotifier,
      builder: (context, progress, _) => SizedBox(
        width: 28,
        height: 28,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                // Progression inconnue (préparation) : l'anneau tourne
                value: progress < 0 ? null : progress,
                strokeWidth: 2,
                color: color,
                backgroundColor: color.withValues(alpha: 0.25),
              ),
            ),
            Icon(JwIcons.x, size: 12, color: color),
          ],
        ),
      ),
    );
  }
}

/// Bouton de téléchargement d'un média, comme JW Library : nuage avec flèche, anneau et croix pendant
/// le téléchargement, flèches quand une mise à jour existe. Rien quand le fichier est là et à jour.
class MediaDownloadButton extends StatelessWidget {
  final Media media;

  /// Posé sur une vignette : icône blanche avec une ombre.
  final bool onImage;

  const MediaDownloadButton({super.key, required this.media, this.onImage = false});

  @override
  Widget build(BuildContext context) {
    final Color color = onImage
        ? AppColors.white
        : (Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B);
    final List<Shadow>? shadows = onImage ? const [Shadow(blurRadius: 6, color: Colors.black)] : null;

    return ListenableBuilder(
      listenable: Listenable.merge([media.isDownloadingNotifier, media.isDownloadedNotifier, media.hasUpdateNotifier]),
      builder: (context, _) {
        final bool downloading = media.isDownloadingNotifier.value;
        final bool hasUpdate = media.updateAvailable;
        if (!downloading && !hasUpdate && media.isDownloadedNotifier.value) return const SizedBox.shrink();

        return Builder(
          builder: (anchor) => IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            onPressed: () {
              if (downloading) {
                media.updateAvailable ? media.cancelUpdate(context) : media.cancelDownload(context);
              } else if (hasUpdate) {
                media.update(context);
              } else {
                // Le menu des résolutions s'ouvre sous le bouton
                final box = anchor.findRenderObject() as RenderBox?;
                media.download(context, tapPosition: box?.localToGlobal(Offset(0, box.size.height)));
              }
            },
            icon: downloading
                ? DownloadCancelSpinner(media: media, color: color)
                : Icon(hasUpdate ? JwIcons.arrows_circular : JwIcons.cloud_arrow_down, size: 24, color: color, shadows: shadows),
          ),
        );
      },
    );
  }
}
