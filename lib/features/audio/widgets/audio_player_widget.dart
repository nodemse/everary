import 'package:everary/shared/widgets/skip_icon.dart';
import 'package:everary/features/settings/personalization.dart';
import 'dart:async';
import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/data/models/media/video.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/audio/pages/fullscreen_audio_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class MediaPlayerWidget extends StatefulWidget {
  const MediaPlayerWidget({super.key});

  @override
  _MediaPlayerWidgetState createState() => _MediaPlayerWidgetState();
}

class _MediaPlayerWidgetState extends State<MediaPlayerWidget> {
  final MediaPlayer mediaPlayer = MediaPlayer();

  // Représente l'état structurel (qui ne change qu'au changement de piste)
  String _currentTitle = "";
  m.Media? _currentMedia;
  bool? _currentIsStream;
  ImageCachedWidget? _currentImageWidget;

  static const double _kMenuGap = 8;

  /// Position d'un menu placé juste au-dessus du lecteur audio, collé à droite
  /// (même principe que le lecteur vidéo : le bord gauche est poussé au-delà de
  /// l'écran, Flutter recale alors le menu contre le bord droit).
  /// Le premier paramètre est conservé pour compatibilité (le lecteur sert d'ancre).
  RelativeRect _menuPositionAboveButton(BuildContext _, int itemCount) {
    final RenderBox player = context.findRenderObject() as RenderBox;
    final RenderBox overlay = Navigator.of(context, rootNavigator: true).overlay!.context.findRenderObject() as RenderBox;

    final Offset topLeft = player.localToGlobal(Offset.zero, ancestor: overlay);
    final Size screen = overlay.size;

    // Hauteur d'un item (cf. AppPopupMenuItem) + padding vertical du menu
    final double itemHeight = isDesktop() ? 32.0 : kMinInteractiveDimension;
    final double estimatedMenuHeight = itemCount * itemHeight + 8.0;
    final double top = (topLeft.dy - estimatedMenuHeight - _kMenuGap).clamp(0.0, screen.height);

    return RelativeRect.fromLTRB(screen.width, top, 0.0, screen.height - top);
  }

  static const double kImageHeight = 42;
  late final StreamSubscription<Playlist?> _playlistSub;
  late final StreamSubscription<Duration> _autoCloseSub;

  @override
  void initState() {
    super.initState();

    // Restauration immédiate des paramètres mémorisés
    mediaPlayer.player.setRate(mediaPlayer.playbackSpeed);
    mediaPlayer.setPitchBySemitone(mediaPlayer.pitchSemitones);
    mediaPlayer.player.setVolume(mediaPlayer.audioVolume);
    mediaPlayer.player.setPlaylistMode(mediaPlayer.currentLoopMode);

    // 1. Force la mise à jour immédiate si une playlist est déjà active au montage
    final currentPlaylist = mediaPlayer.player.state.playlist;
    if (currentPlaylist.medias.isNotEmpty && currentPlaylist.index >= 0) {
      _handlePlaylistChange(currentPlaylist);
    }
    // 2. Écoute légère pour les CHANGEMENTS de piste futurs
    _playlistSub = mediaPlayer.playlistStream.listen((playlist) {
      if(playlist == null) return;
      _handlePlaylistChange(playlist);
    });

    // Gestion de la fermeture automatique en fin de lecture
    _autoCloseSub = mediaPlayer.player.stream.position.listen((position) {
      final playlist = mediaPlayer.player.state.playlist;
      final duration = mediaPlayer.player.state.duration;
      bool hasNext = playlist.index < playlist.medias.length - 1;
      
      if (position != Duration.zero && position.inSeconds == duration.inSeconds && !hasNext) {
        mediaPlayer.close();
      }
    });
  }

  // Extraction et sécurisation de la méthode
  Future<void> _handlePlaylistChange(Playlist playlist) async {
    // SÉCURITÉ : Au premier lancement, l'index peut être de -1 pendant quelques millisecondes
    int currentIndex = playlist.index;
    if (currentIndex < 0 || playlist.medias.isEmpty) {
      return;
    }

    if (currentIndex < playlist.medias.length) {
      final currentMediaKitMedia = playlist.medias[currentIndex];
      final extras = currentMediaKitMedia.extras;

      if (extras != null) {
        // Lecture vocale : il n'y a pas de média au catalogue
        m.Media? media = extras['tts'] == true ? null : await MediatorDatabase().getMediaItem(
          keySymbol: extras['keySymbol'], 
          track: extras['track'],
          documentId: extras['documentId'],
          issueTagNumber: extras['issueTagNumber'],
          mepsLanguage: extras['mepsLanguage'],
        );

        if (!mounted) return;

        setState(() {
          _currentTitle = extras['title'] ?? "";
          _currentImageWidget = ImageCachedWidget(
            imageUrl: extras['artworkUri'] ?? "",
            icon: JwIcons.headphones__simple,
            width: kImageHeight,
            height: kImageHeight,
          );
          _currentMedia = media;
          _currentIsStream = extras['stream'];
        });
      }
    }
  }

