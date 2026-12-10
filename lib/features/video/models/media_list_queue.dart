
import 'package:everary/app/services/media/playback_queue.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/features/video/models/video_player_core_media.dart';

/// File de lecture d'une liste de médias (ex. série de vidéos).
/// Sans action de fin configurable : à la fin d'une vidéo, le lecteur se ferme.
class MediaListQueue extends IndexedPlaybackQueue {
  MediaListQueue(this.medias, int startIndex) : super(medias.length, startIndex);

  final List<m.Media> medias;

  @override
  String? get nextTitle => hasNext ? medias[index + 1].title : null;

  @override
  Future<VideoPlayerCoreMedia?> resolveAt(int index) async => VideoPlayerCoreMedia(media: medias[index]);

  @override
  // TODO: implement items
  List<PlaylistItem> get items => throw UnimplementedError();
}
