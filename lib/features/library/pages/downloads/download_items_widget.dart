import 'package:everary/features/pdf/pdf_import.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/library/controllers/download_page_controller.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class DownloadItemsWidget extends StatefulWidget {
  final DownloadPageController model;
  const DownloadItemsWidget({super.key, required this.model});

  @override
  State<DownloadItemsWidget> createState() => _DownloadItemsWidgetState();
}

class _DownloadItemsWidgetState extends State<DownloadItemsWidget>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  DownloadPageController get _model => widget.model;

  Widget _buildEmptyState() {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: emptyStateWidget(i18n().messages_empty_downloads, JwIcons.publication_video_music),
    );
  }

  List<Widget> _buildSliverSection(
    String? title,
    List<dynamic> items,
    double contentPadding,
    double screenWidth,
    Color itemColor,
  ) {
    final visibleItems = items.where((item) {
      if (item is Publication) return item.isDownloadedNotifier.value;
      if (item is Media) return item.isDownloadedNotifier.value;
      return false;
    }).toList();

    if (visibleItems.isEmpty) return const [];

    final double itemSpacing = AppDimensions.itemSpacing();

    final int crossAxisCount = (screenWidth / (kMinItemWidth + itemSpacing)).floor();
    final int finalCrossAxisCount = crossAxisCount > 0 ? crossAxisCount : 1;

    return [
      if (title != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(
              left: contentPadding,
              right: contentPadding,
              top: AppSpacing.s20,
              bottom: AppSpacing.s5,
            ),
            child: Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: contentPadding, vertical: itemSpacing),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: finalCrossAxisCount,
            mainAxisSpacing: itemSpacing,
            crossAxisSpacing: itemSpacing,
            // Hauteur fixe : plus besoin de calculer un childAspectRatio
            mainAxisExtent: AppDimensions.itemHeight(),
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final item = visibleItems[index];
              return RepaintBoundary(
                key: ObjectKey(item),
                child: GestureDetector(
                  onTap: () {
                    if (item is Publication) {
                      showPage(PublicationMenuPage(publication: item));
                    } else if (item is Media) {
                      item.showPlayer(context);
                    }
                  },
                  child: ColoredBox(
                    color: itemColor,
                    child: item is Publication
                        ? RectanglePublicationItem(publication: item, showSize: true)
                        : RectangleMediaItemItem(media: item as Media, showSize: true),
                  ),
                ),
              );
            },
            childCount: visibleItems.length,
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: false,
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final double contentPadding = AppDimensions.getContentPadding();
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isNewDesign = EverarySettings().isNewDesign;
    final Color itemColor = isNewDesign
        ? Colors.transparent
        : (Theme.of(context).brightness == Brightness.dark
            ? AppColors.grey292929
            : AppColors.white);

    return ListenableBuilder(
      listenable: _model,
      builder: (context, child) {
        if (_model.isLoading) return getLoadingWidget(Theme.of(context).primaryColor);

        final List<ValueNotifier<bool>> allNotifiers = [];
        for (final item in [..._model.mixedItems, ..._model.groupedItems.values.expand((e) => e)]) {
          if (item is Publication) allNotifiers.add(item.isDownloadedNotifier);
          if (item is Media) allNotifiers.add(item.isDownloadedNotifier);
        }

        return MultiValueListenableBuilder(
          listenables: allNotifiers,
          builder: (context) {
            final List<Widget> slivers = [];

            // Bouton d'import (toujours affiché)
            slivers.add(
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: contentPadding,
                    right: contentPadding,
                    bottom: contentPadding,
                    top: contentPadding + 12,
                  ),
                  child: Center(
                    child: ElevatedButton.icon(
                      onPressed: () => {
                        importPublicationFiles(
                          context,
                          onImported: () => _model.refreshData(),
                        )
                        // refresh data

                      },
                      icon: const Icon(JwIcons.publications_pile, size: 23),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
                        elevation: 0,
                        minimumSize: Size.zero,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      label: Text(i18n().action_import_publication, style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                ),
              ),
            );

            final List<Widget> contentSlivers = [];
            if (_model.mixedItems.isNotEmpty) {
              contentSlivers.addAll(
                _buildSliverSection(null, _model.mixedItems, contentPadding, screenWidth, itemColor),
              );
            } else {
              _model.groupedItems.forEach((key, list) {
                if (list.isNotEmpty) {
                  if (list.first is Publication) {
                    final String title = (list.first as Publication).category.getName();
                    contentSlivers.addAll(
                      _buildSliverSection(title, list, contentPadding, screenWidth, itemColor),
                    );
                  } else if (list.first is Media) {
                    final audioItems = list.whereType<Audio>().toList();
                    final videoItems = list.where((item) => item is! Audio).toList();

                    if (audioItems.isNotEmpty) {
                      contentSlivers.addAll(
                        _buildSliverSection(i18n().pub_type_audio_programs, audioItems, contentPadding, screenWidth, itemColor),
                      );
                    }

                    if (videoItems.isNotEmpty) {
                      contentSlivers.addAll(
                        _buildSliverSection(i18n().label_videos, videoItems, contentPadding, screenWidth, itemColor),
                      );
                    }
                  }
                }
              });
            }

            if (contentSlivers.isEmpty) {
              slivers.add(_buildEmptyState());
            } else {
              slivers.addAll(contentSlivers);
            }

            slivers.add(SliverToBoxAdapter(child: SizedBox(height: contentPadding)));
            return CustomScrollView(slivers: slivers);
          },
        );
      },
    );
  }
}