import 'package:everary/shared/widgets/skip_icon.dart';
import 'package:everary/features/settings/personalization.dart';
import 'dart:async';
import 'dart:io';

import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/app/services/media/media_kit_setup.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:everary/features/widgets/services/home_widget_pin.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_chrome_cast/_discovery_manager/discovery_manager.dart';
import 'package:flutter_chrome_cast/_remote_media_client/remote_media_client.dart';
import 'package:flutter_chrome_cast/_session_manager/cast_session_manager.dart';
import 'package:flutter_chrome_cast/common/image.dart';
import 'package:flutter_chrome_cast/entities/cast_device.dart';
import 'package:flutter_chrome_cast/entities/media_metadata/movie_media_metadata.dart';
import 'package:flutter_chrome_cast/enums/connection_state.dart';
import 'package:flutter_chrome_cast/enums/stream_type.dart';
import 'package:flutter_chrome_cast/models/android/android_media_information.dart';
import 'package:flutter_chrome_cast/models/ios/ios_media_information.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:nativeapi_flutter/nativeapi_flutter.dart'
    as napi
    show WindowManager, Window;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/media/floating_playback_controller.dart';
import 'package:everary/app/services/media/media_kit_audio_handler.dart';
import 'package:everary/app/services/media/playback_queue.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/network_speed_service.dart';
import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/data/models/media/video.dart' as v;
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/playlists/pages/playlist_player_page.dart'
    show resolvePlaylistItem;
import 'package:everary/features/playlists/pages/playlist_trim_page.dart';
import 'package:everary/features/video/models/online_file.dart';
import 'package:everary/features/video/widgets/playlist_marker_panel.dart';
import 'package:everary/features/video/models/video_player_core_media.dart';
import 'package:everary/features/video/widgets/video_seek_bar.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

// ─────────────────────────────────────────────────────────────────────────────
// VideoPlayerCore
// ─────────────────────────────────────────────────────────────────────────────

class VideoPlayerCore extends StatefulWidget {
  /// Média initial à jouer.
  final VideoPlayerCoreMedia initialMedia;

  /// Player existant à réutiliser (mode floating → normal).
  final Player? existingPlayer;

  // Type de player (playlist ou video)
  final String type;

  /// Position de départ.
  final Duration initialPosition;

  /// File de lecture (playlist, liste de vidéos). Partagée avec la fenêtre flottante :
  /// suivant / précédent, encart « Suivant » et actions de fin en dépendent.
  final PlaybackQueue? queue;

  /// Contrôleur vidéo à réutiliser avec [existingPlayer] (réouverture depuis la fenêtre flottante).
  final VideoController? existingVideoController;

  // ── Extensions facultatives (page langue des signes) ────────────────────────
  // Toutes valent null / true par défaut : sans elles, le lecteur se comporte exactement comme avant.

  /// Remplace le titre de la barre d'application.
  final Widget? appBarTitle;

  /// Remplace entièrement la barre d'application (ex. barre de recherche).
  final Widget Function(BuildContext context)? appBarOverride;

  /// Remplace les actions de la barre d'application (langues, historique, partage).
  final List<IconTextButton> Function(BuildContext context)?
  appBarActionsBuilder;

  /// Panneau affiché à droite, par-dessus la vidéo : il apparaît et disparaît avec les barres.
  final Widget? sidePanel;

  /// Remplacent « précédent » / « suivant » (ex. : de marqueur en marqueur).
  final VoidCallback? onPreviousOverride;
  final VoidCallback? onNextOverride;

  /// Disponibilité du bouton « suivant » quand [onNextOverride] est utilisé.
  final ValueListenable<bool>? hasNextListenable;

  /// false : à la fin de la lecture, le lecteur se fige au lieu de se fermer.
  final bool closeOnEnd;

  /// false : la lecture n'est pas ajoutée à l'historique des médias.
  final bool recordHistory;

  const VideoPlayerCore({
    super.key,
    required this.initialMedia,
    required this.type,
    this.existingPlayer,
    this.initialPosition = Duration.zero,
    this.queue,
    this.existingVideoController,
    this.appBarTitle,
    this.appBarOverride,
    this.appBarActionsBuilder,
    this.sidePanel,
    this.onPreviousOverride,
    this.onNextOverride,
    this.hasNextListenable,
    this.closeOnEnd = true,
    this.recordHistory = true,
  });

  @override
  VideoPlayerCoreState createState() => VideoPlayerCoreState();
}

class VideoPlayerCoreState extends State<VideoPlayerCore> {
  late final Player _player;
  VideoController? _videoController;

  // ── ValueNotifiers ──────────────────────────────────────────────────────────
  final ValueNotifier<String> _titleNotifier = ValueNotifier('');
  final ValueNotifier<Duration> _durationNotifier = ValueNotifier(
    Duration.zero,
  );
  final ValueNotifier<bool> _controlsVisibleNotifier = ValueNotifier(false);
  final ValueNotifier<int> _endActionNotifier = ValueNotifier(0);
  final ValueNotifier<bool> _isInitializedNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _isPlayingNotifier = ValueNotifier(false);
  final ValueNotifier<double> _volumeNotifier = ValueNotifier(1.0);
  final ValueNotifier<double> _positionNotifier = ValueNotifier(0.0);
  final ValueNotifier<double> _speedNotifier = ValueNotifier(1.0);
  final ValueNotifier<int?> _seekDirectionNotifier = ValueNotifier(null);
  final ValueNotifier<double?> _tempSpeedDisplayNotifier = ValueNotifier(null);
  final ValueNotifier<String> _currentResolutionNotifier = ValueNotifier(
    'Auto',
  );
  final ValueNotifier<int> _currentLoopModeNotifier = ValueNotifier(0);
  final ValueNotifier<bool> _isFullScreenNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _subtitlesEnabledNotifier = ValueNotifier(true);

  // ── État interne ────────────────────────────────────────────────────────────
  late VideoPlayerCoreMedia _currentCoreMedia;

  /// Panneau des marqueurs d'une vidéo en langue des signes ouverte depuis une playlist (vidéo complète).
  /// Le panneau fourni par la page ([VideoPlayerCore.sidePanel]) reste prioritaire.
  Widget? _playlistPanel;
  bool _hasBuilt = false;
  Widget? get _sidePanel => widget.sidePanel ?? _playlistPanel;

  void _updatePlaylistPanel(VideoPlayerCoreMedia coreMedia) {
    final info = signLanguagePlaylistInfo[coreMedia];
    _playlistPanel = info == null
        ? null
        : PlaylistMarkerPanel(
            key: ObjectKey(info),
            player: _player,
            info: info,
          );
    if (_hasBuilt && mounted) setState(() {});
  }

  /// Fichiers vidéo disponibles (normalisés) pour le choix de résolution.
  List<OnlineFile> _onlineFiles = [];
  bool _onlineIsPubMedia = false;
  List<String> _availableResolutions = [];

  // ── État image ──────────────────────────────────────────────────────────────
  /// true quand le média courant est une image (pas de Player impliqué).
  final ValueNotifier<bool> _isImageModeNotifier = ValueNotifier(false);
  Timer? _imageTimer;
  double _imagePosition = 0.0; // secondes écoulées

  bool _isPositionSeeking = false;
  Timer? _timer;
  Timer? _timerSpeedDisplay;
  Timer? _timerSeekDisplay;
  bool _isClosingVideo = false;
  bool _pausedAudioForThisVideo = false;
  double _lastDragPosition = 0.0;
  bool _hasSpeedBeenAdjusted = false;
  int _activePointers = 0;
  bool _isDragging = false;
  bool _justDidTwoFingerAction = false;
  Duration? _lastPosition;
  bool _wasPlaying = false;
  Timer? _doubleTapTimer;
  DateTime? _lastTapTime;
  static const Duration _doubleTapTimeout = Duration(milliseconds: 200);

  final List<StreamSubscription> _streamSubscriptions = [];

  /// Fenêtre native passée en plein écran (desktop), mémorisée pour pouvoir en sortir.
  napi.Window? _desktopFullscreenWindow;

  /// true pendant une répétition / relecture explicite : on force la lecture.
  bool _restarting = false;

  // ── Accesseurs publics (pour la page parente si besoin) ─────────────────────
  Player get player => _player;
  m.Media get currentMedia => _currentCoreMedia.media;

  /// Élément de playlist courant (null hors playlist) : nécessaire pour la découpe.
  /// Les files qui ne sont pas des playlists (ex. MediaListQueue) n'ont pas de
  /// `items` : `current` lève alors une UnimplementedError, qu'on traduit en null.
  PlaylistItem? get _currentPlaylistItem {
    final queue = widget.queue;
    if (queue == null || widget.type != 'playlist') return null;
    try {
      return queue.current;
    } catch (_) {
      return null;
    }
  }

  /// `EverarySettings().playlistStartupAction` : 0 = démarrer en lecture,
  /// 1 = démarrer en pause (y compris quand on passe au suivant).
  bool get _startPaused =>
      widget.type == 'playlist' && EverarySettings().playlistStartupAction == 1;

  /// Doit-on lancer la lecture automatiquement après l'ouverture d'un média ?
  bool _shouldAutoPlay() {
    if (_lastPosition != null) return _wasPlaying; // changement de résolution
    if (_restarting)
      return true; // répétition / relecture : toujours en lecture
    return !_startPaused; // 0 = lecture, depuis le début, quelle que soit l'action de fin précédente
  }

  /// Démarrage en pause : les contrôles restent masqués (mobile et desktop),
  /// ils s'affichent à l'interaction de l'utilisateur. On annule seulement un
  /// éventuel timer de masquage d'un média précédent.
  void _showControlsForPausedStart() {
    if (!mounted) return;
    _timer?.cancel();
    _claimNotificationFocus();
  }

  /// Délai avant la 1re commande envoyée à libmpv sous Linux (0 ailleurs).
  static final Duration _linuxMpvSettleDelay = (!kIsWeb && Platform.isLinux) ? const Duration(milliseconds: 600) : Duration.zero;

  @override
  void initState() {
    super.initState();
    _player = widget.existingPlayer ?? Player();
    _videoController =
        widget.existingVideoController ?? MediaKitSetup.createVideoController(_player);
    _setupPlayerListeners();

    _currentCoreMedia = widget.initialMedia;
    _loadMediaSetup(_currentCoreMedia);
    _endActionNotifier.value = widget.queue?.endAction ?? 0;

    // Réglages vidéo mémorisés : vitesse, sous-titres, volume, répétition
    final AppSharedPreferences prefs = AppSharedPreferences();
    _subtitlesEnabledNotifier.value = prefs.getVideoSubtitlesEnabled();

    final double savedSpeed = prefs.getVideoPlaybackSpeed();
    _speedNotifier.value = savedSpeed;
    final int savedLoop = prefs.getVideoLoopMode().clamp(0, 2);
    if (widget.queue == null) {
      _currentLoopModeNotifier.value =
          savedLoop; // en playlist, c'est l'action de fin qui décide
    }

    // Réglages envoyés à libmpv. Sous Linux, libmpv est encore en train de créer son contexte de rendu à ce moment :
    // lui envoyer des commandes en même temps fait échouer son assertion interne (`mp_dispatch_queue_process:
    // !queue->locked`, application tuée). On attend donc un peu avant, comme pour l'ouverture du média.
    Future<void> applyPlayerSettings() async {
      if (_linuxMpvSettleDelay > Duration.zero) await Future<void>.delayed(_linuxMpvSettleDelay);
      if (!mounted) return;
      _player.setSubtitleTrack(
        _subtitlesEnabledNotifier.value ? SubtitleTrack.auto() : SubtitleTrack.no(),
      );
      // Player réutilisé (vidéo réduite puis rouverte) : il a déjà ses réglages, on ne touche à rien.
      if (widget.existingPlayer == null) {
        _player.setRate(savedSpeed);
        _player.setVolume(prefs.getVideoVolume());
        if (widget.queue == null) {
          _player.setPlaylistMode(PlaylistMode.values[savedLoop]);
        }
      }
    }
    applyPlayerSettings();

    if (isMobile()) {
      initGoogleCast();
      GoogleCastDiscoveryManager.instance.startDiscovery();
    }

    if (widget.existingPlayer != null) {
      _isPlayingNotifier.value = widget.existingPlayer!.state.playing;
    }
  }

  void _loadMediaSetup(VideoPlayerCoreMedia coreMedia) {
    _updatePlaylistPanel(coreMedia);
    _titleNotifier.value = coreMedia.media.title;
    _durationNotifier.value = coreMedia.isImage
        ? coreMedia.imageDuration
        : Duration(seconds: coreMedia.media.duration.toInt());

    if (coreMedia.isImage) {
      _isImageModeNotifier.value = true;
      _isInitializedNotifier.value = true;
      _imagePosition = 0.0;
      _positionNotifier.value = 0.0;
      SecondaryDisplayService.showImage(coreMedia.imagePath!);
      final bool autoPlay = !_startPaused;
      _startImagePlayback(play: autoPlay);
      // Une image doit aussi mettre à jour la notification (titre, vignette, suivant/précédent)
      _claimNotificationFocus();
      if (!autoPlay) _showControlsForPausedStart();
    } else {
      _isImageModeNotifier.value = false;
      if (widget.existingPlayer != null) {
        _isInitializedNotifier.value = true;
        _startControlsTimer();
      } else {
        _initMedia(coreMedia);
      }
    }
  }

