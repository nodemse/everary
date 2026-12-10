import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/data/models/tile.dart';

/// Cache des images téléchargées (dossier Tiles).
///
/// La base ne contient QUE les noms de fichiers (table `Tile`, clé primaire sans rowid) : le
/// dossier est toujours [PathService.tilesDirectory], inutile de répéter le chemin complet sur
/// chaque ligne (et il reste juste si le dossier de l'application change, ex. iOS).
///
/// Au démarrage, une seule requête sur une seule colonne remplit un index en mémoire
/// (nom en minuscules → nom réel) : chaque recherche d'image est ensuite en O(1) et SYNCHRONE
/// ([getCachedImage]), ce qui permet d'afficher une image déjà en cache dès la première frame.
class TilesCacheDatabase {
  static final TilesCacheDatabase _instance = TilesCacheDatabase._internal();
  factory TilesCacheDatabase() => _instance;
  TilesCacheDatabase._internal();

  late Database database;

  /// Nom en minuscules → nom réel du fichier dans Tiles.
  final Map<String, String> _fileNames = {};

  /// URL → nom de fichier (évite de recalculer le SHA-256 à chaque affichage).
  final Map<String, String> _urlFileNames = {};

  /// Téléchargements en cours : deux widgets qui demandent la même image n'en lancent qu'un.
  final Map<String, Future<Tile?>> _pendingDownloads = {};

  /// Incrémenté à chaque image ajoutée au cache : les widgets encore sans image l'écoutent
  /// et s'affichent dès que LEUR fichier est disponible (sans dépendre de leur propre Future).
  final ValueNotifier<int> revision = ValueNotifier(0);

  /// Limite des téléchargements d'images simultanés : au démarrage, des dizaines d'images
  /// partent en même temps et certaines requêtes restaient bloquées.
  static const int _maxConcurrentDownloads = 6;
  static const Duration _downloadTimeout = Duration(seconds: 20);
  int _activeDownloads = 0;
  final Queue<Completer<void>> _downloadQueue = Queue();

  Future<void> _acquireSlot() {
    if (_activeDownloads < _maxConcurrentDownloads) {
      _activeDownloads++;
      return Future.value();
    }
    final c = Completer<void>();
    _downloadQueue.add(c);
    return c.future;
  }

  void _releaseSlot() {
    if (_downloadQueue.isNotEmpty) {
      _downloadQueue.removeFirst().complete(); // le slot passe directement au suivant
    } else {
      _activeDownloads--;
    }
  }

  Future<void> initialize() async {
    database = await openDatabase(
      getTilesDatabasePath(),
      version: 1,
      onCreate: (db, version) => _createTables(db),
    );
    await fetchTilesCache();
  }

