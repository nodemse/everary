import 'package:everary/features/study/collections_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/widgets/blurred_backdrop_image.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';

class HomeSquareMediaItemItem extends StatelessWidget {
  final Media media;
  final bool favorite;

  const HomeSquareMediaItemItem({super.key, required this.media, this.favorite = false});

  /// [inline] (nouveau design) : bouton « ⋯ » à côté du titre, sans position absolue.
  Widget _buildPopupMenu({bool inline = false, Color? color}) {
    final Widget button = PopupMenuButton(
        padding: inline ? EdgeInsets.zero : const EdgeInsets.all(8),
        iconSize: inline ? 20 : 24,
        useRootNavigator: true,
        icon: Icon(
          JwIcons.three_dots_horizontal,
          color: inline ? color : AppColors.white,
          shadows: inline ? null : const [Shadow(color: AppColors.black, blurRadius: 20)],
        ),
        itemBuilder: (context) => media is Audio ? [
          getMediaShareItem(context, media as Audio),
          if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, media as Audio),
          getMediaAddPlaylistItem(context, media as Audio),
          getAudioLanguagesItem(context, media as Audio),
          getMediaFavoriteItem(media as Audio),
          getMediaCollectionItem(media as Audio),
          if (media.isDownloadedNotifier.value && !media.isDownloadingNotifier.value) getAudioDownloadItem(context, media as Audio),
          getAudioLyricsItem(context, media as Audio),
          getCopyLyricsItem(media as Audio)
        ]
            : media is Video ? [
          getMediaShareItem(context, media as Video),
          if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, media as Video),
          getMediaAddPlaylistItem(context, media as Video),
          getVideoAddNoteItem(context, media as Video),
          getVideoLanguagesItem(context, media as Video),
          getMediaFavoriteItem(media as Video),
          getMediaCollectionItem(media as Video),
          if (media.isDownloadedNotifier.value && ! media.isDownloadingNotifier.value) getVideoDownloadItem(context, media as Video),
          getShowSubtitlesItem(context, media as Video),
          getCopySubtitlesItem(context, media as Video),
        ] : [],
      );
    if (inline) return button;
    return PositionedDirectional(top: -5, end: -8, child: button);
  }

  Widget _buildDynamicButton() {
    return MultiValueListenableBuilder(
      listenables: [
        media.isDownloadingNotifier,
        media.isDownloadedNotifier,
        media.hasUpdateNotifier,
        media.isFavoriteNotifier,
      ],
      builder: (context) {
        final bool isDownloading = media.isDownloadingNotifier.value;
        final bool isDownloaded = media.isDownloadedNotifier.value;
        final bool hasUpdate = media.updateAvailable;
        final bool isFavorite = media.isFavoriteNotifier.value;
    
        // --- 1. CAS : TÉLÉCHARGEMENT EN COURS ---
        if (isDownloading) {
          return PositionedDirectional(
            bottom: -4,
            end: 0,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => media.updateAvailable ? media.cancelUpdate(context) : media.cancelDownload(context),
              icon: const Icon(
                JwIcons.x,
                color: AppColors.white,
                shadows: [Shadow(color: AppColors.black, blurRadius: 5)],
              ),
            ),
          );
        }
    
        // --- 2. CAS : NON TÉLÉCHARGÉ OU MISE À JOUR DISPONIBLE (OU SHOWSIZE) ---
        if (!isDownloaded || hasUpdate) {
          return PositionedDirectional(
            bottom: -4,
            end: 3,
            height: 40,
            child: Builder(
              builder: (BuildContext iconButtonContext) {
                return IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    final RenderBox renderBox = iconButtonContext.findRenderObject() as RenderBox;
                    final Offset tapPosition = renderBox.localToGlobal(Offset.zero) + renderBox.size.center(Offset.zero);
                    if (hasUpdate) {
                      media.update(context);
                    } else {
                      media.download(context, tapPosition: tapPosition);
                    }
                  },
                  icon: Icon(
                    hasUpdate ? JwIcons.arrows_circular : JwIcons.cloud_arrow_down,
                    color: AppColors.white,
                    shadows: const [Shadow(color: AppColors.black, blurRadius: 5)],
                  ),
                );
              },
            ),
          );
        }
    
        // --- 3. CAS : TÉLÉCHARGÉ (AFFICHAGE FAVORI) ---
        if (isFavorite && !favorite) {
          return const PositionedDirectional(
            bottom: -4,
            end: 3,
            height: 40,
            child: Icon(
              JwIcons.star,
              color: AppColors.white,
              shadows: [Shadow(color: AppColors.black, blurRadius: 5)],
            ),
          );
        }
    
        // Par défaut, rien
        return const SizedBox.shrink();
      },
    );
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
    final bool jw = EverarySettings().isNewDesign;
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
                      child: (jw && (media.images?.wideImageUrl ?? media.images?.wideFullSizeImageUrl) == null)
                          // Pas d'image large : vignette carrée centrée sur un fond flouté, zoomé et assombri
                          ? BlurredBackdropImage(
                              imageUrl: media.images?.squareImageUrl ?? media.images?.squareFullSizeImageUrl,
                              icon: media is Audio ? JwIcons.headphones__simple : JwIcons.video,
                              height: imageHeight,
                              width: itemWidth,
                            )
                          : ImageCachedWidget(
                              imageUrl: jw
                                  ? (media.images?.wideImageUrl ?? media.images?.wideFullSizeImageUrl)
                                  : (media.images?.squareImageUrl ?? media.images?.squareFullSizeImageUrl),
                              icon: media is Audio ? JwIcons.headphones__simple : JwIcons.video,
                              height: imageHeight,
                              width: itemWidth,
                            ),
                    ),

                    PositionedDirectional(
                      top: jw ? null : 0,
                      bottom: jw ? 0 : null,
                      start: 0,
                      child: Container(
                        color: AppColors.black.withValues(alpha: 0.85),
                        padding: const EdgeInsets.only(left: AppSpacing.s2, right: AppSpacing.s4, top: AppSpacing.s2, bottom: AppSpacing.s2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            media is Audio
                              ? const Icon(JwIcons.headphones__simple, size: 8, color: AppColors.white)
                              : const Icon(Icons.play_arrow, size: 8, color: AppColors.white),
                            const SizedBox(width: AppSpacing.s5),
                            Text(
                              formatDuration(media.duration),
                              style: const TextStyle(color: AppColors.white, fontSize: 10.5, height: 1.1),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (!jw) _buildPopupMenu(),

                    _buildDynamicButton(),

                    _buildProgressBar(itemWidth),
                  ],
                ),

                const SizedBox(height: AppSpacing.s4),
                if (!jw)
                  SizedBox(
                    width: itemWidth,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
                      child: Text(
                        media.title,
                        style: context.appStyles.squareTitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.start,
                      ),
                    ),
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          media.title,
                          style: TextStyle(fontSize: 15, height: 1.2, color: titleColor),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: _buildPopupMenu(inline: true, color: Theme.of(context).primaryColor),
                      ),
                    ],
                  ),
              ],
            ),
          )
      ),
    );
  }
}
