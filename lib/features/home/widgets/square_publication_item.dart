import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';

class HomeSquarePublicationItem extends StatelessWidget {
  final Publication publication;
  final bool toolbox;
  final bool favorite;

  const HomeSquarePublicationItem({super.key, required this.publication, this.toolbox = false, this.favorite = false});

  Widget _buildPopupMenu() {
    return PositionedDirectional(
        top: -5,
        end: -8,
        child: RepaintBoundary(
            child: PopupMenuButton(
              useRootNavigator: true,
              popUpAnimationStyle: AnimationStyle.lerp(
                const AnimationStyle(curve: Curves.ease),
                const AnimationStyle(curve: Curves.ease),
                0.5,
              ),
              icon: const Icon(JwIcons.three_dots_horizontal, color: AppColors.white, shadows: [Shadow(color: AppColors.black, blurRadius: 5)]),
              shadowColor: AppColors.black,
              elevation: 8,
              itemBuilder: (context) => [
                getPubFavoriteItem(publication),
                getPubDownloadItem(context, publication),
                getPubLanguagesItem(context, i18n().label_languages_more, publication),
                getPubShareItem(context, publication),
              ],
            )
        )
    );
  }

  Widget _buildDynamicButton() {
    return MultiValueListenableBuilder(
      listenables: [
        publication.isDownloadingNotifier,
        publication.isDownloadedNotifier,
        publication.hasUpdateNotifier,
        publication.isFavoriteNotifier,
      ],
      builder: (context) {
        final bool isDownloading = publication.isDownloadingNotifier.value;
        final bool isDownloaded = publication.isDownloadedNotifier.value;
        final bool hasUpdate = publication.hasUpdateNotifier.value;
        final bool isFavorite = publication.isFavoriteNotifier.value;
    
        // --- 1. CAS : TÉLÉCHARGEMENT EN COURS ---
        if (isDownloading) {
          return PositionedDirectional(
            bottom: -4,
            end: 0,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => publication.cancelDownload(),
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
            child: IconButton(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              onPressed: () {
                if (hasUpdate) {
                  publication.update(context);
                } else {
                  publication.download(context);
                }
              },
              icon: Icon(
                hasUpdate ? JwIcons.arrows_circular : JwIcons.cloud_arrow_down,
                color: AppColors.white,
                shadows: const [Shadow(color: AppColors.black, blurRadius: 5)],
              ),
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
    final itemHeight = AppDimensions.itemHeight();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => publication.showMenu(context, showDownloadDialog: false),
        child: SizedBox(
            width: itemHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                      child: ImageCachedWidget(
                        imageUrl: publication.imageSqr,
                        icon: publication.category.icon,
                        height: itemHeight,
                        width: itemHeight,
                      ),
                    ),

                    _buildPopupMenu(),

                    _buildDynamicButton(),

                    _buildProgressBar(itemHeight),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                SizedBox(
                  width: itemHeight,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
                    child: Text(
                      publication.getShortTitle(),
                      style: context.appStyles.squareTitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ),
              ],
            )
        ),
      )
    );
  }
}
