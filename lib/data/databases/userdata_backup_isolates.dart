import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;
import 'package:everary/core/platform/background.dart';

// ============================================================================
// TRAVAIL LOURD (zip / unzip / hash) EXÉCUTÉ DANS UN ISOLATE
// Ces fonctions ne doivent référencer AUCUN singleton (database, PathService,
// AppLogger...) : elles tournent dans un isolate séparé.
// ============================================================================

// Entrée de zip standard (l'API de compression par fichier diffère selon les versions du package archive).
ArchiveFile _zipEntry(String name, List<int> bytes) => ArchiveFile(name, bytes.length, bytes);

/// Nombre d'écritures disque simultanées à l'extraction.
const int _extractParallelism = 8;

/// Attend que toutes les écritures en cours soient terminées dès que le lot est plein.
Future<void> _drainIfFull(List<Future<void>> pending, {bool force = false}) async {
  if (pending.isNotEmpty && (force || pending.length >= _extractParallelism)) {
    await Future.wait(pending);
    pending.clear();
  }
}

Future<void> _writeFile(String targetPath, List<int> bytes) async {
  final f = File(targetPath);
  await f.parent.create(recursive: true);
  await f.writeAsBytes(bytes);
}

/// Refuse les entrées qui sortiraient du dossier de destination (« zip-slip »).
bool _isInside(String destDir, String target) =>
    path.isWithin(destDir, target) || path.equals(destDir, target);

class BackupZipParams {
  final String userDataDirPath;
  final String dbFilePath;
  final String outputZipPath;
  final String manifestJson; // contient le placeholder __HASH__
  final int level;

  BackupZipParams({
    required this.userDataDirPath,
    required this.dbFilePath,
    required this.outputZipPath,
    required this.manifestJson,
    required this.level,
  });
}

Future<String> buildBackupZip(BackupZipParams p) async {
  final dbBytes = await File(p.dbFilePath).readAsBytes();
  final hash = sha256.convert(dbBytes).toString();

  final archive = Archive();
  archive.addFile(_zipEntry('userData.db', dbBytes));

  for (final entity in Directory(p.userDataDirPath).listSync(recursive: true)) {
    if (entity is File) {
      final name = path.basename(entity.path);
      if (!name.endsWith('manifest.json') && !name.startsWith('userData.db')) {
        try {
          final bytes = await entity.readAsBytes();
          archive.addFile(_zipEntry(name, bytes));
        } catch (_) {}
      }
    }
  }

  final manifestBytes = utf8.encode(p.manifestJson.replaceAll('__HASH__', hash));
  archive.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));

  final zipBytes = ZipEncoder().encode(archive, level: p.level);
  await File(p.outputZipPath).writeAsBytes(zipBytes, flush: true);
  return hash;
}

class PlaylistZipParams {
  final String dbFilePath;
  final List<String> mediaFilePaths;
  final String outputZipPath;
  final String manifestJson; // contient le placeholder __HASH__

  PlaylistZipParams({
    required this.dbFilePath,
    required this.mediaFilePaths,
    required this.outputZipPath,
    required this.manifestJson,
  });
}

Future<void> buildPlaylistZip(PlaylistZipParams p) async {
  final archive = Archive();
  final addedNames = <String>{};

  for (final mediaPath in p.mediaFilePaths) {
    final file = File(mediaPath);
    final name = path.basename(mediaPath);
    if (addedNames.contains(name) || !await file.exists()) continue;
    final bytes = await file.readAsBytes();
    archive.addFile(_zipEntry(name, bytes));
    addedNames.add(name);
  }

  final dbBytes = await File(p.dbFilePath).readAsBytes();
  final hash = sha256.convert(dbBytes).toString();
  archive.addFile(_zipEntry('userData.db', dbBytes));

  final manifestBytes = utf8.encode(p.manifestJson.replaceAll('__HASH__', hash));
  archive.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));

  final zipBytes = ZipEncoder().encode(archive, level: DeflateLevel.defaultCompression);
  await File(p.outputZipPath).writeAsBytes(zipBytes, flush: true);
}

class UnzipParams {
  final String zipPath;
  final String destDirPath;
  UnzipParams(this.zipPath, this.destDirPath);
}

/// Décompresse un backup dans [destDirPath]. Ne renvoie rien.
/// Les fichiers sont écrits par lots de [_extractParallelism] pendant que la suite est décompressée.
Future<void> unzipBackup(UnzipParams p) async {
  final bytes = await File(p.zipPath).readAsBytes();
  final archive = ZipDecoder().decodeBytes(bytes);
  final pending = <Future<void>>[];

  for (final archiveFile in archive) {
    final target = path.normalize(path.join(p.destDirPath, archiveFile.name));
    if (!_isInside(p.destDirPath, target)) continue;

    if (archiveFile.isFile) {
      pending.add(_writeFile(target, archiveFile.content as List<int>));
      await _drainIfFull(pending);
    } else {
      await Directory(target).create(recursive: true);
    }
  }
  await _drainIfFull(pending, force: true);
}

