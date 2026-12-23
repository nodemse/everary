import 'package:everary/features/study/collections_page.dart';
import 'dart:async';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/data/models/media/video.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

class FullscreenAudioPage extends StatefulWidget {
  const FullscreenAudioPage({super.key});

  @override
  _FullscreenAudioPageState createState() => _FullscreenAudioPageState();
}

class _FullscreenAudioPageState extends State<FullscreenAudioPage> {
  final MediaPlayer mediaPlayer = MediaPlayer();

  // État structurel synchronisé sur le changement de piste
  String _currentTitle = "";
  String _currentAlbum = "";
  m.Media? _currentMedia;
  bool? _currentIsStream;
  ImageCachedWidget? _currentImageWidget;
  Color _dominantColor = AppColors.black;

  late bool _isPlaying;
  late Duration _currentPosition;
  late Duration _currentDuration;

  late final StreamSubscription<Playlist?> _playlistSub;

  @override
  void initState() {
    super.initState();

    final currentState = mediaPlayer.player.state;
    _isPlaying = currentState.playing;
    _currentPosition = currentState.position;
    _currentDuration = currentState.duration;

    // 1. Force la mise à jour immédiate si une playlist est déjà active au montage
    final currentPlaylist = mediaPlayer.player.state.playlist;
    if (currentPlaylist.medias.isNotEmpty && currentPlaylist.index >= 0) {
      _handlePlaylistChange(currentPlaylist);
    }

    // 2. Écoute légère pour les CHANGEMENTS de piste futurs
    _playlistSub = mediaPlayer.playlistStream.listen((playlist) {
      if (playlist != null) {
        _handlePlaylistChange(playlist);
      }
    });

    _updateBackgroundColor();
  }

  // 3. Extraction et unification de la logique de changement de piste
  Future<void> _handlePlaylistChange(Playlist playlist) async {
    if (playlist.index >= 0 && playlist.index < playlist.medias.length) {
      final currentMediaKitMedia = playlist.medias[playlist.index];
      final extras = currentMediaKitMedia.extras;

      if (extras != null) {
        m.Media? media = await MediatorDatabase().getMediaItem(
          keySymbol: extras['keySymbol'],
          track: extras['track'],
          documentId: extras['documentId'],
          issueTagNumber: extras['issueTagNumber'],
          mepsLanguage: extras['mepsLanguage'],
        );

        if (!mounted) return;

        // Met temporairement à jour le media pour que _resolveArtworkUrl puisse y accéder
        setState(() {
          _currentMedia = media;
        });

        // 🛠️ Récupération de l'URL finale selon ta règle (imagePath vs squareFullSizeImageUrl)
        final resolvedImageUrl = _resolveArtworkUrl(extras);

        setState(() {
          _currentTitle = extras['title'] ?? "";
          _currentAlbum = extras['album'] ?? "";
          _currentImageWidget = ImageCachedWidget(
            imageUrl: resolvedImageUrl ?? "",
            icon: JwIcons.headphones__simple,
            width: 60,
            height: 60,
          );
          _currentIsStream = extras['stream'];
        });

        _updateBackgroundColor();
      }
    }
  }

  String? _resolveArtworkUrl(Map<String, dynamic>? extras) {
    if (_currentMedia != null) {
      // 1. Utilise le chemin local s'il existe et n'est pas vide
      final localPath = _currentMedia!.imagePath; 
      if (localPath != null) {
        return localPath;
      }

      // 2. Sinon, utilise squareFullSizeImageUrl directement
      if (_currentMedia!.images != null) {
        final squareImage = _currentMedia!.images!.squareFullSizeImageUrl;
        if (squareImage != null && squareImage.trim().isNotEmpty) {
          return squareImage;
        }
      }
    }

    // 3. Fallback par défaut via les extras de MediaKit
    return extras?['artworkUri'];
  }

  @override
  void dispose() {
    _playlistSub.cancel();
    super.dispose();
  }

