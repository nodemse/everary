import 'dart:io';

/// Image du cache « Tiles ». Seul le nom de fichier est stocké en base : le fichier se trouve
/// toujours dans le dossier Tiles (voir TilesCacheDatabase).
class Tile {
  final String fileName;
  final File file;

  Tile({
    required this.fileName,
    required this.file,
  });
}
