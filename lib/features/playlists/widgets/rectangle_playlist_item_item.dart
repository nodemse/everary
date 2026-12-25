import 'package:everary/features/library/widgets/rectangle_publication_item.dart' show ThumbnailRow;
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/features/study/collections_page.dart';

import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/userdata/independent_media.dart';
import 'package:everary/data/models/userdata/location.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/playlists/pages/playlist_player_page.dart';
import 'package:everary/features/playlists/pages/playlist_trim_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class RectanglePlaylistItemItem extends StatefulWidget {
  final List<PlaylistItem> items;
  final PlaylistItem item;
  final Function(PlaylistItem) onDelete;

  /// Appelé après une duplication ou une découpe : la page parente doit
  /// recharger la liste (UserdataDatabase().getPlaylistItemByPlaylistId).
  final VoidCallback? onChanged;

  /// Média déjà résolu par la page parente (null pour un fichier perso ou un média introuvable).
  /// Le chargement est géré une seule fois par la page, pas par chaque rectangle.
  final Media? media;

  const RectanglePlaylistItemItem({super.key, required this.items, required this.item, required this.onDelete, this.onChanged, this.media});

  @override
  State<RectanglePlaylistItemItem> createState() => _RectanglePlaylistItemItemState();
}

class _RectanglePlaylistItemItemState extends State<RectanglePlaylistItemItem> {
  /// Taille du fichier (images uniquement), affichée en bas à droite.
  int? _imageSize;

  /// Média résolu ici en secours quand la page parente ne fournit pas [RectanglePlaylistItemItem.media].
  /// Sans média, le menu perd toutes les actions (partager, QR code, favori, langues…).
  Media? _fallbackMedia;

  @override
  void initState() {
    super.initState();
    _loadImageSize();
    _resolveFallbackMedia();
  }