  Future<void> loadMedia(VideoPlayerCoreMedia coreMedia) async {
    _timer?.cancel(); // un timer de masquage du média précédent ne doit pas cacher les barres du suivant
    _imageTimer?.cancel();
    _imagePosition = 0.0;
    _currentCoreMedia = coreMedia;
    _currentResolutionNotifier.value = 'Auto';
    _availableResolutions = [];
    _onlineFiles = [];
    // Pendant l'arrêt du média précédent, on ignore les évènements de fin résiduels.
    _isClosingVideo = true;
    if (_player.state.playing) await _player.stop();
    _isClosingVideo = false;
    _loadMediaSetup(coreMedia);
    _endActionNotifier.value = widget.queue?.endAction ?? 0;
  }

  void _startImagePlayback({bool play = true}) {
    _imageTimer?.cancel();
    _isPlayingNotifier.value = play;
    _imageTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isPlayingNotifier.value) return;
      _imagePosition++;
      _positionNotifier.value = _imagePosition;

      if (_imagePosition >= _durationNotifier.value.inSeconds) {
        _imageTimer?.cancel();
        _isPlayingNotifier.value = false;
        _handleEndReached();
      }
    });
  }

  Future<void> _initMedia(VideoPlayerCoreMedia coreMedia) async {
    final media = coreMedia.media;
    // Linux : laisse libmpv finir de créer son contexte de rendu avant la première commande (voir applyPlayerSettings)
    if (_linuxMpvSettleDelay > Duration.zero) await Future<void>.delayed(_linuxMpvSettleDelay);
    if (!mounted) return;
    if (widget.recordHistory) HistoryDatabase().insertMedia(media);

    if (media.isDownloadedNotifier.value) {
      await playLocalVideo(media: media);
    } else if (coreMedia.onlineVideo != null) {
      final dynamic data = coreMedia.onlineVideo;
      final List? files = data is List
          ? data
          : (data is Map ? data['files'] as List? : null);

      if (files != null) {
        _setOnlineFiles(files, isPubMedia: false);
        await _playOnlineResolution(null);
      } else {
        await getVideoApi(media: media);
      }
    } else {
      await getVideoApi(media: media);
    }
  }

  void _setupPlayerListeners() {
    _streamSubscriptions.addAll([
      _player.stream.playing.listen((playing) {
        _isPlayingNotifier.value = playing;

        if (!playing && !_isClosingVideo && _isAtEnd(_player.state.position)) {
          _isClosingVideo = true;
          _handleEndReached();
        }

        // Dès que cette vidéo joue, elle réclame la notification/lock
        // screen système (un seul jeu de contrôles média possible par app,
        // même si plusieurs vidéos jouent en parallèle — voir
        // MediaKitAudioHandler pour la logique de partage).
        if (playing) {
          _claimNotificationFocus();
          _pauseBackgroundAudioIfNeeded();
        }

        // Mettre à jour l'écran arrière (Xiaomi 18 Pro)
        _updateRearDisplay();
      }),
      _player.stream.position.listen((position) {
        if (!_isPositionSeeking) {
          _positionNotifier.value = position.inSeconds.toDouble();
        }

        if (!_isClosingVideo && _isAtEnd(position)) {
          _isClosingVideo = true;
          _handleEndReached();
        }
      }),
      // Fin de fichier signalée par le lecteur (le plus fiable)
      _player.stream.completed.listen((completed) {
        if (completed && !_isClosingVideo) {
          _isClosingVideo = true;
          _handleEndReached();
        }
      }),
      _player.stream.duration.listen((duration) {
        if (duration != Duration.zero) {
          _durationNotifier.value = duration;
        }
      }),
      _player.stream.volume.listen((volume) {
        _volumeNotifier.value = volume / 100.0;
      }),
      _player.stream.rate.listen((rate) {
        _speedNotifier.value = rate;
      }),
    ]);
  }

  /// Vrai si [position] a atteint la fin (fin de découpe si définie, sinon durée).
  bool _isAtEnd(Duration position) {
    final Duration? trimEnd = _currentCoreMedia.trimEnd;
    final Duration end = trimEnd ?? _durationNotifier.value;
    if (end <= Duration.zero) return false;
    // mpv s'arrête souvent juste avant la durée exacte : on laisse une tolérance.
    final Duration tolerance = trimEnd != null
        ? const Duration(milliseconds: 50)
        : const Duration(milliseconds: 500);
    return position >= end - tolerance;
  }

  // ── API publique utilisée par la page parente (playlist) ────────────────────

  /// Passe à l'élément suivant de la playlist.
  Future<void> nextItem() => _navigateItem(1);

  /// Relance l'élément courant depuis son début (répétition infinie).
  Future<void> restartCurrent() async {
    _isClosingVideo = false;
    _restarting = true;
    try {
      final core = _currentCoreMedia;

      if (core.isImage) {
        _imagePosition = 0.0;
        _positionNotifier.value = 0.0;
        _startImagePlayback(); // play: true
        return;
      }

      final media = core.media;
      if (media.isDownloadedNotifier.value && media.filePath != null) {
        // Ré-ouverture : fiable même si le lecteur est déjà arrivé en fin de fichier.
        await playLocalVideo(
          media: media,
          startAt: core.trimStart ?? Duration.zero,
        );
      } else {
        await _player.seek(core.trimStart ?? Duration.zero);
        await _player.play();
      }
    } finally {
      _restarting = false;
    }
  }

  /// Fige l'élément courant à la fin (pause) sans passer au suivant.
  Future<void> freezeCurrent() async {
    _isClosingVideo = true;
    _imageTimer?.cancel();
    _isPlayingNotifier.value = false;
    if (!_currentCoreMedia.isImage) await _player.pause();

    _controlsVisibleNotifier.value = true;
    GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(true);
  }

  /// Ferme le lecteur : sort d'abord du plein écran (sinon le "retour" ne ferait
  /// que quitter le plein écran), puis revient à la page précédente.
  Future<void> _closePlayer() async {
    if (_isFullScreenNotifier.value) {
      _isFullScreenNotifier.value = false;
      if (isMobile()) {
        await _restorePortraitOnLeave();
      } else if (!isWeb() && isDesktop()) {
        _setDesktopFullscreen(false);
      }
    }
    if (!mounted) return;
    GlobalKeyService.mainPageKey.currentState?.handleBack(context);
  }

  void _handleEndReached() {
    // Page avec panneau : on reste sur la page (la vidéo se fige à la fin)
    if (!widget.closeOnEnd && widget.queue == null) {
      freezeCurrent();
      return;
    }

    final queue = widget.queue;
    // 0 continuer, 1 arrêter, 2 pause, 3 répéter (sans file : on ferme)
    switch (queue?.effectiveEndAction ?? 1) {
      case 0:
        if (queue != null && queue.hasNext) {
          _nextItem();
        } else {
          _closePlayer();
        }
        break;
      case 2:
        freezeCurrent();
        break;
      case 3:
        restartCurrent();
        break;
      default:
        _closePlayer();
    }
  }

  // ── Notification / lock screen (audio_service) ──────────────────────────────

  void _setImagePlaying(bool playing) {
    _isPlayingNotifier.value = playing;
  }

  /// Vrai dès que dispose() a démarré : plus aucun appel tardif (chargement
  /// asynchrone, listener de lecture...) ne doit reprendre la notification.
  bool _isDisposed = false;

  void _claimNotificationFocus() {
    // Fermeture rapide de la vidéo : un callback asynchrone encore en vol
    // pouvait réclamer la notification APRÈS le release() du dispose(), et
    // elle restait affichée pour toujours.
    if (_isDisposed) return;
    final handler = MediaPlayer().audioHandler;
    if (handler == null) return;

    handler.claim(
      AudioSessionSource(
        player: _player,
        metadataBuilder: _buildVideoMediaItem,
        onPlay: () async => _isImageModeNotifier.value
            ? _setImagePlaying(true)
            : _player.play(),
        onPause: () async => _isImageModeNotifier.value
            ? _setImagePlaying(false)
            : _player.pause(),
        onSeek: (position) async =>
            _isImageModeNotifier.value ? null : _player.seek(position),
        onSkipToNext: _hasNext ? _nextItem : null,
        onSkipToPrevious: _previousItem,
        onStop: () async => _isImageModeNotifier.value
            ? _setImagePlaying(false)
            : _player.pause(),
      ),
    );
  }

  /// Met à jour l'écran arrière (Xiaomi 18 Pro) avec les contrôles média vidéo
  void _updateRearDisplay() {
    if (!isMobile() || !RearDisplayService.instance.isAvailable) return;

    final media = _currentCoreMedia.media;
    final String? coreImagePath = _currentCoreMedia.imagePath;
    final imageUrl = (coreImagePath != null && coreImagePath.isNotEmpty)
        ? coreImagePath
        : (media.imagePath != null && media.imagePath!.isNotEmpty)
            ? media.imagePath
            : media.images?.squareImageUrl ?? media.images?.wideImageUrl;

    RearDisplayService.instance.showMediaControls(
      title: media.title,
      artist: media.primaryCategoryName,
      albumArt: imageUrl,
      isPlaying: _player.state.playing,
      position: _player.state.position,
      duration: _player.state.duration,
    );
  }

  MediaItem _buildVideoMediaItem() {
    final media = _currentCoreMedia.media;
    final String? coreImagePath = _currentCoreMedia.imagePath;
    final imageUrl = (coreImagePath != null && coreImagePath.isNotEmpty)
        ? coreImagePath
        : (media.imagePath != null && media.imagePath!.isNotEmpty)
        ? media.imagePath
        : (media.images?.squareImageUrl ??
              media.images?.squareFullSizeImageUrl ??
              media.images?.extraWideImageUrl ??
              media.images?.wideImageUrl);
    return MediaItem(
      id: media.mediaId?.toString() ?? media.title,
      title: media.title,
      artist: media.getCategoryName(),
      album: media.getCategoryName(),
      artUri: MediaKitAudioHandler.resolveArtUri(imageUrl),
      duration: _durationNotifier.value,
    );
  }

  /// Met le lecteur audio de fond en pause dès que cette vidéo se met à
  /// jouer, pour éviter le chevauchement des deux sons. Ne se déclenche
  /// qu'une fois par vidéo (le premier `play`) : si l'utilisateur relance
  /// l'audio manuellement pendant la vidéo, on ne le lui re-coupe pas à
  /// chaque pause/reprise de la vidéo.
  void _pauseBackgroundAudioIfNeeded() {
    if (_pausedAudioForThisVideo) return;

    final audioPlayer = MediaPlayer();
    if (audioPlayer.player.state.playing) {
      audioPlayer.pause();
      _pausedAudioForThisVideo =
          true; // ← seulement si on a vraiment coupé l'audio
    }
  }

  /// Reprend l'audio de fond en quittant la vidéo, seulement si c'est bien
  /// cette vidéo qui l'avait mis en pause.
  Future<void> _resumeBackgroundAudioIfNeeded() async {
    if (!_pausedAudioForThisVideo) {
      // La notification a déjà été retirée (retire() dans dispose) ; on ne touche surtout pas à l'audio de fond
      if (widget.existingPlayer == null) {
        MediaPlayer().audioHandler?.retire(_player);
      } else {
        MediaPlayer().audioHandler?.release(_player);
      }
      return;
    }
    _pausedAudioForThisVideo = false;
    await MediaPlayer().play();
  }

  @override
  void dispose() {
    _isDisposed = true;
    // Le lecteur relâche la veille en se fermant : le choix de l'utilisateur est réappliqué ensuite
    Future.delayed(const Duration(milliseconds: 600), Personalization.applyDeviceSettings);
    final isFloating =
        GlobalKeyService.mainPageKey.currentState?.isVideoFloating.value ??
        false;

    // Si on quitte la page sans avoir explicitement désactivé le plein écran
    // (bouton retour, swipe, etc.), on remet quand même l'orientation et
    // l'UI système en portrait.
    if (isMobile() && _isFullScreenNotifier.value) {
      // dispose() est appelé APRÈS l'animation de retour, donc après que showPage() ait déjà remis les
      // barres dans l'état d'avant la vidéo : on ne ré-affiche l'UI système que si les barres étaient visibles.
      final bool barsWereVisible =
          GlobalKeyService.mainPageKey.currentState?.controlsVisible.value ??
          true;
      _restorePortraitOnLeave(restoreSystemUi: barsWereVisible);
    }

    // Idem sur desktop : si on quitte la page en plein écran, on le désactive.
    if (!isWeb() && isDesktop() && _isFullScreenNotifier.value) {
      _setDesktopFullscreen(false, notifyApp: false);
    }

    _timer?.cancel();
    _timerSpeedDisplay?.cancel();
    _timerSeekDisplay?.cancel();
    _doubleTapTimer?.cancel();
    _imageTimer?.cancel();

    if (!isFloating) {
      // Le second écran ne doit plus référencer ce Player/VideoController
      // avant sa destruction : retour au texte de l'année.
      SecondaryDisplayService.resetToText();

      // Remettre l'horloge sur l'écran arrière (Xiaomi 18 Pro)
      if (isMobile() && RearDisplayService.instance.isAvailable) {
        RearDisplayService.instance.showClock();
      }

      // Notification : libérée tout de suite et définitivement pour ce lecteur (synchrone : aucun callback tardif
      // ne peut la reprendre). Retour au lecteur audio seulement s'il a été mis en pause par cette vidéo.
      final AudioSessionSource? audioFallback = _pausedAudioForThisVideo
          ? MediaPlayer().buildAudioSessionSource()
          : null;
      if (widget.existingPlayer == null) {
        // Player détruit par cette page : il ne pourra plus jamais réclamer la notification
        MediaPlayer().audioHandler?.retire(_player, fallback: audioFallback);
      } else {
        MediaPlayer().audioHandler?.release(_player, fallback: audioFallback);
      }

      // Fermeture rapide : la notification de la vidéo ne doit jamais rester (vérifié plusieurs fois après la fermeture)
      for (final ms in const [350, 1500]) {
        Future<void>.delayed(Duration(milliseconds: ms), () {
          MediaPlayer().audioHandler?.clearNotificationIfIdle();
        });
      }

      _resumeBackgroundAudioIfNeeded().then((_) async {
        // On ne détruit le Player que s'il appartient réellement à cette instance
        if (widget.existingPlayer == null) {
          // Laisse le temps au second écran de retirer son widget Video.
          if (SecondaryDisplayService.isOpen) {
            await Future<void>.delayed(const Duration(milliseconds: 500));
          }
          _player.dispose();
        }
        // Filet de sécurité : si une réclamation tardive a malgré tout repris
        // la notification pour ce lecteur, on la retire (no-op si ce n'est
        // plus lui qui la tient).
        final handler = MediaPlayer().audioHandler;
        if (handler?.activePlayer == _player) {
          if (widget.existingPlayer == null) {
            handler?.retire(_player);
          } else {
            handler?.release(_player);
          }
        }
      });
    }

    // NB : on ne force plus toggleNavBarVisibility(true) ici. Cet appel arrivait après la restauration faite par
    // showPage() et réaffichait la bottom nav bar même si elle était masquée avant la vidéo.
    // showPage() remet les barres dans leur état d'avant.

    // On annule toujours les abonnements aux flux de l'interface qui va disparaître
    for (var sub in _streamSubscriptions) {
      sub.cancel();
    }

    _imageTimer?.cancel();
    _titleNotifier.dispose();
    _durationNotifier.dispose();
    _controlsVisibleNotifier.dispose();
    _endActionNotifier.dispose();
    _isInitializedNotifier.dispose();
    _isPlayingNotifier.dispose();
    _volumeNotifier.dispose();
    _positionNotifier.dispose();
    _speedNotifier.dispose();
    _seekDirectionNotifier.dispose();
    _tempSpeedDisplayNotifier.dispose();
    _currentResolutionNotifier.dispose();
    _currentLoopModeNotifier.dispose();
    _isFullScreenNotifier.dispose();
    _subtitlesEnabledNotifier.dispose();
    _isImageModeNotifier.dispose();

    super.dispose();
  }

  // ── Timer contrôles ─────────────────────────────────────────────────────────

  /// Vrai seulement si la page vidéo est réellement celle affichée : montée,
  /// au premier plan (aucune autre page ouverte par-dessus) et pas réduite en
  /// fenêtre flottante. Sinon, ses timers ne doivent plus toucher à la barre de
  /// navigation de l'application.
  bool get _isPageActive {
    if (!mounted) return false;
    if (GlobalKeyService.mainPageKey.currentState?.isVideoFloating.value ??
        false)
      return false;
    return ModalRoute.of(context)?.isCurrent ?? true;
  }

  /// [force] : le média vient d'être lancé en lecture mais `player.state.playing` n'est pas encore à jour
  /// (open(play: true) rend la main avant) : on programme quand même le masquage des barres.
  void _startControlsTimer({bool force = false}) {
    _timer?.cancel();
    if (!mounted) return;
    int currentNavBarIndex = GlobalKeyService
        .mainPageKey
        .currentState!
        .currentNavigationBottomBarIndex
        .value;

    // En mode image, le lecteur mpv ne joue pas : on se base sur le notifier.
    if (force ||
        _player.state.playing ||
        (_isImageModeNotifier.value && _isPlayingNotifier.value)) {
      _timer = Timer(const Duration(seconds: 2), () {
        if (!_isPageActive) return;
        if (currentNavBarIndex ==
            GlobalKeyService
                .mainPageKey
                .currentState!
                .currentNavigationBottomBarIndex
                .value) {
          _controlsVisibleNotifier.value = false;
          GlobalKeyService.mainPageKey.currentState!.toggleNavBarVisibility(
            false,
          );
        }
      });
    }
  }

  // ── Helpers UI ──────────────────────────────────────────────────────────────

  Widget _buildNextButton(bool hasNext) {
    return _noHover(
      IconButton(
        splashRadius: 1,
        onPressed: hasNext ? _nextItem : null,
        icon: Icon(
          JwIcons.triangle_to_bar_right,
          size: 25,
          color: hasNext
              ? AppColors.white
              : AppColors.white.withValues(alpha: 0.3),
        ),
      ),
    );
  }

  Widget _noHover(Widget child) {
    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
      ),
      child: child,
    );
  }

  // ── Résolutions ─────────────────────────────────────────────────────────────

  /// Normalise la liste de fichiers renvoyée par l'API (médiateur ou pub-media)
  /// et en déduit les résolutions disponibles (de la plus haute à la plus basse).
  void _setOnlineFiles(List<dynamic> files, {required bool isPubMedia}) {
    _onlineIsPubMedia = isPubMedia;

    final Map<String, OnlineFile> byLabel = {};
    for (final f in files) {
      // Vidéo : mp4 avec un label (« 720p »…). Audio (médiateur) : audio/mpeg, label null.
      final dynamic mime = f is Map ? f['mimetype'] : null;
      final bool isVideoFile =
          f is Map && mime == 'video/mp4' && f['label'] is String;
      final bool isAudioFile =
          f is Map && mime is String && mime.startsWith('audio/');
      if (!isVideoFile && !isAudioFile) {
        continue;
      }

      final dynamic url = isPubMedia
          ? (f['file'] is Map ? f['file']['url'] : null)
          : f['progressiveDownloadURL'];
      if (url is! String || url.isEmpty) {
        continue;
      }

      final String label = f['label'] is String
          ? f['label'] as String
          : 'Audio';

      byLabel.putIfAbsent(
        label,
        () => OnlineFile(
          label,
          url,
          title: f['title'] is String ? f['title'] as String : null,
          duration: f['duration'] is num
              ? (f['duration'] as num).toDouble()
              : null,
          bitrateMbps: _parseBitrateMbps(f['bitRate']),
        ),
      );
    }

    _onlineFiles = byLabel.values.toList()
      ..sort((a, b) => b.height.compareTo(a.height));
    _availableResolutions = _onlineFiles.map((f) => f.label).toList();
  }

  /// L'API donne généralement le débit en kbit/s (ex. 3032.4). Au-delà de 50 on lit des kbit/s, sinon des Mbit/s.
  double? _parseBitrateMbps(dynamic raw) {
    if (raw is! num || raw <= 0) return null;
    final double value = raw.toDouble();
    return value >= 50 ? value / 1000.0 : value;
  }

  /// Marge de sécurité : on ne vise que 70 % du débit mesuré (le réseau fluctue, la lecture ne doit pas saccader).
  static const double _bandwidthHeadroom = 0.7;

  /// Choix automatique de la résolution :
  /// - [favorite] (ex. « 360p ») = plafond voulu par l'utilisateur, on ne le dépasse jamais ;
  ///   sans favori, toutes les résolutions sont candidates ;
  /// - parmi les candidats, on prend la plus haute que le débit réseau mesuré permet de lire.
  /// Si le débit est inconnu (mesure impossible), on garde la plus haute candidate (comportement d'avant).
  Future<OnlineFile> _pickAutomaticFile(String? favorite) async {
    // _onlineFiles est trié de la plus haute à la plus basse résolution.
    List<OnlineFile> candidates = _onlineFiles;

    if (favorite != null) {
      final int favoriteHeight =
          int.tryParse(favorite.replaceAll('p', '')) ?? 0;
      final List<OnlineFile> capped = _onlineFiles
          .where((f) => f.height <= favoriteHeight)
          .toList();
      // Favori plus bas que tout ce qui existe : on prend la plus basse disponible.
      candidates = capped.isNotEmpty ? capped : [_onlineFiles.last];
    }

    if (candidates.length == 1) return candidates.first;

    final double? mbps = await NetworkSpeedService().measure(
      candidates.first.url,
    );
    if (mbps == null) return candidates.first;

    final double usable = mbps * _bandwidthHeadroom;
    for (final OnlineFile f in candidates) {
      if (f.requiredMbps <= usable) return f;
    }
    return candidates.last; // réseau très lent : la plus légère
  }

  /// Joue la résolution demandée.
  /// - [desired] != null : choix explicite de l'utilisateur, respecté tel quel.
  /// - [desired] == null : choix automatique = résolution favorite (plafond) + débit réseau mesuré.
  /// Avec [keepPosition], la lecture reprend là où elle en était (changement de qualité en cours de lecture).
  Future<void> _playOnlineResolution(
    String? desired, {
    bool keepPosition = false,
  }) async {
    if (_onlineFiles.isEmpty) {
      return;
    }

    final OnlineFile file;
    if (desired != null) {
      file = _onlineFiles.firstWhere(
        (f) => f.label == desired,
        orElse: () => _onlineFiles.first,
      );
      _currentResolutionNotifier.value = file.label == desired
          ? desired
          : 'Auto';
    } else {
      final String? favorite = AppSharedPreferences()
          .getPreferredVideoResolution();
      file = await _pickAutomaticFile(favorite);
      if (!mounted) return;
      // Favori : on affiche la résolution réellement jouée (peut être plus basse que le favori si le réseau est lent).
      // Pas de favori : « Auto ».
      _currentResolutionNotifier.value = favorite != null ? file.label : 'Auto';
    }

    if (keepPosition) {
      _lastPosition = _player.state.position;
      _wasPlaying = _player.state.playing;
    } else if (_onlineIsPubMedia) {
      if (file.title != null) _titleNotifier.value = file.title!;
      if (file.duration != null)
        _durationNotifier.value = Duration(seconds: file.duration!.toInt());
    }

    await playOnlineVideo(file.url);
  }

  Future<void> getVideoApi({m.Media? media}) async {
    final currentMedia = media ?? _currentCoreMedia.media;

    if (currentMedia.fileUrl?.isNotEmpty == true) {
      await playOnlineVideo(currentMedia.fileUrl!);
      return;
    }

    final bool isMediator = currentMedia.naturalKey?.isNotEmpty == true;
    final String lang = currentMedia.mepsLanguage.symbol;

    final files = await JwApi.fetchVideoResolutions(
      naturalKey: isMediator ? currentMedia.naturalKey : null,
      keySymbol: currentMedia.keySymbol,
      issueTagNumber: currentMedia.issueTagNumber,
      documentId: currentMedia.documentId,
      track: currentMedia.track,
      bookNumber: currentMedia.bookNumber,
      langSymbol: lang,
    );

    if (files == null || files.isEmpty) return;

    _setOnlineFiles(files, isPubMedia: !isMediator);
    await _playOnlineResolution(null);
  }

  Future<void> playOnlineVideo(String videoUrl) async {
    final String cleanUrl = Uri.encodeFull(videoUrl);
    final bool isFirstMedia = identical(_currentCoreMedia, widget.initialMedia);
    // _lastPosition est renseignée lors d'un changement de résolution : on reprend au même endroit.
    final Duration position =
        _lastPosition ??
        ((isFirstMedia && widget.initialPosition > Duration.zero)
            ? widget.initialPosition
            : (_currentCoreMedia.trimStart ?? Duration.zero));

    try {
      final bool autoPlay = _shouldAutoPlay();
      await _player.open(Media(cleanUrl, start: position), play: autoPlay);
      if (!mounted) return; // page fermée pendant le chargement

      // Même Player / même VideoController sur les deux écrans : synchro parfaite.
      SecondaryDisplayService.showVideo(_videoController!);

      if (_speedNotifier.value != 1.0) {
        await _player.setRate(_speedNotifier.value);
      }

      if (autoPlay) {
        _startControlsTimer(force: true);
      } else {
        _showControlsForPausedStart();
      }

      _lastPosition = null;
      _wasPlaying = false;
      _isInitializedNotifier.value = true;

      if (_subtitlesEnabledNotifier.value) {
        await _player.setSubtitleTrack(SubtitleTrack.auto());
      }
    } catch (error) {
      debugPrint(
        'Erreur lors de l\'initialisation de la vidéo en ligne: $error',
      );
    }
  }

  Future<void> playLocalVideo({m.Media? media, Duration? startAt}) async {
    final currentMedia = media ?? _currentCoreMedia.media;

    // initialPosition ne vaut que pour le tout premier média ; ensuite on part
    // du début de la découpe (ou de 0).
    final bool isFirstMedia = identical(_currentCoreMedia, widget.initialMedia);
    Duration position =
        startAt ??
        ((isFirstMedia && widget.initialPosition > Duration.zero)
            ? widget.initialPosition
            : (_currentCoreMedia.trimStart ?? Duration.zero));

    try {
      final bool autoPlay = _shouldAutoPlay();
      await _player.open(
        Media(currentMedia.filePath!, start: position),
        play: autoPlay,
      );
      if (!mounted) return; // page fermée pendant le chargement

      SecondaryDisplayService.showVideo(_videoController!);

      // La vitesse mémorisée doit aussi s'appliquer aux vidéos locales
      if (_speedNotifier.value != 1.0) {
        await _player.setRate(_speedNotifier.value);
      }

      if (autoPlay) {
        _startControlsTimer(force: true);
      } else {
        _showControlsForPausedStart();
      }

      _isInitializedNotifier.value = true;
      _lastPosition = null;
      _wasPlaying = false;

      if (_subtitlesEnabledNotifier.value) {
        await _player.setSubtitleTrack(SubtitleTrack.auto());
      }
    } catch (e) {
      debugPrint('Erreur lors de l\'initialisation de la vidéo locale: $e');
    }
  }

  // ── Contrôles playback ──────────────────────────────────────────────────────

  void _togglePlayPause() async {
    if (_isImageModeNotifier.value) {
      final bool imageFinished =
          _imagePosition >= _durationNotifier.value.inSeconds;
      if (imageFinished && !_isPlayingNotifier.value) {
        await restartCurrent();
      } else {
        _isPlayingNotifier.value = !_isPlayingNotifier.value;
      }
      _startControlsTimer();
      return;
    }

    // Média figé/terminé : "play" relance depuis le début.
    if (!_player.state.playing && _isAtEnd(_player.state.position)) {
      await restartCurrent();
      _startControlsTimer();
      return;
    }

    await _player.playOrPause();
    _startControlsTimer();
  }

  bool get _hasNext =>
      widget.hasNextListenable?.value ?? widget.queue?.hasNext ?? false;

  Future<void> _navigateItem(int delta) async {
    final queue = widget.queue;
    if (queue == null) return;

    final nextCoreMedia = await queue.move(delta);
    if (nextCoreMedia == null || !mounted) return;

    await loadMedia(nextCoreMedia);
    if (mounted) setState(() {}); // met à jour « Suivant » et les boutons
  }

  Future<void> _nextItem() async {
    if (widget.onNextOverride != null) {
      widget.onNextOverride!();
      _startControlsTimer();
      return;
    }
    await _navigateItem(1);
  }

  Future<void> _previousItem() async {
    if (widget.onPreviousOverride != null) {
      widget.onPreviousOverride!();
      _startControlsTimer();
      return;
    }
    if (_positionNotifier.value >= 3.0) {
      await restartCurrent();
      return;
    }
    await _navigateItem(-1);
  }

  /// Règle le volume du lecteur vidéo et le mémorise (sauf le muet : une vidéo ne doit pas s'ouvrir sans son).
  void _setVolume(double volume) {
    final double v = volume.clamp(0.0, 100.0).toDouble();
    _player.setVolume(v);
    if (v > 0) AppSharedPreferences().setVideoVolume(v);
  }

  void setSpeed(double value) {
    double newSpeed = double.parse(value.clamp(0.5, 2.0).toStringAsFixed(1));
    if (newSpeed != _speedNotifier.value) {
      _player.setRate(newSpeed);
      AppSharedPreferences().setVideoPlaybackSpeed(newSpeed);

      _tempSpeedDisplayNotifier.value = newSpeed;
      _timerSpeedDisplay?.cancel();
      _timerSpeedDisplay = Timer(const Duration(milliseconds: 1500), () {
        if (mounted) _tempSpeedDisplayNotifier.value = null;
      });
    }
    _startControlsTimer();
  }

  void _seekBackward() {
    final newPos = _player.state.position - Duration(seconds: Personalization.seekBack);
    _player.seek(newPos < Duration.zero ? Duration.zero : newPos);
    _showSeekOverlay(-1);
    _startControlsTimer();
  }

  void _seekForward() {
    final newPos = _player.state.position + Duration(seconds: Personalization.seekForward);
    _player.seek(newPos);
    _showSeekOverlay(1);
    _startControlsTimer();
  }

  void _showSeekOverlay(int direction) {
    _seekDirectionNotifier.value = direction;
    _timerSeekDisplay?.cancel();
    _timerSeekDisplay = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _seekDirectionNotifier.value = null;
    });
  }

  Future<void> toggleFullscreen() async {
    final newValue = !_isFullScreenNotifier.value;
    _isFullScreenNotifier.value = newValue;

    if (isMobile()) {
      if (newValue) {
        // On force le paysage pour entrer en plein écran (sans effet si le
        // téléphone est déjà tenu en paysage) + UI immersive.
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else {
        // On quitte le plein écran mais on reste sur la page vidéo : on ne
        // force PAS le portrait ici, on relâche juste la contrainte pour
        // suivre l'orientation physique du téléphone. Si on forçait le
        // portrait puis qu'on relâchait juste après, ça provoquait un
        // aller-retour visible (portrait puis re-paysage) quand le
        // téléphone était réellement tenu en paysage.
        await SystemChrome.setPreferredOrientations(Personalization.preferredOrientations);
        await SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
        );
      }
    } else if (!isWeb() && isDesktop()) {
      _setDesktopFullscreen(newValue);
    }
  }

  /// Plein écran desktop : met la fenêtre native en plein écran (nativeapi)
  /// et prévient la page principale pour qu'elle masque/affiche son interface.
  void _setDesktopFullscreen(bool value, {bool notifyApp = true}) {
    // On réutilise la fenêtre mémorisée à l'entrée pour être sûr de sortir
    // du plein écran sur la même fenêtre.
    final napi.Window? window = value
        ? napi.WindowManager.instance.getCurrent()
        : (_desktopFullscreenWindow ??
              napi.WindowManager.instance.getCurrent());

    if (window != null) {
      try {
        window.isFullScreen = value;
      } catch (e) {
        debugPrint('Erreur plein écran desktop : $e');
      }
    }
    _desktopFullscreenWindow = value ? window : null;

    final mainPageState = GlobalKeyService.mainPageKey.currentState;
    if (mainPageState != null) {
      if (notifyApp) {
        mainPageState.setFullscreenMode(value);
      } else {
        // Appelé depuis dispose() : on diffère pour ne pas déclencher un
        // setState sur un autre widget pendant le démontage.
        Future.microtask(() => mainPageState.setFullscreenMode(value));
      }
    }
  }

  /// Appelée par [MainPageState.handleBack] avant de fermer réellement la
  /// page vidéo (bouton retour, swipe...).
  /// Le retour QUITTE toujours la vidéo, même en plein écran : seule la flèche
  /// « plein écran » du lecteur permet de revenir en portrait en restant sur la
  /// vidéo. Si on était en plein écran, on rétablit donc l'affichage normal
  /// (portrait sur mobile, fenêtre normale sur desktop) et on retourne `true`
  /// pour laisser la fermeture de la page se faire.
  Future<bool> handleBackPress({bool fromPopScope = true}) async {
    if (isMobile() && _isFullScreenNotifier.value) {
      _isFullScreenNotifier.value = false;
      // La page se ferme : pas de réaffichage forcé des barres (showPage restaure l'état d'avant la vidéo)
      await _restorePortraitOnLeave(reshowBars: false);
      return true;
    }
    if (!isWeb() && isDesktop() && _isFullScreenNotifier.value) {
      _isFullScreenNotifier.value = false;
      _setDesktopFullscreen(false);
      return true;
    }
    return true;
  }

  /// Échap (desktop) : sort UNIQUEMENT du plein écran, sans fermer la page.
  /// Retourne true si on en est sorti.
  Future<bool> exitFullscreenOnly() async {
    if (isMobile() && _isFullScreenNotifier.value) {
      await toggleFullscreen();
      return true;
    }
    if (!isWeb() && isDesktop() && _isFullScreenNotifier.value) {
      _isFullScreenNotifier.value = false;
      _setDesktopFullscreen(false);
      return true;
    }
    return false;
  }

  /// Appelé quand on quitte complètement la page vidéo (retour, swipe...)
  /// alors qu'on était en plein écran : on relâche la contrainte d'orientation
  /// (liste vide) au lieu de verrouiller le portrait. Rien d'autre dans l'app ne
  /// force l'orientation : un verrou resté après la vidéo bloquait la rotation
  /// (et le bouton de rotation du système n'apparaissait plus).
  Future<void> _restorePortraitOnLeave({bool restoreSystemUi = true, bool reshowBars = true}) async {
    await SystemChrome.setPreferredOrientations(Personalization.preferredOrientations);
    if (restoreSystemUi) {
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
      );
    }
    // Retour de la vidéo en paysage : l'orientation se rétablit avec un petit délai. On réaffiche alors les barres
    // de l'app (app bar + navigation du bas) et on réapplique l'UI système, sinon l'interface reste sans icônes
    // en haut et en bas, rendue avec l'ancienne taille d'écran.
    Future.delayed(const Duration(milliseconds: 450), () async {
      try {
        if (restoreSystemUi) {
          await SystemChrome.setEnabledSystemUIMode(
            SystemUiMode.manual,
            overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
          );
        }
        if (reshowBars) GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(true);
      } catch (_) {}
    });
  }

  Future<void> _minimizeVideo() async {
    _timer?.cancel();

    final mainState = GlobalKeyService.mainPageKey.currentState!;
    final screenSize = MediaQuery.of(context).size;

    const double windowWidth = 250;
    const double windowHeight = 140;

    double centeredX = (screenSize.width - windowWidth) / 2;
    double centeredY = (screenSize.height - windowHeight) / 2;

    // Ce lecteur ne gère plus la fin de lecture : le contrôleur flottant prend le relais.
    _imageTimer?.cancel();
    _isClosingVideo = true;

    final floating = FloatingPlaybackController(
      player: _player,
      videoController: _videoController,
      queue: widget.queue,
      current: _currentCoreMedia,
      imagePositionSeconds: _imagePosition,
      isPlaying: _isPlayingNotifier.value,
    );
    mainState.floatingController?.detach();
    mainState.floatingController = floating;

    mainState.videoWindowOffset = Offset(centeredX, centeredY);
    mainState.floatingMediaController.value = _player;
    mainState.currentFloatingMedia = _currentCoreMedia.media;
    mainState.isVideoFloating.value = true;
    floating.attach();

    // Sortie du plein écran SANS passer par handleBackPress : sinon handleBack()
    // ne ferait que quitter le plein écran (la page resterait ouverte sous la
    // fenêtre flottante) et forcerait le portrait.
    if (isMobile() && _isFullScreenNotifier.value) {
      _isFullScreenNotifier.value = false;
      // On relâche la contrainte d'orientation : le téléphone garde son
      // orientation physique (paysage reste paysage).
      await SystemChrome.setPreferredOrientations(Personalization.preferredOrientations);
    } else if (!isWeb() && isDesktop() && _isFullScreenNotifier.value) {
      _isFullScreenNotifier.value = false;
      _setDesktopFullscreen(false);
    }

    if (!mounted) return;

    // Pas de toggleNavBarVisibility(true) : showPage() restaure l'état des barres d'avant la vidéo.
    mainState.handleBack(context);
  }

  /// Encart « Suivant » : titre de l'élément suivant, appuyer pour y passer.
  Widget _buildNextBox(String title) {
    final double width = (MediaQuery.of(context).size.width * 0.57)
        .clamp(200.0, 360.0)
        .toDouble();

    return Material(
      color: AppColors.greyDF222222,
      child: InkWell(
        onTap: () {
          _nextItem();
          _startControlsTimer();
        },
        child: Container(
          width: width,
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                i18n().action_next,
                style: TextStyle(
                  color: AppColors.greyC0C0C0,
                  fontSize: 13,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                  letterSpacing: 1,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Action de fin (playlist) ────────────────────────────────────────────────

  Widget _buildEndActionSelector() {
    final List<(int, IconData, String)> entries = [
      (0, JwIcons.triangle_double_right, i18n().action_playlist_end_continue),
      (1, JwIcons.square, i18n().action_playlist_end_stop),
      (2, JwIcons.pause, i18n().action_playlist_end_freeze),
      (3, JwIcons.arrows_loop, i18n().label_repeat),
    ];

    final dividerColor = AppColors.greyC0C0C0;
    final Color accent = Theme.of(context).primaryColor;
    final double width = (MediaQuery.of(context).size.width * 0.57)
        .clamp(200.0, 360.0)
        .toDouble();

    return ValueListenableBuilder<int>(
      valueListenable: _endActionNotifier,
      builder: (context, action, _) {
        final current = entries.firstWhere(
          (e) => e.$1 == action,
          orElse: () => entries.first,
        );

        return PopupMenuButton<int>(
          tooltip: '',
          useRootNavigator: true,
          color: AppColors.grey292929,
          offset: const Offset(0, 8),
          onOpened: () {
            _timer?.cancel();
            GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(
              true,
            );
          },
          onCanceled: () {
            GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(
              false,
            );
            _startControlsTimer();
          },
          onSelected: (value) async {
            GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(
              false,
            );
            _endActionNotifier.value = value;
            await widget.queue?.setEndAction(value);
            _startControlsTimer();
          },
          itemBuilder: (context) => entries
              .map(
                (e) => AppPopupMenuItem<int>(
                  value: e.$1,
                  child: Row(
                    children: [
                      Icon(
                        e.$2,
                        size: 22,
                        color: e.$1 == action ? accent : AppColors.white,
                      ),
                      const SizedBox(width: AppSpacing.s12),
                      Text(
                        e.$3,
                        style: TextStyle(
                          color: e.$1 == action ? accent : AppColors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Material(
            color: AppColors.greyDF222222, // Même fond que _buildNextBox
            child: Container(
              width: width,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12,
                vertical: AppSpacing.s10,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: dividerColor,
                      thickness: 1.2,
                      endIndent: 8,
                    ),
                  ),
                  Icon(current.$2, size: 18, color: accent),
                  const SizedBox(width: AppSpacing.s6),
                  Text(
                    current.$3,
                    style: TextStyle(
                      color: accent,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: dividerColor,
                      thickness: 1.2,
                      indent: 8,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Menus ────────────────────────────────────────────────────────────────────

  RelativeRect _menuPositionAboveButton(
    BuildContext btnContext,
    int itemCount,
  ) {
    final RenderBox button = btnContext.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;

    final Offset topLeft = button.localToGlobal(Offset.zero, ancestor: overlay);
    final Size btnSize = button.size;
    final Size screen = overlay.size;

    // Hauteur d'un item (cf. AppPopupMenuItem) + padding vertical du menu (2 x 8)
    final double itemHeight = isDesktop() ? 32.0 : kMinInteractiveDimension;
    final double estimatedMenuHeight = (itemCount * itemHeight) + 16.0;

    // Le bas du menu est collé juste au-dessus du bouton (petit espace de 4 px)
    final double top = (topLeft.dy - estimatedMenuHeight - 4.0).clamp(
      0.0,
      screen.height,
    );

    // Aligné sur le bord droit du bouton (le menu est recalé si besoin par Flutter)
    return RelativeRect.fromLTRB(
      topLeft.dx + btnSize.width,
      top,
      screen.width - (topLeft.dx + btnSize.width),
      screen.height - top,
    );
  }

  String _getLoopText(int loopMode) {
    if (loopMode == 0) return i18n().label_off;
    if (loopMode == 1) return i18n().label_repeat_one_short;
    if (loopMode == 2) return i18n().label_repeat_all_short;
    return '';
  }

  String _buildLoopLabel() =>
      '${i18n().label_repeat} · ${_getLoopText(_currentLoopModeNotifier.value)}';

  String buildSpeedLabel() {
    final double speed = _speedNotifier.value;
    final speedStr = speed == 1.0
        ? i18n().label_playback_speed_normal(
            '${speed.toStringAsFixed(1).replaceAll('.', ',')}x',
          )
        : '${speed.toStringAsFixed(1).replaceAll('.', ',')}x';
    return i18n().label_playback_speed_colon(speedStr);
  }

  String _buildResolutionLabel() =>
      '${i18n().message_select_video_size_title} · ${_currentResolutionNotifier.value}';

  AppPopupMenuItem<double> _speedItem(double speed) {
    return AppPopupMenuItem<double>(
      value: speed,
      child: menuRow(JwIcons.play, ValueListenableBuilder<double>(
        valueListenable: _speedNotifier,
        builder: (context, currentSpeed, _) {
          final bool isSelected = speed == currentSpeed;
          return Text(
            speed == 1.0
                ? i18n().label_playback_speed_normal(1.0)
                : '${speed.toStringAsFixed(1).replaceAll('.', ',')}x',
            style: TextStyle(
              color: isSelected
                  ? Theme.of(context).primaryColor
                  : Theme.of(context).brightness == Brightness.dark
                  ? AppColors.white
                  : AppColors.black,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          );
        },
      )),
    );
  }

  AppPopupMenuItem<String> _resolutionItem(String resolution) {
    return AppPopupMenuItem<String>(
      value: resolution,
      child: menuRow(JwIcons.video, ValueListenableBuilder<String>(
        valueListenable: _currentResolutionNotifier,
        builder: (context, currentRes, _) {
          return Text(
            resolution,
            style: TextStyle(
              color: currentRes == resolution
                  ? Theme.of(context).primaryColor
                  : Theme.of(context).brightness == Brightness.dark
                  ? AppColors.white
                  : AppColors.black,
              fontWeight: currentRes == resolution
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          );
        },
      )),
    );
  }

  AppPopupMenuItem<int> _loopItem(int loopMode) {
    return AppPopupMenuItem<int>(
      value: loopMode,
      child: menuRow(JwIcons.arrows_loop, ValueListenableBuilder<int>(
        valueListenable: _currentLoopModeNotifier,
        builder: (context, currentLoop, _) {
          return Text(
            _getLoopText(loopMode),
            style: TextStyle(
              color: currentLoop == loopMode
                  ? Theme.of(context).primaryColor
                  : Theme.of(context).brightness == Brightness.dark
                  ? AppColors.white
                  : AppColors.black,
              fontWeight: currentLoop == loopMode
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          );
        },
      )),
    );
  }

  Future<void> _showResolutionMenu(BuildContext btnContext) async {
    if (_onlineFiles.isEmpty) {
      showBottomMessage('Résolutions non disponibles pour cette vidéo.');
      return;
    }

    final selectedResolution = await showMenu<String>(
      context: context,
      position: _menuPositionAboveButton(
        btnContext,
        1 + _availableResolutions.length, // 'Auto' + résolutions disponibles
      ),
      popUpAnimationStyle: AnimationStyle(
        curve: Curves.fastLinearToSlowEaseIn,
        duration: const Duration(milliseconds: 200),
        reverseCurve: Curves.fastLinearToSlowEaseIn,
        reverseDuration: const Duration(milliseconds: 200),
      ),
      items: <PopupMenuEntry<String>>[
        _resolutionItem('Auto'),
        ..._availableResolutions.map((res) => _resolutionItem(res)),
      ],
    );

    if (selectedResolution != null) {
      // Mémorisé comme résolution favorite pour les prochaines vidéos ('Auto' = aucun favori, choix selon le débit)
      await AppSharedPreferences().setPreferredVideoResolution(
        selectedResolution == 'Auto' ? null : selectedResolution,
      );
      await _playOnlineResolution(
        selectedResolution == 'Auto' ? null : selectedResolution,
        keepPosition: true,
      );
    }

    GlobalKeyService.mainPageKey.currentState!.togglePopMenuOpen(false);
    _startControlsTimer();
  }

  Future<void> _showLoopMenu(BuildContext btnContext) async {
    final selectedLoop = await showMenu<int>(
      context: context,
      position: _menuPositionAboveButton(btnContext, 3),
      items: <PopupMenuEntry<int>>[_loopItem(0), _loopItem(1), _loopItem(2)],
    );

    if (selectedLoop != null) {
      _currentLoopModeNotifier.value = selectedLoop;
      AppSharedPreferences().setVideoLoopMode(selectedLoop);
      if (selectedLoop == 0) {
        await _player.setPlaylistMode(PlaylistMode.none);
      } else if (selectedLoop == 1) {
        await _player.setPlaylistMode(PlaylistMode.single);
      } else if (selectedLoop == 2) {
        await _player.setPlaylistMode(PlaylistMode.loop);
      }
    }

    GlobalKeyService.mainPageKey.currentState!.togglePopMenuOpen(false);
    _startControlsTimer();
  }

  Widget _buildSettingsMenu() {
    return Builder(
      builder: (btnContext) {
        return _noHover(
          IconButton(
            icon: const Icon(JwIcons.gear, size: 22, color: AppColors.white),
            onPressed: () async {
              GlobalKeyService.mainPageKey.currentState!.togglePopMenuOpen(
                true,
              );
              _timer?.cancel();

              final media = _currentCoreMedia.media;
              final bool isCastConnected =
                  GoogleCastSessionManager.instance.connectionState ==
                  GoogleCastConnectState.connected;

              final selected = await showMenu<String>(
                context: context,
                position: _menuPositionAboveButton(
                  btnContext,
                  5 +
                      (_currentPlaylistItem != null &&
                              !_isImageModeNotifier.value
                          ? 1
                          : 0) +
                      (isMobile() ? 1 : 0),
                ),
                constraints: const BoxConstraints(minWidth: 180.0),
                popUpAnimationStyle: AnimationStyle(
                  curve: Curves.fastLinearToSlowEaseIn,
                  duration: const Duration(milliseconds: 200),
                  reverseCurve: Curves.fastLinearToSlowEaseIn,
                  reverseDuration: const Duration(milliseconds: 200),
                ),
                items: [
                  AppPopupMenuItem<String>(
                    value: 'share',
                    child: Row(
                      children: [
                        const Icon(JwIcons.share),
                        const SizedBox(width: AppSpacing.s10),
                        Text(i18n().action_share),
                      ],
                    ),
                  ),
                  AppPopupMenuItem<String>(
                    value: 'playlist',
                    child: Row(
                      children: [
                        const Icon(JwIcons.list_plus),
                        const SizedBox(width: AppSpacing.s10),
                        Text(i18n().action_add_to_playlist),
                      ],
                    ),
                  ),

                  if (_currentPlaylistItem != null &&
                      !_isImageModeNotifier.value)
                    AppPopupMenuItem<String>(
                      value: 'cut',
                      child: Row(
                        children: [
                          const Icon(JwIcons.scissors),
                          const SizedBox(width: AppSpacing.s10),
                          Text(i18n().action_trim),
                        ],
                      ),
                    ),

                  AppPopupMenuItem<String>(
                    value: 'speed',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(JwIcons.speedometer),
                            const SizedBox(width: AppSpacing.s8),
                            ValueListenableBuilder<double>(
                              valueListenable: _speedNotifier,
                              builder: (_, _, _) => Text(buildSpeedLabel()),
                            ),
                          ],
                        ),
                        const Icon(JwIcons.chevron_right),
                      ],
                    ),
                  ),
                  AppPopupMenuItem<String>(
                    value: 'resolution',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(JwIcons.video_encoding),
                            const SizedBox(width: AppSpacing.s10),
                            ValueListenableBuilder<String>(
                              valueListenable: _currentResolutionNotifier,
                              builder: (_, _, _) =>
                                  Text(_buildResolutionLabel()),
                            ),
                          ],
                        ),
                        const Icon(JwIcons.chevron_right),
                      ],
                    ),
                  ),
                  AppPopupMenuItem<String>(
                    value: 'loop',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(JwIcons.arrows_loop),
                            const SizedBox(width: AppSpacing.s10),
                            ValueListenableBuilder<int>(
                              valueListenable: _currentLoopModeNotifier,
                              builder: (_, _, _) => Text(_buildLoopLabel()),
                            ),
                          ],
                        ),
                        const Icon(JwIcons.chevron_right),
                      ],
                    ),
                  ),

                  // Chromecast (mobile uniquement) : connecter / déconnecter
                  if (isMobile())
                    AppPopupMenuItem<String>(
                      value: 'cast',
                      child: Row(
                        children: [
                          Icon(
                            isCastConnected ? JwIcons.cast_connected : JwIcons.cast,
                            color: isCastConnected ? Colors.blue : null,
                          ),
                          const SizedBox(width: AppSpacing.s10),
                          Text(
                            isCastConnected
                                ? 'Arrêter la diffusion'
                                : 'Diffuser sur un appareil',
                          ),
                        ],
                      ),
                    ),
                ],
              );

              if (selected == 'cast') {
                if (isCastConnected) {
                  await GoogleCastSessionManager.instance
                      .endSessionAndStopCasting();
                } else {
                  _showCastDevicePicker();
                }
              } else if (selected == 'share') {
                final ts = formatTs(
                  _positionNotifier.value,
                  _durationNotifier.value.inSeconds.toDouble(),
                );
                if (mounted) await showMediaShareDialog(context, media, ts: ts);
              } else if (selected == 'playlist') {
                if (mounted) showAddItemToPlaylistDialog(context, media);
              } else if (selected == 'speed') {
                final speedVal = await showMenu<double>(
                  context: context,
                  position: _menuPositionAboveButton(btnContext, 12),
                  constraints: const BoxConstraints(minWidth: 160.0),
                  popUpAnimationStyle: AnimationStyle(
                    curve: Curves.fastLinearToSlowEaseIn,
                    duration: const Duration(milliseconds: 200),
                    reverseCurve: Curves.fastLinearToSlowEaseIn,
                    reverseDuration: const Duration(milliseconds: 200),
                  ),
                  items: [
                    _speedItem(2.0),
                    _speedItem(1.8),
                    _speedItem(1.6),
                    _speedItem(1.4),
                    _speedItem(1.2),
                    _speedItem(1.1),
                    _speedItem(1.0),
                    _speedItem(0.9),
                    _speedItem(0.8),
                    _speedItem(0.7),
                    _speedItem(0.6),
                    _speedItem(0.5),
                  ],
                );
                if (speedVal != null) setSpeed(speedVal);
              } else if (selected == 'resolution') {
                await _showResolutionMenu(btnContext);
              } else if (selected == 'loop') {
                await _showLoopMenu(btnContext);
              } else if (selected == 'cut') {
                final item = _currentPlaylistItem;
                if (item != null) {
                  // Fichier local si disponible, sinon le média est lu en streaming.
                  final String? filePath =
                      item.independentMedia?.getMediaFile()?.path ??
                      (media.isDownloadedNotifier.value
                          ? media.filePath
                          : null);

                  final String? mime = item.independentMedia?.mimeType;
                  final bool isAudio =
                      media is Audio || (mime?.startsWith('audio/') ?? false);

                  showPage(
                    PlaylistTrimPage(
                      item: item,
                      filePath: filePath,
                      media: media,
                      isAudio: isAudio,
                      onSaved: () async {
                        // Recharge l'élément pour appliquer la nouvelle découpe.
                        final resolved = await resolvePlaylistItem(item);
                        if (resolved != null && mounted)
                          await loadMedia(resolved);
                      },
                    ),
                  );
                }
              }

              GlobalKeyService.mainPageKey.currentState!.togglePopMenuOpen(
                false,
              );
              _startControlsTimer();
            },
          ),
        );
      },
    );
  }

  // ── Pochette audio ──────────────────────────────────────────────────────────

  Widget _buildAudioCover(BuildContext context) {
    final media = _currentCoreMedia.media;
    final String? source =
        (media.imagePath != null && media.imagePath!.isNotEmpty)
        ? media.imagePath
        : (media.images?.squareFullSizeImageUrl ??
              media.images?.squareImageUrl ??
              media.images?.extraWideImageUrl ??
              media.images?.wideImageUrl);

    final double side = (MediaQuery.of(context).size.shortestSide * 0.8)
        .clamp(160.0, 520.0)
        .toDouble();

    final Widget placeholder = Container(
      width: side,
      height: side,
      color: AppColors.grey292929,
      child: const Icon(
        JwIcons.headphones__simple,
        color: AppColors.white,
        size: 80,
      ),
    );

    Widget image;
    if (source == null || source.isEmpty) {
      image = placeholder;
    } else if (source.startsWith('http')) {
      image = Image.network(
        source,
        width: side,
        height: side,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      image = Image.file(
        File(
          source.startsWith('file://')
              ? Uri.parse(source).toFilePath()
              : source,
        ),
        width: side,
        height: side,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }

    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r8),
        child: image,
      ),
    );
  }

  // ── Layout empilé (écran non large + panneau) ──────────────────────────────

  /// Hauteur réservée aux contrôles sous la vidéo en mode empilé.
  static const double _stackedControlsHeight = 110.0;

  /// Layout empilé (vidéo en haut, panneau dessous) : uniquement en portrait sur petit écran.
  /// En paysage (même sur mobile) la vidéo reste entière et le panneau se place à droite, par-dessus.
  bool get _isStacked {
    if (_sidePanel == null || AppDimensions.isLargeScreen()) return false;
    final size = MediaQuery.maybeOf(context)?.size;
    return size != null && size.height > size.width;
  }

  double _stackedVideoTop() => kToolbarHeight + AppDimensions.getTopPadding();

  /// Part de la hauteur 16:9 réservée à la vidéo (le reste va au panneau des marqueurs).
  static const double _stackedVideoScale = 1.0;

  double _stackedVideoHeight(BuildContext context) =>
      MediaQuery.of(context).size.width * 9 / 16 * _stackedVideoScale;

  /// Mode normal : plein écran. Mode empilé : boîte 16:9 sous l'AppBar.
  Widget _videoPlacement(BuildContext context, bool stacked, Widget child) {
    if (!stacked) return Positioned.fill(child: child);
    return Positioned(
      top: _stackedVideoTop(),
      left: 0,
      right: 0,
      height: _stackedVideoHeight(context),
      child: child,
    );
  }

  bool? _navStacked;

  /// Layout empilé : la barre de navigation a un espace dédié (opaque, sous le panneau) et suit les contrôles.
  /// Autres layouts : elle reste transparente, par-dessus la vidéo.
  void _syncNavBarForLayout(bool stacked) {
    if (_navStacked == stacked) return;
    _navStacked = stacked;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = GlobalKeyService.mainPageKey.currentState;
      state?.toggleNavBarTransparent(!stacked);
      if (stacked)
        state?.toggleNavBarVisibility(_controlsVisibleNotifier.value);
    });
  }

  /// Hors layout empilé la barre du bas doit toujours être transparente par-dessus la vidéo.
  /// Si le drapeau est retombé à « opaque » (rotation, reconstruction de la page, course avec
  /// un retour de page…), on le rétablit au lieu de laisser un fond gris sous le lecteur.
  void _ensureNavBarTransparent() {
    final state = GlobalKeyService.mainPageKey.currentState;
    if (state == null) return;
    final list = state.navBarIsTransparentNotifier.value;
    final i = state.currentNavigationBottomBarIndex.value;
    if (i >= list.length || list[i]) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      GlobalKeyService.mainPageKey.currentState?.toggleNavBarTransparent(true);
    });
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    _hasBuilt = true;
    final bool stacked = _isStacked;
    if (_sidePanel != null) {
      _syncNavBarForLayout(stacked);
    } else if (_navStacked == true) {
      _syncNavBarForLayout(false); // le média suivant n'a pas de panneau : la barre de navigation redevient transparente
    }
    if (!stacked) _ensureNavBarTransparent();
    return Focus(
      autofocus: true,
      onKeyEvent: (FocusNode node, KeyEvent event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;

        final key = event.logicalKey;
        final bool isMac = Theme.of(context).platform == TargetPlatform.macOS;
        final bool isModifierPressed = isMac
            ? HardwareKeyboard.instance.isMetaPressed
            : HardwareKeyboard.instance.isControlPressed;

        if (isModifierPressed) {
          if (key == LogicalKeyboardKey.arrowLeft) {
            _previousItem();
            return KeyEventResult.handled;
          } else if (key == LogicalKeyboardKey.arrowRight) {
            _nextItem();
            return KeyEventResult.handled;
          } else if (key == LogicalKeyboardKey.arrowUp) {
            setSpeed(_speedNotifier.value + 0.1);
            return KeyEventResult.handled;
          } else if (key == LogicalKeyboardKey.arrowDown) {
            setSpeed(_speedNotifier.value - 0.1);
            return KeyEventResult.handled;
          }
        }

        if (!isWeb() && isDesktop()) {
          if (key == LogicalKeyboardKey.escape && _isFullScreenNotifier.value) {
            toggleFullscreen();
            return KeyEventResult.handled;
          }
          if (key == LogicalKeyboardKey.keyF) {
            toggleFullscreen();
            return KeyEventResult.handled;
          }
        }

        if (key == LogicalKeyboardKey.space) {
          _togglePlayPause();
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowLeft) {
          _seekBackward();
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowRight) {
          _seekForward();
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowUp) {
          _setVolume(_player.state.volume + 10.0);
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowDown) {
          _setVolume(_player.state.volume - 10.0);
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: AppPage(
        isWebview: true,
        reserveSystemBars: false,
        backgroundColor: AppColors.black,
        body: Stack(
          // Layout empilé : tous les enfants visibles sont des Positioned ; les seuls enfants non positionnés
          // sont des SizedBox.shrink() -> sans expand la Stack mesurerait 0x0 et rien ne s'afficherait.
          fit: stacked ? StackFit.expand : StackFit.loose,
          children: [
            // ── Vidéo (fullscreen natif media_kit_video) ──
            _videoPlacement(
              context,
              stacked,
              Center(
                // Ce Center va calibrer la taille de la Stack sur la taille réelle de la vidéo
                child: ValueListenableBuilder<bool>(
                  valueListenable: _isInitializedNotifier,
                  builder: (context, isInitialized, child) {
                    if (_videoController == null || !isInitialized) {
                      return getLoadingWidget(Theme.of(context).primaryColor);
                    }

                    // Audio : pas d'image vidéo, on affiche la pochette en grand au centre.
                    if (_currentCoreMedia.media is Audio) {
                      return _buildAudioCover(context);
                    }

                    // Image (playlist) : tout l'espace disponible, quel que soit son format (portrait compris),
                    // au lieu d'une boîte 16/9 dans laquelle une image en portrait paraît minuscule.
                    if (_currentCoreMedia.isImage) {
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final Size screen = MediaQuery.sizeOf(context);
                          return SizedBox(
                            width: constraints.hasBoundedWidth ? constraints.maxWidth : screen.width,
                            height: constraints.hasBoundedHeight ? constraints.maxHeight : screen.height,
                            child: Image.file(
                              File(_currentCoreMedia.imagePath!),
                              key: ValueKey(_currentCoreMedia.imagePath),
                              fit: BoxFit.contain,
                            ),
                          );
                        },
                      );
                    }

                    // On récupère le ratio réel de la vidéo (ex: 16/9)
                    // S'il n'est pas dispo, on met 16/9 par défaut.
                    final double aspectRatio = 16.0 / 9.0;

                    return AspectRatio(
                      aspectRatio: aspectRatio, // Force TOUT le bloc à faire la taille exacte du film
                      child: Stack(
                        clipBehavior: Clip.none, // Permet aux contrôles de déborder si nécessaire
                        children: [
                          // 1. La vidéo (qui prend exactement la taille du AspectRatio)
                          ValueListenableBuilder<bool>(
                            valueListenable: _isImageModeNotifier,
                            builder: (context, isImage, _) {
                              if (isImage &&
                                  _currentCoreMedia.imagePath != null) {
                                return Image.file(
                                  File(_currentCoreMedia.imagePath!),
                                  fit: BoxFit.contain,
                                  height: double.infinity,
                                  width: double.infinity,
                                );
                              } else {
                                return Video(
                                  controller: _videoController!,
                                  controls: NoVideoControls,
                                  subtitleViewConfiguration:
                                      const SubtitleViewConfiguration(
                                        visible: false,
                                      ),
                                );
                              }
                            },
                          ),

                          // 2. Les sous-titres calés sur le bas de cette vidéo
                          Positioned.fill(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: _subtitlesEnabledNotifier,
                              builder: (context, subsEnabled, _) {
                                if (!subsEnabled)
                                  return const SizedBox.shrink();

                                return ValueListenableBuilder<bool>(
                                  valueListenable: _controlsVisibleNotifier,
                                  builder: (context, controlsAreVisible, child) {
                                    // 1. Tes variables de padding pour les contrôles
                                    final systemPadding = MediaQuery.of(context)
                                        .viewPadding
                                        .bottom;
                                    final controlsPadding =
                                        systemPadding +
                                        (isDesktop() ? 0 : kBottomNavigationBarHeight) +
                                        80;

                                    // 2. Calcul de la hauteur de l'espace vide sous la vidéo
                                    final screenSize = MediaQuery.of(context)
                                        .size;
                                    final double aspectRatio = 16 / 9;

                                    // On calcule la hauteur que prend REELLEMENT la vidéo à l'écran
                                    double videoDisplayHeight =
                                        screenSize.width / aspectRatio;
                                    if (videoDisplayHeight >
                                        screenSize.height) {
                                      videoDisplayHeight = screenSize.height;
                                    }

                                    // L'espace noir total (haut + bas) divisé par 2 = l'espace noir juste en bas
                                    final bottomEmptySpace =
                                        (screenSize.height -
                                            videoDisplayHeight) /
                                        2;

                                    // 3. Logique de positionnement demandée :
                                    // Si les contrôles sont visibles ET qu'ils montent plus haut que l'espace vide,
                                    // on calcule de combien ils dépassent sur la vidéo pour remonter d'autant + une marge (16.0).
                                    double bottomPadding = 16.0;

                                    if (controlsAreVisible &&
                                        controlsPadding > bottomEmptySpace) {
                                      // Les contrôles cachent le bas de la vidéo, on décale les sous-titres juste au-dessus d'eux
                                      bottomPadding =
                                          (controlsPadding - bottomEmptySpace) +
                                          16.0;
                                    }

                                    return Align(
                                      alignment: Alignment.bottomCenter,
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        padding: EdgeInsets.only(
                                          bottom: bottomPadding,
                                        ),
                                        child: SubtitleView(
                                          controller: _videoController!,
                                          configuration:
                                              const SubtitleViewConfiguration(
                                                style: TextStyle(
                                                  color: AppColors.white,
                                                  fontSize: 50,
                                                  fontWeight: FontWeight.w500,
                                                  backgroundColor:
                                                      AppColors.black,
                                                ),
                                                textAlign: TextAlign.center,
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: AppSpacing.s16,
                                                  vertical: AppSpacing.s4,
                                                ),
                                              ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // ── Overlay vitesse temporaire ──
            ValueListenableBuilder<double?>(
              valueListenable: _tempSpeedDisplayNotifier,
              builder: (context, tempSpeed, child) {
                if (tempSpeed == null) return const SizedBox.shrink();

                return Positioned(
                  top: 100,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s15,
                        vertical: AppSpacing.s8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(AppRadius.r10),
                      ),
                      child: Text(
                        i18n().label_playback_speed_colon(
                          tempSpeed.toStringAsFixed(1).replaceAll('.', ','),
                        ),
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // ── Overlay saut ──
            ValueListenableBuilder<int?>(
              valueListenable: _seekDirectionNotifier,
              builder: (context, direction, child) {
                if (direction == null) return const SizedBox.shrink();

                final isForward = direction == 1;
                final icon = isForward
                    ? skipIcon(forward: true)
                    : skipIcon(forward: false);
                final alignment = isForward
                    ? Alignment.centerRight
                    : Alignment.centerLeft;

                return _videoPlacement(
                  context,
                  stacked,
                  Align(
                    alignment: alignment,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s20,
                      ),
                      child: AnimatedOpacity(
                        opacity: 1.0,
                        duration: const Duration(milliseconds: 150),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.black.withValues(alpha: 0.6),
                          ),
                          child: Icon(icon, color: AppColors.white, size: 50.0),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // ── AppBar ──
            ListenableBuilder(
              listenable: Listenable.merge([
                _controlsVisibleNotifier,
                _isImageModeNotifier,
              ]),
              builder: (context, child) {
                final bool controlsVisible = _controlsVisibleNotifier.value;
                return Visibility(
                  visible: controlsVisible,
                  child: Stack(
                    children: [
                      // ── Gradient de fond (Ombre) ──
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 140.0,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.black.withValues(alpha: 0.8),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // L'AppBar est transparente : la vidéo passe dessous (seul le dégradé ci-dessus assure la lisibilité).

                      // ── Ton AppBar original ──
                      Positioned(
                        top: AppDimensions.getTopPadding(),
                        left: 0,
                        right: 0,
                        child: widget.appBarOverride != null
                            ? widget.appBarOverride!(context)
                            : MainAppBar(
                                backgroundColor: Colors.transparent,
                                iconsColor: AppColors.white,
                                titleWidget:
                                    widget.appBarTitle ??
                                    ValueListenableBuilder<String>(
                                      valueListenable: _titleNotifier,
                                      builder: (context, title, _) {
                                        return Text(
                                          title,
                                          style: const TextStyle(
                                            color: AppColors.white,
                                            fontSize: 18,
                                          ),
                                        );
                                      },
                                    ),
                                actions: widget.appBarActionsBuilder != null
                                    ? widget.appBarActionsBuilder!(context)
                                    : [
                                        // Pas de choix de langue pour une image
                                        if (!_isImageModeNotifier.value)
                                          IconTextButton(
                                            icon: const Icon(JwIcons.language),
                                            text: i18n().action_languages,
                                            onPressed: (buildContext) async {
                                              final media = currentMedia;
                                              if (media is Audio) {
                                                await showAudioLanguageDialog(
                                                  buildContext,
                                                  media,
                                                );
                                              } else {
                                                await showVideoLanguageDialog(
                                                  buildContext,
                                                  media as v.Video,
                                                );
                                              }
                                              await _player.pause();
                                            },
                                          ),
                                        IconTextButton(
                                          icon: const Icon(
                                            JwIcons.arrow_circular_left_clock,
                                          ),
                                          text: i18n().action_history,
                                          onPressed: (ctx) => HistoryDatabase()
                                              .showHistoryDialog(ctx),
                                        ),
                                        IconTextButton(
                                          icon: const Icon(JwIcons.share),
                                          text: i18n().action_share,
                                          onPressed: (ctx) =>
                                              showMediaShareDialog(
                                                context,
                                                currentMedia,
                                              ),
                                        ),
                                        if (HomeWidgetService().canPin)
                                          IconTextButton(
                                            icon: const Icon(JwIcons.article),
                                            text: i18n().widget_add_to_home,
                                            onPressed: (ctx) => HomeWidgetPin.pinMedia(context, currentMedia),
                                          ),
                                      ],
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),

            ValueListenableBuilder(
              valueListenable: _controlsVisibleNotifier,
              builder: (context, controlsVisible, child) {
                final double appBarHeight = kToolbarHeight;
                final double topSafeArea = AppDimensions.getTopPadding();
                final double totalTopZone = appBarHeight + topSafeArea;
                final double bottomSafeArea = AppDimensions.getBottomPadding();
                final double bottomControlsHeight = bottomSafeArea + 130.0;

                return Positioned(
                  top: controlsVisible ? totalTopZone : 0,
                  bottom: controlsVisible ? bottomControlsHeight : 0,
                  left: 0,
                  right: 0,
                  child: MouseRegion(
                    // onEnter est aussi déclenché à l'ouverture de la page quand la souris est déjà au-dessus
                    // (sans bouger) : il ne doit pas afficher les barres, comme sur mobile.
                    // Seul un vrai déplacement de la souris (onHover) les affiche.
                    onEnter: (_) {
                      if (_controlsVisibleNotifier.value) _timer?.cancel();
                    },
                    onHover: (event) {
                      // Ignore les événements synthétiques sans déplacement réel.
                      if (event.delta == Offset.zero) return;
                      _controlsVisibleNotifier.value = true;
                      _timer?.cancel();
                    },
                    onExit: (_) {
                      _startControlsTimer();
                    },
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (PointerDownEvent event) {
                        _activePointers++;
                        _timer?.cancel();
                        _justDidTwoFingerAction = false;

                        _lastDragPosition = event.position.dy;
                        _hasSpeedBeenAdjusted = false;
                        _isDragging = false;

                        if (_activePointers == 2) {
                          _isDragging = false;
                          _justDidTwoFingerAction = true;

                          _controlsVisibleNotifier.value = true;
                          GlobalKeyService.mainPageKey.currentState!
                              .toggleNavBarVisibility(true);

                          _togglePlayPause();
                        }
                      },
                      onPointerMove: (PointerMoveEvent event) {
                        if (_videoController != null && _activePointers == 1) {
                          final deltaY = event.position.dy - _lastDragPosition;
                          const double threshold = 30.0;

                          if (deltaY.abs() > 5.0) {
                            _isDragging = true;
                          }

                          if (_hasSpeedBeenAdjusted) return;
                          if (_justDidTwoFingerAction) return;

                          if (deltaY.abs() >= threshold) {
                            double newSpeed = _speedNotifier.value;
                            if (deltaY < -threshold) {
                              newSpeed += 0.1;
                            } else if (deltaY > threshold) {
                              newSpeed -= 0.1;
                            }

                            setSpeed(newSpeed);
                            _lastDragPosition = event.position.dy;
                            _hasSpeedBeenAdjusted = true;
                          }
                        }
                      },
                      onPointerUp: (PointerUpEvent event) {
                        if (!mounted) return;
                        _activePointers--;

                        if (_activePointers == 0) {
                          if (_justDidTwoFingerAction) {
                            _justDidTwoFingerAction = false;
                            _startControlsTimer();
                            return;
                          }

                          if (!_isDragging) {
                            final now = DateTime.now();

                            final double appBarHeight = kToolbarHeight;
                            final double topSafeArea = MediaQuery.of(context)
                                .padding
                                .top;
                            final double totalTopZone =
                                appBarHeight + topSafeArea;

                            const double bottomControlsHeight = 130.0;
                            final double screenHeight = MediaQuery.of(context)
                                .size
                                .height;
                            final double totalBottomZoneStart =
                                screenHeight - bottomControlsHeight;

                            final double tapY = event.position.dy;
                            final double tapX = event.position.dx;
                            final bool isTapInControlZone =
                                tapY < totalTopZone ||
                                tapY > totalBottomZoneStart;

                            if (_lastTapTime != null &&
                                now.difference(_lastTapTime!) <
                                    _doubleTapTimeout &&
                                !isTapInControlZone) {
                              _doubleTapTimer?.cancel();

                              final widgetWidth = MediaQuery.of(context)
                                  .size
                                  .width;

                              if (_videoController != null &&
                                  !_isImageModeNotifier.value) {
                                if (tapX > widgetWidth / 2) {
                                  _seekForward();
                                } else {
                                  _seekBackward();
                                }
                              }

                              _lastTapTime = null;
                              _startControlsTimer();
                              return;
                            }

                            _doubleTapTimer?.cancel();

                            _doubleTapTimer = Timer(_doubleTapTimeout, () {
                              if (!_isPageActive) return;

                              _lastTapTime = null;
                              _doubleTapTimer = null;

                              if (_controlsVisibleNotifier.value &&
                                  isTapInControlZone) {
                                _startControlsTimer();
                                return;
                              }

                              final newVisibility =
                                  !_controlsVisibleNotifier.value;

                              _controlsVisibleNotifier.value = newVisibility;
                              GlobalKeyService.mainPageKey.currentState!
                                  .toggleNavBarVisibility(newVisibility);

                              if (newVisibility) {
                                _startControlsTimer();
                              } else {
                                _timer?.cancel();
                              }
                            });

                            _lastTapTime = now;
                            return;
                          }

                          if (_isDragging) {
                            _isDragging = false;
                            return;
                          }

                          _startControlsTimer();
                        }

                        if (_isDragging) {
                          _isDragging = false;
                          return;
                        }

                        _startControlsTimer();
                      },
                      onPointerCancel: (PointerCancelEvent event) {
                        _activePointers = 0;
                        _isDragging = false;
                      },
                      child: Container(
                        color: Colors.transparent,
                      ), // Remplit uniquement la zone centrale allouée
                    ),
                  ),
                );
              },
            ),

            // 3. Overlay play/pause central
            ValueListenableBuilder<bool>(
              valueListenable: _controlsVisibleNotifier,
              builder: (context, controlsVisible, child) {
                // Le Positioned est maintenant bien placé directement dans le Stack
                return _videoPlacement(
                  context,
                  stacked,
                  IgnorePointer(
                    ignoring: !controlsVisible,
                    child: Center(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _isPlayingNotifier,
                        builder: (context, isPlaying, innerChild) {
                          return AnimatedOpacity(
                            duration: const Duration(milliseconds: 50),
                            opacity: controlsVisible ? 1.0 : 0.0,
                            child: Material(
                              color: AppColors.black.withValues(alpha: 0.55),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                splashColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                focusColor: Colors.transparent,
                                onTap: _togglePlayPause,
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.s8),
                                  child: Icon(
                                    isPlaying
                                        ? JwIcons.pause__bold
                                        : JwIcons.play__fill,
                                    color: AppColors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),

            // ── Panneau latéral (facultatif) : par-dessus la vidéo, masqué avec les barres ──
            if (_sidePanel != null && !stacked)
              ValueListenableBuilder<bool>(
                valueListenable: _controlsVisibleNotifier,
                builder: (context, controlsVisible, child) {
                  final double topZone =
                      kToolbarHeight + AppDimensions.getTopPadding();
                  final double bottomZone =
                      AppDimensions.getBottomPadding() +
                      (isDesktop() ? 0 : kBottomNavigationBarHeight) +
                      120.0;
                  final double screenWidth = MediaQuery.of(context).size.width;
                  final double panelWidth = (screenWidth * 0.62)
                      .clamp(220.0, 340.0)
                      .toDouble();

                  return PositionedDirectional(
                    top: topZone,
                    bottom: bottomZone,
                    end: 0,
                    width: panelWidth,
                    child: IgnorePointer(
                      ignoring: !controlsVisible,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 150),
                        opacity: controlsVisible ? 1.0 : 0.0,
                        child: child,
                      ),
                    ),
                  );
                },
                child: MouseRegion(
                  onEnter: (_) {
                    if (_controlsVisibleNotifier.value) _timer?.cancel();
                  },
                  onHover: (event) {
                    if (event.delta == Offset.zero) return;
                    _controlsVisibleNotifier.value = true;
                    _timer?.cancel();
                  },
                  onExit: (_) => _startControlsTimer(),
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    // Tant qu'on touche / fait défiler le panneau, les barres restent affichées
                    onPointerDown: (_) => _timer?.cancel(),
                    onPointerUp: (_) => _startControlsTimer(),
                    onPointerCancel: (_) => _startControlsTimer(),
                    child: ClipRect(
                      child: ColoredBox(
                        color: AppColors.black.withValues(alpha: 0.4),
                        child: _sidePanel!,
                      ),
                    ),
                  ),
                ),
              ),

            // ── Panneau empilé : sous la vidéo et ses contrôles (écran non large) ──
            if (_sidePanel != null && stacked)
              Positioned(
                // Les contrôles se superposent au bas de la vidéo : le panneau commence juste sous la vidéo
                top: _stackedVideoTop() + _stackedVideoHeight(context),
                left: 0,
                right: 0,
                bottom: 0,
                child: ColoredBox(
                  color: AppColors.black,
                  // Espace dédié à la barre de navigation tant que les contrôles sont affichés
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _controlsVisibleNotifier,
                    builder: (context, controlsVisible, child) => Padding(
                      padding: EdgeInsets.only(
                        bottom:
                            AppDimensions.getBottomPadding() +
                            (controlsVisible && !isDesktop()
                                ? kBottomNavigationBarHeight
                                : 0),
                      ),
                      child: child,
                    ),
                    child: _sidePanel!,
                  ),
                ),
              ),

            // ── Bouton flottant "Réduire" (sous l'AppBar) ──
            ValueListenableBuilder<bool>(
              valueListenable: _controlsVisibleNotifier,
              builder: (context, controlsVisible, _) {
                return Positioned.directional(
                  textDirection: Directionality.of(context),
                  top: kToolbarHeight + AppDimensions.getTopPadding() + 4,
                  start: 12,
                  child: Visibility(
                    visible: controlsVisible,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      splashColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      onTap: _minimizeVideo,
                      child: const Padding(
                        padding: EdgeInsets.all(AppSpacing.s8),
                        child: Icon(
                          JwIcons.screen_square_right,
                          color: AppColors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

            // ── « Suivant » + action de fin (sous la barre, à droite) ──
            ValueListenableBuilder<bool>(
              valueListenable: _controlsVisibleNotifier,
              builder: (context, controlsVisible, _) {
                final queue = widget.queue;
                final bool showNext = queue != null && queue.hasNext;
                final bool showEndAction =
                    queue != null && queue.supportsEndAction;

                if (!controlsVisible || (!showNext && !showEndAction))
                  return const SizedBox.shrink();

                return PositionedDirectional(
                  top: kToolbarHeight + AppDimensions.getTopPadding() + 4,
                  end: 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (showEndAction) _buildEndActionSelector(),
                      if (showNext) _buildNextBox(queue.nextTitle ?? ''),
                    ],
                  ),
                );
              },
            ),

            // ── Contrôles du bas ──
            ValueListenableBuilder<bool>(
              valueListenable: _controlsVisibleNotifier,
              builder: (context, controlsVisible, child) {
                final double systemBottomPadding = stacked
                    ? 0
                    : AppDimensions.getBottomPadding();
                final double contentpadding = AppDimensions.getContentPadding();
                final double bottomPadding = stacked
                    ? 0
                    : (isDesktop()
                          ? 0
                          : kBottomNavigationBarHeight + systemBottomPadding);

                final Widget controlsBar = SafeArea(
                  top: !stacked,
                  bottom: !stacked,
                  left: false,
                  right: false,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 0),
                    opacity: controlsVisible ? 1.0 : 0.0,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Stack(
                        children: [
                          // Contenu des contrôles (le dégradé de fond épouse
                          // exactement la hauteur du contenu, mobile comme desktop)
                          IgnorePointer(
                            ignoring: !controlsVisible,
                            child: Container(
                              width: double.infinity,
                              padding: EdgeInsets.only(
                                bottom: contentpadding / 2 - 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AppColors.black.withValues(alpha: 0.05),
                                    AppColors.black.withValues(alpha: 0.3),
                                    AppColors.black.withValues(alpha: 0.7),
                                  ],
                                  stops: const [0.0, 0.5, 1.0],
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // ── Slider de progression ──
                                  ValueListenableBuilder<double>(
                                    valueListenable: _positionNotifier,
                                    builder: (context, position, child) {
                                      return ValueListenableBuilder<Duration>(
                                        valueListenable: _durationNotifier,
                                        builder: (context, duration, _) {
                                          final double max = duration.inSeconds
                                              .toDouble()
                                              .clamp(1.0, double.infinity);
                                          return VideoSeekBar(
                                            value: position.clamp(0.0, max),
                                            max: max,
                                            activeColor: Theme.of(context)
                                                .primaryColor,
                                            onSeekStart: (_) {
                                              _isPositionSeeking = true;
                                              _timer?.cancel();
                                            },
                                            onSeekUpdate: (v) {
                                              _timer?.cancel();
                                              _positionNotifier.value = v;
                                            },
                                            onSeekEnd: (v) async {
                                              if (_isImageModeNotifier.value) {
                                                _imagePosition = v
                                                    .floorToDouble();
                                              } else {
                                                await _player.seek(
                                                  Duration(seconds: v.toInt()),
                                                );
                                              }
                                              _isPositionSeeking = false;
                                              _startControlsTimer();
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),

                                  // ── Ligne titre + durée ──
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: ((contentpadding / 2) - 2),
                                      left: contentpadding / 2 + 4,
                                      right: contentpadding / 2,
                                    ),
                                    child: Row(
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              JwIcons.stream,
                                              size: 14,
                                              color: AppColors.white,
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.s4,
                                            ),
                                            Text(
                                              i18n().label_streaming_media(''),
                                              style: const TextStyle(
                                                color: AppColors.white,
                                                fontSize: 14.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Expanded(
                                          child: ValueListenableBuilder<String>(
                                            valueListenable: _titleNotifier,
                                            builder: (_, title, _) => Text(
                                              title,
                                              style: const TextStyle(
                                                color: AppColors.white,
                                                fontSize: 14.5,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                            ),
                                          ),
                                        ),
                                        ValueListenableBuilder<double>(
                                          valueListenable: _positionNotifier,
                                          builder: (context, position, child) {
                                            return ValueListenableBuilder<
                                              Duration
                                            >(
                                              valueListenable:
                                                  _durationNotifier,
                                              builder: (_, duration, _) => Text(
                                                "${formatDuration(position)}/${formatDuration(duration.inSeconds.toDouble())}",
                                                style: const TextStyle(
                                                  color: AppColors.white,
                                                  fontSize: 15,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),

                                  // ── Boutons de contrôle ──
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: bottomPadding,
                                    ),
                                    child: Row(
                                      children: [
                                        // Play/Pause
                                        ValueListenableBuilder<bool>(
                                          valueListenable: _isPlayingNotifier,
                                          builder: (context, isPlaying, child) {
                                            return _noHover(
                                              IconButton(
                                                icon: Icon(
                                                  isPlaying
                                                      ? JwIcons.pause
                                                      : JwIcons.play,
                                                  size: 30,
                                                  color: AppColors.white,
                                                ),
                                                onPressed: _togglePlayPause,
                                              ),
                                            );
                                          },
                                        ),

                                        // -5 secondes
                                        _noHover(
                                          IconButton(
                                            splashRadius: 1,
                                            onPressed: _seekBackward,
                                            icon: Icon(skipIcon(forward: false),
                                              size: 25,
                                              color: AppColors.white,
                                            ),
                                          ),
                                        ),

                                        // +15 secondes
                                        _noHover(
                                          IconButton(
                                            splashRadius: 1,
                                            onPressed: _seekForward,
                                            icon: Icon(skipIcon(forward: true),
                                              size: 25,
                                              color: AppColors.white,
                                            ),
                                          ),
                                        ),

                                        // Précédent
                                        _noHover(
                                          IconButton(
                                            splashRadius: 1,
                                            onPressed: _previousItem,
                                            icon: const Icon(
                                              JwIcons.triangle_to_bar_left,
                                              size: 25,
                                              color: AppColors.white,
                                            ),
                                          ),
                                        ),

                                        // Suivant
                                        widget.hasNextListenable == null
                                            ? _buildNextButton(_hasNext)
                                            : ValueListenableBuilder<bool>(
                                                valueListenable:
                                                    widget.hasNextListenable!,
                                                builder: (
                                                  context,
                                                  hasNext,
                                                  _,
                                                ) => _buildNextButton(hasNext),
                                              ),

                                        // Volume
                                        ValueListenableBuilder<double>(
                                          valueListenable: _volumeNotifier,
                                          builder: (context, volume, child) {
                                            return _noHover(
                                              IconButton(
                                                icon: Icon(
                                                  volume == 0.0
                                                      ? JwIcons.sound_x
                                                      : JwIcons.sound,
                                                  color: AppColors.white,
                                                ),
                                                onPressed: () {
                                                  _setVolume(
                                                    volume == 0.0
                                                        ? AppSharedPreferences()
                                                              .getVideoVolume()
                                                        : 0.0,
                                                  );
                                                  _startControlsTimer();
                                                },
                                              ),
                                            );
                                          },
                                        ),

                                        const Spacer(flex: 1),

                                        // Sous-titres
                                        if (_videoController != null &&
                                            currentMedia is v.Video &&
                                            (currentMedia as v.Video)
                                                    .subtitles !=
                                                null)
                                          ValueListenableBuilder<bool>(
                                            valueListenable:
                                                _subtitlesEnabledNotifier,
                                            builder: (context, subsEnabled, _) {
                                              return _noHover(
                                                IconButton(
                                                  splashRadius: 1,
                                                  icon: Icon(
                                                    subsEnabled
                                                        ? JwIcons.caption
                                                        : JwIcons
                                                              .caption_crossed,
                                                    color: AppColors.white,
                                                  ),
                                                  onPressed: () async {
                                                    final newState =
                                                        !subsEnabled;
                                                    _subtitlesEnabledNotifier
                                                            .value =
                                                        newState;
                                                    AppSharedPreferences()
                                                        .setVideoSubtitlesEnabled(
                                                          newState,
                                                        );
                                                    if (newState) {
                                                      await _player
                                                          .setSubtitleTrack(
                                                            SubtitleTrack.auto(),
                                                          );
                                                    } else {
                                                      await _player
                                                          .setSubtitleTrack(
                                                            SubtitleTrack.no(),
                                                          );
                                                    }
                                                    _startControlsTimer();
                                                  },
                                                ),
                                              );
                                            },
                                          ),

                                        // Plein écran (officiel media_kit_video)
                                        ValueListenableBuilder<bool>(
                                          valueListenable:
                                              _isFullScreenNotifier,
                                          builder: (context, isFullScreen, _) {
                                            return _noHover(
                                              IconButton(
                                                icon: Icon(
                                                  isFullScreen
                                                      ? JwIcons.arrows_inward
                                                      : JwIcons.arrows_outward,
                                                  color: AppColors.white,
                                                ),
                                                onPressed: toggleFullscreen,
                                              ),
                                            );
                                          },
                                        ),

                                        // Menu Paramètres
                                        _buildSettingsMenu(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                if (!stacked) return controlsBar;

                // Layout empilé : barre de contrôle par-dessus le bas de la vidéo (comme en plein écran)
                return Positioned(
                  top:
                      _stackedVideoTop() +
                      _stackedVideoHeight(context) -
                      _stackedControlsHeight,
                  left: 0,
                  right: 0,
                  height: _stackedControlsHeight,
                  child: controlsBar,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Cast ────────────────────────────────────────────────────────────────────

  Future<void> _connectAndCast(GoogleCastDevice device) async {
    try {
      await GoogleCastSessionManager.instance.startSessionWithDevice(device);

      if (_player.state.playing) {
        await _player.pause();
      }

      final media = _currentCoreMedia.media;
      final String? videoUrl = media.fileUrl ?? media.filePath;
      if (videoUrl == null || videoUrl.isEmpty) return;

      final dynamic mediaInformation;

      if (Theme.of(context).platform == TargetPlatform.iOS) {
        mediaInformation = GoogleCastMediaInformationIOS(
          contentId: media.mediaId ?? media.title,
          streamType: CastMediaStreamType.buffered,
          contentUrl: Uri.parse(Uri.encodeFull(videoUrl)),
          contentType: 'video/mp4',
          metadata: GoogleCastMovieMediaMetadata(
            title: media.title,
            studio: 'Everary',
            releaseDate: media.firstPublished ?? DateTime.now(),
            images: media.imagePath != null
                ? [
                    GoogleCastImage(
                      url: Uri.parse(media.imagePath!),
                      height: 480,
                      width: 854,
                    ),
                  ]
                : [],
          ),
        );
      } else {
        mediaInformation = GoogleCastMediaInformationAndroid(
          contentId: media.mediaId ?? media.title,
          streamType: CastMediaStreamType.buffered,
          contentType: 'video/mp4',
          contentUrl: Uri.parse(Uri.encodeFull(videoUrl)),
          metadata: GoogleCastMovieMediaMetadata(
            title: media.title,
            studio: 'Everary',
            releaseDate: media.firstPublished ?? DateTime.now(),
            images: media.imagePath != null
                ? [
                    GoogleCastImage(
                      url: Uri.parse(media.imagePath!),
                      height: 480,
                      width: 854,
                    ),
                  ]
                : [],
          ),
        );
      }

      await GoogleCastRemoteMediaClient.instance.loadMedia(
        mediaInformation,
        autoPlay: true,
        playPosition: _player.state.position,
        playbackRate: 1.0,
      );
    } catch (e) {
      debugPrint('Failed to connect or load media on Cast device: $e');
    }
  }

  void _showCastDevicePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.grey121212,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r20),
        ),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              top: AppSpacing.s16,
              left: AppSpacing.s16,
              right: AppSpacing.s16,
              bottom: 16 + (isDesktop() ? 0 : kBottomNavigationBarHeight),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.s24,
                    vertical: AppSpacing.s8,
                  ),
                  child: Row(
                    children: [
                      Icon(JwIcons.cast, color: AppColors.white, size: 22),
                      SizedBox(width: AppSpacing.s12),
                      Text(
                        'Sélectionner un appareil',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  color: AppColors.greyC0C0C0,
                  height: 20,
                  thickness: 1,
                ),
                Flexible(
                  child: StreamBuilder<List<GoogleCastDevice>>(
                    stream: GoogleCastDiscoveryManager.instance.devicesStream,
                    builder: (context, snapshot) {
                      final devices = snapshot.data ?? [];

                      if (devices.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: AppSpacing.s32,
                          ),
                          child: Center(
                            child: Text(
                              'Aucun appareil Cast trouvé',
                              style: TextStyle(color: AppColors.greyC0C0C0),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: devices.length,
                        itemBuilder: (context, index) {
                          final device = devices[index];
                          return ListTile(
                            leading: const Icon(
                              JwIcons.cast,
                              color: AppColors.white,
                            ),
                            title: Text(
                              device.friendlyName,
                              style: const TextStyle(color: AppColors.white),
                            ),
                            subtitle: Text(
                              device.modelName ?? 'Modèle inconnu',
                              style: const TextStyle(color: AppColors.white),
                            ),
                            onTap: () {
                              Navigator.pop(context);
                              _connectAndCast(device);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
