import 'package:audio_session/audio_session.dart';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class MediaKitSetup {
  static Player createPlayer() {
    final player = Player(
      configuration: const PlayerConfiguration(pitch: true),
    );

    _configureMpvBuffer(player);

    return player;
  }

  /// Contrôleur vidéo commun à toute l'app.
  ///
  /// Linux : le rendu matériel (OpenGL / VA-API) fait abandonner libmpv sur certaines machines
  /// (`mp_dispatch_queue_process: l'assertion « !queue->locked » a échoué`, application tuée dès
  /// l'ouverture d'une vidéo). On utilise donc le décodage et le rendu logiciels, stables partout.
  /// Pour retenter l'accélération matérielle : variable d'environnement EVERARY_HWDEC=1.
  static VideoController createVideoController(Player player) {
    final bool software = Platform.isLinux && Platform.environment['EVERARY_HWDEC'] != '1';
    if (!software) return VideoController(player);
    return VideoController(
      player,
      configuration: const VideoControllerConfiguration(enableHardwareAcceleration: false),
    );
  }

  static void _configureMpvBuffer(Player player) {
    if (player.platform is NativePlayer) {
      // `dynamic` : la version web de NativePlayer ne déclare pas setProperty.
      final dynamic nativePlayer = player.platform;
      // Force un tampon agressif pour éviter les coupures réseau au réveil de l'app
      nativePlayer.setProperty('cache', 'yes');
      nativePlayer.setProperty('demuxer-max-bytes', '16777216'); // 16 Mo

      // Force libmpv à insérer du silence numérique si le flux bégaie au lieu de faire grésiller le DAC du casque
      nativePlayer.setProperty('audio-stream-silence', 'yes');
    }
  }

  /// Configure la session audio (remplace la gestion de focus / ducking
  /// auparavant implicite avec flutter_media_session). À appeler une seule
  /// fois, avant `AudioService.init`.
  static Future<void> configureAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  /// Demande le focus audio exclusif auprès de l'OS. Si une autre appli
  /// (Spotify, YouTube Music, etc.) est en train de jouer, l'OS lui envoie
  /// une interruption et elle se met en pause (le focus configuré est de
  /// type "gain", pas "duck", donc pas de simple baisse de volume chez les
  /// apps qui respectent le focus audio).
  ///
  /// Renvoie `false` si le focus est refusé (ex: appel téléphonique en
  /// cours) : dans ce cas il ne faut pas démarrer la lecture.
  static Future<bool> requestFocus() async {
    final session = await AudioSession.instance;
    return session.setActive(true);
  }

  /// Relâche le focus audio. À appeler uniquement lors d'un arrêt complet
  /// du lecteur (ex: `MediaPlayer.close()`), jamais sur une simple pause :
  /// relâcher le focus entre deux pistes permettrait à Spotify de reprendre
  /// la lecture tout seul.
  static Future<void> releaseFocus() async {
    final session = await AudioSession.instance;
    await session.setActive(false);
  }
}
