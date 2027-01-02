import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/features/library/widgets/media_jw_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/features/library/controllers/video_items_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/media_item_item_widget.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class VideoItemsPage extends StatefulWidget {
  final MediaCategory category;
  const VideoItemsPage({super.key, required this.category});

  @override
  State<VideoItemsPage> createState() => _VideoItemsPageState();
}

class _VideoItemsPageState extends State<VideoItemsPage> {
  // Le modèle est créé UNE fois (avant : recréé à chaque rebuild du parent,
  // ce qui relançait tout le chargement).
  late final VideoItemsController _model;

  @override
  void initState() {
    super.initState();
    _model = VideoItemsController(initialCategory: widget.category)..loadItems();
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        final model = _model;
        Widget bodyContent;

        if (model.isLoading) {
          bodyContent = getLoadingWidget(Theme.of(context).primaryColor);
        } else if (model.filteredVideos.isEmpty) {
          bodyContent = emptyStateWidget(
            model.isSearching ? i18n().search_results_none : i18n().message_no_items_videos,
            JwIcons.video_stack,
          );
        } else {
          bodyContent = Directionality(
            textDirection: model.language?.isRtl ?? false ? TextDirection.rtl : TextDirection.ltr,
            child: _buildContentList(context, model),
          );
        }

        return AppPage(
          appBar: AppSearchBar(
            title: model.category?.name ?? '',
            subTitle: model.language?.vernacular ?? '',
            onSearchTextChanged: (text) => model.filterVideos(text),
            onSubmit: (text) => model.filterVideos(text),
            onReset: () => model.filterVideos(''),
            setIsSearching: (value) => model.setIsSearching(value),
            additionalActions: [
              IconTextButton(
                icon: const Icon(JwIcons.language),
                text: i18n().action_languages,
                onPressed: (context) => model.showLanguageSelection(context),
              ),
              IconTextButton(
                icon: const Icon(JwIcons.arrow_circular_left_clock),
                text: i18n().action_history,
                onPressed: (context) => HistoryDatabase().showHistoryDialog(context),
              ),
            ],
          ),
          body: bodyContent,
        );
      },
    );
  }

  /// Comme JW Library : la liste des sous-catégories ; les rangées horizontales
  /// restent pour montrer les résultats d'une recherche.
  Widget _buildContentList(BuildContext context, VideoItemsController model) {
    if (!model.isSearching) {
      return ListenableBuilder(
        listenable: model.mediaTick,
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) => ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: jwSidePadding(constraints.maxWidth)),
            itemCount: model.filteredVideos.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return _buildShuffleButton(context, model, 0);
              final sub = model.filteredVideos[index - 1];
              return JwMediaCategoryRow(
                key: ValueKey(sub.key),
                category: sub,
                isAudio: false,
                fallbackImageUrl: _mediaImage(model, sub.mediaIds, wide: false),
                onTap: () => showPage(_VideoSubCategoryPage(model: model, category: sub)),
              );
            },
          ),
        ),
      );
    }
    final contentPadding = AppDimensions.getContentPadding();
    final itemSpacing = AppDimensions.itemSpacing();
    final double itemHeight = AppDimensions.itemHeight();

    return ListView.builder(
      itemCount: model.filteredVideos.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildShuffleButton(context, model, contentPadding);
        }

        final subCategory = model.filteredVideos[index - 1];
        final List<String> mediaIds =
            model.filteredMediaMap[subCategory.key] ?? subCategory.mediaIds;

        return Column(
          key: ValueKey(subCategory.key),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCategoryHeader(context, model, subCategory, mediaIds, contentPadding),
            const SizedBox(height: AppSpacing.s10),
            SizedBox(
              height: itemHeight + 70, // Ajusté pour le texte sous l'image
              // Seule cette rangée se reconstruit quand ses médias arrivent
              child: ListenableBuilder(
                listenable: model.mediaTick,
                builder: (context, _) {
                  if (!model.hasAllMedias(mediaIds)) {
                    return getLoadingWidget(size: 24, Theme.of(context).primaryColor);
                  }

                  return DesktopScrollArrows(
                    arrowAreaHeight: itemHeight, // flèches centrées sur l'image
                    builder: (context, controller) => ListView.separated(
                      controller: controller,
                      padding: EdgeInsets.symmetric(horizontal: contentPadding),
                      scrollDirection: Axis.horizontal,
                      itemCount: mediaIds.length,
                      separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
                      itemBuilder: (context, idx) {
                        final media = model.getMediaFromCache(mediaIds[idx]);
                        if (media == null) return const SizedBox.shrink();

                        return RepaintBoundary(
                          child: MediaItemItemWidget(
                            media: media,
                            mediaIds: mediaIds,
                            timeAgoText: false,
                            model: model,
                            query: model.currentQuery,
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.s20),
          ],
        );
      },
    );
  }

  Widget _buildShuffleButton(BuildContext context, VideoItemsController model, double padding) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: AppSpacing.s15),
      child: Center(
        child: ElevatedButton.icon(
          onPressed: () => model.playAllMediaRandomly(context),
          icon: const Icon(JwIcons.tv, size: 23),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
            backgroundColor: const Color(0xFF4A6DA7),
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: Size.zero,
            visualDensity: VisualDensity.compact,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          label: Text(i18n().action_shuffle, style: const TextStyle(fontSize: 16)),
        ),
      ),
    );
  }

  Widget _buildCategoryHeader(BuildContext context, VideoItemsController model, MediaCategory subCat,
      List<String> ids, double padding) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              subCat.name ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            children: [
              ListenableBuilder(
                listenable: model.rowStateListenable(ids),
                builder: (context, _) {
                  final downloading = model.downloadingRows.value.contains(subCat.key);
                  final allDownloaded = !downloading && model.areAllDownloaded(ids);

                  if (downloading) {
                    return _headerIcon(JwIcons.x,
                        () => model.cancelDownloadAll(context, subCat.key), context);
                  }
                  if (allDownloaded) {
                    return _headerIcon(JwIcons.trash,
                        () => model.removeAllVideo(context, subCat.key, ids), context);
                  }
                  return _headerIcon(JwIcons.cloud_arrow_down,
                      () => model.downloadAllVideo(context, subCat.key, ids), context);
                },
              ),
              const SizedBox(width: AppSpacing.s8),
              _headerIcon(JwIcons.play, () => model.playMediaSequentially(context, ids), context),
              const SizedBox(width: AppSpacing.s8),
              _headerIcon(JwIcons.arrows_twisted_right, () => model.playMediaRandomly(context, ids), context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerIcon(IconData icon, VoidCallback onPressed, BuildContext context) {
    return IconButton(
      constraints: const BoxConstraints(),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: Theme.of(context).primaryColor, size: 22),
      onPressed: onPressed,
    );
  }
}
/// Image du premier média chargé qui en a une : carrée pour une vignette, large pour une bannière.
String? _mediaImage(VideoItemsController model, List<String> ids, {required bool wide}) {
  for (final id in ids) {
    final media = model.getMediaFromCache(id);
    if (media == null) continue;
    final images = media.images;
    final String? url = wide
        ? images?.wideFullSizeImageUrl ?? images?.wideImageUrl
        : images?.squareImageUrl ?? images?.squareFullSizeImageUrl ?? images?.wideImageUrl;
    if (url != null) return url;
  }
  return null;
}

