import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:everary/features/video/widgets/marker_attachement_actions.dart';
import 'package:everary/features/video/widgets/marker_list_panel.dart';
import 'package:media_kit/media_kit.dart';

import 'package:everary/features/document/models/video_marker.dart';
/// Marqueurs d'une vidéo en langue des signes ouverte depuis une playlist.
///
/// Renseigné par `resolvePlaylistItem` pour une vidéo complète (un élément qui vient d'un marqueur n'a pas de panneau),
/// lu par le lecteur ([VideoPlayerCore]) qui affiche alors le panneau des marqueurs.
/// La clé est le [VideoPlayerCoreMedia] de l'élément : le panneau ne « colle » pas à la vidéo si elle est lue ailleurs.
final Expando<SignLanguageVideoInfo> signLanguagePlaylistInfo = Expando<SignLanguageVideoInfo>('signLanguagePlaylistInfo');

/// Panneau des marqueurs dans le lecteur de playlist : la ligne en cours suit la lecture, un clic amène la vidéo au marqueur.
class PlaylistMarkerPanel extends StatefulWidget {
  final Player player;
  final SignLanguageVideoInfo info;

  const PlaylistMarkerPanel({super.key, required this.player, required this.info});

  @override
  State<PlaylistMarkerPanel> createState() => _PlaylistMarkerPanelState();
}

class _PlaylistMarkerPanelState extends State<PlaylistMarkerPanel> {
  final ValueNotifier<int> _activeIndex = ValueNotifier(-1);
  StreamSubscription<Duration>? _subscription;

  List<VideoMarker> get _markers => widget.info.markers;

  @override
  void initState() {
    super.initState();
    _subscription = widget.player.stream.position.listen(_onPosition);
    _onPosition(widget.player.state.position);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _activeIndex.dispose();
    super.dispose();
  }

  void _onPosition(Duration position) {
    int result = -1;
    for (int i = 0; i < _markers.length; i++) {
      if (_markers[i].start <= position) {
        result = i;
      } else {
        break;
      }
    }
    if (result != _activeIndex.value) _activeIndex.value = result;
  }

  Future<void> _onMarkerTap(int index) async {
    await widget.player.seek(_markers[index].start);
    if (!widget.player.state.playing) await widget.player.play();
  }

  @override
  Widget build(BuildContext context) {
    return MarkerListPanel(
      publication: widget.info.publication,
      markers: _markers,
      activeIndex: _activeIndex,
      onMarkerTap: _onMarkerTap,
      onAttachmentTap: (marker, attachment) => openMarkerAttachment(
        context,
        publication: widget.info.publication,
        info: widget.info,
        attachment: attachment,
        pause: () => widget.player.pause(),
      ),
    );
  }
}