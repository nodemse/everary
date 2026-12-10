import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/whats_new_page.dart';
import 'package:everary/features/home/widgets/rectangle_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class LatestPublicationSection extends StatelessWidget {
  const LatestPublicationSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppDataService().latestPublicationsLoaded,
      builder: (context, pubsLoaded, _) => ValueListenableBuilder<List<dynamic>>(
      valueListenable: AppDataService().latestPublications,
      builder: (context, latestList, _) {
        final double contentPadding = AppDimensions.getContentPadding();
        final double itemHeight = AppDimensions.itemHeight();
        final double itemSpacing = AppDimensions.itemSpacing();

        final latestPublications = latestList.whereType<Publication>().toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showPage(const WhatsNewPage()),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: contentPadding),
                    child: Row(
                      children: [
                        Text(
                          i18n().navigation_whats_new,
                          style: context.appStyles.labelTitle
                        ),
                        SizedBox(width: kSpacingTitle),
                        Icon(
                          JwIcons.chevron_right,
                          color: Theme.of(context).secondaryHeaderColor,
                          size: 24,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: contentPadding),
                  child: ValueListenableBuilder(
                      valueListenable: EverarySettings().latestLanguage,
                      builder: (context, mepsLanguage, child) {
                        return GestureDetector(
                            onTap: () {
                              showLanguageDialog(context, firstSelectedLanguage: mepsLanguage.symbol).then((language) async {
                                if (language != null) {
                                  if (language['Symbol'] != mepsLanguage.symbol) {
                                    await AppSharedPreferences().setLatestLanguage(language);
                                    AppDataService().changeLatestLanguageAndRefresh();
                                  }
                                }
                              });
                            },
                            child: Text(
                                mepsLanguage.vernacularName ?? mepsLanguage.englishName ?? '',
                                style: TextStyle(color: Theme.of(context).primaryColor)
                            )
                        );
                      }
                  ),
                )
              ],
            ),
            if (latestPublications.isNotEmpty)
              SizedBox(
                height: itemHeight,
                // Desktop : flèches pour se déplacer dans la liste (pas de glisser à la souris)
                child: DesktopScrollArrows(
                  builder: (context, controller) => ListView.separated(
                    controller: controller,
                    padding: EdgeInsets.symmetric(horizontal: contentPadding),
                    scrollDirection: Axis.horizontal,
                    itemCount: latestPublications.length,
                    separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
                    itemBuilder: (context, index) {
                      return HomeRectanglePublicationItem(
                        key: ValueKey(latestPublications[index].getUniqueKey()),
                        pub: latestPublications[index],
                      );
                    },
                  ),
                ),
              ),
            if (latestPublications.isEmpty && !pubsLoaded)
              SkeletonRow(
                itemHeight: itemHeight,
                itemWidth: itemHeight * 1.78,
                textHeight: 0,
                padding: contentPadding,
                spacing: itemSpacing,
              ),
            if (latestPublications.isEmpty && pubsLoaded)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: contentPadding),
                child: SizedBox(
                  height: 30,
                  child: Center(
                    child: Text(
                      i18n().messages_no_new_publications,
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
              ),
          ],
        );
      },
    ),
    );
  }
}