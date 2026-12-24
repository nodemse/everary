import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

import 'package:everary/app/services/media/playback_queue.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/features/video/models/media_list_queue.dart';
import 'package:everary/features/video/models/video_player_core_media.dart';
import 'package:everary/features/video/widgets/video_player_core.dart';

class VideoPlayerPage extends StatefulWidget {
  final m.Media media;
  final List<m.Media> medias;
  final dynamic onlineVideo;
  final Duration initialPosition;
  final Player? existingPlayer;

  /// File de lecture déjà construite (playlist, réouverture depuis la fenêtre flottante).
  /// Si absente, elle est déduite de [medias].
  final PlaybackQueue? queue;

  /// Élément à afficher en premier (déjà résolu) ; sinon construit depuis [media].
  final VideoPlayerCoreMedia? initialCoreMedia;

  /// Contrôleur vidéo à réutiliser (réouverture depuis la fenêtre flottante).
  final VideoController? existingVideoController;

  /// Faux pour un fichier hors catalogue : il n'a rien à faire dans l'historique.
  final bool recordHistory;

  const VideoPlayerPage({
    super.key,
    this.recordHistory = true,
    required this.media,
    this.onlineVideo,
    this.initialPosition = Duration.zero,
    this.medias = const [],
    this.existingPlayer,
    this.queue,
    this.initialCoreMedia,
    this.existingVideoController,
  });

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  final GlobalKey<VideoPlayerCoreState> _videoPlayerCoreKey = GlobalKey<VideoPlayerCoreState>();
  late final int _navBarIndex;
  late final PlaybackQueue? _queue;

  @override
  void initState() {
    super.initState();

    final mainPageState = GlobalKeyService.mainPageKey.currentState!;
    _navBarIndex = mainPageState.currentNavigationBottomBarIndex.value;
    mainPageState.videoPageKeys[_navBarIndex].add(_videoPlayerCoreKey);

    if (widget.queue != null) {
      _queue = widget.queue;
    } else if (widget.medias.isNotEmpty) {
      int index = widget.medias.indexWhere((v) => v.naturalKey == widget.media.naturalKey);
      if (index == -1) index = 0;
      _queue = MediaListQueue(widget.medias, index);
    } else {
      _queue = null;
    }
  }

  @override
  void dispose() {
    GlobalKeyService.mainPageKey.currentState?.videoPageKeys[_navBarIndex].remove(_videoPlayerCoreKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VideoPlayerCore(
      key: _videoPlayerCoreKey,
      recordHistory: widget.recordHistory,
      type: (_queue?.supportsEndAction ?? false) ? 'playlist' : 'video',
      initialMedia: widget.initialCoreMedia ??
          VideoPlayerCoreMedia(
            media: widget.media,
            onlineVideo: widget.onlineVideo,
          ),
      existingPlayer: widget.existingPlayer,
      existingVideoController: widget.existingVideoController,
      initialPosition: widget.initialPosition,
      queue: _queue,
    );
  }
}