  Future<void> _createTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS Tile (
        FileName TEXT NOT NULL PRIMARY KEY COLLATE NOCASE
      ) WITHOUT ROWID
    ''');
  }

  void clearTiles() {
    _fileNames.clear();
    _urlFileNames.clear();
  }

  Future<void> fetchTilesCache() async {
    try {
      clearTiles();
      final result = await database.rawQuery('SELECT FileName FROM Tile');
      for (final row in result) {
        final name = row['FileName'] as String;
        _fileNames[name.toLowerCase()] = name;
      }
    } catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de la récupération des images', error: e, stackTrace: stackTrace);
    }
  }

  Tile _tile(String fileName) =>
      Tile(fileName: fileName, file: File(p.join(PathService().tilesDirectory.path, fileName)));

  /// Image déjà présente dans le cache (O(1)), sinon null.
  Tile? getImagePath(String filename) {
    final name = _fileNames[filename.toLowerCase()];
    return name == null ? null : _tile(name);
  }

  String _cacheFileNameForUrl(String url) {
    return _urlFileNames.putIfAbsent(url, () {
      final path = Uri.tryParse(url)?.path;
      final basename = p.basename(path ?? url);
      final name = basename.isEmpty ? 'image' : basename;
      return '${sha256.convert(utf8.encode(url))}_$name';
    });
  }

  /// Version SYNCHRONE de [getOrDownloadImage] : l'image si elle est disponible sans réseau
  /// (déjà en cache ou fichier local), sinon null. Sert de valeur initiale aux widgets d'image.
  Tile? getCachedImage(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) return null;
    if (imageUrl.startsWith('https')) {
      return getImagePath(_cacheFileNameForUrl(imageUrl));
    }
    return _localTile(imageUrl);
  }

  Tile _localTile(String imageUrl) {
    final filename = p.basename(imageUrl);
    if (imageUrl.startsWith('file')) {
      return Tile(fileName: filename, file: File.fromUri(Uri.parse(imageUrl)));
    }
    return Tile(fileName: filename, file: File(imageUrl));
  }

  Future<void> _addImageToDatabase(String filename) async {
    try {
      await database.insert(
        'Tile',
        {'FileName': filename},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de l\'enregistrement de l\'image $filename', error: e, stackTrace: stackTrace);
    }
  }

  Future<Tile?> downloadImage(String imageUrl, String filename) {
    // ATTENTION : le callback de whenComplete doit être un bloc { } et NON une flèche (=>).
    // `_pendingDownloads.remove(...)` renvoie le Future lui-même (celui qu'on est en train de
    // compléter) : avec une flèche, whenComplete l'attendrait => deadlock, le Future ne se termine jamais.
    return _pendingDownloads[filename] ??= _download(imageUrl, filename).whenComplete(() {
      _pendingDownloads.remove(filename);
    });
  }

  Future<Tile?> _download(String imageUrl, String filename) async {
    await _acquireSlot();
    try {
      final tile = _tile(filename);
      final response = await JwApi.httpGet(imageUrl, isImage: true).timeout(_downloadTimeout);

      if (response.statusCode == 200 && response.data is List<int> && (response.data as List<int>).isNotEmpty) {
        // Écriture dans un fichier temporaire puis renommage : jamais de fichier à moitié écrit lu par Image.file
        final tmp = File('${tile.file.path}.part');
        await tmp.writeAsBytes(response.data, flush: true);
        await tmp.rename(tile.file.path);
        _fileNames[filename.toLowerCase()] = filename;
        _addImageToDatabase(filename);
        revision.value++;
        return tile;
      }

      AppLogger.logger.e('Erreur lors du téléchargement : ${response.statusCode} - ${response.statusMessage} - $imageUrl');
      return null;
    } catch (e, stackTrace) {
      AppLogger.logger.e('Échec du téléchargement de l\'image $imageUrl', error: e, stackTrace: stackTrace);
      return null;
    } finally {
      _releaseSlot();
    }
  }

  Future<Tile?> getOrDownloadImage(String? imageUrl) async {
    if (imageUrl == null || imageUrl.isEmpty) return null;

    if (imageUrl.startsWith('https')) {
      final filename = _cacheFileNameForUrl(imageUrl);
      return getImagePath(filename) ?? await downloadImage(imageUrl, filename);
    }
    return _localTile(imageUrl);
  }

  /// Supprime une image du cache : fichier dans Tiles + ligne en base + entrée en mémoire.
  /// [filename] peut être le nom d'origine de l'image (« xxx_sqs_lg.jpg ») : les fichiers
  /// « <hash>_xxx_sqs_lg.jpg » correspondants sont supprimés aussi. Sans effet si absente.
  Future<void> removeImage(String filename) async {
    try {
      final target = filename.toLowerCase();
      final suffix = '_$target';
      final lowerNames = _fileNames.keys
          .where((name) => name == target || name.endsWith(suffix))
          .toList();
      if (lowerNames.isEmpty) {
        // Fichier présent sans ligne en base (écriture interrompue...) : on le supprime quand même.
        final orphan = _tile(filename).file;
        if (await orphan.exists()) await orphan.delete();
        return;
      }

      final names = [for (final lower in lowerNames) _fileNames.remove(lower)!];
      _urlFileNames.removeWhere((_, name) => lowerNames.contains(name.toLowerCase()));

      final batch = database.batch();
      for (final name in names) {
        batch.delete('Tile', where: 'FileName = ?', whereArgs: [name]);
      }
      await batch.commit(noResult: true);

      for (final name in names) {
        final file = _tile(name).file;
        if (await file.exists()) await file.delete();
      }
    } catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de la suppression de l\'image $filename', error: e, stackTrace: stackTrace);
    }
  }

  Future<void> createDbTilesCache(Database db) => _createTables(db);
}
