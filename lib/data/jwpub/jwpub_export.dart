import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/data/jwpub/jwpub_import.dart';
import 'package:everary/data/jwpub/jwpub_signature.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/core/platform/background.dart';

/// Fichier .jwpub à partager pour une publication téléchargée, dans le dossier temporaire.
///
/// Dans l'ordre : la copie d'origine gardée à l'installation, sinon le fichier officiel
/// retéléchargé (publications installées avant que la copie soit gardée). Ces deux cas
/// conservent la signature JASPER. À défaut (hors ligne, publication personnelle), le zip
/// est reconstruit à partir du dossier : [signed] vaut alors false.
///
/// Retourne null en cas d'erreur.
Future<({File file, bool signed})?> jwpubForSharing(Publication pub) async {
  final String? pubPath = pub.path;
  if (pubPath == null) return null;
  if (!await Directory(pubPath).exists()) return null;

  final Directory tmp = await getTemporaryDirectory();
  final String outPath = path.join(tmp.path, path.basename(pubPath));

  final File original = File(path.join(pubPath, kOriginalJwpubName));
  if (!await original.exists()) {
    final Uint8List? bytes = await JwApi.downloadOfficialJwpub(pub);
    if (bytes != null) await original.writeAsBytes(bytes);
  }

  if (await original.exists()) {
    final bool signed = (await verifyJwpubSignatureAsync(await original.readAsBytes())).isOfficial;
    return (file: await original.copy(outPath), signed: signed);
  }

  // Le zip est fait dans un isolate pour ne pas figer l'interface.
  final bool ok = await runInBackground(() => _buildJwpub(pubPath, outPath));
  return ok ? (file: File(outPath), signed: false) : null;
}

bool _buildJwpub(String pubPath, String outPath) {
  final Directory dir = Directory(pubPath);

  final Archive contents = Archive();
  Uint8List? manifestBytes;

  for (final FileSystemEntity entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;

    final String relative = path.relative(entity.path, from: pubPath).replaceAll('\\', '/');
    final Uint8List bytes = entity.readAsBytesSync();

    if (relative == kOriginalJwpubName) continue;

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
