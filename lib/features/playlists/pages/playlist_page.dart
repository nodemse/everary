import 'package:desktop_drop/desktop_drop.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:everary/app/services/system/global_key_service.dart';
//import 'package:everary/features/personal/pages/playlist_player.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/features/playlists/pages/playlist_player_page.dart';
import 'package:everary/features/playlists/widgets/rectangle_playlist_item_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/tag_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class PlaylistPage extends StatefulWidget {
  final Playlist playlist;

  const PlaylistPage({super.key, required this.playlist});

  @override
  _PlaylistPageState createState() => _PlaylistPageState();

  /// Recharge la page de cette playlist si elle est actuellement ouverte
  /// (ex. après un ajout depuis showAddItemToPlaylistDialog).
  static Future<void> refreshIfOpen(int playlistId) async {
    for (final state in List<_PlaylistPageState>.from(_PlaylistPageState._openStates)) {
      if (state._playlist.id == playlistId) {
        await state.playlistItemByPlaylist();
      }
    }
  }
}

class _PlaylistPageState extends State<PlaylistPage> {
  /// Pages de playlist actuellement affichées (pour pouvoir les rafraîchir de l'extérieur).
  static final Set<_PlaylistPageState> _openStates = {};

  late Playlist _playlist;
  List<PlaylistItem> _filteredPlaylistItem = [];
  Map<int, Media?> _mediaByItemId = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _playlist = widget.playlist;
    _openStates.add(this);
    playlistItemByPlaylist();
  }

  @override
  void dispose() {
    _openStates.remove(this);
    super.dispose();
  }

  Future<void> playlistItemByPlaylist() async {
    // Assurez-vous que cette fonction utilise ORDER BY Position ASC dans TagMap
    List<PlaylistItem> playlistItem = await UserdataDatabase().getPlaylistItemByPlaylistId(_playlist.id);

    // Un seul chargement pour toute la page : on résout tous les médias en parallèle
    final entries = await Future.wait(
      playlistItem.map((item) async => MapEntry(item.playlistItemId, await _resolveMedia(item))),
    );

    if (!mounted) return;
    setState(() {
      _filteredPlaylistItem = playlistItem;
      _mediaByItemId = Map<int, Media?>.fromEntries(entries);
      _isLoading = false;
    });
  }

  Future<Media?> _resolveMedia(PlaylistItem item) async {
    final location = item.location;
    if (location == null || location.isNull()) return null;

    try {
      return await MediatorDatabase().getMediaItem(
        keySymbol: location.keySymbol,
        track: location.track,
        documentId: location.mepsDocumentId,
        issueTagNumber: location.issueTagNumber,
        mepsLanguage: location.mepsLanguageId,
        isVideo: location.type != 2,
      );
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la résolution du média de la playlist', error: e);
      return null;
    }
  }

  /// Appelé par un élément après une duplication ou une découpe.
  Future<void> _onItemChanged() async {
    await playlistItemByPlaylist();
    GlobalKeyService.personalKey.currentState?.refreshPlaylist();
  }

  void _playAll() async {
    showPlaylistPlayer(_filteredPlaylistItem, context: context);
  }

  void _playRandom() async {
    showPlaylistPlayer(_filteredPlaylistItem, randomMode: true, context: context);
  }

  // ------------------------------------

  // --- LOGIQUE D'IMPORTATION DE FICHIERS (Factorisée) ---
  Future<void> _handleFileImport() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );

    List<String> invalidFiles = [];

    if (files.isNotEmpty) {
      for (var file in files) {
        BuildContext? dialogContext = await showJwImport(context, file.name);
        String? fileExtension = file.path?.split('.').last.toLowerCase();

        if (fileExtension != null && allowedExtensions.contains(fileExtension)) {
          if (file.path != null) {
            await UserdataDatabase().insertIndependentMediaInPlaylist(widget.playlist, file.path!);
          }
        }
        else {
          invalidFiles.add(file.name);
        }

        if (dialogContext != null) {
          Navigator.of(dialogContext).pop();
        }
      }

      if (invalidFiles.isNotEmpty) {
        String message;
        if (invalidFiles.length == 1) {
          message = i18n().message_file_format_error(invalidFiles.first);
        } else {
          message = i18n().message_file_format_error_multiple(invalidFiles.join('\n- '));
        }

        showAppDialog(
            context: context,
            titleText: i18n().message_file_not_supported_title,
            contentText: message,
            buttons: [AppDialogButton(label: i18n().action_close_upper)]
        );
      }

      await playlistItemByPlaylist();
      GlobalKeyService.personalKey.currentState?.refreshPlaylist();
    }
  }
  // --------------------------------------------------------

 @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;
    final double itemSpacing = AppDimensions.itemSpacing();
    final double contentpadding = AppDimensions.getContentPadding();
    final bool isLargeScreen = screenWidth >= 600 || screenHeight <= 550;

    final Color textColor = context.appStyles.appBarSubTitle.color ?? AppColors.black;

    Widget titleAnsSubtitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_playlist.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        const SizedBox(height: AppSpacing.s10),
        Text('${i18n().label_playlist_items(formatNumber(_filteredPlaylistItem.length))} · ${i18n().label_duration(getPlaylistDuration(_filteredPlaylistItem))}'),
      ],
    );

    // --- 1. BOUTONS D'ACTION ---
    Widget actionButtons = isLargeScreen
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildOutlinedButton(JwIcons.play, i18n().action_play_all, _playAll),
              const SizedBox(height: AppSpacing.s12),
              _buildOutlinedButton(JwIcons.arrows_twisted_right, i18n().action_shuffle, _playRandom),
            ],
          )
        : Row(
            children: [
              Expanded(child: _buildOutlinedButton(JwIcons.play, i18n().action_play_all, _playAll)),
              const SizedBox(width: AppSpacing.s12),
              Expanded(child: _buildOutlinedButton(JwIcons.arrows_twisted_right, i18n().action_shuffle, _playRandom)),
            ],
          );

    // --- 2. BOUTON IMPORTER ---
    Widget importButton = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s15),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _handleFileImport,
          borderRadius: BorderRadius.circular(AppRadius.r6),
          child: DottedBorder(
            options: RectDottedBorderOptions(
              strokeWidth: 1.5,
              dashPattern: [5, 3],
              padding: const EdgeInsets.symmetric(vertical: 25),
              color: textColor,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(JwIcons.plus, color: textColor),
                  const SizedBox(width: AppSpacing.s6),
                  Text(i18n().action_import_file, style: TextStyle(color: textColor)),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return DropTarget(
      onDragDone: (details) async {
        List<String> invalidFiles = [];

        for (var file in details.files) {
          BuildContext? dialogContext = await showJwImport(context, file.name);
          String? fileExtension = file.path.split('.').last.toLowerCase();

          if (allowedExtensions.contains(fileExtension)) {
            await UserdataDatabase().insertIndependentMediaInPlaylist(widget.playlist, file.path);
          } else {
            invalidFiles.add(file.name);
          }

          if (dialogContext != null) {
            Navigator.of(dialogContext).pop();
          }
        }

        if (invalidFiles.isNotEmpty) {
          String message;
          if (invalidFiles.length == 1) {
            message = i18n().message_file_format_error(invalidFiles.first);
          } else {
            message = i18n().message_file_format_error_multiple(invalidFiles.join('\n- '));
          }

          showAppDialog(
            context: context,
            titleText: i18n().message_file_not_supported_title,
            contentText: message,
            buttons: [AppDialogButton(label: i18n().action_close_upper)],
          );
        }

        await playlistItemByPlaylist();
        GlobalKeyService.personalKey.currentState?.refreshPlaylist();
      },
      child: AppPage(
        appBar: MainAppBar(
          title: _playlist.name,
          subTitle: '${i18n().label_playlist_items(formatNumber(_filteredPlaylistItem.length))} · ${i18n().label_duration(getPlaylistDuration(_filteredPlaylistItem))}',
          actions: [
            IconTextButton(
              icon: const Icon(JwIcons.pencil),
              text: i18n().action_rename,
              onPressed: (BuildContext context) async {
                Playlist? updatedCategory = await showEditTagDialog(context, _playlist) as Playlist?;
                if (updatedCategory != null) setState(() => _playlist = updatedCategory);
              },
            ),
            IconTextButton(
              icon: const Icon(JwIcons.trash),
              text: i18n().action_delete,
              onPressed: (BuildContext context) async {
                await showDeleteTagDialog(context, _playlist, items: _filteredPlaylistItem).then((value) {
                  if (value != null && value) Navigator.pop(context);
                });
              },
            ),
            IconTextButton(
              icon: const Icon(JwIcons.share),
              text: i18n().action_share,
              onPressed: (BuildContext context) => showSharePlaylist(context, _playlist, items: _filteredPlaylistItem),
            ),
            if(isDesktop()) 
              IconTextButton(
                icon: const Icon(JwIcons.cloud_arrow_up),
                text: i18n().action_export,
                onPressed: (BuildContext context) => showExportPlaylist(context, _playlist, items: _filteredPlaylistItem),
              )
          ],
        ),
        body: Padding(
          padding: EdgeInsets.symmetric(horizontal: contentpadding),
          child: isLargeScreen
              ? Padding(
                  padding: const EdgeInsets.only(top: 25),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: (screenWidth / 3).clamp(0, 600).toDouble(),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              titleAnsSubtitle,
                              const SizedBox(height: AppSpacing.s30),
                              actionButtons,
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: contentpadding),
                      Expanded(
                        child: CustomScrollView(
                          slivers: _buildListSlivers(itemSpacing, textColor, importButton),
                        ),
                      ),
                    ],
                  ),
                )
              : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 25),
                          titleAnsSubtitle,
                          const SizedBox(height: AppSpacing.s30),
                          actionButtons,
                          const SizedBox(height: AppSpacing.s15),
                        ],
                      ),
                    ),
                    ..._buildListSlivers(itemSpacing, textColor, importButton),
                  ],
                ),
        ),
      ),
    );
  }

  /// Liste + bouton d'import :
  /// - le bouton suit directement le dernier élément ;
  /// - s'il y a peu (ou pas) d'éléments, il est poussé en bas de l'écran.
  List<Widget> _buildListSlivers(double itemSpacing, Color textColor, Widget importButton) {
    return [
      if (_isLoading)
        // Un seul indicateur de chargement pour toute la page
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s40),
            child: Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
          ),
        )
      else if (_filteredPlaylistItem.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s40),
            child: Text(
              i18n().message_no_playlist_items,
              style: TextStyle(color: textColor.withValues(alpha: 0.6), fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        )
      else
        _buildReorderableList(itemSpacing),
      SliverFillRemaining(
        hasScrollBody: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s10),
            child: importButton,
          ),
        ),
      ),
    ];
  }

  Widget _buildReorderableList(double itemSpacing) {
    return SliverReorderableList(
      itemCount: _filteredPlaylistItem.length,
      onReorder: (int oldIndex, int newIndex) {
        if (newIndex > oldIndex) newIndex -= 1;
        _onReorderItem(oldIndex, newIndex);
      },
      onReorderStart: (int index) {
        HapticFeedback.mediumImpact();
      },
      proxyDecorator: (child, index, animation) {
        return Opacity(
          opacity: 0.8,
          child: Material(
            elevation: 6,
            color: Theme.of(context).scaffoldBackgroundColor,
            child: child,
          ),
        );
      },
      itemBuilder: (context, index) {
        final item = _filteredPlaylistItem[index];
        final key = ValueKey('playlist_item_${item.playlistItemId}');

        final Widget child = Padding(
          padding: EdgeInsets.only(bottom: itemSpacing),
          child: _KeepAlivePlaylistItemItem(
            item: item,
            items: _filteredPlaylistItem,
            media: _mediaByItemId[item.playlistItemId],
            onDelete: _onDeleteItem,
            onChanged: _onItemChanged,
          ),
        );

        // Bureau : glisser directement. Mobile : appui long.
        return isDesktop()
            ? ReorderableDragStartListener(key: key, index: index, child: child)
            : ReorderableDelayedDragStartListener(key: key, index: index, child: child);
      },
    );
  }

  Future<void> _saveOrderToDatabase() async {
    try {
      // On utilise la même méthode robuste pour le réordonnancement ET après une suppression
      await UserdataDatabase().reorderPlaylistPositions(_playlist, _filteredPlaylistItem);
    } catch (e) {
      AppLogger.logger.e("Erreur lors de la sauvegarde de l'ordre en BDD : $e");
      // Optionnel : Recharger la liste depuis la BDD ici si tu veux forcer un refresh en cas d'échec
      rethrow;
    }
  }

  void _onDeleteItem(PlaylistItem itemToDelete) async {
    final previousList = List<PlaylistItem>.from(_filteredPlaylistItem);

    // 1. Mise à jour optimiste de l'UI
    setState(() {
      _filteredPlaylistItem.remove(itemToDelete);
    });

    try {
      // 2. Sauvegarde de l'ordre mis à jour (sans l'élément supprimé)
      await _saveOrderToDatabase();
      
      // 3. TODO: Ici, tu devrais aussi supprimer définitivement l'itemToDelete 
      // de ta table principale si ce n'est pas déjà fait ailleurs.
    } catch (e) {
      // Rollback de l'UI en cas d'échec
      setState(() {
        _filteredPlaylistItem = previousList;
      });
    }
  }

  void _onReorderItem(int oldIndex, int newIndex) async {
    final previousList = List<PlaylistItem>.from(_filteredPlaylistItem);

    // 1. Mise à jour optimiste de l'UI
    setState(() {
      final item = _filteredPlaylistItem.removeAt(oldIndex);
      _filteredPlaylistItem.insert(newIndex, item);
    });

    try {
      // 2. Sauvegarde du nouvel ordre
      await _saveOrderToDatabase();
    } catch (e) {
      // Rollback de l'UI en cas d'échec
      setState(() {
        _filteredPlaylistItem = previousList;
      });
    }
  }

  Widget _buildOutlinedButton(IconData icon, String label, VoidCallback onPressed) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 23),
      label: Text(label, style: const TextStyle(fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 40),
        padding: const EdgeInsets.all(0),
        fixedSize: const Size.fromHeight(40),
      ),
    );
  }

  String getPlaylistDuration(List<PlaylistItem> filteredPlaylistItem) {
    int totalTicks = 0;

    // 1. Calcul de la durée totale en Ticks
    for (var item in filteredPlaylistItem) {
      totalTicks += item.durationTicks ?? item.baseDurationTicks ?? 0;
    }

    // 2. Conversion en secondes
    final int totalSeconds = totalTicks ~/ 10000000;

    // 3. Conversion en Heures, Minutes, Secondes
    final int seconds = totalSeconds % 60;
    final int totalMinutes = totalSeconds ~/ 60;
    final int minutes = totalMinutes % 60;
    final int hours = totalMinutes ~/ 60;

    // 4. Formatage en String

    // On applique formatNumber sur les INT d'abord,
    // puis on gère le padding sur le résultat textuel.
    final String secondsStr = formatNumber(seconds).padLeft(2, formatNumber(0));

    if (hours > 0) {
      // Format H:MM:SS
      final String minutesStr = formatNumber(minutes).padLeft(2, formatNumber(0));
      final String hoursStr = formatNumber(hours);

      return '$hoursStr:$minutesStr:$secondsStr';
    } else {
      // Format M:SS
      final String minutesStr = formatNumber(totalMinutes);
      return '$minutesStr:$secondsStr';
    }
  }
}

// =========================================================================
// WIDGET DE MAINTIEN DE L'ÉTAT (KEEP ALIVE) - DÉFINI EN DEHORS DE LA CLASSE PRINCIPALE
// =========================================================================

class _KeepAlivePlaylistItemItem extends StatefulWidget {
  final PlaylistItem item;
  final List<PlaylistItem> items;
  final Function(PlaylistItem) onDelete;
  final Media? media;
  final VoidCallback onChanged;

  const _KeepAlivePlaylistItemItem({
    required this.item,
    required this.items,
    required this.onDelete,
    required this.onChanged,
    this.media,
  });

  @override
  State<_KeepAlivePlaylistItemItem> createState() => _KeepAlivePlaylistItemItemState();
}

class _KeepAlivePlaylistItemItemState extends State<_KeepAlivePlaylistItemItem>
    with AutomaticKeepAliveClientMixin {

  @override
  bool get wantKeepAlive => true; // Indique à Flutter de maintenir l'état

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return RectanglePlaylistItemItem(
      items: widget.items,
      item: widget.item,
      onDelete: widget.onDelete,
      onChanged: widget.onChanged,
      //media: widget.media,
    );
  }
}
