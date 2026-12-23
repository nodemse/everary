import 'package:everary/features/study/collections_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:provider/provider.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/tile.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/library/controllers/video_items_controller.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/dialogs/confirm_dialog.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/text_html_widget.dart';

class MediaItemItemWidget extends StatefulWidget {
  final Media media;
  final List<String> mediaIds;
  final bool timeAgoText;
  final VideoItemsController? model;
  final String query;
  final String? snippet;             // <-- PARAMÈTRE AJOUTÉ
  final List<dynamic>? deepLinks;    // <-- PARAMÈTRE AJOUTÉ

  const MediaItemItemWidget({
    super.key,
    required this.media,
    this.mediaIds = const [],
    this.timeAgoText = false,
    this.model,
    this.query = '',
    this.snippet,                    // <-- AJOUTÉ
    this.deepLinks,                  // <-- AJOUTÉ
  });

  @override
  State<MediaItemItemWidget> createState() => _MediaItemItemWidgetState();
}

class _MediaItemItemWidgetState extends State<MediaItemItemWidget> {
  Future<Tile?>? _imageFuture;
  Tile? _cachedTile;
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _updateImageIfNeeded();
  }

  @override
  void didUpdateWidget(covariant MediaItemItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.media.naturalKey != oldWidget.media.naturalKey) {
      _updateImageIfNeeded();
    }
  }

  void _updateImageIfNeeded() {
    final newImageUrl = widget.media.images?.wideImageUrl ?? widget.media.images?.wideFullSizeImageUrl ?? widget.media.images?.squareImageUrl ?? widget.media.images?.squareFullSizeImageUrl;

    if (_imageUrl != newImageUrl) {
      _imageUrl = newImageUrl;
      if (_imageUrl != null && _imageUrl!.isNotEmpty) {
        // Déjà en cache → affichée dès la première frame (pas de placeholder)
        _cachedTile = TilesCacheDatabase().getCachedImage(_imageUrl!);
        _imageFuture = _cachedTile != null
            ? Future<Tile?>.value(_cachedTile)
            : TilesCacheDatabase().getOrDownloadImage(_imageUrl!);
      } else {
        _cachedTile = null;
        _imageFuture = Future.value(null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemHeight = AppDimensions.itemHeight();
    final itemWidth = itemHeight * 2;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if(widget.model == null) {
            widget.media.showPlayer(context);
          }
          else {
            final List<Media> mediaObjects = widget.model!.getMediasFromCache(widget.mediaIds);
            widget.media.showPlayer(context, medias: mediaObjects);
          }
        },
        child: SizedBox(
          width: itemWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, // Permet au widget de s'adapter si snippet présent
            children: [
              Stack(
                children: [
                  _buildMediaImage(itemHeight),
                  _buildPopupMenu(context),
                  _buildMediaInfoOverlay(),
                  _buildNoteIndicator(context),
                  
                  ValueListenableBuilder<bool>(
                    valueListenable: widget.media.isDownloadingNotifier,
                    builder: (context, isDownloading, _) {
                      if (isDownloading) {
                        return PositionedDirectional(
                          bottom: -4,
                          end: 2,
                          height: 40,
                          child: IconButton(
                            iconSize: 22,
                            padding: EdgeInsets.zero,
                            onPressed: () => widget.media.updateAvailable ? widget.media.cancelUpdate(context) : widget.media.cancelDownload(context),
                            icon: const Icon(
                              JwIcons.x,
                              color: AppColors.white,
                              shadows: [Shadow(color: AppColors.black, blurRadius: 10)],
                            ),
                          ),
                        );
                      }
                  
                      return ValueListenableBuilder<bool>(
                        valueListenable: widget.media.isDownloadedNotifier,
                        builder: (context, isDownloaded, _) {
                          return ListenableBuilder(
                            listenable: Listenable.merge([widget.media.isFavoriteNotifier, widget.media.hasUpdateNotifier]),
                            builder: (context, _) {
                              final isFavorite = widget.media.isFavoriteNotifier.value;
                              final hasUpdate = widget.media.updateAvailable;
                  
                              if (!isDownloaded) {
                                return PositionedDirectional(
                                  bottom: -4,
                                  end: 3,
                                  height: 40,
                                  child: Builder(
                                      builder: (BuildContext iconButtonContext) {
                                        return IconButton(
                                          iconSize: 22,
                                          padding: EdgeInsets.zero,
                                          onPressed: () {
                                            final RenderBox renderBox = iconButtonContext.findRenderObject() as RenderBox;
                                            final Offset tapPosition = renderBox.localToGlobal(Offset.zero) + renderBox.size.center(Offset.zero);
                                            widget.media.download(context, tapPosition: tapPosition);
                                          },
                                          icon: const Icon(
                                            JwIcons.cloud_arrow_down,
                                            color: AppColors.white,
                                            shadows: [Shadow(color: AppColors.black, blurRadius: 10)],
                                          ),
                                        );
                                      }
                                  ),
                                );
                              } 
                              else if (hasUpdate) {
                                return PositionedDirectional(
                                  bottom: -4,
                                  end: 3,
                                  height: 40,
                                  child: IconButton(
                                    iconSize: 22,
                                    padding: EdgeInsets.zero,
                                    onPressed: () => widget.media.update(context),
                                    icon: const Icon(
                                      JwIcons.arrows_circular,
                                      color: AppColors.white,
                                      shadows: [Shadow(color: AppColors.black, blurRadius: 10)],
                                    ),
                                  ),
                                );
                              } 
                              else if (isFavorite) {
                                return const PositionedDirectional(
                                  bottom: -4,
                                  end: 3,
                                  height: 40,
                                  child: Icon(
                                    JwIcons.star,
                                    color: AppColors.white,
                                    shadows: [Shadow(color: AppColors.black, blurRadius: 12)],
                                  ),
                                );
                              }
                  
                              return const SizedBox.shrink();
                            },
                          );
                        },
                      );
                    },
                  ),
                  
                  ValueListenableBuilder<bool>(
                    valueListenable: widget.media.isDownloadingNotifier,
                    builder: (context, isDownloading, _) {
                      if (!isDownloading) return const SizedBox.shrink();
                  
                      return PositionedDirectional(
                        bottom: 0,
                        start: 0,
                        end: 0,
                        child: ValueListenableBuilder<double>(
                          valueListenable: widget.media.progressNotifier,
                          builder: (context, progress, _) {
                            return LinearProgressIndicator(
                              value: progress == -1 ? null : progress,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Theme.of(context).primaryColor,
                              ),
                              backgroundColor: AppColors.black.withValues(alpha: 0.3),
                              minHeight: 2,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s4),
              _buildMediaTitle(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoteIndicator(BuildContext context) {
    final notesController = context.watch<NotesController>();
    Note? note = notesController.getNotesByItem(media: widget.media).firstOrNull;

    return note != null
        ? PositionedDirectional(
            bottom: 5,
            start: 4,
            child: GestureDetector(
              onTap: () {
                showPage(NotePage(note: note));
              },
              onLongPress: () {
                showConfirmDialog(
                  context,
                  title: i18n().action_delete_note,
                  content: i18n().message_confirm_delete,
                  onConfirm: () {
                    notesController.removeNote(note.guid);
                  },
                );
              },
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: note.getIndicatorColor(context),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.black.withValues(alpha: 0.5),
                      spreadRadius: 4,
                      blurRadius: 4,
                      offset: const Offset(0, 0),
                    ),
                  ],
                ),
              ),
            ),
          )
        : const SizedBox.shrink();
  }

  Widget _buildMediaImage(double itemHeight) {
    final wideImageUrl = widget.media.images?.wideImageUrl ?? widget.media.images?.wideFullSizeImageUrl;
    final squareImageUrl = widget.media.images?.squareImageUrl ?? widget.media.images?.squareFullSizeImageUrl;
    final imageUrl = wideImageUrl ?? squareImageUrl;

    if (imageUrl == null) {
      return _buildCachedImage(imageUrl, itemHeight);
    }

    return FutureBuilder<Tile?>(
      future: _imageFuture,
      initialData: _cachedTile,
      builder: (context, snapshot) {
        final tile = snapshot.data;
        if ((snapshot.connectionState == ConnectionState.waiting && _cachedTile == null) || tile == null) {
          return _buildCachedImage(imageUrl, itemHeight);
        }

        return FutureBuilder<Color>(
          future: getDominantColorFromFile(tile.file),
          builder: (context, colorSnapshot) {
            final bgColor = colorSnapshot.data ?? AppColors.greyD8D8D8;
            return ClipRRect(
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              child: Container(
                height: itemHeight,
                color: bgColor,
                alignment: Alignment.center,
                child: Image.file(
                  tile.file,
                  height: itemHeight,
                  fit: BoxFit.fitHeight,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPopupMenu(BuildContext context) {
    return PositionedDirectional(
      top: -5,
      end: -8,
      child: PopupMenuButton(
        useRootNavigator: true,
        icon: const Icon(JwIcons.three_dots_horizontal, color: AppColors.white, shadows: [Shadow(color: AppColors.black, blurRadius: 5)],
        ),
        shadowColor: AppColors.black,
        elevation: 8, 
        itemBuilder: (context) {
          return widget.media is Audio
              ? [
            getMediaShareItem(context, widget.media as Audio),
            if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, widget.media as Audio),
            getMediaAddPlaylistItem(context, widget.media as Audio),
            getAudioLanguagesItem(context, widget.media as Audio),
            getMediaFavoriteItem(widget.media as Audio),
            getMediaCollectionItem(widget.media as Audio),
            if (widget.media.isDownloadedNotifier.value && ! widget.media.isDownloadingNotifier.value) getAudioDownloadItem(context, widget.media as Audio),
            getAudioLyricsItem(context, widget.media as Audio, query: widget.query),
            getCopyLyricsItem(widget.media as Audio),
          ] : [
            getMediaShareItem(context, widget.media as Video),
            if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, widget.media as Video),
            getMediaAddPlaylistItem(context, widget.media as Video),
            getVideoAddNoteItem(context, widget.media as Video),
            getVideoLanguagesItem(context, widget.media as Video),
            getMediaFavoriteItem(widget.media as Video),
            getMediaCollectionItem(widget.media as Video),
            if (widget.media.isDownloadedNotifier.value && ! widget.media.isDownloadingNotifier.value) getVideoDownloadItem(context, widget.media as Video),
            getShowSubtitlesItem(context, widget.media as Video, query: widget.query),
            getCopySubtitlesItem(context, widget.media as Video),
          ];
        },
      ),
    );
  }

  Widget _buildMediaInfoOverlay() {
    return PositionedDirectional(
      top: 0,
      start: 0,
      child: Container(
        color: AppColors.black.withValues(alpha: 0.85),
        padding: const EdgeInsets.only(left: AppSpacing.s2, right: AppSpacing.s4, top: AppSpacing.s2, bottom: AppSpacing.s2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.media is Audio 
              ? Icon(JwIcons.headphones__simple, size: 8, color: AppColors.white) 
              : const Icon(Icons.play_arrow, size: 8, color: AppColors.white),
            const SizedBox(width: AppSpacing.s5),
            Text(
              formatDuration(widget.media.duration),
              style: const TextStyle(
                color: AppColors.white, 
                fontSize: 10.5,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCachedImage(String? imageUrl, double itemHeight) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.r2),
      child: ImageCachedWidget(
        imageUrl: imageUrl,
        icon: widget.media is Audio ? JwIcons.headphones__simple : JwIcons.video,
        height: itemHeight,
        fit: BoxFit.fitHeight,
      ),
    );
  }

  Widget _buildMediaTitle(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final linkTitleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    String timeAgoText = '';
    if (widget.timeAgoText) {
      DateTime? firstPublished = widget.media.firstPublished;
      timeAgoText = firstPublished != null ? timeAgo(firstPublished) : '';
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 2.0, end: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.media.title,
            style: widget.timeAgoText == true ? context.appStyles.rectangleMediaItemTitle : context.appStyles.rectangleMediaItemLargeTitle,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.start,
          ),
          if (widget.timeAgoText && timeAgoText.isNotEmpty)
            Text(
              timeAgoText,
              style: context.appStyles.rectangleMediaItemSubTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
            ),
          
          // --- 1. AFFICHAGE DU SNIPPET TEXTUEL ---
          if (widget.snippet != null && widget.snippet!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s2),
              child: TextHtmlWidget(
                text: widget.snippet!,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.1,
                  color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),

          // --- 2. AFFICHAGE DES DEEPLINKS (Aller à...) ---
          if (widget.deepLinks != null && widget.deepLinks!.isNotEmpty && widget.deepLinks?[0]['jumpLabel'] != null)
            InkWell(
              onTap: () {
                JwOrgUri uri = JwOrgUri.parse(widget.deepLinks?[0]['urls']?['jw.org']);
                String? startDuration = uri.ts;
                
                if (startDuration != null) {
                  if (widget.model == null) {
                    // 1. Parse as double to handle the decimal point
                    double seconds = double.tryParse(startDuration) ?? 0.0;
                    
                    // 2. Convert seconds to milliseconds (250.917 * 1000 = 250917)
                    int milliseconds = (seconds * 1000).round();

                    widget.media.showPlayer(
                      context, 
                      initialPosition: Duration(milliseconds: milliseconds),
                    );
                  }
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(JwIcons.triangle_double_right, size: 14, color: linkTitleColor),
                    const SizedBox(width: AppSpacing.s4),
                    Expanded(
                      child: Text(
                        widget.deepLinks?[0]['jumpLabel'],
                        style: TextStyle(
                          color: linkTitleColor,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            )
        ],
      ),
    );
  }
}