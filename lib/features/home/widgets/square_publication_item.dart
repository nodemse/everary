import 'package:everary/shared/widgets/download_status_line.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/shared/widgets/blurred_backdrop_image.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

class HomeSquarePublicationItem extends StatelessWidget {
  final Publication publication;
  final bool toolbox;
  final bool favorite;

  const HomeSquarePublicationItem({super.key, required this.publication, this.toolbox = false, this.favorite = false});

  /// [inline] (nouveau design) : bouton « ⋯ » à côté du titre, sans position absolue.
  Widget _buildPopupMenu({bool inline = false, Color? color}) {
    final Widget button = RepaintBoundary(
            child: ItemMenuButton(
              compact: inline,
              onImage: !inline,
              color: color,
              itemBuilder: (context) => publicationMenuItems(context, publication),
            )
        );
    if (inline) return button;
    return PositionedDirectional(top: -5, end: -8, child: button);
  }

  Widget buildProgressBar(double itemHeight) {
    return ValueListenableBuilder<bool>(
      valueListenable: publication.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        return isDownloading ? PositionedDirectional(
          bottom: 0,
          end: 0,
          height: 2,
          width: itemHeight,
          child: RepaintBoundary(
            child: ValueListenableBuilder<bool>(
              valueListenable: publication.isDownloadingNotifier,
              builder: (context, isDownloading, _) {
                return ValueListenableBuilder<double>(
                  valueListenable: publication.progressNotifier,
                  builder: (context, progress, _) {
                    return LinearProgressIndicator(
                      value: progress == -1 ? null : progress,
                      valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                      backgroundColor: AppColors.greyC0C0C0,
                      minHeight: 2,
                    );
                  },
                );
              },
            ),
          ),
        ) : const SizedBox.shrink();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    
    final double itemWidth = AppDimensions.itemWidth();
    final double imageHeight = AppDimensions.itemImageHeight();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    // Nouveau design : image rectangle 2:1 (paysage si dispo), titre en lien, « ⋯ » à droite du titre.
    // Sans image paysage, la vignette carrée est centrée sur un fond flouté, zoomé et assombri.
    final String? landscapeUrl = publication.imageLsr ?? publication.networkImageLsr ?? publication.imagePnr ?? publication.networkImagePnr;
    final Widget image = ClipRRect(
      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
      child: (landscapeUrl == null)
          ? BlurredBackdropImage(
              imageUrl: publication.imageSqr ?? publication.networkImageSqr,
              icon: publication.category.icon,
              height: imageHeight,
              width: itemWidth,
            )
          : ImageCachedWidget(
              imageUrl: landscapeUrl,
              icon: publication.category.icon,
              height: imageHeight,
              width: itemWidth,
            ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => publication.showMenu(context, showDownloadDialog: false),
        child: SizedBox(
            width: itemWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    image,
                    buildProgressBar(itemWidth),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        publication.getShortTitle(),
                        style: TextStyle(fontSize: 14, height: 1.2, color: titleColor),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 24, height: 24, child: _buildPopupMenu(inline: true)),
                  ],
                ),
                const SizedBox(height: 2),
                DownloadStatusLine.publication(
                  publication,
                  fontSize: 11,
                  showFavorite: !favorite,
                  details: [if (publication.year > 0) '${publication.year}', publication.keySymbol],
                ),
              ],
            )
        ),
      )
    );
  }
}
