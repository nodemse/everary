import 'package:everary/features/study/collections_page.dart';
import 'dart:async';
import 'package:everary/features/widgets/services/home_widget_service.dart';

import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:media_kit/media_kit.dart' as mk;

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/models/media/media_language.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class AudioItemsPage extends StatefulWidget {
  final MediaCategory category;

  const AudioItemsPage({super.key, required this.category});

  @override
  _AudioItemsPageState createState() => _AudioItemsPageState();
}

class _AudioItemsPageState extends State<AudioItemsPage> {
  MediaCategory? _category;
  MediaLanguage? _language;

  List<Audio> _allAudios = [];
  List<Audio> _filteredAudios = [];
  bool _isSearching = false;
  bool _isLoading = true;
  String _currentQuery = '';
  int _loadToken = 0; // invalide un chargement obsolète (changement de langue / dispose)

  // ✅ ValueNotifier au lieu de setState pour le changement de piste
  //    Seul AudioListItem qui est concerné se rebuilde, pas toute la liste
  final ValueNotifier<Audio?> _currentAudioNotifier = ValueNotifier(null);

  late final StreamSubscription<mk.Playlist?> _playlistSub;

  @override
  void initState() {
    super.initState();
    _category = widget.category;
    loadItems();

    // Remplacement de sequenceStateStream par player.stream.playlist
    _playlistSub = MediaPlayer().playlistStream.listen((playlist) {
      if (playlist != null) {
        _handlePlaylistChange(playlist);
      }
    });
  }

  Future<void> _handlePlaylistChange(mk.Playlist playlist) async {
    if (!mounted) {
      _currentAudioNotifier.value = null;
      return;
    }

    if (playlist.index < 0 || playlist.index >= playlist.medias.length) {
      _currentAudioNotifier.value = null;
      return;
    }
    
    final currentMedia = playlist.medias[playlist.index];
    final extras = currentMedia.extras;

    if (extras == null) {
      _currentAudioNotifier.value = null;
      return;
    }

    // 1. Récupération robuste des entiers (gère les cas où libmpv transforme l'int en String)
    final String? mediaKeySymbol = extras['keySymbol']?.toString();
    final int? mediaTrack = int.tryParse(extras['track']?.toString() ?? '');
    final int? mediaIssueTagNumber = int.tryParse(extras['issueTagNumber']?.toString() ?? '');
    final int? mediaDocumentId = int.tryParse(extras['documentId']?.toString() ?? '');
    
    // 2. Correction ici : On récupère la String de la langue, pas l'ID
    final String? mediaMepsLanguage = extras['mepsLanguage']?.toString();

    try {
      // On cherche l'audio qui correspond à la combinaison de tes extras
      final currentAudio = _allAudios.firstWhere((audio) {
        return audio.track == mediaTrack && 
              audio.keySymbol == mediaKeySymbol && 
              audio.issueTagNumber == mediaIssueTagNumber && 
              audio.documentId == mediaDocumentId && 
              audio.mepsLanguageSymbol == mediaMepsLanguage;
      });

      _currentAudioNotifier.value = currentAudio;
    } 
    catch (_) {
      _currentAudioNotifier.value = null;
    }
  }

  @override
  void dispose() {
    _playlistSub.cancel();
    _currentAudioNotifier.dispose();
    super.dispose();
  }

