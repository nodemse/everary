import 'dart:async';

import 'package:everary/core/ui/icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_chrome_cast/_discovery_manager/discovery_manager.dart';
import 'package:flutter_chrome_cast/_remote_media_client/remote_media_client.dart';
import 'package:flutter_chrome_cast/_session_manager/cast_session_manager.dart';
import 'package:flutter_chrome_cast/common/image.dart';
import 'package:flutter_chrome_cast/entities/cast_device.dart';
import 'package:flutter_chrome_cast/entities/cast_media_status.dart';
import 'package:flutter_chrome_cast/entities/cast_session.dart';
import 'package:flutter_chrome_cast/entities/load_options.dart';
import 'package:flutter_chrome_cast/entities/media_metadata/movie_media_metadata.dart';
import 'package:flutter_chrome_cast/entities/media_seek_option.dart';
import 'package:flutter_chrome_cast/entities/queue_item.dart';
import 'package:flutter_chrome_cast/enums/connection_state.dart';
import 'package:flutter_chrome_cast/enums/player_state.dart';
import 'package:flutter_chrome_cast/enums/stream_type.dart';
import 'package:flutter_chrome_cast/models/ios/ios_media_information.dart';

import 'package:everary/core/ui/app_dimens.dart';

// REPRÉPARATION EXCLUSIVEMENT BASÉE SUR LA DOCUMENTATION FOURNIE
// Remplacer par l'import réel du package si nécessaire : 
// import 'package:flutter_chrome_cast/flutter_chrome_cast.dart';

class GoogleCastService {
  // Singleton pattern pour un accès global unique
  static final GoogleCastService _instance = GoogleCastService._internal();
  factory GoogleCastService() => _instance;
  GoogleCastService._internal();

  /// 3. Device Discovery
  /// Démarre la recherche automatique des appareils Cast
  void startDiscovery() {
    GoogleCastDiscoveryManager.instance.startDiscovery();
  }

  /// 3. Device Discovery
  /// Arrête la recherche pour économiser la batterie
  void stopDiscovery() {
    GoogleCastDiscoveryManager.instance.stopDiscovery();
  }