  Future<void> _updateBackgroundColor() async {
    if (_currentImageWidget == null || _currentImageWidget!.imageUrl == null) return;
    
    try {
      Color palette;

      if (_currentImageWidget!.imageUrl!.startsWith('https')) {
        // Télécharger l’image temporairement
        final response = await NetworkAssetBundle(Uri.parse(_currentImageWidget!.imageUrl!)).load("");
        final Uint8List bytes = response.buffer.asUint8List();
        final cacheDir = PathService().tempDirectory.path;
        final tempFile = File('$cacheDir/temp_img.jpg');
        await tempFile.writeAsBytes(bytes);
        palette = await getDominantColorFromFile(tempFile);
      } 
      else if (_currentImageWidget!.imageUrl!.startsWith('file')) {
        final file = File.fromUri(Uri.parse(_currentImageWidget!.imageUrl!));
        palette = await getDominantColorFromFile(file);
      } else {
        palette = AppColors.grey5B5B5B;
      }

      if (!mounted) return;
      setState(() {
        _dominantColor = palette;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _dominantColor = AppColors.greyD8D8D8;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlist = mediaPlayer.player.state.playlist;
    bool hasNext = playlist.index < playlist.medias.length - 1;

    return AppPage(
      isWebview: true,
      // Pas de bandes grises sous les barres système : la couleur dominante de la pochette passe dessous.
      reserveSystemBars: false,
      backgroundColor: _dominantColor,
      body: Container(
        padding: EdgeInsets.only(top: AppDimensions.getTopPadding()),
        decoration: BoxDecoration(
          color: _dominantColor,
        ),
        child: Column(
          children: [
            // Partie avec padding (Infos et Image de couverture)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppBar(
                      backgroundColor: Colors.transparent,
                      titleSpacing: 0.0,
                      elevation: 0,
                      leading: IconButton(
                        icon: const Icon(JwIcons.chevron_down, color: AppColors.white),
                        onPressed: () {
                          GlobalKeyService.mainPageKey.currentState?.handleBack(context);
                        },
                      ),
                      actions: [
                        if (_currentMedia != null)
                          PopupMenuButton(
                            useRootNavigator: true,
                            icon: const Icon(JwIcons.three_dots_horizontal, color: AppColors.white),
                            itemBuilder: (context) {
                              final List<PopupMenuEntry> items = [];
                              
                              if (_currentMedia is Audio) {
                                items.addAll([
                                  getMediaShareItem(context, _currentMedia as Audio),
                                  if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, _currentMedia as Audio),
                                  getMediaAddPlaylistItem(context, _currentMedia as Audio),
                                  getAudioLanguagesItem(context, _currentMedia as Audio),
                                  getMediaFavoriteItem(_currentMedia as Audio),
                                  getMediaCollectionItem(_currentMedia as Audio),
                                ]);
                                if (_currentMedia!.isDownloadedNotifier.value && !_currentMedia!.isDownloadingNotifier.value) {
                                  items.add(getAudioDownloadItem(context, _currentMedia as Audio));
                                }
                                items.addAll([
                                  getAudioLyricsItem(context, _currentMedia as Audio),
                                  getCopyLyricsItem(_currentMedia as Audio)
                                ]);
                              } else if (_currentMedia is Video) {
                                items.addAll([
                                  getMediaShareItem(context, _currentMedia as Video),
                                  if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, _currentMedia as Video),
                                  getMediaAddPlaylistItem(context, _currentMedia as Video),
                                ]);
                              }
                              return items;
                            },
                          ),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            // Image beaucoup plus grande et bien proportionnée (occupe jusqu'à 70% de la hauteur disponible)
                            final double computedSize = (constraints.maxHeight * 0.70).clamp(300.0, 520.0);

                            return ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.r16),
                              child: SizedBox(
                                width: computedSize,
                                height: computedSize,
                                child: _currentImageWidget != null
                                    ? ImageCachedWidget(
                                        imageUrl: _currentImageWidget!.imageUrl!,
                                        icon: JwIcons.headphones__simple,
                                        width: computedSize,
                                        height: computedSize,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        if (_currentIsStream ?? false) ...[
                          const Icon(JwIcons.stream, size: 18, color: AppColors.white),
                          const SizedBox(width: AppSpacing.s6),
                        ],
                        Expanded(
                          child: Text(
                            _currentTitle,
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _currentAlbum,
                      style: const TextStyle(color: AppColors.greyC0C0C0, fontSize: 16),
                    ),
                    const SizedBox(height: AppSpacing.s5),
                  ],
                ),
              ),
            ),

            // Partie du slider sans padding, synchronisée via StreamBuilder
            StreamBuilder<Duration>(
              stream: mediaPlayer.player.stream.position,
              initialData: _currentPosition,
              builder: (context, snapshot) {
                final position = snapshot.data ?? Duration.zero;
                final duration = mediaPlayer.player.state.duration;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                  child: Column(
                    children: [
                      SliderTheme(
                        data: const SliderThemeData(
                          trackHeight: 2.0,
                          thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6.0),
                          overlayShape: RoundSliderOverlayShape(overlayRadius: 16.0),
                        ),
                        child: Slider(
                          value: duration.inSeconds.toDouble() == 0 ? 0 : position.inSeconds.toDouble(),
                          max: duration.inSeconds.toDouble(),
                          inactiveColor: AppColors.grey8E8E8E,
                          activeColor: Theme.of(context).primaryColor,
                          onChanged: (value) {
                            mediaPlayer.seek(Duration(seconds: value.toInt()));
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              formatDuration(position.inSeconds.toDouble()),
                              style: const TextStyle(color: AppColors.white),
                            ),
                            Text(
                              formatDuration(duration.inSeconds.toDouble()),
                              style: const TextStyle(color: AppColors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
            ),

            // Contrôles audio principaux
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20, vertical: AppSpacing.s10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(JwIcons.triangle_to_bar_left, color: AppColors.white, size: 40),
                    onPressed: () {
                      if (mediaPlayer.player.state.position.inSeconds == 0) {
                        mediaPlayer.previous();
                      } else {
                        mediaPlayer.seek(Duration.zero);
                      }
                    },
                  ),
                  const SizedBox(width: AppSpacing.s20),
                  
                  // StreamBuilder Dédié uniquement au bouton de lecture Play/Pause
                  StreamBuilder<bool>(
                    stream: mediaPlayer.player.stream.playing,
                    initialData: _isPlaying,
                    builder: (context, snapshot) {
                      final isPlaying = snapshot.data ?? false;

                      return IconButton(
                        icon: Icon(
                          isPlaying ? JwIcons.pause_circle__fill : JwIcons.play_circle__fill,
                          color: AppColors.white,
                          size: 80,
                        ),
                        onPressed: () {
                          if (isPlaying) {
                            mediaPlayer.pause();
                          } else {
                            mediaPlayer.play();
                          }
                        },
                      );
                    }
                  ),
                  
                  const SizedBox(width: AppSpacing.s20),
                  IconButton(
                    icon: Icon(
                      JwIcons.triangle_to_bar_right, 
                      color: hasNext ? AppColors.white : AppColors.grey8E8E8E,
                      size: 40
                    ),
                    onPressed: hasNext ? () => mediaPlayer.next() : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}