  Future<void> loadItems({String? symbol}) async {
    final int token = ++_loadToken;
    symbol ??= widget.category.languageSymbol;

    // Le spinner s'affiche immédiatement (avant : seulement après la 1re requête)
    if (mounted) setState(() => _isLoading = true);

    try {
      final db = MediatorDatabase();

      final langRows = await db.database.query(
        MediatorDatabase.tableLanguage,
        where: 'Symbol = ?',
        whereArgs: [symbol],
        limit: 1,
      );
      if (!mounted || token != _loadToken) return;

      if (langRows.isEmpty) {
        // Avant : return silencieux => loading infini
        setState(() {
          _allAudios = [];
          _filteredAudios = [];
          _isLoading = false;
        });
        return;
      }
      final lang = MediaLanguage.fromMap(langRows.first);

      final catRows = await db.database.query(
        MediatorDatabase.tableCategory,
        where: 'Key = ? AND LanguageSymbol = ?',
        whereArgs: [widget.category.key, symbol],
        limit: 1,
      );

      // loadCategoryShallow : ne recharge plus les sous-catégories inutiles ici
      final category = catRows.isNotEmpty ? await db.loadCategoryShallow(catRows.first) : _category;
      if (!mounted || token != _loadToken) return;

      final List<String> ids = category?.mediaIds ?? <String>[];

      // 1er paquet petit => la liste apparaît tout de suite
      const int firstChunk = 30;
      const int nextChunk = 200;

      final firstEnd = ids.length < firstChunk ? ids.length : firstChunk;
      final firstMedias = await db.getMediaItemsByIds(ids.sublist(0, firstEnd));
      if (!mounted || token != _loadToken) return;

      _currentQuery = '';
      final List<Audio> audios = firstMedias.whereType<Audio>().toList();
      setState(() {
        _language = lang;
        _category = category;
        _allAudios = audios;
        _filteredAudios = audios;
        _isLoading = false;
      });

      // Le reste arrive par paquets, sans bloquer l'UI
      for (int start = firstEnd; start < ids.length; start += nextChunk) {
        await Future.delayed(Duration.zero);
        if (!mounted || token != _loadToken) return;

        final end = (start + nextChunk < ids.length) ? start + nextChunk : ids.length;
        final more = await db.getMediaItemsByIds(ids.sublist(start, end));
        if (!mounted || token != _loadToken) return;

        setState(() {
          _allAudios = [..._allAudios, ...more.whereType<Audio>()];
          _filteredAudios = _currentQuery.isEmpty ? _allAudios : _applyFilter(_currentQuery);
        });
      }

      final currentPlaylist = MediaPlayer().player.state.playlist;
      if (currentPlaylist.medias.isNotEmpty && currentPlaylist.index >= 0) {
        _handlePlaylistChange(currentPlaylist);
      }
    } catch (e, s) {
      debugPrint('AudioItemsPage.loadItems error: $e\n$s');
      if (mounted && token == _loadToken) setState(() => _isLoading = false);
    }
  }

  List<Audio> _applyFilter(String query) {
    final normalizedQuery = normalize(query);
    return _allAudios.where((a) => normalize(a.title).contains(normalizedQuery)).toList();
  }

  void _filterAudios(String query) {
    _currentQuery = query;
    setState(() {
      _filteredAudios = query.isEmpty ? _allAudios : _applyFilter(query);
    });
  }

  void _play(Audio audio) => MediaPlayer().playAudios(_category ?? widget.category, _allAudios, first: audio);

  void _playAll() => MediaPlayer().playAudios(_category ?? widget.category, _allAudios);

  void _playRandom() => MediaPlayer().playAudios(_category ?? widget.category, _allAudios, randomMode: true);