  /// 4. Display Available Devices & 5. Connect to a Cast Device
  /// Affiche une boîte de dialogue ou BottomSheet contenant la liste des appareils trouvés.
  /// Sélectionner un appareil déclenche automatiquement la connexion et le callback [onDeviceConnected].
  void showDevicePicker(BuildContext context, {required Function(GoogleCastDevice device) onDeviceConnected}) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          height: 350,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Available Cast Devices',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSpacing.s10),
              Expanded(
                child: StreamBuilder<List<GoogleCastDevice>>(
                  stream: GoogleCastDiscoveryManager.instance.devicesStream,
                  builder: (context, snapshot) {
                    final devices = snapshot.data ?? [];
                    
                    if (devices.isEmpty) {
                      return const Center(
                        child: Text('No Cast devices found'),
                      );
                    }
                    
                    return ListView.builder(
                      itemCount: devices.length,
                      itemBuilder: (context, index) {
                        final device = devices[index];
                        return ListTile(
                          leading: const Icon(JwIcons.cast),
                          title: Text(device.friendlyName),
                          subtitle: Text(device.modelName ?? 'Unknown model'),
                          onTap: () async {
                            Navigator.pop(context); // Ferme l'affichage de sélection
                            await _connectToDevice(device, onDeviceConnected);
                          },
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
    );
  }

  /// 5. Connect to a Cast Device
  Future<void> _connectToDevice(GoogleCastDevice device, Function(GoogleCastDevice device) onDeviceConnected) async {
    try {
      await GoogleCastSessionManager.instance.startSessionWithDevice(device);
      print('Connected to ${device.friendlyName}');
      onDeviceConnected(device);
    } catch (e) {
      print('Failed to connect: $e');
    }
  }

  /// 6. Monitor Connection Status
  /// Widget de contrôle réactif pour l'état de la connexion (Bouton Cast dynamique)
  Widget buildCastButton() {
    return StreamBuilder<GoogleCastSession?>(
      stream: GoogleCastSessionManager.instance.currentSessionStream,
      builder: (context, snapshot) {
        final isConnected = GoogleCastSessionManager.instance.connectionState == GoogleCastConnectState.connected;
        
        return IconButton(
          onPressed: isConnected 
              ? GoogleCastSessionManager.instance.endSessionAndStopCasting
              : null,
          icon: Icon(
            isConnected ? JwIcons.cast_connected : JwIcons.cast,
            color: isConnected ? Colors.blue : Colors.grey,
          ),
        );
      },
    );
  }

  /// 7. Load and Play Media - Single Media Item
  Future<void> loadSingleMedia({
    required GoogleCastDevice device,
    required String contentId,
    required String contentUrl,
    required String contentType,
    required String title,
    required String studio,
    String? imageUrl,
  }) async {
    await GoogleCastSessionManager.instance.startSessionWithDevice(device);

    await GoogleCastRemoteMediaClient.instance.loadMedia(
      GoogleCastMediaInformationIOS(
        contentId: contentId,
        streamType: CastMediaStreamType.buffered,
        contentUrl: Uri.parse(contentUrl),
        contentType: contentType,
        metadata: GoogleCastMovieMediaMetadata(
          title: title,
          studio: studio,
          releaseDate: DateTime.now(),
          images: imageUrl != null 
              ? [GoogleCastImage(url: Uri.parse(imageUrl), height: 480, width: 854)] 
              : [],
        ),
      ),
      autoPlay: true,
      playPosition: const Duration(seconds: 0),
      playbackRate: 1.0,
    );
  }

  /// 7. Load and Play Media - Media Queue (Playlist)
  Future<void> loadMediaQueue({
    required GoogleCastDevice device,
    required List<GoogleCastQueueItem> queueItems,
    int startIndex = 0,
    Duration playPosition = Duration.zero,
  }) async {
    await GoogleCastSessionManager.instance.startSessionWithDevice(device);
    
    await GoogleCastRemoteMediaClient.instance.queueLoadItems(
      queueItems,
      options: GoogleCastQueueLoadOptions(
        startIndex: startIndex,
        playPosition: playPosition,
      ),
    );
  }

  /// 8. Media Playback Controls - Basic Controls
  void togglePlayPause() {
    final isPlaying = GoogleCastRemoteMediaClient.instance.mediaStatus?.playerState == 
        CastMediaPlayerState.playing;
    
    if (isPlaying) {
      GoogleCastRemoteMediaClient.instance.pause();
    } else {
      GoogleCastRemoteMediaClient.instance.play();
    }
  }

  void stop() {
    GoogleCastRemoteMediaClient.instance.stop();
  }

  void seekTo(Duration position) {
    GoogleCastRemoteMediaClient.instance.seek(
      GoogleCastMediaSeekOption(position: position),
    );
  }

  /// 8. Media Playback Controls - Queue Controls
  void skipToNext() {
    GoogleCastRemoteMediaClient.instance.queueNextItem();
  }

  void skipToPrevious() {
    GoogleCastRemoteMediaClient.instance.queuePrevItem();
  }

  void insertQueueItem(GoogleCastQueueItem item, int beforeItemWithId) {
    GoogleCastRemoteMediaClient.instance.queueInsertItems(
      [item],
      beforeItemWithId: beforeItemWithId,
    );
  }

  /// 9. Monitor Media Status
  /// Fournit un StreamBuilder tout fait pour afficher l'avancement de la lecture externe
  Widget buildMediaStatusIndicator(String Function(Duration) formatDurationFormatter) {
    return StreamBuilder<GoggleCastMediaStatus?>(
      stream: GoogleCastRemoteMediaClient.instance.mediaStatusStream,
      builder: (context, snapshot) {
        final mediaStatus = snapshot.data;
        
        if (mediaStatus == null) {
          return const Text('No media loaded');
        }
        
        final isPlaying = mediaStatus.playerState == CastMediaPlayerState.playing;
        final duration = mediaStatus.mediaInformation?.duration ?? Duration.zero;
        final position = GoogleCastRemoteMediaClient.instance.playerPosition;
        
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Status: ${isPlaying ? "Playing" : "Paused"}'),
            Text('Title: ${mediaStatus.mediaInformation?.entity ?? "Unknown"}'),
            LinearProgressIndicator(
              value: duration.inSeconds > 0 ? position.inSeconds / duration.inSeconds : 0,
            ),
            Text('${formatDurationFormatter(position)} / ${formatDurationFormatter(duration)}'),
          ],
        );
      },
    );
  }
}
