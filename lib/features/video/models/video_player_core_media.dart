import 'dart:async';


import 'package:everary/data/models/media/media.dart' as m;

// ─────────────────────────────────────────────────────────────────────────────
// Callbacks fournis par la page parente au core
// ─────────────────────────────────────────────────────────────────────────────

/// Appelé quand le lecteur atteint la fin d'un item.
/// Retourne `true` si le caller gère lui-même la suite (ex: playlist → item suivant),
/// `false` pour laisser le core faire un handleBack.
typedef OnEndReached = bool Function();

/// Appelé quand le core veut passer à l'item suivant/précédent.
/// Retourne `null` si impossible (plus d'items).
typedef OnNavigate = Future<VideoPlayerCoreMedia?> Function(int delta);

/// Données minimales que la page parente fournit pour chaque item.
class VideoPlayerCoreMedia {
  final m.Media media;
  final dynamic onlineVideo; // données API déjà chargées (optionnel)

  /// Si non-null, le core affichera une image statique au lieu d'une vidéo.
  /// La durée d'affichage est portée par [imageDuration].
  final String? imagePath; // chemin local (File.path)
  final Duration imageDuration;

  /// Bornes de découpe (playlist). `null` = début / fin naturels du média.
  final Duration? trimStart;
  final Duration? trimEnd;

  const VideoPlayerCoreMedia({
    required this.media,
    this.onlineVideo,
    this.imagePath,
    this.imageDuration = Duration.zero,
    this.trimStart,
    this.trimEnd,
  });

  bool get isImage => imagePath != null;
}
