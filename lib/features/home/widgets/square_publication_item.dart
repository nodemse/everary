import 'package:everary/features/study/collections_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/widgets/blurred_backdrop_image.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';

class HomeSquarePublicationItem extends StatelessWidget {
  final Publication publication;
  final bool toolbox;
  final bool favorite;

  const HomeSquarePublicationItem({super.key, required this.publication, this.toolbox = false, this.favorite = false});

  /// [inline] (nouveau design) : bouton « ⋯ » à côté du titre, sans position absolue.
  Widget _buildPopupMenu({bool inline = false, Color? color}) {
    final Widget button = RepaintBoundary(
            child: PopupMenuButton(
              padding: inline ? EdgeInsets.zero : const EdgeInsets.all(8),
              iconSize: inline ? 20 : 24,
              useRootNavigator: true,
              popUpAnimationStyle: AnimationStyle.lerp(
                const AnimationStyle(curve: Curves.ease),
                const AnimationStyle(curve: Curves.ease),
                0.5,
              ),
              icon: Icon(
                JwIcons.three_dots_horizontal,
                color: inline ? color : AppColors.white,
                shadows: inline ? null : const [Shadow(color: AppColors.black, blurRadius: 5)],
              ),
              shadowColor: AppColors.black,
              elevation: 8,
              itemBuilder: (context) => [
                getPubFavoriteItem(publication),
                getPubCollectionItem(publication),
                getPubDownloadItem(context, publication),
                getPubLanguagesItem(context, i18n().label_languages_more, publication),
                getPubShareItem(context, publication),
                if (HomeWidgetService().canPin) getPubAddToHomeItem(context, publication),
              ],
            )
        );
    if (inline) return button;
    return PositionedDirectional(top: -5, end: -8, child: button);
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
    final bool jw = EverarySettings().isNewDesign;
    final double itemWidth = AppDimensions.itemWidth();
    final double imageHeight = AppDimensions.itemImageHeight();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    // Nouveau design : image rectangle 2:1 (paysage si dispo), titre en lien, « ⋯ » à droite du titre.
    // Sans image paysage, la vignette carrée est centrée sur un fond flouté, zoomé et assombri.
    final String? landscapeUrl = publication.imageLsr ?? publication.networkImageLsr ?? publication.imagePnr ?? publication.networkImagePnr;
    final Widget image = ClipRRect(
      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
      child: (jw && landscapeUrl == null)
          ? BlurredBackdropImage(
              imageUrl: publication.imageSqr ?? publication.networkImageSqr,
              icon: publication.category.icon,
              height: imageHeight,
              width: itemWidth,
            )
          : ImageCachedWidget(
              imageUrl: jw ? landscapeUrl : publication.imageSqr,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    image,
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
                        publication.getShortTitle(),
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
                          publication.getShortTitle(),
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
            )
        ),
      )
    );
  }
}