/// Décompresse un backup dans un dossier TEMPORAIRE [p.destDirPath] (recréé à vide).
/// Retourne true si l'archive contient bien `userData.db`.
/// L'app continue de tourner sur l'ancienne base pendant ce temps : le remplacement final se fait ensuite
/// par un simple renommage de dossier (quasi instantané).
Future<bool> unzipBackupToStaging(UnzipParams p) async {
  final dest = Directory(p.destDirPath);
  if (await dest.exists()) await dest.delete(recursive: true);
  await dest.create(recursive: true);

  final bytes = await File(p.zipPath).readAsBytes();
  final archive = ZipDecoder().decodeBytes(bytes);
  final pending = <Future<void>>[];
  bool hasDb = false;

  for (final archiveFile in archive) {
    final target = path.normalize(path.join(p.destDirPath, archiveFile.name));
    if (!_isInside(p.destDirPath, target)) continue;

    if (archiveFile.isFile) {
      if (archiveFile.name == 'userData.db') hasDb = true;
      pending.add(_writeFile(target, archiveFile.content as List<int>));
      await _drainIfFull(pending);
    } else {
      await Directory(target).create(recursive: true);
    }
  }
  await _drainIfFull(pending, force: true);

  if (!hasDb) await dest.delete(recursive: true);
  return hasDb;
}

/// Décompresse une playlist : userData.db va dans [tempDbPath], le reste
/// (sauf manifest.json) dans [userDataDirPath].
Future<bool> unzipPlaylist(List<String> args) async {
  final zipPath = args[0];
  final userDataDirPath = args[1];
  final tempDbPath = args[2];

  final bytes = await File(zipPath).readAsBytes();
  final archive = ZipDecoder().decodeBytes(bytes);
  final pending = <Future<void>>[];
  bool hasDb = false;

  for (final archiveFile in archive) {
    if (archiveFile.isFile) {
      if (archiveFile.name == 'userData.db') {
        pending.add(_writeFile(tempDbPath, archiveFile.content as List<int>));
        hasDb = true;
      } else if (archiveFile.name != 'manifest.json') {
        final target = path.normalize(path.join(userDataDirPath, archiveFile.name));
        if (!_isInside(userDataDirPath, target)) continue;
        pending.add(_writeFile(target, archiveFile.content as List<int>));
      }
      await _drainIfFull(pending);
    } else {
      final target = path.normalize(path.join(userDataDirPath, archiveFile.name));
      if (_isInside(userDataDirPath, target)) await Directory(target).create(recursive: true);
    }
  }
  await _drainIfFull(pending, force: true);
  return hasDb;
}

Future<String> runBackupZip(BackupZipParams p) => runInBackground(() => buildBackupZip(p));

Future<void> runPlaylistZip(String dbPath, List<String> mediaPaths, String outPath, String manifestJson) =>
    runInBackground(() => buildPlaylistZip(PlaylistZipParams(
          dbFilePath: dbPath,
          mediaFilePaths: mediaPaths,
          outputZipPath: outPath,
          manifestJson: manifestJson,
        )));

Future<void> runUnzipBackup(String zipPath, String destPath) =>
    runInBackground(() => unzipBackup(UnzipParams(zipPath, destPath)));

/// Décompresse dans un dossier temporaire (voir [unzipBackupToStaging]). Retourne true si userData.db est présent.
Future<bool> runUnzipBackupToStaging(String zipPath, String stagingPath) =>
    runInBackground(() => unzipBackupToStaging(UnzipParams(zipPath, stagingPath)));

Future<bool> runUnzipPlaylist(String zipPath, String userDataDirPath, String tempDbPath) =>
    runInBackground(() => unzipPlaylist([zipPath, userDataDirPath, tempDbPath]));

/// Lit le manifest dans un isolate (decodage ZIP lourd). Renvoie [nom, appareil, date ISO].
Future<List<String>?> readBackupManifest(String filePath) async {
  final bytes = await File(filePath).readAsBytes();
  final archive = ZipDecoder().decodeBytes(bytes);

  ArchiveFile? manifestFile = archive.files.firstWhereOrNull((f) => f.name == 'manifest.json');
  if (manifestFile == null) return null;

  final manifestData = jsonDecode(utf8.decode(manifestFile.content as List<int>)) as Map<String, dynamic>;
  return [
    manifestData['name'] as String,
    manifestData['userDataBackup']['deviceName'] as String,
    manifestData['userDataBackup']['lastModifiedDate'] as String,
  ];
}

Future<List<String>?> runReadBackupManifest(String filePath) =>
    runInBackground(() => readBackupManifest(filePath));