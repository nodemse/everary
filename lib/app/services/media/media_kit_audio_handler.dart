import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:media_kit/media_kit.dart';

/// Regroupe tout ce dont [MediaKitAudioHandler] a besoin pour piloter la
/// notification / le lock screen / les boutons casque au nom d'un lecteur
/// donné : le lecteur audio de fond, ou n'importe quelle vidéo actuellement
/// en cours de lecture.
class AudioSessionSource {
  final Player player;
  final MediaItem Function() metadataBuilder;
  final Future<void> Function() onPlay;
  final Future<void> Function() onPause;
  final Future<void> Function(Duration position) onSeek;

  /// null => le bouton suivant/précédent est simplement masqué de la notif.
  final Future<void> Function()? onSkipToNext;
  final Future<void> Function()? onSkipToPrevious;

  /// Ne doit PAS ré-appeler `MediaKitAudioHandler.stop()` (boucle infinie) :
  /// juste stopper/mettre en pause le lecteur lui-même.
  final Future<void> Function() onStop;

  const AudioSessionSource({
    required this.player,
    required this.metadataBuilder,
    required this.onPlay,
    required this.onPause,
    required this.onSeek,
    required this.onStop,
    this.onSkipToNext,
    this.onSkipToPrevious,
  });
}

/// Handler unique de l'app (audio_service n'autorise qu'un seul
/// `AudioService.init` par process, donc une seule notification/lock screen
/// possible à la fois). Il ne joue rien lui-même : il relaie play/pause/
/// seek/skip vers la [AudioSessionSource] actuellement "active".
///
/// Plusieurs lecteurs peuvent exister en même temps (le lecteur audio de
/// fond + plusieurs vidéos ouvertes simultanément), mais un seul peut tenir
/// les contrôles système à un instant T. Règle retenue : le dernier lecteur
/// qui se met à jouer prend la main ([claim]) ; quand il s'arrête ou se
/// ferme, il relâche ([release]), éventuellement au profit d'un lecteur de
/// repli (ex: revenir au mini-lecteur audio après avoir fermé une vidéo).
class MediaKitAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  AudioSessionSource? _active;
  final List<StreamSubscription> _subs = [];

  Player? get activePlayer => _active?.player;

  /// Lecteurs définitivement fermés (vidéo disposée) : ils ne peuvent plus jamais reprendre la notification,
  /// même si un callback asynchrone encore en vol tente un [claim] après leur fermeture.
  final Expando<bool> _retired = Expando<bool>('retiredPlayers');

  /// Ferme DÉFINITIVEMENT un lecteur : libère la notification tout de suite (synchrone) et interdit tout
  /// nouveau [claim] de sa part. À utiliser quand le [Player] va être détruit (fermeture d'une vidéo).
  void retire(Player player, {AudioSessionSource? fallback}) {
    _retired[player] = true;
    release(player, fallback: fallback);
  }

  void claim(AudioSessionSource source) {
    if (_retired[source.player] == true) return;
    if (_active?.player == source.player) {
      // Déjà actif : on rafraîchit juste métadonnées/callbacks (ex: piste
      // suivante dans la même playlist), pas besoin de re-souscrire.
      _active = source;
      mediaItem.add(source.metadataBuilder());
      _broadcast();
      return;
    }

    _unsubscribe();
    _active = source;

    _subs.addAll([
      source.player.stream.playing.listen((_) => _broadcast()),
      source.player.stream.position.listen((_) => _broadcast()),
      source.player.stream.buffering.listen((_) => _broadcast()),
      source.player.stream.buffer.listen((_) => _broadcast()),
      source.player.stream.rate.listen((_) => _broadcast()),
      source.player.stream.completed.listen((_) => _broadcast()),
      // Changement de playlist (ordre mélangé, nouvel index, nouvelle piste) :
      // il faut reconstruire le MediaItem, sinon la notif garde des
      // métadonnées périmées/vides (cas du mode aléatoire).
      source.player.stream.playlist.listen((_) {
        mediaItem.add(source.metadataBuilder());
        _broadcast();
      }),
      source.player.stream.duration.listen((_) {
        mediaItem.add(source.metadataBuilder());
        _broadcast();
      }),
    ]);

    mediaItem.add(source.metadataBuilder());
    _broadcast();
  }

  /// À appeler quand un lecteur s'arrête/se ferme. Ne fait rien si ce
  /// n'était pas lui qui tenait la notification (évite qu'une vidéo en
  /// arrière-plan efface par erreur les contrôles d'une autre déjà active).
  void release(Player player, {AudioSessionSource? fallback}) {
    if (_active?.player != player) return;

    _unsubscribe();
    _active = null;

    // Pas de repli sur un lecteur qui n'a rien à jouer : il afficherait une notification vide pour toujours
    final bool fallbackHasMedia = fallback != null &&
        (fallback.player.state.playing || fallback.player.state.playlist.medias.isNotEmpty);
    if (fallback != null && fallbackHasMedia) {
      claim(fallback);
    } else {
      mediaItem.add(null);
      playbackState.add(playbackState.value.copyWith(
        playing: false,
        controls: const [],
        processingState: AudioProcessingState.idle,
      ));

      // Contournement d'un bug connu d'audio_service sous Android : la
      // notification ne se repeint pas toujours immédiatement après le
      // premier idle. Un second envoi juste après aide souvent à forcer
      // la mise à jour visuelle sans attendre une interaction utilisateur.
      Future.delayed(const Duration(milliseconds: 300), () {
        if (_active == null) {
          playbackState.add(playbackState.value.copyWith(
            processingState: AudioProcessingState.idle,
          ));
        }
      });

      // Plus rien en cours : on arrête vraiment le service (retire la notification, comme l'audio le fait déjà
      // via stop()). Sans ça, une notification pouvait rester affichée après la fermeture rapide d'une vidéo.
      _stopServiceIfIdle();
    }
  }

  /// Filet de sécurité (fermeture rapide d'une vidéo) : si plus aucun lecteur ne tient la notification, on la retire pour de bon,
  /// même si un événement tardif (état de lecture, métadonnées) l'avait réaffichée après le release().
  Future<void> clearNotificationIfIdle() async {
    if (_active != null) return;
    mediaItem.add(null);
    playbackState.add(playbackState.value.copyWith(
      playing: false,
      controls: const [],
      processingState: AudioProcessingState.idle,
    ));
    await _stopServiceIfIdle();
  }

  Future<void> _stopServiceIfIdle() async {
    try {
      if (_active == null) await super.stop();
    } catch (_) {
      // service déjà arrêté : rien à faire
    }
  }

  void _unsubscribe() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
  }

  void _broadcast() {
    final source = _active;
    if (source == null) return;

    final state = source.player.state;

    AudioProcessingState processingState;
    if (state.buffering) {
      processingState = AudioProcessingState.buffering;
    } else if (state.completed) {
      processingState = AudioProcessingState.completed;
    } else {
      processingState = AudioProcessingState.ready;
    }

    AudioServiceRepeatMode repeatMode;
    switch (state.playlistMode) {
      case PlaylistMode.single:
        repeatMode = AudioServiceRepeatMode.one;
        break;
      case PlaylistMode.loop:
        repeatMode = AudioServiceRepeatMode.all;
        break;
      case PlaylistMode.none:
        repeatMode = AudioServiceRepeatMode.none;
        break;
    }

    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (state.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: processingState,
      playing: state.playing,
      updatePosition: state.position,
      bufferedPosition: state.buffer,
      speed: state.rate,
      repeatMode: repeatMode,
      shuffleMode: state.shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    ));
  }

  /// Résout `artworkUri`/`imagePath` en [Uri] utilisable par audio_service.
  ///
  /// La valeur peut être soit une vraie URL http(s) (image distante), soit
  /// un chemin de fichier local brut (ex: `C:/Users/.../Tiles/xxx.jpg` sur
  /// Windows ou `/data/.../xxx.jpg` sur mobile). Un chemin local passé tel
  /// quel à `Uri.parse` est mal interprété : sur Windows, `C:/...` est lu
  /// comme un schéma d'URI "c" (lettre de lecteur confondue avec un
  /// scheme), ce qui fait ensuite tenter un téléchargement HTTP côté
  /// audio_service_win/iOS et provoque "No host specified in URI". D'où la
  /// conversion explicite en URI `file://` via `Uri.file`.
  static Uri? resolveArtUri(String? raw) {
    if (raw == null || raw.isEmpty) return null;

    final parsed = Uri.tryParse(raw);
    final isRemote = parsed != null && (parsed.scheme == 'http' || parsed.scheme == 'https');
    final isAlreadyFileUri = parsed != null && parsed.scheme == 'file';

    if (isRemote || isAlreadyFileUri) {
      return parsed;
    }

    try {
      return Uri.file(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> play() => _active?.onPlay() ?? Future.value();

  @override
  Future<void> pause() => _active?.onPause() ?? Future.value();

  @override
  Future<void> seek(Duration position) => _active?.onSeek(position) ?? Future.value();

  @override
  Future<void> skipToNext() => _active?.onSkipToNext?.call() ?? Future.value();

  @override
  Future<void> skipToPrevious() => _active?.onSkipToPrevious?.call() ?? Future.value();

  @override
  Future<void> stop() async {
    await _active?.onStop();
    await super.stop();
  }

  /// Coupe les souscriptions internes. À appeler depuis la fermeture globale
  /// de l'app (`MediaPlayer.dispose()`), pas depuis chaque vidéo.
  void dispose() {
    _unsubscribe();
    _active = null;
  }
}
