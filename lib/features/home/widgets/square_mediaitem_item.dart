import 'package:everary/shared/widgets/media_download_button.dart';
import 'package:everary/shared/widgets/download_status_line.dart';
import 'package:everary/shared/widgets/media_duration_badge.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/shared/widgets/blurred_backdrop_image.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

class HomeSquareMediaItemItem extends StatelessWidget {
  final Media media;
  final bool favorite;

  const HomeSquareMediaItemItem({super.key, required this.media, this.favorite = false});

  /// [inline] (nouveau design) : bouton « ⋯ » à côté du titre, sans position absolue.
  Widget _buildPopupMenu({bool inline = false, Color? color}) {
    final Widget button = ItemMenuButton(
        compact: inline,
        onImage: !inline,
        color: color,
        itemBuilder: (context) => mediaMenuItems(context, media),
    );
    if (inline) return button;
    return PositionedDirectional(top: -5, end: -8, child: button);
  }

  Widget _buildProgressBar(double itemHeight) {
    return PositionedDirectional(
      bottom: 0,
      end: 0,
      height: 2,
      width: itemHeight,
      child: RepaintBoundary(
        child: ValueListenableBuilder<bool>(
          valueListenable: media.isDownloadingNotifier,
          builder: (context, isDownloading, _) {
            if (!isDownloading) return const SizedBox.shrink();
        
            return ValueListenableBuilder<double>(
              valueListenable: media.progressNotifier,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    
    final double itemWidth = AppDimensions.itemWidth();
    final double imageHeight = AppDimensions.itemImageHeight();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: InkWell(
          onTap: () {
            media.showPlayer(context);
          },
          child: SizedBox(
            width: itemWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                      child: ((media.images?.wideImageUrl ?? media.images?.wideFullSizeImageUrl) == null)
                          // Pas d'image large : vignette carrée centrée sur un fond flouté, zoomé et assombri
                          ? BlurredBackdropImage(
                              imageUrl: media.images?.squareImageUrl ?? media.images?.squareFullSizeImageUrl,
                              icon: media is Audio ? JwIcons.headphones__simple : JwIcons.video,
                              height: imageHeight,
                              width: itemWidth,
                            )
                          : ImageCachedWidget(
                              imageUrl: (media.images?.wideImageUrl ?? media.images?.wideFullSizeImageUrl),
                              icon: media is Audio ? JwIcons.headphones__simple : JwIcons.video,
                              height: imageHeight,
                              width: itemWidth,
                            ),
                    ),

                    PositionedDirectional(
                      top: null,
                      bottom: 0,
                      start: 0,
                      child: MediaDurationBadge(label: '', audio: media is Audio),
                    ),

                    PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: MediaDownloadButton(media: media, onImage: true),
                    ),

                    _buildProgressBar(itemWidth),
                  ],
                ),

                const SizedBox(height: AppSpacing.s4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        media.title,
                        style: TextStyle(fontSize: 14, height: 1.2, color: titleColor),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 24, height: 24, child: _buildPopupMenu(inline: true)),
                  ],
                ),
                const SizedBox(height: 2),
                DownloadStatusLine.media(media, fontSize: 11, showFavorite: !favorite, details: [formatDuration(media.duration)]),
              ],
            ),
          )
      ),
    );
  }
}