  @override
  void didUpdateWidget(covariant RectanglePlaylistItemItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item) {
      _fallbackMedia = null;
      _loadImageSize();
      _resolveFallbackMedia();
    }
  }

  Future<void> _resolveFallbackMedia() async {
    final location = widget.item.location;
    if (widget.media != null || location == null || location.isNull()) return;
    try {
      final resolved = await resolvePlaylistItem(widget.item);
      if (mounted && widget.media == null) setState(() => _fallbackMedia = resolved?.media);
    } catch (_) {}
  }

  void _loadImageSize() {
    _imageSize = null;
    final im = widget.item.independentMedia;
    if (im != null && im.mimeType?.contains('image') == true) {
      try {
        _imageSize = im.getMediaFile()?.lengthSync();
      } catch (_) {}
    }
  }

  /// Barre sur le bas de l'image : la partie conservée est colorée, les parties
  /// coupées (devant / derrière) sont assombries.
  Widget _buildTrimBar(double itemHeight) {
    final item = widget.item;
    final int? base = item.baseDurationTicks;
    if (base == null || base <= 0) return const SizedBox.shrink();

    final int start = (item.startTrimOffsetTicks ?? 0).clamp(0, base);
    int end = item.endTrimOffsetTicks ?? base;
    if (end <= start || end > base) end = base;
    if (start == 0 && end == base) return const SizedBox.shrink(); // rien de coupé

    final double startFrac = start / base;
    final double endFrac = end / base;

    return PositionedDirectional(
      bottom: 0,
      start: 0,
      width: itemHeight,
      height: 4,
      child: IgnorePointer(
        child: LayoutBuilder(builder: (context, c) {
          final double w = c.maxWidth;
          return Stack(
            children: [
              Positioned.fill(child: Container(color: AppColors.black.withValues(alpha: 0.65))),
              Positioned.directional(
                textDirection: Directionality.of(context),
                start: startFrac * w,
                width: (endFrac - startFrac) * w,
                top: 0,
                bottom: 0,
                child: Container(color: jwAccentFill(context)),
              ),
            ],
          );
        }),
      ),
    );
  }

  List<AppPopupMenuItem<int>> buildEndAction(BuildContext context) {
    return [
      AppPopupMenuItem(
        value: 0,
        child: Row(
          children: [
            const Icon(JwIcons.triangle_double_right, size: 20),
            const SizedBox(width: AppSpacing.s8),
            Text(i18n().action_playlist_end_continue, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
      AppPopupMenuItem(
        value: 1,
        child: Row(
          children: [
            const Icon(JwIcons.square, size: 20),
            const SizedBox(width: AppSpacing.s8),
            Text(i18n().action_playlist_end_stop, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
      AppPopupMenuItem(
        value: 2,
        child: Row(
          children: [
            const Icon(JwIcons.pause, size: 20),
            const SizedBox(width: AppSpacing.s8),
            Text(i18n().action_playlist_end_freeze, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
      AppPopupMenuItem(
        value: 3,
        child: Row(
          children: [
            const Icon(JwIcons.arrows_loop, size: 20),
            const SizedBox(width: AppSpacing.s8),
            Text(i18n().label_repeat, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    ];
  }

  Widget buildPopupMenuButton() {
    String label;
    IconData? icon;

    switch (widget.item.endAction) {
      case 0:
        label = i18n().action_playlist_end_continue;
        icon = JwIcons.triangle_double_right;
        break;
      case 1:
        label = i18n().action_playlist_end_stop;
        icon = JwIcons.square;
        break;
      case 2:
        label = i18n().action_playlist_end_freeze;
        icon = JwIcons.pause;
        break;
      case 3:
        label = i18n().label_repeat;
        icon = JwIcons.arrows_loop;
        break;
      default:
        label = i18n().action_playlist_end_continue;
        icon = JwIcons.triangle_double_right;
        break;
    }

    return PopupMenuButton<int>(
      tooltip: '',
      useRootNavigator: true,
      itemBuilder: buildEndAction,
      onSelected: (int newValue) async {
        await UserdataDatabase().updateEndActionPlaylistItem(widget.item, newValue);
        setState(() {});
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 14)),
          const SizedBox(width: AppSpacing.s4),
          Icon(icon, size: 20),
        ],
      ),
    );
  }

  Widget _buildProgressBar(double leftOffset, Media media, Color greyColor) {
    return ValueListenableBuilder<bool>(
      valueListenable: media.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        return isDownloading
            ? PositionedDirectional(
          bottom: 0,
          end: 0,
          start: leftOffset,
          height: 2,
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: media.progressNotifier,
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

  Widget _buildDynamicButton(Media media, Color greyColor) {
    return ValueListenableBuilder<bool>(
      valueListenable: media.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        if (isDownloading) {
          return PositionedDirectional(
            bottom: -4,
            end: 2,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => media.cancelDownload(context),
              icon: Icon(
                JwIcons.x,
                color: greyColor,
              ),
            ),
          );
        }

        return ValueListenableBuilder<bool>(
          valueListenable: media.isDownloadedNotifier,
          builder: (builderContext, isDownloaded, _) {
            if (!isDownloaded || media.hasUpdate()) {
              return PositionedDirectional(
                bottom: 2,
                end: 3,
                height: 40,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    if (media.hasUpdate()) {
                      // media.update(context);
                    } else {
                      final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
                      if (renderBox != null) {
                        final Offset tapPosition = renderBox.localToGlobal(Offset.zero) +
                            Offset(renderBox.size.width / 2, renderBox.size.height / 2);
                        media.download(context, tapPosition: tapPosition);
                      }
                    }
                  },
                  icon: Icon(
                    media.hasUpdate() ? JwIcons.arrows_circular : JwIcons.cloud_arrow_down,
                    size: media.hasUpdate() ? 20 : 24,
                    color: greyColor,
                  ),
                ),
              );
            }

            return ValueListenableBuilder<bool>(
              valueListenable: media.isFavoriteNotifier,
              builder: (context, isFavorite, _) {
                if (isFavorite) {
                  return PositionedDirectional(
                    bottom: -4,
                    end: 3,
                    height: 40,
                    child: Icon(
                      JwIcons.star,
                      color: greyColor,
                    ),
                  );
                } else {
                  return const SizedBox.shrink();
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildNoteIndicator(BuildContext context, Media media) {
    final notesController = context.watch<NotesController>();
    Note? note = notesController.getNotesByItem(media: media).firstOrNull;

    return note != null
    ? PositionedDirectional(
        bottom: 4,
        start: 4,
        child: GestureDetector(
          onTap: () {
            showPage(NotePage(note: note));
          },
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: note.getColor(context),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.3),
                  spreadRadius: 10,
                  blurRadius: 10,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      )
    : const SizedBox.shrink();
  }

  bool _canTrim(Media? media) {
    final String? mime = widget.item.independentMedia?.mimeType;
    if (mime != null) return mime.startsWith('video/') || mime.startsWith('audio/');
    if (media is Video || media is Audio) return true;
    // Média pas encore résolu par la page parente : on se base sur le type de l'emplacement (2 audio, 3 vidéo).
    final int? type = widget.item.location?.type;
    return type == 2 || type == 3;
  }

  Future<void> _openTrimPage(Media? media) async {
    // Fichier local si disponible, sinon le média est lu en streaming.
    final String? filePath = widget.item.independentMedia?.getMediaFile()?.path
        ?? (media != null && media.isDownloadedNotifier.value ? media.filePath : null);

    // Sans fichier local, la découpe se fait en streaming : internet est nécessaire.
    if (filePath == null) {
      if (!await hasInternetConnection(context: context)) return;
      if (!mounted) return;
    }

    final String? mime = widget.item.independentMedia?.mimeType;
    final bool isAudio = media is Audio || (mime?.startsWith('audio/') ?? false) ||
        (media == null && widget.item.location?.type == 2);

    showPage(PlaylistTrimPage(
      item: widget.item,
      filePath: filePath,
      media: media,
      isAudio: isAudio,
      onSaved: () {
        if (mounted) setState(() {});
        widget.onChanged?.call();
      },
    ));
  }

  Widget _buildPopupMenu(BuildContext context, Color greyColor, {Media? media}) {
    return PositionedDirectional(
          top: -5,
          end: -8,
          child: RepaintBoundary(
            child: PopupMenuButton(
              useRootNavigator: true,
              icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, greyColor)),
              itemBuilder: (context) {
                final items = <PopupMenuEntry>[
                  AppPopupMenuItem(
                    child: Row(
                      children: [
                        const Icon(JwIcons.pencil),
                        const SizedBox(width: AppSpacing.s8),
                        Text(i18n().action_rename),
                      ],
                    ),
                    onTap: () async {
                      TextEditingController controller = TextEditingController(text: widget.item.label);
                      showAppDialog(context: context,
                        useHorizontalPadding: true,
                        titleText: i18n().action_rename,
                        content: TextField(controller: controller),
                        buttons: [
                          AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
                          AppDialogButton(label: i18n().action_rename_uppercase, closeDialog: false, onPressed: (buildContext) {
                            Navigator.of(buildContext).pop();
                            setState(() {
                              widget.item.label = controller.text;
                            });
                            UserdataDatabase().renamePlaylistItem(widget.item, controller.text);
                          })
                        ]
                      );
                    },
                  ),
                  AppPopupMenuItem(
                    child: Row(
                      children: [
                        const Icon(JwIcons.trash),
                        const SizedBox(width: AppSpacing.s8),
                        Text(i18n().action_delete),
                      ],
                    ),
                    onTap: () async {
                      UserdataDatabase().deletePlaylistItem(widget.item);
                      widget.onDelete(widget.item);
                    },
                  ),
                  AppPopupMenuItem(
                    child: Row(
                      children: [
                        const Icon(JwIcons.square_stack, size: 20),
                        const SizedBox(width: AppSpacing.s8),
                        Text(i18n().action_duplicate),
                      ],
                    ),
                    onTap: () async {
                      final int? newId = await UserdataDatabase().duplicatePlaylistItem(widget.item);
                      if (newId != null) widget.onChanged?.call();
                    },
                  ),
                ];

                if (_canTrim(media)) {
                  items.add(
                    AppPopupMenuItem(
                      child: Row(
                        children: [
                          const Icon(JwIcons.scissors, size: 20),
                          const SizedBox(width: AppSpacing.s8),
                          Text(i18n().action_trim),
                        ],
                      ),
                      onTap: () => _openTrimPage(media),
                    ),
                  );
                }

                if (widget.item.independentMedia != null && widget.item.independentMedia!.filePath != null) {
                  items.add(
                      AppPopupMenuItem(
                        child: Row(
                          children: [
                            const Icon(JwIcons.list_plus),
                            const SizedBox(width: AppSpacing.s8),
                            Text(i18n().action_add_to_playlist),
                          ],
                        ),
                        onTap: () {
                          showAddItemToPlaylistDialog(context, widget.item);
                        },
                      )
                  );
                }

                if (media != null && media is Video) {
                  items.addAll([
                    getMediaShareItem(context, media),
                    if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, media),
                    getMediaAddPlaylistItem(context, media),
                    getVideoAddNoteItem(context, media),
                    getVideoLanguagesItem(context, media),
                    getMediaFavoriteItem(media),
                    getMediaCollectionItem(media),
                    if (media.isDownloadedNotifier.value && !media.isDownloadingNotifier.value) getVideoDownloadItem(context, media),
                    getShowSubtitlesItem(context, media),
                    getCopySubtitlesItem(context, media),
                  ]);
                }

                if (media != null && media is Audio) {
                  items.addAll([
                    getMediaShareItem(context, media),
                    if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, media),
                    getMediaAddPlaylistItem(context, media),
                    getAudioLanguagesItem(context, media),
                    getMediaFavoriteItem(media),
                    getMediaCollectionItem(media),
                    if (media.isDownloadedNotifier.value && !media.isDownloadingNotifier.value) getAudioDownloadItem(context, media),
                    getAudioLyricsItem(context, media),
                    getCopyLyricsItem(media),
                  ]);
                }

                return items;
              },
            ),
          )
      );
  }

  @override
  Widget build(BuildContext context) {
    final itemHeight = AppDimensions.itemHeight();
    PlaylistItem playlistItem = widget.item;

    Location? location = playlistItem.location;
    IndependentMedia? independentMedia = playlistItem.independentMedia;

    if ((location == null || location.isNull()) && (independentMedia == null || independentMedia.isNull())) {
      return const SizedBox.shrink();
    }

    String title = playlistItem.label ?? '';

    final Media? media = widget.media ?? _fallbackMedia;
    final bool isAudio = media is Audio;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;
    // Nouveau design : la ligne se fond dans le thème, sans fond gris
    final Color backgroundColor = EverarySettings().isNewDesign ? Colors.transparent : (isDark ? AppColors.grey292929 : AppColors.white);

    final ThumbnailRow row = ThumbnailRow(itemHeight);

    return RepaintBoundary(
      child: Material(
        color: backgroundColor,
        child: row.box(SizedBox(
          height: row.height,
          child: Stack(
            children: [
              // 1. Zone cliquable principale (découpée pour ne pas chevaucher la zone d'action à droite)
              Positioned.fill(
                right: 48,
                child: InkWell(
                  borderRadius: row.radius,
                  onTap: () {
                    showPlaylistPlayer(widget.items, startIndex: widget.items.indexOf(widget.item), context: context);
                  },
                  child: Row(
                    children: [
                      row.thumbnail(
                        ClipRRect(
                          borderRadius: BorderRadius.circular(EverarySettings().isNewDesign ? kRoundedBorderRadius : 0),
                          child: Builder(
                            builder: (context) {
                              final thumbnailFile = widget.item.getThumbnailFile();
                              if (thumbnailFile == null) {
                                return Container(height: itemHeight, width: itemHeight, color: Colors.grey);
                              }
                              return Image.file(
                                thumbnailFile,
                                height: itemHeight,
                                width: itemHeight,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  height: itemHeight,
                                  width: itemHeight,
                                  color: Colors.grey,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(start: 6.0 + row.inset, end: 4.0, top: 2.0, bottom: 2.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.start,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s4),
                              buildPopupMenuButton(),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
      
              // 2. Durée overlayed
              if ((widget.item.durationTicks != null && widget.item.durationTicks != 40000000) || widget.item.baseDurationTicks != null)
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  child: IgnorePointer(
                    child: Container(
                      color: AppColors.black.withValues(alpha: 0.8),
                      padding: const EdgeInsets.only(left: AppSpacing.s2, right: AppSpacing.s4, top: AppSpacing.s2, bottom: AppSpacing.s2),
                      child: Row(
                        children: [
                          isAudio
                          ? const Icon(JwIcons.headphones__simple, size: 8, color: AppColors.white) 
                          : const Icon(Icons.play_arrow, size: 8, color: AppColors.white),
                          const SizedBox(width: AppSpacing.s5),
                          Text(
                            formatTick((widget.item.durationTicks != null && widget.item.durationTicks != 40000000) ? widget.item.durationTicks! : (widget.item.baseDurationTicks ?? 0)),
                            style: const TextStyle(
                              color: AppColors.white, 
                              fontSize: 10.5,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              
              // Barre de découpe sur le bas de l'image
              _buildTrimBar(row.thumb),
      
              // Taille du fichier (images), en bas à droite comme les publications
              if (_imageSize != null)
                PositionedDirectional(
                  bottom: 2,
                  end: 2,
                  child: Text(
                    formatFileSize(_imageSize!),
                    style: TextStyle(fontSize: 10, color: greyColor),
                  ),
                ),
      
              // 3. Menu contextuel
              _buildPopupMenu(context, greyColor, media: media),
      
              // 4. Boutons interactifs positionnés en dernier pour primer au premier plan
              if (media != null) ...[
                _buildNoteIndicator(context, media),
                _buildDynamicButton(media, greyColor),
                _buildProgressBar(row.thumb + row.inset, media, greyColor),
              ],
            ],
          ),
        )),
      ),
    );
  }
}
