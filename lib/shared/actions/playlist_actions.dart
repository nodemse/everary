import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/playlists/pages/playlist_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/dialogs/tag_dialogs.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

const List<String> allowedExtensions = [
  'png',
  'jpg',
  'jpeg',
  'mp4',
  'm4v',
  '3gp',
  'mov',
  'mp3',
  'aac',
  'heic',
  'webp',
];

Future<void> showAddItemToPlaylistDialog(
  BuildContext context,
  dynamic item,
) async {
  await showAppDialog<void>(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().action_add_to_playlist,
    content: AddItemToPlaylistDialogContent(item: item),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
  );
}

/// Langue des signes : choix de la vidéo complète ou de marqueurs, puis choix de la playlist.
/// [initialMarkerIndex] : marqueur coché au départ (celui en cours de lecture), -1 = aucun.
Future<void> showAddSignLanguageToPlaylistDialog(
  BuildContext context, {
  required SignLanguageVideoInfo info,
  required Video video,
  required String title,
  int initialMarkerIndex = -1,
  Future<Uint8List?> Function(Duration position)? captureFrame,
}) async {
  final markers = info.markers;
  final Set<int> selected = {
    if (initialMarkerIndex >= 0 && initialMarkerIndex < markers.length)
      initialMarkerIndex,
  };
  bool fullVideo = false;

  final ValueNotifier<bool> canAdd = ValueNotifier(selected.isNotEmpty);

  await showAppDialog<void>(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().label_select_markers,
    content: StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) {
        final Color primary = Theme.of(context).primaryColor;
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final Color subtitleColor = isDark
            ? AppColors.greyC0C0C0
            : AppColors.grey5B5B5B;
        final bool allSelected = selected.length == markers.length;

        void refresh() {
          canAdd.value = fullVideo || selected.isNotEmpty;
          setState(() {});
        }

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Vidéo complète
              InkWell(
                onTap: () {
                  fullVideo = !fullVideo;
                  if (fullVideo) selected.clear();
                  refresh();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Checkbox(
                        value: fullVideo,
                        activeColor: primary,
                        onChanged: (value) {
                          fullVideo = value ?? false;
                          if (fullVideo) selected.clear();
                          refresh();
                        },
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Expanded(
                        child: Text(
                          i18n().label_entire_video,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(
                height: 16,
                thickness: 1.5,
                color: isDark ? AppColors.grey8E8E8E : AppColors.greyC0C0C0,
              ),

              // Marqueurs + tout (dé)sélectionner
              Row(
                children: [
                  Expanded(
                    child: Text(
                      i18n().label_markers,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      if (allSelected) {
                        selected.clear();
                      } else {
                        fullVideo = false;
                        selected
                          ..clear()
                          ..addAll(
                            List<int>.generate(markers.length, (i) => i),
                          );
                      }
                      refresh();
                    },
                    child: Text(
                      allSelected
                          ? i18n().action_deselect_all
                          : i18n().action_select_all,
                      style: TextStyle(
                        color: primary,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),

              // Liste des marqueurs (seule partie qui défile)
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: markers.length,
                  itemBuilder: (context, index) {
                    final marker = markers[index];
                    final bool checked = selected.contains(index);

                    void toggle(bool value) {
                      if (value) {
                        fullVideo = false;
                        selected.add(index);
                      } else {
                        selected.remove(index);
                      }
                      refresh();
                    }

                    return InkWell(
                      onTap: () => toggle(!checked),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Checkbox(
                              value: checked,
                              activeColor: primary,
                              onChanged: (value) => toggle(value ?? false),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    marker.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                  Text(
                                    formatMarkerDuration(marker.duration),
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: subtitleColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(label: i18n().action_close),
      AppDialogButton(
        label: i18n().action_add,
        closeDialog: false,
        enabled: canAdd,
        onPressed: (dialogContext) {
          final selection = SignLanguagePlaylistSelection(
            info: info,
            video: video,
            title: title,
            markerIndexes: fullVideo ? const [] : (selected.toList()..sort()),
            captureFrame: captureFrame,
          );
          Navigator.of(dialogContext).pop();
          if (context.mounted) showAddItemToPlaylistDialog(context, selection);
        },
      ),
    ],
  );

  canAdd.dispose();
}

class AddItemToPlaylistDialogContent extends StatefulWidget {
  final dynamic item;

  const AddItemToPlaylistDialogContent({super.key, required this.item});

  @override
  State<AddItemToPlaylistDialogContent> createState() =>
      _AddItemToPlaylistDialogContentState();
}

class _AddItemToPlaylistDialogContentState
    extends State<AddItemToPlaylistDialogContent> {
  late final Future<List<Playlist>> _playlistsFuture;
  final TextEditingController _textController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Le Future est chargé une seule fois à l'initialisation du widget,
    // il ne sera PAS relancé lors des redessins liés au clavier.
    _playlistsFuture = UserdataDatabase().getPlaylists();
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _addToPlaylist(
    BuildContext dialogContext,
    Playlist playlist,
  ) async {
    try {
      if (widget.item is String) {
        await _addIndependentMedia(playlist, widget.item);
      } else if (widget.item is PlaylistItem) {
        await UserdataDatabase().insertPlaylistItem(
          widget.item,
          playlist: playlist,
        );
      } else if (widget.item is SignLanguagePlaylistSelection) {
        await UserdataDatabase().insertSignLanguageItemInPlaylist(
          playlist,
          widget.item,
        );
      } else if (widget.item is Audio || widget.item is Video) {
        await UserdataDatabase().insertMediaItemInPlaylist(
          playlist,
          widget.item,
        );
      }
    } catch (e, stackTrace) {
      AppLogger.logger.e(
        'Impossible d’ajouter un élément à la playlist',
        error: e,
        stackTrace: stackTrace,
      );
      showBottomMessage('Impossible d’ajouter cet élément à la playlist.');
      return;
    }

    await PlaylistPage.refreshIfOpen(playlist.id);
    GlobalKeyService.personalKey.currentState?.refreshPlaylist();

    BuildContext ctx = GlobalKeyService.mainPageKey.currentState!
        .getCurrentState()
        .context;
    showBottomMessageWithAction(
      i18n().message_added_to_playlist_name(playlist.name).toUpperCase(),
      SnackBarAction(
        label: i18n().action_open_uppercase,
        textColor: Theme.of(ctx).primaryColor,
        onPressed: () async {
          if (GlobalKeyService.personalKey.currentState == null) {
            GlobalKeyService.mainPageKey.currentState!.changeNavBarIndex(5);

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (GlobalKeyService.personalKey.currentState != null) {
                GlobalKeyService.personalKey.currentState!.openPlaylist(
                  playlist,
                );
              }
            });
          } else {
            GlobalKeyService.personalKey.currentState!.openPlaylist(playlist);
          }
        },
      ),
    );
  }

  Future<void> _addIndependentMedia(Playlist playlist, String source) async {
    final uri = Uri.tryParse(source);
    if (uri == null ||
        !const {'http', 'https'}.contains(uri.scheme.toLowerCase())) {
      await UserdataDatabase().insertIndependentMediaInPlaylist(
        playlist,
        source,
      );
      return;
    }

    final response = await JwApi.httpGet(
      uri.toString(),
      responseType: ResponseType.bytes,
    );
    final statusCode = response.statusCode ?? 500;
    final bytes = response.data;
    if (statusCode < 200 ||
        statusCode >= 300 ||
        bytes is! List<int> ||
        bytes.isEmpty) {
      throw HttpException('Téléchargement de l’image impossible : $uri');
    }

    final contentType = response.headers.value(Headers.contentTypeHeader) ?? '';
    final extension = path
        .extension(uri.path)
        .replaceFirst('.', '')
        .toLowerCase();
    final imageExtension =
        const {
          'jpg',
          'jpeg',
          'png',
          'webp',
          'heic',
          'gif',
          'avif',
        }.contains(extension)
        ? extension
        : switch (contentType.split(';').first.trim().toLowerCase()) {
            'image/png' => 'png',
            'image/webp' => 'webp',
            'image/heic' => 'heic',
            'image/gif' => 'gif',
            'image/avif' => 'avif',
            'image/jpeg' => 'jpg',
            _ => throw HttpException(
              'Format d’image non pris en charge : $uri',
            ),
          };

    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'everary_playlist_image_',
    );
    try {
      final temporaryImage = File(
        path.join(temporaryDirectory.path, 'online-image.$imageExtension'),
      );
      await temporaryImage.writeAsBytes(bytes, flush: true);
      await UserdataDatabase().insertIndependentMediaInPlaylist(
        playlist,
        temporaryImage.path,
      );
    } finally {
      await temporaryDirectory.delete(recursive: true);
    }
  }

  Future<void> _handleCreateNewPlaylist(BuildContext dialogContext) async {
    if (dialogContext.mounted) {
      Navigator.of(dialogContext).pop();
    }

    final Tag? newTag = await showAddTagDialog(
      context,
      true,
      showTagPage: false,
    );

    if (newTag is Playlist) {
      await _addToPlaylist(dialogContext, newTag);
      GlobalKeyService.personalKey.currentState?.refreshPlaylist();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Playlist>>(
      future: _playlistsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 200,
            child: Center(
              child: getLoadingWidget(
                size: 200,
                Theme.of(context).primaryColor,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return SizedBox(
            height: 100,
            child: Center(child: Text(i18n().error_loading)),
          );
        }

        final playlists = snapshot.data ?? [];

        // Filtrage en direct selon la recherche
        final filteredPlaylists = playlists.where((p) {
          final query = _textController.text.toLowerCase();
          return p.name.toLowerCase().contains(query);
        }).toList();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => _handleCreateNewPlaylist(context),
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                  border: Border.all(color: Theme.of(context).primaryColor),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(JwIcons.plus, color: Theme.of(context).primaryColor),
                    const SizedBox(width: AppSpacing.s8),
                    Text(
                      i18n().action_create_a_playlist,
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s20),

            // Barre de recherche
            DialogSearchField(
              controller: _textController,
              hintText: i18n().search_hint,
              useHorizontalPadding: false,
            ),

            const SizedBox(height: AppSpacing.s10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filteredPlaylists.length,
                itemBuilder: (context, index) {
                  final playlist = filteredPlaylists[index];
                  const double thumbnailSize = 50.0;

                  return InkWell(
                    onTap: () async {
                      await _addToPlaylist(context, playlist);
                      Navigator.of(context).pop();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        children: [
                          SizedBox(
                            width: thumbnailSize,
                            height: thumbnailSize,
                            child: Builder(
                              builder: (context) {
                                final thumbnailFile = playlist
                                    .getThumbnailFile();

                                if (thumbnailFile == null) {
                                  return Container(color: Colors.grey);
                                }

                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    kRoundedBorderRadius,
                                  ),
                                  child: Image.file(
                                    thumbnailFile,
                                    fit: BoxFit.cover,
                                    errorBuilder: (
                                      context,
                                      error,
                                      stackTrace,
                                    ) => Container(color: Colors.grey),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s12),
                          Expanded(
                            child: Text(
                              playlist.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

Future<void> importPlaylist(BuildContext context) async {
  // Sélection multiple : on importe les fichiers un par un, à la suite.
  final files = await FilePicker.pickFiles(type: FileType.any);
  if (files.isEmpty) return;

  Playlist? lastImported;
  int importedCount = 0;

  for (final picked in files) {
    final String? filePath = picked.path;
    if (filePath == null) continue;

    if (!showInvalidExtensionDialog(
      context,
      filePath: filePath,
      expectedExtensions: ['jwlplaylist'],
    ))
      continue;

    BuildContext? dialogContext;
    try {
      dialogContext = await showJwImport(context, path.basename(filePath));

      final Playlist? playlist = await UserdataDatabase()
          .importPlaylistFromFile(File(filePath));

      if (playlist == null) {
        if (context.mounted) showImportFileError(context, '.jwlplaylist');
      } else {
        lastImported = playlist;
        importedCount++;
      }
    } catch (e, st) {
      AppLogger.logger.e(
        'Erreur lors de l’importation de la liste de lecture',
        error: e,
        stackTrace: st,
      );
    } finally {
      // Toujours fermer le dialogue, même en cas d'erreur : sinon il bloque les imports suivants.
      if (dialogContext != null && dialogContext.mounted) {
        Navigator.of(dialogContext).pop();
      }
    }
  }

  if (lastImported != null) {
    GlobalKeyService.personalKey.currentState?.refreshPlaylist();
    GlobalKeyService.personalKey.currentState?.openPlaylist(lastImported);

    if (context.mounted) {
      showBottomMessage(
        importedCount > 1
            ? '$importedCount listes de lecture importées.'
            : 'Import de la liste de lecture réussi.',
      );
    }
  }
}