  @override
  void dispose() {
    _playlistSub.cancel();
    _autoCloseSub.cancel();
    super.dispose();
  }

  AppPopupMenuItem<double> _speedItem(double speed) {
    return AppPopupMenuItem<double>(
      value: speed,
      child: menuRow(JwIcons.play, Text(
        speed == 1.0 ? i18n().label_playback_speed_normal(1.0) : '${speed.toStringAsFixed(1).replaceAll('.', ',')}x',
      )),
    );
  }

  String buildSpeedLabel() {
    final double speed = mediaPlayer.playbackSpeed;
    final speedStr = speed == 1.0 ? i18n().label_playback_speed_normal('${speed.toStringAsFixed(1).replaceAll('.', ',')}x') : '${speed.toStringAsFixed(1).replaceAll('.', ',')}x';
    return i18n().label_playback_speed_colon(speedStr);
  }

  String buildPitchLabel() {
    final int pitch = mediaPlayer.pitchSemitones;
    if (pitch == 0) {
      return 'Pitch · Normal';
    } else if (pitch > 0) {
      return 'Pitch · $pitch demi-ton${pitch > 1 ? 's' : ''} au-dessus';
    } else {
      final absPitch = pitch.abs();
      return 'Pitch · $absPitch demi-ton${absPitch > 1 ? 's' : ''} en dessous';
    }
  }

