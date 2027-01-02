import 'package:everary/shared/widgets/download_status_line.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart' show ThumbnailRow;
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

class HomeRectanglePublicationItem extends StatelessWidget {
  final Publication pub;

  const HomeRectanglePublicationItem({super.key, required this.pub});

  Widget _buildPopupMenu(Publication publication, Color greyColor) {
    return PositionedDirectional(
      top: -5,
      end: -8,
      child: RepaintBoundary(
        child: ItemMenuButton(itemBuilder: (context) => publicationMenuItems(context, publication)),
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
    
    
    final Color jwTitleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    final ThumbnailRow row = ThumbnailRow(itemHeight);

    return Material(
      color: Colors.transparent,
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
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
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
                      padding: EdgeInsetsDirectional.only(start: 6.0 + row.inset, end: 25.0, top: 2.0, bottom: 2.0),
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
                            style: context.appStyles.rectanglePublicationTitle.copyWith(color: jwTitleColor),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start,
                          ),
                          const Spacer(),
                          DownloadStatusLine.publication(pub, fontSize: 11, details: [pub.getRelativeDateText()]),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Menu (Utilise _buildPopupMenu avec PositionedDirectional)
              _buildPopupMenu(pub, greyColor),

              // Barre de progression (Utilise _buildProgressBar avec PositionedDirectional)
              _buildProgressBar(pub, row.thumb + row.inset, greyColor),
            ],
          ),
        ),
      )),
    );
  }
}
