import 'package:everary/app/services/config/settings_service.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/media_item_item_widget.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class LatestMediasSection extends StatelessWidget {
  const LatestMediasSection({super.key});

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final double itemHeight = AppDimensions.itemHeight();
    final double itemSpacing = AppDimensions.itemSpacing();

    return ValueListenableBuilder<bool>(
      valueListenable: AppDataService().latestMediasLoaded,
      builder: (context, mediasLoaded, _) => ValueListenableBuilder<List<Media>>(
      valueListenable: AppDataService().latestMedias,
      builder: (context, latestMedias, _) {
        if (latestMedias.isEmpty && !mediasLoaded) {
          return SkeletonRow(
            itemHeight: AppDimensions.itemImageHeight(),
            itemWidth: EverarySettings().isNewDesign ? AppDimensions.itemWidth() : itemHeight * 1.78,
            textHeight: AppDimensions.rowHeight(50) - AppDimensions.itemImageHeight(),
            padding: contentPadding,
            spacing: itemSpacing,
          );
        }

        if (latestMedias.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: contentPadding),
            child: SizedBox(
              height: 50,
              child: Center(
                child: Text(
                  i18n().message_no_media_items,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.greyC0C0C0
                        : AppColors.grey5B5B5B,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }

        return SizedBox(
          height: AppDimensions.rowHeight(50),
          // Desktop : flèches pour se déplacer dans la liste (pas de glisser à la souris)
          child: DesktopScrollArrows(
            arrowAreaHeight: AppDimensions.itemImageHeight(), // flèches centrées sur l'image, pas sur le texte dessous
            builder: (context, controller) => ListView.separated(
              controller: controller,
              padding: EdgeInsets.symmetric(horizontal: contentPadding),
              scrollDirection: Axis.horizontal,
              itemCount: latestMedias.length,
              separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
              itemBuilder: (context, index) {
                return MediaItemItemWidget(
                  key: ValueKey(latestMedias[index].getUniqueKey()),
                  media: latestMedias[index],
                  timeAgoText: true,
                );
              },
            ),
          ),
        );
      },
    ),
    );
  }
}