/// Les vidéos d'une sous-catégorie : bannière, « Lire », « Lecture aléatoire » et liste.
class _VideoSubCategoryPage extends StatelessWidget {
  final VideoItemsController model;
  final MediaCategory category;

  const _VideoSubCategoryPage({required this.model, required this.category});

  @override
  Widget build(BuildContext context) {
    final List<String> ids = model.filteredMediaMap[category.key] ?? category.mediaIds;
    return AppPage(
      appBar: MainAppBar(
        title: category.name ?? '',
        subTitle: model.language?.vernacular ?? '',
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.cloud_arrow_down),
            text: i18n().action_download_all,
            onPressed: (context) => model.downloadAllVideo(context, category.key, ids),
          ),
          IconTextButton(
            inMenu: true,
            icon: const Icon(JwIcons.trash),
            text: 'Supprimer le téléchargement',
            onPressed: (context) => model.removeAllVideo(context, category.key, ids),
          ),
          IconTextButton(
            inMenu: true,
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: 'Consultés récemment',
            onPressed: (context) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: model.mediaTick,
        builder: (context, _) {
          if (!model.hasAllMedias(ids)) return getLoadingWidget(Theme.of(context).primaryColor);
          return LayoutBuilder(
            builder: (context, constraints) {
              final double side = jwSidePadding(constraints.maxWidth);
              return ListView.builder(
                itemCount: ids.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return JwMediaBanner(
                      imageUrl: category.images?.extraWideImageUrl ?? category.images?.wideImageUrl ?? _mediaImage(model, ids, wide: true),
                      title: category.name ?? '',
                      onPlay: () => model.playMediaSequentially(context, ids),
                      onShuffle: () => model.playMediaRandomly(context, ids),
                    );
                  }
                  final media = model.getMediaFromCache(ids[index - 1]);
                  if (media == null) return const SizedBox.shrink();
                  return Padding(
                    padding: EdgeInsets.fromLTRB(side, 0, side, 8),
                    child: RectangleMediaItemItem(media: media),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
