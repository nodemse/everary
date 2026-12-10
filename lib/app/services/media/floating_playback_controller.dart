import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

import 'package:everary/app/services/media/media_kit_audio_handler.dart';
import 'package:everary/app/services/media/playback_queue.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/core/api/jw_api.dart';

import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/video/models/video_player_core_media.dart' show VideoPlayerCoreMedia;

/// Pilote la lecture quand le lecteur est réduit en fenêtre flottante
/// (la page du lecteur n'existe plus). Il reprend le même Player, la même file
/// de lecture et gère : images, suivant / précédent, actions de fin, notification
/// et second écran.
class FloatingPlaybackController {
  FloatingPlaybackController({
    required this.player,
    required this.videoController,
    required this.queue,
    required VideoPlayerCoreMedia current,
    double imagePositionSeconds = 0,
    bool isPlaying = true,
  })  : currentNotifier = ValueNotifier<VideoPlayerCoreMedia>(current),
        playingNotifier = ValueNotifier<bool>(isPlaying),
        _imagePosition = imagePositionSeconds;

  final mk.Player player;

  /// Même contrôleur que celui du second écran (synchro parfaite).
  final VideoController? videoController;
  final PlaybackQueue? queue;

  final ValueNotifier<VideoPlayerCoreMedia> currentNotifier;
  final ValueNotifier<bool> playingNotifier;

  final List<StreamSubscription> _subs = [];
  Timer? _imageTimer;
  double _imagePosition;
  bool _closing = false;

  VideoPlayerCoreMedia get current => currentNotifier.value;
  bool get isImage => current.isImage;
  bool get hasNext => queue?.hasNext ?? false;
  bool get hasPrevious => queue?.hasPrevious ?? false;

  // ── Cycle de vie ────────────────────────────────────────────────────────────

  void attach() {
    _subs.addAll([
      player.stream.playing.listen((playing) {
        if (isImage) return;
        playingNotifier.value = playing;
        if (!playing && !_closing && _isAtEnd(player.state.position)) {
          _closing = true;
          _onEnd();
        }
      }),
      player.stream.position.listen((position) {
        if (isImage || _closing) return;
        if (_isAtEnd(position)) {
          _closing = true;
          _onEnd();
        }
      }),
      player.stream.completed.listen((completed) {
        if (completed && !isImage && !_closing) {
          _closing = true;
          _onEnd();
        }
      }),
    ]);

    if (isImage) {
      _startImageTimer(from: _imagePosition);
    }
    claimNotification();
  }

