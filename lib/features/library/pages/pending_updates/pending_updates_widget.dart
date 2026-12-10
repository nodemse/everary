import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/library/controllers/pending_updates_page_controller.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class PendingUpdatesWidget extends StatefulWidget {
  final PendingUpdatesPageController model;
  const PendingUpdatesWidget({super.key, required this.model});

  @override
  State<PendingUpdatesWidget> createState() => _PendingUpdatesWidgetState();
}

class _PendingUpdatesWidgetState extends State<PendingUpdatesWidget>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  PendingUpdatesPageController get _model => widget.model;

  @override
  void initState() {
    super.initState();
    // Recherche des MAJ des médias téléchargés en arrivant sur la page
    WidgetsBinding.instance.addPostFrameCallback((_) => _model.checkMediaUpdates());
  }

  Widget _buildEmptyState() {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: emptyStateWidget(i18n().messages_empty_downloads, JwIcons.arrows_circular),
    );
  }

  List<Widget> _buildSliverSection(
    List<dynamic> items,
    double contentPadding,
    double screenWidth,
    Color itemColor,
  ) {
    // On ne garde que les éléments qui ont réellement une mise à jour
    final visibleItems = items.where((item) {
      if (item is Publication) return item.hasUpdateNotifier.value;
      if (item is Media) return item.hasUpdateNotifier.value;
      return false;
    }).toList();

    if (visibleItems.isEmpty) return const [];

    final double itemSpacing = AppDimensions.itemSpacing();

    final int crossAxisCount = (screenWidth / (kMinItemWidth + itemSpacing)).floor();
    final int finalCrossAxisCount = crossAxisCount > 0 ? crossAxisCount : 1;

    return [
      SliverPadding(
        padding: EdgeInsets.all(contentPadding),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: finalCrossAxisCount,
            mainAxisSpacing: itemSpacing,
            crossAxisSpacing: itemSpacing,
            // Hauteur fixe : plus besoin de childAspectRatio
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
                        ? RectanglePublicationItem(publication: item)
                        : RectangleMediaItemItem(media: item as Media, showSize: true),
                  ),
                ),
              );
            },
            childCount: visibleItems.length,
            findChildIndexCallback: (Key key) {
              if (key is ObjectKey) {
                final i = visibleItems.indexWhere((e) => identical(e, key.value));
                return i >= 0 ? i : null;
              }
              return null;
            },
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
    final Color itemColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.grey292929
        : AppColors.white;

    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        if (_model.isLoading) return getLoadingWidget(Theme.of(context).primaryColor);

        // Notifiers pour vider la liste en temps réel dès qu'une MAJ est faite
        final allUpdateNotifiers = <ValueNotifier<bool>>[];
        for (final item in _model.mixedItems) {
          if (item is Publication) allUpdateNotifiers.add(item.hasUpdateNotifier);
          if (item is Media) allUpdateNotifiers.add(item.hasUpdateNotifier);
        }

        return MultiValueListenableBuilder(
          listenables: allUpdateNotifiers,
          builder: (context) {
            final List<Widget> slivers = [];

            final List<Widget> contentSections = _model.mixedItems.isNotEmpty
                ? _buildSliverSection(_model.mixedItems, contentPadding, screenWidth, itemColor)
                : const [];

            if (contentSections.isEmpty) {
              slivers.add(_buildEmptyState());
            } else {
              slivers.addAll(contentSections);
            }

            slivers.add(SliverToBoxAdapter(child: SizedBox(height: contentPadding)));

            return CustomScrollView(slivers: slivers);
          },
        );
      },
    );
  }
}