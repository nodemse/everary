import 'dart:io';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/data/models/userdata/tag.dart';

class Playlist extends Tag {
  String? thumbnailFilePath;
  Playlist({required super.id, required super.type, required super.name, this.thumbnailFilePath});

  factory Playlist.fromMap(Map<String, dynamic> map) {
    return Playlist(
      id: map['TagId'],
      type: map['Type'] ?? 2,
      name: map['Name'],
      thumbnailFilePath: map['ThumbnailFilePath'],
    );
  }

  File? getThumbnailFile() {
    if (thumbnailFilePath == null) return null;
    if(thumbnailFilePath!.isEmpty) return null;
    
    final userDataDir = PathService().userDataDirectory;
    final fullPath = '${userDataDir.path}/$thumbnailFilePath';
    final file = File(fullPath);

    return file;
  }
}
