import 'dart:io';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/data/models/userdata/independent_media.dart';
import 'package:everary/data/models/userdata/location.dart';

class PlaylistItem {
  int playlistItemId;
  String? label;
  int? startTrimOffsetTicks;
  int? endTrimOffsetTicks;
  int? accuracy = 1;
  int? endAction = EverarySettings().playlistEndAction;
  IndependentMedia? thumbnail;
  int? position;
  int? durationTicks;
  int? majorMultimediaType;
  int? baseDurationTicks;
  Location? location;
  IndependentMedia? independentMedia;

  PlaylistItem({
    required this.playlistItemId,
    this.label,
    this.startTrimOffsetTicks,
    this.endTrimOffsetTicks,
    this.accuracy = 1,
    this.endAction = 0,
    this.thumbnail,
    this.position,
    this.durationTicks,
    this.majorMultimediaType,
    this.baseDurationTicks,
    this.location,
    this.independentMedia
  });

  /// Créé une instance Note à partir d'une map (ex: JSON)
  factory PlaylistItem.fromMap(Map<String, dynamic> map) {
    return PlaylistItem(
      playlistItemId: map['PlaylistItemId'],
      label: map['Label'],
      startTrimOffsetTicks: map['StartTrimOffsetTicks'],
      endTrimOffsetTicks: map['EndTrimOffsetTicks'],
      accuracy: map['Accuracy'] ?? 1,
      endAction: map['EndAction'] ?? EverarySettings().playlistEndAction,
      thumbnail: IndependentMedia(originalFileName: map['ThumbnailOriginalFileName'], filePath: map['ThumbnailFilePath'], mimeType: map['ThumbnailMimeType'], hash: map['ThumbnailHash']),
      position: map['Position'],
      durationTicks: map['DurationTicks'],
      majorMultimediaType: map['MajorMultimediaType'],
      baseDurationTicks: map['BaseDurationTicks'],
      location: Location.fromMap(map),
      independentMedia: IndependentMedia.fromMap(map),
    );
  }

  File? getThumbnailFile() {
    if(thumbnail == null) {
      return null;
    }

    if(thumbnail!.isNull()) {
      return null;
    }

    if(thumbnail!.filePath == null) {
      return null;
    }

    final userDataDir = PathService().userDataDirectory;
    final fullPath = '${userDataDir.path}/${thumbnail!.filePath}';
    final file = File(fullPath);

    return file;
  }
}