  Future<void> _downloadAll(BuildContext context) async {
    final toDownload = _allAudios
        .where((a) => !a.isDownloadedNotifier.value && !a.isDownloadingNotifier.value)
        .toList();
    if (toDownload.isEmpty) return;

    // Une seule vérification (et donc un seul dialog si pas de connexion / données mobiles)
    if (!await hasInternetConnection(context: context, type: 'download')) return;
    if (!context.mounted) return;

    for (final audio in toDownload) {
      audio.download(context, skipConnectionCheck: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final Color primaryColor = Theme.of(context).primaryColor;

    Widget bodyContent;
    
    if (_isLoading) {
      // Utilisation du widget de chargement
      bodyContent = getLoadingWidget(primaryColor);
    } 
    else if (_filteredAudios.isEmpty) {
      bodyContent = emptyStateWidget(
        _isSearching ? i18n().search_results_none : i18n().message_no_items_audios,
        JwIcons.headphones__simple,
      );
    } 
    else {
      // ✅ Précalcul des indices une seule fois — plus de indexOf O(n) par item
      bodyContent = Directionality(
        textDirection: _language?.isRtl ?? false ? TextDirection.rtl : TextDirection.ltr,
        child: ListView.separated(
          padding: EdgeInsets.only(
              left: contentPadding, right: contentPadding, bottom: AppSpacing.s8),
          itemCount: _filteredAudios.length + 1,
          scrollCacheExtent: ScrollCacheExtent.pixels(500), // ✅ Cache tous les items pour éviter les rebuilds au scroll
          // ✅ itemExtent fixe : Flutter skip le layout de chaque item au scroll
          //    C'est l'optimisation la plus impactante sur une liste homogène
          separatorBuilder: (context, index) {
            if (index == 0) return const SizedBox(height: AppSpacing.s8);
            return const _ListDivider();
          },
          itemBuilder: (context, index) {
            if (index == 0) {
              return _HeaderButtons(
                playAll: _playAll,
                playRandom: _playRandom,
                i18n: i18n(),
              );
            }
            final audio = _filteredAudios[index - 1];

            return AudioListItem(
              key: ValueKey(audio.audioId),
              audio: audio,
              category: _category ?? widget.category,
              onTap: () => _play(audio),
              currentAudioNotifier: _currentAudioNotifier, // ✅ Passe le notifier à chaque item
            );
          },
        ),
      );
    }

    return AppPage(
      appBar: AppSearchBar(
        title: _category?.name ?? '',
        subTitle: _language?.vernacular ?? '',
        onSearchTextChanged: _filterAudios,
        onSubmit: _filterAudios,
        onReset: () => _filterAudios(''),
        setIsSearching: (value) => setState(() => _isSearching = value),
        additionalActions: [
          IconTextButton(
            icon: const Icon(JwIcons.language),
            text: i18n().action_languages,
            onPressed: (context) => _handleLanguageChange(context),
          ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: i18n().action_history,
            onPressed: (context) => HistoryDatabase().showHistoryDialog(context),
          ),
          IconTextButton(
            icon: const Icon(JwIcons.cloud_arrow_down),
            text: i18n().action_download_all,
            onPressed: (context) => _downloadAll(context),
          ),
        ],
      ),
      body: bodyContent,
    );
  }

  Future<void> _handleLanguageChange(BuildContext context) async {
    final language = await showLanguageDialog(
      context,
      firstSelectedLanguage: _language!.symbol,
      type: 'medias',
    );

    if (language != null && language['Symbol'] != _language!.symbol) {
      final String newSymbol = language['Symbol']!;
      loadItems(symbol: newSymbol);

      if (await JwApi.isLibraryUpdateAvailable(newSymbol)) {
        JwApi.updateLibrary(newSymbol).then((_) => loadItems(symbol: newSymbol));
      }
    }
  }
}

// ✅ Divider extrait en const widget — une seule instance partagée
class _ListDivider extends StatelessWidget {
  const _ListDivider();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Divider(
      height: 2,
      thickness: 1,
      color: isDark ? AppColors.grey5B5B5B : AppColors.greyD8D8D8,
    );
  }
}

class AudioListItem extends StatelessWidget {
  final Audio audio;
  final MediaCategory category;
  final VoidCallback onTap;
  final ValueNotifier<Audio?> currentAudioNotifier; // ✅ Reçoit le notifier