  /// Arrête d'écouter / de minuter, SANS toucher au Player (réouverture plein écran).
  void detach() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _imageTimer?.cancel();
  }

  // ── Fin de média ────────────────────────────────────────────────────────────

  bool _isAtEnd(Duration position) {
    final Duration? trimEnd = current.trimEnd;
    final Duration end = trimEnd ?? player.state.duration;
    if (end <= Duration.zero) return false;
    final Duration tolerance = trimEnd != null ? const Duration(milliseconds: 50) : const Duration(milliseconds: 500);
    return position >= end - tolerance;
  }

  Future<void> _onEnd() async {
    final int action = queue?.effectiveEndAction ?? 1;

    switch (action) {
      case 0: // Continuer
        if (hasNext) {
          await next();
        } else {
          close();
        }
        break;
      case 2: // Pause à la fin
        await freeze();
        break;
      case 3: // Répéter
        await restart();
        break;
      default: // Arrêter : ferme la fenêtre flottante
        close();
    }
  }

  void close() => GlobalKeyService.mainPageKey.currentState?.closeFloatingPlayer();

  // ── Commandes ───────────────────────────────────────────────────────────────

  Future<void> next() async {
    final resolved = await queue?.move(1);
    if (resolved != null) await _load(resolved);
  }

  Future<void> previous() async {
    final bool pastStart = isImage ? _imagePosition >= 3 : player.state.position.inSeconds >= 3;
    if (pastStart) {
      await restart();
      return;
    }
    final resolved = await queue?.move(-1);
    if (resolved != null) await _load(resolved);
  }

  Future<void> togglePlay() async {
    if (isImage) {
      final bool finished = _imagePosition >= current.imageDuration.inSeconds;
      if (finished && !playingNotifier.value) {
        await restart();
      } else {
        playingNotifier.value = !playingNotifier.value;
      }
      return;
    }

    if (!player.state.playing && _isAtEnd(player.state.position)) {
      await restart();
      return;
    }
    await player.playOrPause();
  }

  Future<void> _setPlaying(bool playing) async {
    if (isImage) {
      playingNotifier.value = playing;
    } else {
      playing ? await player.play() : await player.pause();
    }
  }

  Future<void> freeze() async {
    _closing = true;
    _imageTimer?.cancel();
    playingNotifier.value = false;
    if (!isImage) await player.pause();
  }

  Future<void> restart() async {
    _closing = false;
    if (isImage) {
      _startImageTimer();
    } else {
      await _openVideo(current);
    }
  }

  // ── Chargement d'un élément ─────────────────────────────────────────────────

  Future<void> _load(VideoPlayerCoreMedia media) async {
    _imageTimer?.cancel();
    _closing = true; // ignore les évènements résiduels du média précédent

    if (player.state.playing) await player.stop();
    currentNotifier.value = media;

    if (media.isImage) {
      SecondaryDisplayService.showImage(media.imagePath!);
      _closing = false;
      _startImageTimer();
    } else {
      await _openVideo(media);
      if (videoController != null) SecondaryDisplayService.showVideo(videoController!);
      _closing = false;
    }

    claimNotification(); // met à jour titre / vignette / suivant
  }

  void _startImageTimer({double from = 0}) {
    _imageTimer?.cancel();
    _imagePosition = from;
    playingNotifier.value = true;

    _imageTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!playingNotifier.value) return;
      _imagePosition++;

      if (_imagePosition >= current.imageDuration.inSeconds) {
        _imageTimer?.cancel();
        playingNotifier.value = false;
        if (!_closing) {
          _closing = true;
          _onEnd();
        }
      }
    });
  }

  Future<void> _openVideo(VideoPlayerCoreMedia media) async {
    final m = media.media;
    final bool local = m.isDownloadedNotifier.value && m.filePath != null;
    final String? source = local ? m.filePath : await resolveOnlineUrl(media);
    if (source == null) {
      _closing = false;
      return;
    }

    try {
      await player.open(
        mk.Media(local ? source : Uri.encodeFull(source), start: media.trimStart ?? Duration.zero),
      );
      await player.play();
    } catch (e) {
      debugPrint('Erreur de lecture (fenêtre flottante) : $e');
    }
    _closing = false;
  }

  /// Résout l'URL de streaming d'un média (même logique que le lecteur plein écran).
  static Future<String?> resolveOnlineUrl(VideoPlayerCoreMedia core, {int maxResolution = 720}) async {
    final m = core.media;
    if (m.fileUrl?.isNotEmpty == true) return m.fileUrl;

    final bool isMediator = m.naturalKey?.isNotEmpty == true;
    final String lang = m.mepsLanguage.symbol;

    final dynamic files = await JwApi.fetchVideoResolutions(
      naturalKey: isMediator ? m.naturalKey : null,
      keySymbol: m.keySymbol,
      issueTagNumber: m.issueTagNumber,
      documentId: m.documentId,
      track: m.track,
      langSymbol: lang,
    );
    if (files == null || files.isEmpty) return null;

    final List mp4 = (files as List).where((f) {
      // video/mp4 pour les vidéos, audio/* (ex. audio/mpeg) pour les audios du médiateur.
      final dynamic mime = f['mimetype'];
      if (mime != 'video/mp4' && !(mime is String && mime.startsWith('audio/'))) return false;
      return isMediator ? f['progressiveDownloadURL'] != null : f['file']?['url'] != null;
    }).toList();
    if (mp4.isEmpty) return null;

    int res(dynamic f) => int.tryParse(((f['label'] as String?) ?? '').replaceAll('p', '')) ?? 0;
    mp4.sort((a, b) => res(a).compareTo(res(b)));
    final dynamic chosen = mp4.lastWhere((f) => res(f) <= maxResolution, orElse: () => mp4.first);

    return (isMediator ? chosen['progressiveDownloadURL'] : chosen['file']['url']) as String?;
  }

  // ── Notification / écran verrouillé ─────────────────────────────────────────

  void claimNotification() {
    final handler = MediaPlayer().audioHandler;
    if (handler == null) return;

    handler.claim(AudioSessionSource(
      player: player,
      metadataBuilder: _buildMediaItem,
      onPlay: () => _setPlaying(true),
      onPause: () => _setPlaying(false),
      onSeek: (position) async => isImage ? null : player.seek(position),
      onSkipToNext: hasNext ? next : null,
      onSkipToPrevious: previous,
      onStop: () => _setPlaying(false),
    ));
  }

  MediaItem _buildMediaItem() {
    final m = current.media;
    final String? coreImage = current.imagePath;
    final imageUrl = (coreImage != null && coreImage.isNotEmpty)
        ? coreImage
        : (m.imagePath != null && m.imagePath!.isNotEmpty)
            ? m.imagePath
            : (m.images?.squareImageUrl ?? m.images?.squareFullSizeImageUrl ?? m.images?.extraWideImageUrl ?? m.images?.wideImageUrl);

    return MediaItem(
      id: m.mediaId?.toString() ?? m.title,
      title: m.title,
      artist: m.getCategoryName(),
      album: m.getCategoryName(),
      artUri: MediaKitAudioHandler.resolveArtUri(imageUrl),
      duration: isImage ? current.imageDuration : player.state.duration,
    );
  }
}
