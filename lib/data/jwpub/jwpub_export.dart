import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/core/platform/background.dart';

/// Inverse de [jwpubUnzip] : recrée un fichier .jwpub à partir du dossier d'une publication
/// téléchargée.
///
/// Structure d'un .jwpub (zip) :
///   manifest.json
///   contents        (zip contenant tous les autres fichiers : base de données, images...)
///
/// Retourne le fichier généré (dans le dossier temporaire), ou null en cas d'erreur.
Future<File?> jwpubZip(Publication pub) async {
  final String? pubPath = pub.path;
  if (pubPath == null) return null;

  final Directory dir = Directory(pubPath);
  if (!await dir.exists()) return null;

  final Directory tmp = await getTemporaryDirectory();
  final String outPath = path.join(tmp.path, path.basename(pubPath));

  // Le zip est fait dans un isolate pour ne pas figer l'interface.
  final bool ok = await runInBackground(() => _buildJwpub(pubPath, outPath));
  return ok ? File(outPath) : null;
}

bool _buildJwpub(String pubPath, String outPath) {
  final Directory dir = Directory(pubPath);

  final Archive contents = Archive();
  Uint8List? manifestBytes;

  for (final FileSystemEntity entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;

    final String relative = path.relative(entity.path, from: pubPath).replaceAll('\\', '/');
    final Uint8List bytes = entity.readAsBytesSync();

    if (relative == 'manifest.json') {
      manifestBytes = bytes; // va à la racine du .jwpub, pas dans "contents"
    } else {
      contents.addFile(ArchiveFile(relative, bytes.length, bytes));
    }
  }

  if (manifestBytes == null) return false;

  final List<int>? contentsZip = ZipEncoder().encode(contents);
  if (contentsZip == null) return false;

  final Archive jwpub = Archive()
    ..addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes))
    ..addFile(ArchiveFile('contents', contentsZip.length, contentsZip));

  final List<int> jwpubZip = ZipEncoder().encode(jwpub);

  final File out = File(outPath);
  if (out.existsSync()) out.deleteSync();
  out.writeAsBytesSync(jwpubZip);
  return true;
}
