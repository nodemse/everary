import 'package:everary/features/library/widgets/rectangle_publication_item.dart' show ThumbnailRow;
import 'package:everary/features/study/collections_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';

class HomeRectanglePublicationItem extends StatelessWidget {
  final Publication pub;

  const HomeRectanglePublicationItem({super.key, required this.pub});

  Widget _buildDynamicButton(Publication publication, Color greyColor) {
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
    
        // 1. CAS : TÉLÉCHARGEMENT EN COURS
        if (isDownloading) {
          return PositionedDirectional(
            bottom: -4,
            end: 2,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => publication.cancelDownload(),
              icon: Icon(
                JwIcons.x,
                color: greyColor,
              ),
            ),
          );
        }
    
        // 2. CAS : NON TÉLÉCHARGÉ OU MISE À JOUR DISPONIBLE
        if (!isDownloaded || hasUpdate) {
          return Stack(
            children: [
              PositionedDirectional(
                bottom: 2,
                end: 3,
                height: 40,
                child: IconButton(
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
                    size: hasUpdate ? 20 : 24,
                    color: greyColor,
                  ),
                ),
              ),
              PositionedDirectional(
                bottom: 0,
                end: 2,
                child: Text(
                  formatFileSize(publication.size),
                  style: TextStyle(
                    fontSize: 10,
                    color: greyColor,
                  ),
                ),
              ),
            ],
          );
        }
    
        // 3. CAS : TÉLÉCHARGÉ (AFFICHAGE FAVORI)
        if (isFavorite) {
          return PositionedDirectional(
            bottom: -4,
            end: 3,
            height: 40,
            child: Icon(
              JwIcons.star,
              color: greyColor,
              size: 22,
            ),
          );
        }
    
        // 4. RIEN À AFFICHER
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildPopupMenu(Publication publication, Color greyColor) {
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
          icon: Icon(JwIcons.three_dots_horizontal, color: greyColor),
          itemBuilder: (context) => [
            getPubFavoriteItem(publication),
            getPubCollectionItem(publication),
            getPubDownloadItem(context, publication),
            getPubLanguagesItem(context, i18n().label_languages_more, publication),
            getPubShareItem(context, publication),
            if (HomeWidgetService().canPin) getPubAddToHomeItem(context, publication),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(Publication publication, double itemHeight, Color greyColor) {
    return ValueListenableBuilder<bool>(
      valueListenable: publication.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        return isDownloading ? PositionedDirectional(
          bottom: 0,
          start: itemHeight,
          end: 0,
          height: 2,
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: publication.progressNotifier,
              builder: (context, progress, _) {
                return LinearProgressIndicator(
                  value: progress == -1 ? null : progress,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).primaryColor,
                  ),
                  backgroundColor: greyColor,
                  minHeight: 2,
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
    final double itemHeight = AppDimensions.itemHeight();
    final bool isLargeScreen = AppDimensions.isLargeScreen();
    final double calculatedWidth = isLargeScreen ? 350 : kMinItemWidth;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;
    
    final bool jw = EverarySettings().isNewDesign;
    final Color jwTitleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    final ThumbnailRow row = ThumbnailRow(itemHeight);

    return Material(
      color: jw ? Colors.transparent : context.appStyles.containerColor,
      child: row.box(InkWell(
        onTap: () => pub.showMenu(context, showDownloadDialog: false),
        borderRadius: row.radius,
        child: SizedBox(
          height: row.height,
          width: calculatedWidth - row.inset,
          child: Stack(
            children: [
              Row(
                // La Row gère la direction (Image à gauche en LTR, à droite en RTL) par défaut.
                children: [
                  row.thumbnail(
                    ClipRRect(
                      borderRadius: BorderRadius.circular(jw ? kRoundedBorderRadius : 0),
                      child: ImageCachedWidget(
                        imageUrl: pub.imageSqr,
                        icon: pub.category.icon,
                        height: row.thumb,
                        width: row.thumb,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(start: 6.0 + row.inset, end: 25.0, top: 4.0, bottom: 4.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pub.issueTagNumber == 0 ? pub.category.getName() : pub.issueTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // *** AMÉLIORATION RTL: Ajouter TextAlign.start ***
                            textAlign: TextAlign.start,
                            style: context.appStyles.rectanglePublicationContext
                          ),
                          Text(
                            pub.issueTagNumber == 0 ? pub.title : pub.coverTitle,
                            style: jw
                                ? context.appStyles.rectanglePublicationTitle.copyWith(color: jwTitleColor)
                                : context.appStyles.rectanglePublicationTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                          ),
                          const Spacer(),
                          Text(
                            pub.getRelativeDateText(),
                            style: context.appStyles.rectanglePublicationSubtitle,
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Menu (Utilise _buildPopupMenu avec PositionedDirectional)
              _buildPopupMenu(pub, greyColor),

              // Bouton dynamique (Utilise _buildDynamicButton avec PositionedDirectional)
              _buildDynamicButton(pub, greyColor),

              // Barre de progression (Utilise _buildProgressBar avec PositionedDirectional)
              _buildProgressBar(pub, row.thumb + row.inset, greyColor),
            ],
          ),
        ),
      )),
    );
  }
}