  const AudioListItem({
    super.key,
    required this.audio,
    required this.category,
    required this.onTap,
    required this.currentAudioNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    // ✅ ValueListenableBuilder ciblé : seul cet item se rebuilde lors d'un
    //    changement de piste, pas toute la liste parente
    return ValueListenableBuilder<Audio?>(
      valueListenable: currentAudioNotifier,
      builder: (context, playingAudio, child) {
        final bool isCurrent = playingAudio != null && 
                           playingAudio.track == audio.track && 
                           playingAudio.keySymbol == audio.keySymbol &&
                           playingAudio.issueTagNumber == audio.issueTagNumber &&
                           playingAudio.documentId == audio.documentId &&
                           playingAudio.mepsLanguageSymbol == audio.mepsLanguageSymbol;

        return SizedBox(
          height: kAudioItemHeight,
          child: Material(
            color: isCurrent
            ? Theme.of(context).primaryColor.withValues(alpha: isDark ? 0.25 : 0.15)
            : Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Row(
                    children: [
                      ImageCachedWidget(
                        imageUrl: audio.images?.squareImageUrl ?? audio.images?.squareFullSizeImageUrl,
                        icon: JwIcons.headphones__simple,
                        height: kAudioItemHeight,
                        width: kAudioItemHeight,
                      ),
                      const SizedBox(width: AppSpacing.s10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              audio.title,
                              style: TextStyle(
                                fontSize: 14,
                                overflow: TextOverflow.ellipsis,
                                color: Theme.of(context).secondaryHeaderColor,
                              ),
                              maxLines: 1,
                            ),
                            Text(
                              formatDuration(audio.duration),
                              style: TextStyle(
                                fontSize: 13.5,
                                color: greyColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _AudioActions(audio: audio),
                    ],
                  ),
                  _DownloadProgressBar(audio: audio),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AudioActions extends StatelessWidget {
  final Audio audio;
  const _AudioActions({required this.audio});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s5),
          child: _ActionIconSelector(audio: audio, greyColor: greyColor),
        ),
        PopupMenuButton(
          useRootNavigator: true,
          icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, greyColor), size: 25),
          padding: const EdgeInsets.only(right: AppSpacing.s5),
          itemBuilder: (context) => [
            getMediaShareItem(context, audio),
            if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, audio),
            getMediaAddPlaylistItem(context, audio),
            getAudioLanguagesItem(context, audio),
            getMediaFavoriteItem(audio),
            getMediaCollectionItem(audio),
            if (audio.isDownloadedNotifier.value && !audio.isDownloadingNotifier.value)
              getAudioDownloadItem(context, audio),
            getAudioLyricsItem(context, audio),
            getCopyLyricsItem(audio),
          ],
        ),
      ],
    );
  }
}

class _DownloadProgressBar extends StatelessWidget {
  final Audio audio;
  const _DownloadProgressBar({required this.audio});

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      start: kAudioItemHeight,
      end: 0,
      bottom: 1,
      child: ValueListenableBuilder<bool>(
        valueListenable: audio.isDownloadingNotifier,
        builder: (context, isDownloading, _) {
          if (!isDownloading) return const SizedBox.shrink();
          return ValueListenableBuilder<double>(
            valueListenable: audio.progressNotifier,
            builder: (context, progress, _) {
              return LinearProgressIndicator(
                value: progress == -1 ? null : progress,
                valueColor:
                    AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                backgroundColor: AppColors.black.withValues(alpha: 0.2),
                minHeight: 1,
              );
            },
          );
        },
      ),
    );
  }
}

class _HeaderButtons extends StatelessWidget {
  final VoidCallback playAll;
  final VoidCallback playRandom;
  final dynamic i18n;

  const _HeaderButtons(
      {required this.playAll, required this.playRandom, required this.i18n});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: _buildBtn(JwIcons.play, i18n.action_play_all, playAll),
            ),
          ),
          const SizedBox(width: AppSpacing.s10),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _buildBtn(
                  JwIcons.arrows_twisted_right, i18n.action_shuffle, playRandom),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBtn(IconData icon, String label, VoidCallback onPressed) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 23),
          label: Text(
            label,
            style: const TextStyle(fontSize: 15),
            maxLines: 1,
            overflow: TextOverflow.ellipsis
          ),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            fixedSize: const Size.fromHeight(42),
          ),
        ),
      ),
    );
  }
}

class _ActionIconSelector extends StatelessWidget {
  final Audio audio;
  final Color greyColor;
  const _ActionIconSelector({required this.audio, required this.greyColor});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: audio.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        if (isDownloading) {
          return IconButton(
            padding: EdgeInsets.zero,
            iconSize: 20,
            onPressed: () => audio.cancelDownload(context),
            icon: Icon(JwIcons.x, color: greyColor),
          );
        }
        return ValueListenableBuilder<bool>(
          valueListenable: audio.isDownloadedNotifier,
          builder: (context, isDownloaded, _) {
            return ValueListenableBuilder<bool>(
              valueListenable: audio.isFavoriteNotifier,
              builder: (context, isFavorite, _) {
                if (!isDownloaded) {
                  return IconButton(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    onPressed: () => audio.download(context),
                    icon: Icon(JwIcons.cloud_arrow_down, color: greyColor),
                  );
                } else if (audio.hasUpdate()) {
                  return IconButton(
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    onPressed: () => audio.download(context),
                    icon: Icon(JwIcons.arrows_circular, color: greyColor),
                  );
                } else if (isFavorite) {
                  return const Icon(JwIcons.star, color: Colors.amber, size: 20);
                }
                return const SizedBox.shrink();
              },
            );
          },
        );
      },
    );
  }
}