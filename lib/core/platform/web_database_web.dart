import 'dart:io';

import 'package:file/memory.dart';
import 'package:sqflite/sqflite.dart';
// Seule façon de fournir sa propre fabrique : `databaseFactory` refuse les autres implémentations.
// ignore: implementation_imports
import 'package:sqflite_common/src/mixin/factory.dart' show buildDatabaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Un navigateur n'a ni fichiers ni SQLite : les fichiers vivent en mémoire, les bases dans
/// SQLite compilé en WebAssembly et conservé par le navigateur. Tout le code de l'application
/// qui utilise `File`, `Directory` ou `openDatabase` marche ainsi sans changement.
void installWebDatabase() {
  final fs = MemoryFileSystem();
  IOOverrides.global = _MemoryOverrides(fs);
  databaseFactory = _bridge(databaseFactoryFfiWebNoWebWorker);
}

final class _MemoryOverrides extends IOOverrides {
  final MemoryFileSystem fs;
  _MemoryOverrides(this.fs);

  @override
  Directory createDirectory(String path) => fs.directory(path);
  @override
  File createFile(String path) => fs.file(path);
  @override
  Link createLink(String path) => fs.link(path);
  @override
  Directory getCurrentDirectory() => fs.currentDirectory;
  @override
  Directory getSystemTempDirectory() => fs.systemTempDirectory;
  @override
  Future<FileStat> stat(String path) => fs.stat(path);
  @override
  FileStat statSync(String path) => fs.statSync(path);
  @override
  Future<FileSystemEntityType> fseGetType(String path, bool followLinks) => fs.type(path, followLinks: followLinks);
  @override
  FileSystemEntityType fseGetTypeSync(String path, bool followLinks) => fs.typeSync(path, followLinks: followLinks);
  @override
  Future<bool> fseIdentical(String path1, String path2) => fs.identical(path1, path2);
  @override
  bool fseIdenticalSync(String path1, String path2) => fs.identicalSync(path1, path2);
}

/// Recopie la base gardée par le navigateur dans le fichier [path] (avant de l'exporter).
Future<void> databaseToFile(String path) async {
  if (!await databaseFactoryFfiWebNoWebWorker.databaseExists(path)) return;
  await File(path).create(recursive: true);
  await File(path).writeAsBytes(await databaseFactoryFfiWebNoWebWorker.readDatabaseBytes(path));
}

/// Remplace la base du navigateur par le fichier [path] (après une restauration).
Future<void> fileToDatabase(String path) async {
  await databaseFactoryFfiWebNoWebWorker.deleteDatabase(path);
  await databaseFactoryFfiWebNoWebWorker.writeDatabaseBytes(path, await File(path).readAsBytes());
}

/// La fabrique de bases du navigateur, avec un passage par les fichiers : une base écrite
/// comme un fichier (publication extraite, base copiée) est chargée à sa première ouverture.
DatabaseFactory _bridge(DatabaseFactory inner) {
  final loaded = <String>{};

  Future<void> load(String path) async {
    final file = File(path);
    if (!await file.exists()) return;
    // Les notes vivent dans la base du navigateur : un fichier recréé au démarrage ne l'écrase pas.
    if (path.contains('/userdata/') && await inner.databaseExists(path)) return;
    final stamp = '$path@${(await file.lastModified()).microsecondsSinceEpoch}';
    if (!loaded.add(stamp)) return;
    await inner.writeDatabaseBytes(path, await file.readAsBytes());
  }

  return buildDatabaseFactory(
    tag: 'everary_web',
    invokeMethod: (String method, [Object? arguments]) async {
      var args = arguments;
      if (args case {'path': final String path}) {
        if (method == 'openDatabase' || method == 'databaseExists') await load(path);
        if (method == 'deleteDatabase' && await File(path).exists()) await File(path).delete();
        // SQLite dans le navigateur ne connaît qu'une connexion par base.
        if (method == 'openDatabase') args = {...args as Map, 'singleInstance': true};
      }
      return (inner as dynamic).invokeMethod<Object?>(method, args);
    },
  );
}
