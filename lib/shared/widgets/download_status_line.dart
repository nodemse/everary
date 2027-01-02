import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';

/// Ligne d'état sous un titre, comme JW Library : coche sur appareil (téléchargé), nuage (en ligne),
/// flèches (mise à jour), croix (téléchargement en cours), puis les détails séparés par « · ».
/// Toucher l'icône télécharge, met à jour ou annule.
class DownloadStatusLine extends StatelessWidget {
  final Publication? publication;
  final Media? media;
  final List<String> details;
  final double fontSize;

  /// Étoile après les détails quand l'élément est un favori.
  final bool showFavorite;

  const DownloadStatusLine.publication(Publication this.publication, {super.key, this.details = const [], this.fontSize = 12, this.showFavorite = true}) : media = null;

  const DownloadStatusLine.media(Media this.media, {super.key, this.details = const [], this.fontSize = 12, this.showFavorite = true}) : publication = null;

  @override
  Widget build(BuildContext context) {
    final pub = publication;
    final med = media;
    final Color color = Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    return ListenableBuilder(
      listenable: Listenable.merge([
        pub?.isDownloadingNotifier ?? med!.isDownloadingNotifier,
        pub?.isDownloadedNotifier ?? med!.isDownloadedNotifier,
        pub?.hasUpdateNotifier ?? med!.hasUpdateNotifier,
        pub?.isFavoriteNotifier ?? med!.isFavoriteNotifier,
      ]),
      builder: (context, _) {
        final bool downloading = (pub?.isDownloadingNotifier ?? med!.isDownloadingNotifier).value;
        final bool downloaded = (pub?.isDownloadedNotifier ?? med!.isDownloadedNotifier).value;
        final bool hasUpdate = pub != null ? pub.hasUpdateNotifier.value : med!.updateAvailable;
        final bool favorite = (pub?.isFavoriteNotifier ?? med!.isFavoriteNotifier).value;

        final IconData icon = downloading
            ? JwIcons.x
            : hasUpdate
                ? JwIcons.arrows_circular
                : downloaded
                    ? JwIcons.device_check__fill
                    : JwIcons.cloud__fill;

        // Rien à faire quand c'est téléchargé et à jour : le toucher reste celui de la tuile
        final bool actionable = downloading || hasUpdate || !downloaded;

        final Widget iconWidget = Builder(
          builder: (iconContext) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: !actionable
                ? null
                : () {
                    if (pub != null) {
                      if (downloading) {
                        pub.cancelDownload();
                      } else if (hasUpdate) {
                        pub.update(context);
                      } else {
                        pub.download(context);
                      }
                      return;
                    }
                    if (downloading) {
                      med!.updateAvailable ? med.cancelUpdate(context) : med.cancelDownload(context);
                    } else if (hasUpdate) {
                      med!.update(context);
                    } else {
                      // Le menu des résolutions s'ouvre sous l'icône
                      final box = iconContext.findRenderObject() as RenderBox?;
                      med!.download(context, tapPosition: box?.localToGlobal(Offset(0, box.size.height)));
                    }
                  },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 2, top: 1, bottom: 1),
              child: Icon(icon, size: fontSize + 2, color: color),
            ),
          ),
        );

        final text = details.where((d) => d.isNotEmpty).join(' · ');
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            if (text.isNotEmpty)
              Flexible(child: Text(' · $text', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: fontSize, color: color, height: 1.2))),
            if (showFavorite && favorite) ...[
              const SizedBox(width: 6),
              Icon(JwIcons.star, size: fontSize + 2, color: color),
            ],
          ],
        );
      },
    );
  }
}
