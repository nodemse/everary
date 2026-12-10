import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/teaching_toolbox_page.dart';
import 'package:everary/features/home/widgets/square_mediaitem_item.dart';
import 'package:everary/features/home/widgets/square_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class TeachingToolboxSection extends StatelessWidget {
  const TeachingToolboxSection({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppDataService();

    // Publications ET médias apparaissent ensemble. En attendant (ou en mode debugForceSkeletons) :
    // le VRAI titre (avec la langue) + un squelette de la même hauteur.
    return ListenableBuilder(
      listenable: Listenable.merge([
        data.toolboxPublicationsLoaded,
        data.toolboxMediasLoaded,
        debugForceSkeletons,
      ]),
      builder: (context, _) {
        final bool loaded = data.toolboxPublicationsLoaded.value && data.toolboxMediasLoaded.value;
        if (debugForceSkeletons.value || !loaded) return _buildSkeleton(context);
        return _buildLoaded(context);
      },
    );
  }

  Widget _buildSkeleton(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final double itemHeight = AppDimensions.itemHeight();
    final double itemSpacing = AppDimensions.itemSpacing();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context, contentPadding),
        const SizedBox(height: kSpacingTitle),
        // Rangée 1 : médias + publications (itemHeight + 40)
        SkeletonRow(
          itemHeight: itemHeight,
          itemWidth: itemHeight,
          textHeight: 40,
          padding: contentPadding,
          spacing: itemSpacing,
        ),
        const SizedBox(height: AppSpacing.s10),
        // Rangée 2 : tracts (itemHeight + 20, titre sur une ligne), comme la vraie liste
        SkeletonRow(
          itemHeight: itemHeight,
          itemWidth: itemHeight,
          textHeight: 20,
          textLines: 1,
          padding: contentPadding,
          spacing: itemSpacing,
        ),
      ],
    );
  }

  Widget _buildLoaded(BuildContext context) {
    return ValueListenableBuilder<List<Media>>(
      valueListenable: AppDataService().teachingToolboxMedias,
      builder: (context, medias, _) {
        return ValueListenableBuilder<List<Publication?>>(
          valueListenable: AppDataService().teachingToolboxPublications,
          builder: (context, pubs, _) {
            return ValueListenableBuilder<List<Publication?>>(
              valueListenable: AppDataService().teachingToolboxTractsPublications,
              builder: (context, tractsList, _) {
                final double contentPadding = AppDimensions.getContentPadding();
                final double itemHeight = AppDimensions.itemHeight();
                final double itemSpacing = AppDimensions.itemSpacing();

                final combinedMain = [...medias, ...pubs];
                final hasMainItems = combinedMain.isNotEmpty;
                final hasTracts = tractsList.isNotEmpty;

                if (!hasMainItems && !hasTracts) {
                  // (le `return` manquait dans la version précédente)
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: contentPadding),
                    child: SizedBox(
                      height: 30,
                      child: Center(
                        child: Text(
                          i18n().message_no_ministry_publications,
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

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasMainItems) ...[
                      _buildHeader(context, contentPadding),
                      const SizedBox(height: kSpacingTitle),
                      SizedBox(
                        height: itemHeight + 40,
                        child: DesktopScrollArrows(
                          arrowAreaHeight: itemHeight, // flèches centrées sur l'image
                          builder: (context, controller) => ListView.separated(
                            controller: controller,
                            padding: EdgeInsets.symmetric(horizontal: contentPadding),
                            scrollDirection: Axis.horizontal,
                            itemCount: combinedMain.length,
                            separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
                            itemBuilder: (context, index) {
                              return _buildToolboxItem(combinedMain[index], context);
                            },
                          ),
                        ),
                      ),
                    ],

                    if (hasMainItems && hasTracts) const SizedBox(height: AppSpacing.s10),

                    if (hasTracts) ...[
                      SizedBox(
                        height: itemHeight + 20,
                        child: DesktopScrollArrows(
                          arrowAreaHeight: itemHeight, // flèches centrées sur l'image
                          builder: (context, controller) => ListView.separated(
                            controller: controller,
                            padding: EdgeInsets.symmetric(horizontal: contentPadding),
                            scrollDirection: Axis.horizontal,
                            itemCount: tractsList.length,
                            separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
                            itemBuilder: (context, index) {
                              return _buildToolboxItem(tractsList[index], context);
                            },
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, double contentPadding) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showPage(const TeachingToolboxPage()),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: contentPadding),
            child: Row(
              children: [
                Text(
                  i18n().navigation_ministry,
                  style: context.appStyles.labelTitle,
                ),
                const SizedBox(width: kSpacingTitle),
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
            valueListenable: EverarySettings().teachingToolboxLanguage,
            builder: (context, mepsLanguage, child) {
              return GestureDetector(
                onTap: () {
                  showLanguageDialog(context, firstSelectedLanguage: mepsLanguage.symbol).then((language) async {
                    if (language != null && language['Symbol'] != mepsLanguage.symbol) {
                      await AppSharedPreferences().setTeachingToolboxLanguage(language);
                      AppDataService().changeTeachingToolboxLanguageAndRefresh();
                    }
                  });
                },
                child: Text(
                  mepsLanguage.vernacularName ?? mepsLanguage.englishName ?? '',
                  style: TextStyle(color: Theme.of(context).primaryColor),
                ),
              );
            },
          ),
        )
      ],
    );
  }

  Widget _buildToolboxItem(dynamic item, BuildContext context) {
    if (item == null) {
      return const SizedBox(width: 18);
    }
    if (item is Media) {
      return HomeSquareMediaItemItem(media: item);
    } else if (item is Publication) {
      return HomeSquarePublicationItem(publication: item, toolbox: true);
    }
    return const SizedBox.shrink();
  }
}