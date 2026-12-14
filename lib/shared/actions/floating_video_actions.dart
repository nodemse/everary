import 'package:everary/app/services/media/media_kit_setup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

import 'package:everary/app/services/media/floating_playback_controller.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/video/models/video_player_core_media.dart';

/// Ouvre [video] directement en fenêtre flottante, à la position [start]
/// (même mécanique que la page des sous-titres : un Player + un [FloatingPlaybackController]
/// enregistrés dans l'état global, sans passer par la page du lecteur).
Future<void> openVideoAsFloating(BuildContext context, Video video, Duration start) async {
  final mainState = GlobalKeyService.mainPageKey.currentState;
  if (mainState == null) return;

  final bool isLocal = video.isDownloadedNotifier.value && video.filePath != null;

  if (!isLocal && !await hasInternetConnection(context: context, type: 'stream')) return;
  if (!context.mounted) return;

  // Cette vidéo est déjà dans la fenêtre flottante : on se contente de se positionner.
  final floatingPlayer = mainState.floatingMediaController.value;
  if (mainState.isVideoFloating.value &&
      floatingPlayer != null &&
      mainState.currentFloatingMedia?.getUniqueKey() == video.getUniqueKey()) {
    await floatingPlayer.seek(start);
    await floatingPlayer.play();
    return;
  }

  final core = VideoPlayerCoreMedia(media: video);
  final String? source = isLocal ? video.filePath : await FloatingPlaybackController.resolveOnlineUrl(core);
  if (source == null || !context.mounted) return;

  // Une autre vidéo est déjà en fenêtre flottante : on la ferme proprement.
  if (mainState.isVideoFloating.value) {
    // await : sinon la fermeture (asynchrone) écrase les valeurs posées juste après
    await mainState.closeFloatingPlayer();
    if (!context.mounted) return;
  }

  // Évite le chevauchement avec l'audio de fond
  if (MediaPlayer().player.state.playing) {
    await MediaPlayer().pause();
  }

  HistoryDatabase().insertMedia(video);

  final prefs = AppSharedPreferences();
  final player = mk.Player();
  final videoController = MediaKitSetup.createVideoController(player);
  await player.setRate(prefs.getVideoPlaybackSpeed());
  await player.setVolume(prefs.getVideoVolume());

  final floating = FloatingPlaybackController(
    player: player,
    videoController: videoController,
    queue: null,
    current: core,
  );

  final screenSize = MediaQuery.of(context).size;
  const double windowWidth = 250;
  const double windowHeight = 140;

  mainState.floatingController?.detach();
  mainState.floatingController = floating;
  mainState.videoWindowOffset = Offset((screenSize.width - windowWidth) / 2, (screenSize.height - windowHeight) / 2);
  mainState.floatingMediaController.value = player;
  mainState.currentFloatingMedia = video;
  mainState.isVideoFloating.value = true;
  floating.attach();

  // Force l'affichage immédiat de la fenêtre (sinon, au-dessus d'une WebView, elle n'apparaît qu'au scroll)
  // On rafraîchit plusieurs fois avec des délais pour forcer le repaint au-dessus de la WebView
  mainState.refreshFloatingWindow();
  WidgetsBinding.instance.addPostFrameCallback((_) => mainState.refreshFloatingWindow());

  try {
    await player.open(mk.Media(isLocal ? source : Uri.encodeFull(source), start: start), play: true);
    SecondaryDisplayService.showVideo(videoController);
    mainState.refreshFloatingWindow();
    // Rafraîchissements supplémentaires après l'ouverture du player
    for (int i = 0; i < 3; i++) {
      await Future.delayed(const Duration(milliseconds: 50));
      mainState.refreshFloatingWindow();
    }
  } catch (e) {
    debugPrint('Erreur lors de l\'ouverture de la vidéo flottante : $e');
  }
}

/// Ancien nom, conservé pour compatibilité.
Future<void> openFloatingVideoAt(BuildContext context, Video video, Duration start) => openVideoAsFloating(context, video, start);