  @override
  Widget build(BuildContext context) {
    final playlist = mediaPlayer.player.state.playlist;
    bool hasNext = playlist.index < playlist.medias.length - 1;

    // Calcul de l'ancrage en bas à droite de l'écran pour les sous-menus PopupMenu

    return GestureDetector(
      onTap: () {
        showPage(FullscreenAudioPage());
      },
      child: Container(
        height: kAudioWidgetHeight,
        color: EveraryThemes.colorsFor(Theme.of(context).brightness).bar ??
            EveraryThemes.colorsFor(Theme.of(context).brightness).surface ??
            (Theme.of(context).brightness == Brightness.dark ? AppColors.grey333333 : AppColors.greyF1F1F1),
        child: Stack(
          children: [
            // StreamBuilder basé sur le mediaHandler pour une synchronisation absolue du Slider
            StreamBuilder<Duration>(
              stream: mediaPlayer.player.stream.position,
              builder: (context, snapshot) {
                final position = snapshot.data ?? Duration.zero;
                final duration = mediaPlayer.player.state.duration;
                
                return PositionedDirectional(
                  top: -8,
                  start: -5,
                  end: -5,
                  child: SliderTheme(
                    data: const SliderThemeData(
                      trackHeight: 2.0,
                      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6.0),
                      overlayShape: RoundSliderOverlayShape(overlayRadius: 16.0),
                    ),
                    child: Slider(
                      inactiveColor: AppColors.grey8E8E8E,
                      activeColor: Theme.of(context).primaryColor,
                      value: duration.inSeconds.toDouble() == 0 ? 0 : position.inSeconds.toDouble(),
                      max: duration.inSeconds.toDouble(),
                      onChanged: (value) {
                        mediaPlayer.seek(Duration(seconds: value.toInt()));
                      },
                    ),
                  ),
                );
              }
            ),

            PositionedDirectional(
              top: 18,
              start: 10,
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                  child: _currentImageWidget ??
                      ImageCachedWidget(
                          imageUrl: "",
                          icon: JwIcons.headphones__simple,
                          height: kImageHeight,
                          width: kImageHeight
                      )
              ),
            ),

            PositionedDirectional(
              top: 18,
              start: 53,
              end: 10,
              bottom: -15,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const SizedBox(width: AppSpacing.s10),
                            Expanded(
                              child: _currentIsStream ?? true == true
                                  ? Row(
                                children: [
                                  Icon(JwIcons.stream, size: 15),
                                  const SizedBox(width: AppSpacing.s5),
                                  Expanded(
                                    child: Text(
                                      _currentTitle,
                                      style: const TextStyle(
                                        fontSize: 15.0,
                                        height: 1,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              )
                                  : Text(
                                _currentTitle,
                                style: const TextStyle(
                                  fontSize: 15.0,
                                  height: 1,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s10),
                            // StreamBuilder basé sur le mediaHandler pour le texte du timer
                            StreamBuilder<Duration>(
                              stream: mediaPlayer.player.stream.position,
                              builder: (context, snapshot) {
                                final position = snapshot.data ?? Duration.zero;
                                final duration = mediaPlayer.player.state.duration;
                                return Text(
                                  '${formatDuration(position.inSeconds.toDouble())}/${formatDuration(duration.inSeconds.toDouble())}',
                                  style: const TextStyle(
                                    fontSize: 15.0,
                                    height: 1,
                                  ),
                                );
                              }
                            ),
                          ],
                        ),

                        const SizedBox(height: AppSpacing.s4),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                  onPressed: () {
                                    if (mediaPlayer.player.state.position.inSeconds == 0) {
                                      mediaPlayer.previous();
                                    } else {
                                      mediaPlayer.seek(Duration.zero);
                                    }
                                  },
                                  icon: const Icon(JwIcons.triangle_to_bar_left, size: 22),
                                ),

                                // StreamBuilder Dédié uniquement au basculement d'icône Play/Pause
                                StreamBuilder<bool>(
                                  stream: mediaPlayer.player.stream.playing,
                                  initialData: mediaPlayer.player.state.playing,
                                  builder: (context, snapshot) {
                                    final isPlaying = snapshot.data ?? false;
                                    
                                    return IconButton(
                                      visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                      onPressed: () {
                                        if (isPlaying) {
                                          mediaPlayer.pause();
                                        } else {
                                          mediaPlayer.play();
                                        }
                                      },
                                      icon: Icon(
                                        isPlaying ? JwIcons.pause : JwIcons.play,
                                        size: 22,
                                      ),
                                    );
                                  },
                                ),

                                IconButton(
                                  visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                  onPressed: hasNext ? () => mediaPlayer.next() : null,
                                  icon: Icon(
                                    JwIcons.triangle_to_bar_right,
                                    size: 22,
                                    color: hasNext ? null : Colors.grey,
                                  ),
                                ),

                                IconButton(
                                  visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                  onPressed: () {
                                    mediaPlayer.seek(mediaPlayer.player.state.position - Duration(seconds: Personalization.seekBack));
                                  },
                                  icon: SkipIcon(forward: false, size: 22),
                                ),

                                IconButton(
                                  visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                  onPressed: () {
                                    mediaPlayer.seek(mediaPlayer.player.state.position + Duration(seconds: Personalization.seekForward));
                                  },
                                  icon: SkipIcon(forward: true, size: 22),
                                ),

                                // StreamBuilder Dédié uniquement au Volume
                                StreamBuilder<double>(
                                  stream: mediaPlayer.player.stream.volume,
                                  builder: (context, snapshot) {
                                    final volume = snapshot.data ?? 100.0;
                                    return IconButton(
                                      visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                      onPressed: () {
                                        mediaPlayer.setAudioVolume(volume == 0.0 ? 100.0 : 0.0);
                                      },
                                      icon: Icon(volume == 0.0 ? JwIcons.sound_x : JwIcons.sound, size: 22),
                                    );
                                  }
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Builder(
                                  builder: (btnContext) => IconButton(
                                  visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                  icon: const Icon(JwIcons.gear, size: 22),
                                  onPressed: () async {
                                    GlobalKeyService.mainPageKey.currentState!.togglePopMenuOpen(true);
                                    final List<PopupMenuEntry> items = [];

                                    if (_currentMedia != null) {
                                      if(_currentMedia is Audio) {
                                        items.add(getMediaShareItem(context, _currentMedia as Audio));
                                        if (HomeWidgetService().canPin) items.add(getMediaAddToHomeItem(context, _currentMedia as Audio));
                                        items.add(getMediaAddPlaylistItem(context, _currentMedia as Audio));
                                        // Paroles : voir / copier
                                        items.add(getAudioLyricsItem(context, _currentMedia as Audio));
                                        items.add(getCopyLyricsItem(_currentMedia as Audio));
                                      }
                                      else if(_currentMedia is Video) {
                                        items.add(getMediaShareItem(context, _currentMedia as Video));
                                        if (HomeWidgetService().canPin) items.add(getMediaAddToHomeItem(context, _currentMedia as Video));
                                        items.add(getMediaAddPlaylistItem(context, _currentMedia as Video));
                                      }
                                    }

                                    // ---- SOUS MENU VITESSE ----
                                    items.add(
                                      AppPopupMenuItem(
                                        onTap: () async {
                                          final value = await showMenu<double>(
                                            context: context,
                                            popUpAnimationStyle: AnimationStyle(
                                              curve: Curves.fastLinearToSlowEaseIn,
                                              duration: const Duration(milliseconds: 200),
                                              reverseCurve: Curves.fastLinearToSlowEaseIn,
                                              reverseDuration: const Duration(milliseconds: 200),
                                            ),
                                            position: _menuPositionAboveButton(btnContext, 12),
                                            items: <PopupMenuEntry<double>>[
                                              _speedItem(2.0), _speedItem(1.8), _speedItem(1.6),
                                              _speedItem(1.4), _speedItem(1.2), _speedItem(1.1),
                                              _speedItem(1.0), _speedItem(0.9), _speedItem(0.8),
                                              _speedItem(0.7), _speedItem(0.6), _speedItem(0.5),
                                            ],
                                          );
                                          if (value != null) {
                                            setState(() { mediaPlayer.setPlaybackSpeed(value); });
                                          }
                                        },
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(JwIcons.speedometer),
                                                const SizedBox(width: AppSpacing.s8),
                                                Text(buildSpeedLabel()),
                                              ],
                                            ),
                                            const Icon(JwIcons.chevron_right),
                                          ],
                                        ),
                                      ),
                                    );

                                    // ---- SOUS MENU SHUFFLE ----
                                    items.add(
                                      AppPopupMenuItem(
                                        onTap: () async {
                                          final value = await showMenu<String>(
                                            context: context,
                                            position: _menuPositionAboveButton(btnContext, 2),
                                            popUpAnimationStyle: AnimationStyle(
                                              curve: Curves.fastLinearToSlowEaseIn,
                                              duration: const Duration(milliseconds: 200),
                                              reverseCurve: Curves.fastLinearToSlowEaseIn,
                                              reverseDuration: const Duration(milliseconds: 200),
                                            ),
                                            items: [
                                              AppPopupMenuItem<String>(value: 'off', child: menuRow(JwIcons.x_circle, Text(i18n().label_off))),
                                              AppPopupMenuItem<String>(value: 'on', child: menuRow(JwIcons.check_circle, Text(i18n().label_on))),
                                            ],
                                          );
                                          if (value != null) {
                                            await mediaPlayer.setShuffle(value == 'on');
                                            setState(() {});
                                          }
                                        },
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(JwIcons.arrows_twisted_right),
                                                const SizedBox(width: AppSpacing.s8),
                                                // Utilisation directe du flux synchrone de media_kit
                                                Text('${i18n().action_shuffle} · ${mediaPlayer.player.state.shuffle ? i18n().label_on : i18n().label_off}'),
                                              ],
                                            ),
                                            const Icon(JwIcons.chevron_right),
                                          ],
                                        ),
                                      ),
                                    );

                                    // ---- LOOP ----
                                    items.add(
                                      AppPopupMenuItem(
                                        onTap: () async {
                                          final value = await showMenu<String>(
                                            context: context,
                                            popUpAnimationStyle: AnimationStyle(
                                              curve: Curves.fastLinearToSlowEaseIn,
                                              duration: const Duration(milliseconds: 200),
                                              reverseCurve: Curves.fastLinearToSlowEaseIn,
                                              reverseDuration: const Duration(milliseconds: 200),
                                            ),
                                            position: _menuPositionAboveButton(btnContext, 3),
                                            items: [
                                              AppPopupMenuItem<String>(value: 'none', child: menuRow(JwIcons.x_circle, Text(i18n().label_off))),
                                              AppPopupMenuItem<String>(value: 'all', child: menuRow(JwIcons.arrows_loop, Text(i18n().label_repeat_all_short))),
                                              AppPopupMenuItem<String>(value: 'single', child: menuRow(JwIcons.arrows_loop_1, Text(i18n().label_repeat_one_short))),
                                            ],
                                          );
                                          if (value != null) {
                                            setState(() {
                                              switch (value) {
                                                case 'none': mediaPlayer.setLoopMode(PlaylistMode.none); break;
                                                case 'all': mediaPlayer.setLoopMode(PlaylistMode.loop); break;
                                                case 'single': mediaPlayer.setLoopMode(PlaylistMode.single); break;
                                              }
                                            });
                                          }
                                        },
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(mediaPlayer.currentLoopMode == PlaylistMode.none
                                                    ? JwIcons.arrows_loop_crossed
                                                    : mediaPlayer.currentLoopMode == PlaylistMode.loop
                                                    ? JwIcons.arrows_loop
                                                    : JwIcons.arrows_loop_1),
                                                const SizedBox(width: AppSpacing.s8),
                                                Text('${i18n().label_repeat} · ${mediaPlayer.currentLoopMode == PlaylistMode.none ? i18n().label_off : mediaPlayer.currentLoopMode == PlaylistMode.loop ? i18n().label_repeat_all_short : i18n().label_repeat_one_short}'),
                                              ],
                                            ),
                                            const Icon(JwIcons.chevron_right),
                                          ],
                                        ),
                                      ),
                                    );

                                    // ---- PITCH ----
                                    items.add(
                                      AppPopupMenuItem(
                                        onTap: () async {
                                          final value = await showMenu<String>(
                                            context: context,
                                            popUpAnimationStyle: AnimationStyle(
                                              curve: Curves.fastLinearToSlowEaseIn,
                                              duration: const Duration(milliseconds: 200),
                                              reverseCurve: Curves.fastLinearToSlowEaseIn,
                                              reverseDuration: const Duration(milliseconds: 200),
                                            ),
                                            position: _menuPositionAboveButton(btnContext, 5),
                                            items: [
                                              AppPopupMenuItem<String>(value: 'pitch2', child: menuRow(JwIcons.arrow_up, Text(i18n().pitch_plus_2))),
                                              AppPopupMenuItem<String>(value: 'pitch1', child: menuRow(JwIcons.arrow_up, Text(i18n().pitch_plus_1))),
                                              AppPopupMenuItem<String>(value: 'pitch0', child: menuRow(JwIcons.music, Text(i18n().pitch_normal))),
                                              AppPopupMenuItem<String>(value: 'pitch-1', child: menuRow(JwIcons.arrow_down, Text(i18n().pitch_minus_1))),
                                              AppPopupMenuItem<String>(value: 'pitch-2', child: menuRow(JwIcons.arrow_down, Text(i18n().pitch_minus_2))),
                                            ],
                                          );
                                          if (value != null) {
                                            setState(() {
                                              switch (value) {
                                                case 'pitch2': mediaPlayer.setPitchBySemitone(2); break;
                                                case 'pitch1': mediaPlayer.setPitchBySemitone(1); break;
                                                case 'pitch0': mediaPlayer.setPitchBySemitone(0); break;
                                                case 'pitch-1': mediaPlayer.setPitchBySemitone(-1); break;
                                                case 'pitch-2': mediaPlayer.setPitchBySemitone(-2); break;
                                              }
                                            });
                                          }
                                        },
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(JwIcons.arrows_up_down),
                                                const SizedBox(width: AppSpacing.s8),
                                                Text(buildPitchLabel()),
                                              ],
                                            ),
                                            const Icon(JwIcons.chevron_right),
                                          ],
                                        ),
                                      ),
                                    );

                                    // Menu placé juste au-dessus de la roue dentée
                                    await showMenu(
                                      context: context,
                                      useRootNavigator: true,
                                      constraints: const BoxConstraints(minWidth: 180.0),
                                      position: _menuPositionAboveButton(btnContext, items.length),
                                      popUpAnimationStyle: AnimationStyle(
                                        curve: Curves.fastLinearToSlowEaseIn,
                                        duration: const Duration(milliseconds: 200),
                                        reverseCurve: Curves.fastLinearToSlowEaseIn,
                                        reverseDuration: const Duration(milliseconds: 200),
                                      ),
                                      items: items,
                                    );
                                    GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(false);
                                  },
                                  ),
                                ),

                                IconButton(
                                  visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                                  onPressed: () async {
                                    await mediaPlayer.close();
                                    setState(() {
                                      _currentImageWidget = null;
                                      _currentTitle = "";
                                      _currentMedia = null;
                                    });
                                  },
                                  icon: const Icon(JwIcons.x, size: 22),
                                ),
                              ],
                            )
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}