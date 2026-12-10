import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/features/video/models/video_player_core_media.dart' show VideoPlayerCoreMedia;

/// File de lecture indépendante de tout widget.
///
/// Elle survit à la page du lecteur : la fenêtre flottante (mode réduit) et le
/// lecteur plein écran partagent la même instance, donc suivant / précédent et
/// actions de fin fonctionnent partout de la même façon.
abstract class PlaybackQueue {
  int get index;
  int get length;

  List<PlaylistItem> get items;

  PlaylistItem get current => items[index];

  bool get hasPrevious => index > 0;
  bool get hasNext => index < length - 1;

  /// Titre de l'élément suivant (encart « Suivant » du lecteur).
  String? get nextTitle;

  /// `true` si l'action de fin est modifiable (playlist).
  bool get supportsEndAction => false;

  /// Action de fin de l'élément courant : 0 continuer, 1 arrêter, 2 pause, 3 répéter.
  int get endAction => 0;

  /// Action réellement appliquée : sans action de fin configurable, on s'arrête.
  int get effectiveEndAction => supportsEndAction ? endAction : 1;

  Future<void> setEndAction(int value) async {}

  /// Se déplace de [delta] et retourne le média résolu (null si hors limites / échec).
  Future<VideoPlayerCoreMedia?> move(int delta);
}

/// File basée sur un index : les sous-classes n'ont qu'à savoir résoudre un élément.
abstract class IndexedPlaybackQueue extends PlaybackQueue {
  IndexedPlaybackQueue(this._length, int startIndex)
      : _index = _length == 0 ? 0 : startIndex.clamp(0, _length - 1);

  final int _length;
  int _index;
  bool _busy = false;

  @override
  int get index => _index;

  @override
  int get length => _length;

  Future<VideoPlayerCoreMedia?> resolveAt(int index);

  @override
  Future<VideoPlayerCoreMedia?> move(int delta) async {
    if (_busy) return null;
    final int target = _index + delta;
    if (target < 0 || target >= _length) return null;

    _busy = true;
    try {
      final resolved = await resolveAt(target);
      if (resolved != null) _index = target;
      return resolved;
    } finally {
      _busy = false;
    }
  }
}
