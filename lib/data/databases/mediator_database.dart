import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/models/media/media_images.dart';
import 'package:everary/data/models/media/media_language.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/core/platform/background.dart';
import 'package:archive/archive.dart';

class MediatorDatabase {
  static final MediatorDatabase _instance = MediatorDatabase._internal();
  factory MediatorDatabase() => _instance;
  MediatorDatabase._internal();

  late Database database;

  static const int _version = 1;

  static const String tableImages           = 'Images';
  static const String tableLanguage         = 'Language';
  static const String tableCategory         = 'Category';
  static const String tableCategoryMediaMap = 'CategoryMediaMap';
  static const String tableMedia            = 'Media';
  static const String tableMediaChecksumMap = 'MediaChecksumMap';

  // ──────────────────────────────────────────────────────────────────────────
  // Initialisation
  // ──────────────────────────────────────────────────────────────────────────

  bool _ready = false;
  Future<void>? _initFuture;

  /// Ouvre la base si ce n'est pas déjà fait (partage l'ouverture en cours, réessaie après un échec).
  Future<void> ensureInitialized() async {
    if (_ready) return;
    final running = _initFuture ??= initialize().whenComplete(() => _initFuture = null);
    await running;
  }

  Future<void> initialize() async {
    final mediatorDbPath = getMediatorDatabasePath();

    _ready = false;
    database = await openDatabase(
      mediatorDbPath,
      version: _version,
      onCreate: _onCreate,
    );

    await _ensureIndexes();
    _ready = true;
  }

  /// Crée les index manquants sur les bases DÉJÀ existantes (onCreate ne
  /// s'exécute qu'à la création). Sans index sur Images(MediaId), chaque
  /// LEFT JOIN parcourait toute la table Images : c'est la cause du chargement bloqué.
  Future<void> _ensureIndexes() async {
    const indexes = {
      'IdxImagesMediaId':        'CREATE INDEX IF NOT EXISTS IdxImagesMediaId        ON Images (MediaId)',
      'IdxImagesCategoryId':     'CREATE INDEX IF NOT EXISTS IdxImagesCategoryId     ON Images (CategoryId)',
      'IdxCatMediaMapMedia':     'CREATE INDEX IF NOT EXISTS IdxCatMediaMapMedia     ON CategoryMediaMap (MediaId)',
      'IdxCatMediaMapCatPos':    'CREATE INDEX IF NOT EXISTS IdxCatMediaMapCatPos    ON CategoryMediaMap (CategoryId, Position)',
      'IdxMediaPrimaryCategory': 'CREATE INDEX IF NOT EXISTS IdxMediaPrimaryCategory ON Media (PrimaryCategory)',
    };

    try {
      // Redondant avec la PK (CategoryId, MediaId) : ralentit les insertions pour rien.
      await database.execute('DROP INDEX IF EXISTS IdxCatMediaCat');

      // Une seule requête de lecture au lieu de 5 CREATE INDEX à chaque démarrage :
      // dans le cas normal tous les index existent déjà et on ne fait rien d'autre.
      final names = indexes.keys.map((n) => "'$n'").join(',');
      final existing = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND name IN ($names)",
      );
      final existingNames = existing.map((r) => r['name'] as String).toSet();

      for (final entry in indexes.entries) {
        if (existingNames.contains(entry.key)) continue;
        await database.execute(entry.value);
      }
    } catch (e) {
      debugPrint('Mediator index error: $e');
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Schéma
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    // ── IMAGES ──────────────────────────────────────────────────────────────
    batch.execute('''
      CREATE TABLE $tableImages (
        CategoryId                TEXT,
        MediaId                   TEXT,
        PrefixUrl                 TEXT,
        SquareImageUrl            TEXT,
        SquareFullSizeImageUrl    TEXT,
        WideImageUrl              TEXT,
        WideFullSizeImageUrl      TEXT,
        ExtraWideImageUrl         TEXT,
        ExtraWideFullSizeImageUrl TEXT
      )
    ''');

    // ── LANGUAGE ─────────────────────────────────────────────────────────────
    batch.execute('''
      CREATE TABLE $tableLanguage (
        Symbol         TEXT PRIMARY KEY,
        Locale         TEXT,
        Vernacular     TEXT,
        Name           TEXT,
        IsLanguagePair INTEGER NOT NULL DEFAULT 0,
        IsSignLanguage INTEGER NOT NULL DEFAULT 0,
        IsRtl          INTEGER NOT NULL DEFAULT 0,
        Etag           TEXT,
        LastModified   TEXT
      )
    ''');

    // ── CATEGORY ─────────────────────────────────────────────────────────────
    batch.execute('''
      CREATE TABLE $tableCategory (
        CategoryId     TEXT    PRIMARY KEY,
        Key            TEXT    NOT NULL,
        Type           TEXT,
        Name           TEXT,
        LanguageSymbol TEXT,
        ParentId       TEXT
      )
    ''');

    // ── CATEGORY_MEDIA_MAP (Clé composite) ───────────────────────────────────
    batch.execute('''
      CREATE TABLE $tableCategoryMediaMap (
        CategoryId TEXT    NOT NULL,
        MediaId    TEXT    NOT NULL,
        Position   INTEGER,
        PRIMARY KEY (CategoryId, MediaId)
      )
    ''');

    // ── MEDIA ────────────────────────────────────────────────────────────────
    batch.execute('''
      CREATE TABLE $tableMedia (
        MediaId                    TEXT    PRIMARY KEY,
        NaturalKey                 TEXT,
        LanguageAgnosticNaturalKey TEXT,
        LanguageSymbol             TEXT,
        Type                       TEXT,
        Duration                   REAL NOT NULL DEFAULT 0,
        FirstPublished             TEXT,
        IsConventionRelease        INTEGER NOT NULL DEFAULT 0,
        DocumentId                 INTEGER,
        IssueTagNumber             INTEGER,
        RemoteType                 TEXT,
        PrimaryCategory            TEXT,
        KeySymbol                  TEXT,
        Title                      TEXT,
        Track                      INTEGER,
        FOREIGN KEY (PrimaryCategory) REFERENCES $tableCategory (CategoryId) 
            ON DELETE SET NULL 
            ON UPDATE CASCADE
      )
    ''');

    // ── MEDIA_CHECKSUM_MAP (Clé composite) ───────────────────────────────────
    batch.execute('''
      CREATE TABLE $tableMediaChecksumMap (
        MediaId    TEXT    NOT NULL,
        Checksum   TEXT    NOT NULL,
        Position   INTEGER,
        PRIMARY KEY (MediaId, Checksum)
      )
    ''');

    // ── INDEX ────────────────────────────────────────────────────────────────
    batch.execute('CREATE INDEX IdxCategoryKeyLang   ON $tableCategory         (Key, LanguageSymbol)');
    batch.execute('CREATE INDEX IdxCategoryLang      ON $tableCategory         (LanguageSymbol)');
    batch.execute('CREATE INDEX IdxCategoryParent    ON $tableCategory         (ParentId)');
    batch.execute('CREATE INDEX IdxMediaNaturalKey   ON $tableMedia            (NaturalKey)');
    batch.execute('CREATE INDEX IdxMediaLang         ON $tableMedia            (LanguageSymbol)');
    batch.execute('CREATE INDEX IF NOT EXISTS IdxImagesMediaId        ON $tableImages           (MediaId)');
    batch.execute('CREATE INDEX IF NOT EXISTS IdxImagesCategoryId     ON $tableImages           (CategoryId)');
    batch.execute('CREATE INDEX IF NOT EXISTS IdxCatMediaMapMedia     ON $tableCategoryMediaMap (MediaId)');
    batch.execute('CREATE INDEX IF NOT EXISTS IdxCatMediaMapCatPos    ON $tableCategoryMediaMap (CategoryId, Position)');
    batch.execute('CREATE INDEX IF NOT EXISTS IdxMediaPrimaryCategory ON $tableMedia            (PrimaryCategory)');

    await batch.commit(noResult: true);
  }

  // ──────────────────────────────────────────────────────────────────────────
  // API publique
  // ──────────────────────────────────────────────────────────────────────────

  Future<List<Media>> loadTeachingToolboxVideos(MepsLanguage language) => loadMediasFromCategory(language, 'TeachingToolbox');

  Future<List<Media>> loadLatestMedias(MepsLanguage language) => loadMediasFromCategory(language, 'LatestAudioVideo');

  /// Délègue à AppDataService, qui gère le chargement à la demande, l'état
  /// « chargé / pas chargé » et les chargements concurrents (changement de langue).
  Future<void> updateLibraryCategories(MepsLanguage language) => AppDataService().loadMediaCategories(language: language);

  Future<Media?> getMediaItemById(String mediaId) async {
    final List<Map<String, dynamic>> rows = await database.rawQuery('''
      SELECT 
        m.*, 
        i.*, 
        c.Name AS CategoryName
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      LEFT JOIN ${MediatorDatabase.tableCategory} c 
        ON m.PrimaryCategory = c.CategoryId
      WHERE m.MediaId = ?
      LIMIT 1
    ''', [mediaId]);

    if (rows.isEmpty) return null;
    return _rowToMedia(rows.first);
  }

  /// Requête par paquets de 400 ids : évite l'erreur « too many SQL variables »
  /// (limite SQLite) qui laissait le loading bloqué à l'infini sur les grosses
  /// catégories. L'ordre de [mediaIds] est conservé.
  Future<List<Media>> getMediaItemsByIds(List<String> mediaIds) async {
    if (mediaIds.isEmpty) return [];

    const int chunkSize = 400;
    final Map<String, Media> mediaMap = {};

    for (int start = 0; start < mediaIds.length; start += chunkSize) {
      final int end = (start + chunkSize < mediaIds.length) ? start + chunkSize : mediaIds.length;
      final List<String> chunk = mediaIds.sublist(start, end);
      final String placeholders = List.filled(chunk.length, '?').join(',');

      final List<Map<String, dynamic>> rows = await database.rawQuery('''
        SELECT 
          m.*, 
          i.*, 
          c.Name AS CategoryName
        FROM ${MediatorDatabase.tableMedia} m
        LEFT JOIN ${MediatorDatabase.tableImages} i 
          ON m.MediaId = i.MediaId
        LEFT JOIN ${MediatorDatabase.tableCategory} c 
          ON m.PrimaryCategory = c.CategoryId
        WHERE m.MediaId IN ($placeholders)
      ''', chunk);

      for (final row in rows) {
        mediaMap[row['MediaId'].toString()] = _rowToMedia(row);
      }

      // Laisse respirer l'UI entre deux paquets (le spinner reste fluide)
      if (end < mediaIds.length) await Future.delayed(Duration.zero);
    }

    return mediaIds
        .map((id) => mediaMap[id])
        .whereType<Media>()
        .toList();
  }

  Future<Media?> getMediaItemFromLank(String lank, String wtlocale) async {
    final List<Map<String, dynamic>> rows = await database.rawQuery('''
      SELECT 
        m.*, 
        i.*, 
        c.Name AS CategoryName
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      LEFT JOIN ${MediatorDatabase.tableCategory} c 
        ON m.PrimaryCategory = c.CategoryId
      WHERE m.LanguageAgnosticNaturalKey = ? AND m.LanguageSymbol = ?
      LIMIT 1
    ''', [lank, wtlocale]);

    if (rows.isEmpty) return null;

    return _rowToMedia(rows.first);
  }

  Future<Media?> getMediaItemByNaturalKey(
    String naturalKey,
    String languageSymbol,
  ) async {
    final List<Map<String, dynamic>> rows = await database.rawQuery('''
      SELECT 
        m.*, 
        i.*, 
        c.Name AS CategoryName
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      LEFT JOIN ${MediatorDatabase.tableCategory} c 
        ON m.PrimaryCategory = c.CategoryId
      WHERE m.LanguageAgnosticNaturalKey = ? AND m.LanguageSymbol = ?
      LIMIT 1
    ''', [naturalKey, languageSymbol]);

    if (rows.isEmpty) return null;
    
    return _rowToMedia(rows.first);
  }

  Future<List<Media>> getAllMedias({String? languageSymbol}) async {
    final List<String> whereClauses = [];
    final List<dynamic> whereArgs = [];

    if (languageSymbol != null && languageSymbol.isNotEmpty) {
      whereClauses.add('m.LanguageSymbol = ?');
      whereArgs.add(languageSymbol);
    }

    final String whereSql = whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : '';

    final rows = await database.rawQuery('''
      SELECT 
        m.*, 
        i.*, 
        c.Name AS CategoryName
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      LEFT JOIN ${MediatorDatabase.tableCategory} c 
        ON m.PrimaryCategory = c.CategoryId
      $whereSql
      ORDER BY m.Title ASC
    ''', whereArgs);

    return rows.map((row) => _rowToMedia(row)).toList();
  }

  Future<Media?> getMediaItem({
    String? keySymbol,
    int? track,
    int? documentId,
    int? issueTagNumber,
    dynamic mepsLanguage,
    bool? isVideo,
    bool? isFavorite,
  }) async {
    final List<String> whereClauses = [];
    final List<dynamic> whereArgs = [];

    if (keySymbol != null) {
      whereClauses.add('m.KeySymbol = ?');
      whereArgs.add(keySymbol);
    }
    if (track != null) {
      whereClauses.add('m.Track = ?');
      whereArgs.add(track);
    }
    if (documentId != null && documentId != 0) {
      whereClauses.add('m.DocumentId = ?');
      whereArgs.add(documentId);
    }
    if (issueTagNumber != null && issueTagNumber != 0) {
      String issueStr = issueTagNumber.toString();
      if (issueStr.endsWith('00')) issueStr = issueStr.substring(0, 6);
      whereClauses.add('m.IssueTagNumber = ?');
      whereArgs.add(int.tryParse(issueStr) ?? 0);
    }

    final languageSymbol = (MepsLanguages.resolve(mepsLanguage) ?? EverarySettings().libraryLanguage.value).symbol;

    if (languageSymbol != null) {
      whereClauses.add('m.LanguageSymbol = ?');
      whereArgs.add(languageSymbol);
    }
    if (isVideo != null) {
      whereClauses.add('m.Type = ?');
      whereArgs.add(isVideo ? 'VIDEO' : 'AUDIO');
    }

    if (whereClauses.isEmpty) return null;

    // --- MISE À JOUR DE LA REQUÊTE ---
    final String query = '''
      SELECT 
        m.*, 
        i.*, 
        c.Name AS CategoryName 
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      LEFT JOIN ${MediatorDatabase.tableCategory} c 
        ON m.PrimaryCategory = c.CategoryId
      WHERE ${whereClauses.join(' AND ')}
      LIMIT 1
    ''';

    final rows = await database.rawQuery(query, whereArgs);
    if (rows.isEmpty) return null;
    
    return _rowToMedia(rows.first, isFavorite: isFavorite);
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Helpers — lecture
  // ──────────────────────────────────────────────────────────────────────────

  Future<List<Media>> loadMediasFromCategory(
    MepsLanguage language,
    String categoryKey,
  ) async {
    final sym = language.symbol;
    final mediaRows = await database.rawQuery('''
      SELECT 
        m.*, 
        i.*, 
        pc.Name AS CategoryName
      FROM ${MediatorDatabase.tableMedia} m
      INNER JOIN ${MediatorDatabase.tableCategoryMediaMap} map 
        ON m.MediaId = map.MediaId
      INNER JOIN ${MediatorDatabase.tableCategory} c 
        ON map.CategoryId = c.CategoryId
      LEFT JOIN ${MediatorDatabase.tableCategory} pc 
        ON m.PrimaryCategory = pc.CategoryId
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      WHERE c.Key = ? AND c.LanguageSymbol = ?
      ORDER BY map.Position ASC
    ''', [categoryKey, sym]);

    return mediaRows.map((row) => _rowToMedia(row)).toList();
  }

  Future<MediaCategory?> loadCategory(String categoryKey, String languageSymbol) async {
    final List<Map<String, dynamic>> rows = await database.query(
      MediatorDatabase.tableCategory,
      where: 'Key = ? AND LanguageSymbol = ?',
      whereArgs: [categoryKey, languageSymbol],
    );

    if (rows.isEmpty) return null;

    return await loadCategoryTree(rows.first);
  }

  Future<MediaImages?> _loadCategoryImages(String categoryId) async {
    final rows = await database.query(MediatorDatabase.tableImages, where: 'CategoryId = ?', whereArgs: [categoryId], limit: 1);
    return rows.isEmpty ? null : MediaImages.fromMap(rows.first);
  }

  /// Version légère de loadCategoryTree : ne charge PAS les sous-catégories
  /// (loadCategoryTree les chargeait, puis les pages les rechargeaient une 2e fois).
  Future<MediaCategory> loadCategoryShallow(Map<String, dynamic> row) async {
    final String catId = row['CategoryId'];

    final mediaRows = await database.query(
      MediatorDatabase.tableCategoryMediaMap,
      columns: ['MediaId'],
      where: 'CategoryId = ?',
      orderBy: 'Position ASC',
      whereArgs: [catId],
    );

    final mediaIds = mediaRows.map((r) => r['MediaId'] as String).toList();

    return MediaCategory.fromMap(row, images: await _loadCategoryImages(catId), mediaIds: mediaIds, subCategories: const []);
  }

  Future<MediaCategory> loadCategoryTree(Map<String, dynamic> row) async {
    final String catId = row['CategoryId'];

    // 1. Images de la catégorie (table Images)
    final images = await _loadCategoryImages(catId);

    // 2. Récupération des MediaIds (relation multiple)
    final mediaRows = await database.query(
      MediatorDatabase.tableCategoryMediaMap,
      columns: ['MediaId'],
      where: 'CategoryId = ?',
      orderBy: 'Position ASC',
      whereArgs: [catId],
    );
    
    final mediaIds = mediaRows.map((r) => r['MediaId'] as String).toList();

    final List<MediaCategory> subCategories = await loadSubcategories(catId);

    return MediaCategory.fromMap(row, images: images, mediaIds: mediaIds, subCategories: subCategories);
  }

  Future<List<MediaCategory>> loadSubcategories(String parentId) async {
    // 1. Récupérer toutes les sous-catégories directes
    final subRows = await database.query(
      MediatorDatabase.tableCategory,
      where: 'ParentId = ?',
      whereArgs: [parentId],
    );

    if (subRows.isEmpty) return [];

    final List<String> subIds = subRows.map((r) => r['CategoryId'] as String).toList();
    final String placeholders = List.filled(subIds.length, '?').join(',');

    // 2. Charger toutes les images liées à ces catégories d'un coup
    final imageRows = await database.query(
      MediatorDatabase.tableImages,
      where: 'CategoryId IN ($placeholders)',
      whereArgs: subIds,
    );
    final Map<String, MediaImages> imageMap = {
      for (var r in imageRows) r['CategoryId'] as String: MediaImages.fromMap(r),
    };

    // 3. Charger toutes les relations MediaId d'un coup
    final mediaMapRows = await database.query(
      MediatorDatabase.tableCategoryMediaMap,
      where: 'CategoryId IN ($placeholders)',
      orderBy: 'Position ASC',
      whereArgs: subIds,
    );
    
    final Map<String, List<String>> mediaIdsMap = {};
    for (var r in mediaMapRows) {
      final catId = r['CategoryId'] as String;
      mediaIdsMap.putIfAbsent(catId, () => []).add(r['MediaId'] as String);
    }

    // 4. Assemblage final
    return subRows.map((row) {
      final id = row['CategoryId'];
      return MediaCategory.fromMap(
        row,
        images: imageMap[id],
        mediaIds: mediaIdsMap[id] ?? [],
        subCategories: [], // On reste sur un niveau de profondeur pour la performance
      );
    }).toList();
  }

  Future<List<MediaCategory>> loadConventionDaysCategories(String languageSymbol) async {
    final rows = await database.query(
      MediatorDatabase.tableCategory,
      where: 'Key = ? AND LanguageSymbol = ? AND ParentId IS NULL',
      whereArgs: ['ConvReleases', languageSymbol],
    );

    if (rows.isEmpty) return [];

    return await loadSubcategories(rows.first['CategoryId'] as String);
  }

  /// Import du flux NDJSON GZip dans la base.
  ///
  /// Avant : gunzip + utf8 + json.decode + mapping de milliers d'objets + création
  /// du batch se faisaient sur le thread UI → saccades.
  /// Maintenant :
  ///   1. tout le travail CPU est fait dans un Isolate (aucun blocage de l'UI) ;
  ///   2. l'écriture se fait par paquets, avec une pause entre chaque paquet
  ///      pour laisser Flutter dessiner ses frames ;
  ///   3. la suppression de l'ancienne langue se fait en SQL pur (sous-requêtes),
  ///      sans remonter des milliers d'ids en Dart.
  Future<void> convertMediaJsonToSql(
    Uint8List bodyBytes,
    String serverEtag,
    String serverDate,
  ) async {
    // IMPORTANT : l'Isolate est lancé depuis une fonction top-level.
    // Une closure créée ici partagerait le contexte de cette méthode async,
    // qui contient `this` (donc `database`, les callbacks sqflite, les
    // Video et leurs ValueNotifier, donc tout l'arbre de widgets) :
    // Dart tenterait de tout copier => « object is unsendable ».
    final _PreparedMedia prepared = await _prepareMediaInIsolate(bodyBytes, serverEtag, serverDate);

    if (prepared.languageSymbol.isEmpty) return;

    await database.transaction((txn) async {
      await _deleteLanguageData(txn, prepared.languageSymbol);

      await _insertChunked(txn, tableLanguage, prepared.languages, ConflictAlgorithm.replace);
      await _insertChunked(txn, tableCategory, prepared.categories, ConflictAlgorithm.replace);
      await _insertChunked(txn, tableMedia, prepared.media, ConflictAlgorithm.replace);
      await _insertChunked(txn, tableImages, prepared.images, null);
      await _insertChunked(txn, tableCategoryMediaMap, prepared.categoryMediaMap, ConflictAlgorithm.ignore);
      await _insertChunked(txn, tableMediaChecksumMap, prepared.checksums, ConflictAlgorithm.ignore);
    });
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Helpers — Écriture
  // ──────────────────────────────────────────────────────────────────────────

  /// Nombre d'opérations par batch. Assez gros pour être rapide, assez petit
  /// pour que chaque envoi vers SQLite reste court.
  static const int _batchChunkSize = 1000;

  Future<void> _insertChunked(
    Transaction txn,
    String table,
    List<Map<String, Object?>> rows,
    ConflictAlgorithm? conflict,
  ) async {
    for (int start = 0; start < rows.length; start += _batchChunkSize) {
      final int end = min(start + _batchChunkSize, rows.length);
      final batch = txn.batch();
      for (int i = start; i < end; i++) {
        batch.insert(table, rows[i], conflictAlgorithm: conflict);
      }
      await batch.commit(noResult: true);

      // Laisse l'UI respirer entre deux paquets.
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// Suppression 100 % SQL : plus de SELECT des ids puis `IN (?,?,?…)` avec
  /// des milliers de paramètres (lent, et risque de « too many SQL variables »).
  /// L'ordre compte : les tables dépendantes d'abord, Media/Category ensuite.
  Future<void> _deleteLanguageData(Transaction txn, String lang) async {
    const mediaSub = 'SELECT MediaId FROM ${MediatorDatabase.tableMedia} WHERE LanguageSymbol = ?';
    const catSub   = 'SELECT CategoryId FROM ${MediatorDatabase.tableCategory} WHERE LanguageSymbol = ?';

    await txn.rawDelete('DELETE FROM ${MediatorDatabase.tableCategoryMediaMap} WHERE MediaId IN ($mediaSub)', [lang]);
    await txn.rawDelete('DELETE FROM ${MediatorDatabase.tableCategoryMediaMap} WHERE CategoryId IN ($catSub)', [lang]);
    await txn.rawDelete('DELETE FROM ${MediatorDatabase.tableMediaChecksumMap} WHERE MediaId IN ($mediaSub)', [lang]);
    await txn.rawDelete('DELETE FROM ${MediatorDatabase.tableImages} WHERE MediaId IN ($mediaSub)', [lang]);
    await txn.rawDelete('DELETE FROM ${MediatorDatabase.tableImages} WHERE CategoryId IN ($catSub)', [lang]);
    await txn.rawDelete('DELETE FROM ${MediatorDatabase.tableMedia} WHERE LanguageSymbol = ?', [lang]);
    await txn.rawDelete('DELETE FROM ${MediatorDatabase.tableCategory} WHERE LanguageSymbol = ?', [lang]);
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Utilitaire — conversion row → Media (Inchangé)
  // ──────────────────────────────────────────────────────────────────────────

  Media _rowToMedia(Map<String, dynamic> row, {bool? isFavorite}) {
    final images = (row['SquareImageUrl'] != null || row['WideImageUrl'] != null)
        ? MediaImages.fromMap(row)
        : null;
    
    return row['Type'] == 'VIDEO'
        ? Video.fromJson(json: row, images: images, isFavorite: isFavorite)
        : Audio.fromJson(json: row, images: images, isFavorite: isFavorite);
  }

  Future<List<Media>> searchMediaWithCategory(
    String query,
    String languageSymbol,
  ) async {
    final String sql = '''
      SELECT 
        m.*,
        c.Name AS CategoryName,
        i.*
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableCategory} c
        -- Correction ici : utiliser CategoryId pour correspondre au format 'lang-key'
        ON m.PrimaryCategory = c.CategoryId 
      LEFT JOIN ${MediatorDatabase.tableImages} i
        ON m.MediaId = i.MediaId
      WHERE m.Title LIKE ? AND m.LanguageSymbol = ?
      LIMIT 10
    ''';

    final List<Map<String, dynamic>> rows = await database.rawQuery(
      sql, 
      ['%$query%', languageSymbol],
    );

    return rows.map((row) => _rowToMedia(row)).toList();
  }

  /// Vérifie s'il existe au moins une catégorie de type 'ConvDay' pour cette langue.
  Future<bool> hasConventionReleases(String languageSymbol) async {
    // On utilise EXISTS pour une performance optimale (renvoie 1 ou 0)
    final List<Map<String, dynamic>> result = await database.rawQuery('''
      SELECT EXISTS (
        SELECT 1 
        FROM ${MediatorDatabase.tableCategory} 
        WHERE LanguageSymbol = ? AND Key = 'ConvReleases'
      ) as hasConvReleases
    ''', [languageSymbol]);

    if (result.isEmpty) return false;
    
    // SQLite renvoie 1 pour vrai, 0 pour faux
    return result.first['hasConvReleases'] == 1;
  }

  Future<List<Media>> searchMediaItems(
    String query,
    String languageSymbol, {
    int limit = 10,
  }) async {
    // Utilisation de rawQuery pour inclure les images et le nom de la catégorie
    final List<Map<String, dynamic>> mediaRows = await database.rawQuery('''
      SELECT 
        m.*, 
        i.*,
        c.Name AS CategoryName
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      LEFT JOIN ${MediatorDatabase.tableCategory} c
        ON m.PrimaryCategory = c.CategoryId
      WHERE m.Title LIKE ? AND m.LanguageSymbol = ?
      LIMIT ?
    ''', ['%$query%', languageSymbol, limit]);

    return mediaRows.map((row) => _rowToMedia(row)).toList();
  }

  Future<List<Map<String, dynamic>>> searchCategories(
    String query,
    String languageSymbol,
  ) async {
    final List<Map<String, dynamic>> categories = await database.query(
      MediatorDatabase.tableCategory,
      where: 'Name LIKE ? AND LanguageSymbol = ?',
      whereArgs: ['%$query%', languageSymbol],
    );

    if (categories.isEmpty) return [];

    final List<Map<String, dynamic>> results = [];

    for (final cat in categories) {
      final categoryMap = Map<String, dynamic>.from(cat);
      final String categoryId = categoryMap['CategoryId'] as String; // ID est une String

      // Récupération des MediaId liés (String)
      final relations = await database.query(
        MediatorDatabase.tableCategoryMediaMap,
        columns: ['MediaId'],
        where: 'CategoryId = ?',
        orderBy: 'Position ASC',
        whereArgs: [categoryId],
      );

      categoryMap['mediaIds'] = relations.map((r) => r['MediaId'] as String).toList();
      results.add(categoryMap);
    }

    return results;
  }

  Future<List<Media>> shuffleMedias(String symbol, {int limit = 30, bool isVideo = true}) async {
    // 1. On récupère directement les données complètes avec les jointures
    // On utilise ORDER BY RANDOM() pour laisser SQL gérer le mélange (plus performant)
    final List<Map<String, dynamic>> rows = await database.rawQuery('''
      SELECT 
        m.*, 
        i.*, 
        c.Name AS CategoryName
      FROM ${MediatorDatabase.tableMedia} m
      LEFT JOIN ${MediatorDatabase.tableImages} i 
        ON m.MediaId = i.MediaId
      LEFT JOIN ${MediatorDatabase.tableCategory} c 
        ON m.PrimaryCategory = c.CategoryId
      WHERE m.LanguageSymbol = ? AND m.Type = ?
      ORDER BY RANDOM()
      LIMIT ?
    ''', [symbol, isVideo ? 'VIDEO' : 'AUDIO', limit]);

    if (rows.isEmpty) return [];

    // 2. On transforme les lignes en objets Media
    // Note : Assure-toi que Media.fromMap gère les colonnes i.* et CategoryName
    final medias = rows.map((row) => _rowToMedia(row)).toList();
    return medias;
  }
}

/// Décompresse et parse le flux NDJSON GZip en un payload structuré.
Map<String, dynamic> parseMediaPayload(Uint8List bodyBytes) {
  final decoded    = GZipDecoder().decodeBytes(bodyBytes);
  final jsonString = utf8.decode(decoded);

  final List<Map<String, dynamic>> languages  = [];
  final List<Map<String, dynamic>> categories = [];
  final List<Map<String, dynamic>> media      = [];

  for (final line in LineSplitter.split(jsonString)) {
    final entry = json.decode(line);
    final type  = entry['type'];
    final data  = entry['o'];
    if (data == null) continue;
    if (type == 'language')   languages.add(data);
    if (type == 'category')   categories.add(data);
    if (type == 'media-item') media.add(data);
  }

  return {'languages': languages, 'categories': categories, 'media': media};
}

// ════════════════════════════════════════════════════════════════════════════
// Préparation des données — s'exécute dans un Isolate (fonctions top-level,
// aucune dépendance à sqflite ni à l'UI).
// ════════════════════════════════════════════════════════════════════════════

/// Lignes prêtes à être insérées, déjà mappées vers les colonnes SQL.
class _PreparedMedia {
  final String languageSymbol;
  final List<Map<String, Object?>> languages        = [];
  final List<Map<String, Object?>> categories       = [];
  final List<Map<String, Object?>> media            = [];
  final List<Map<String, Object?>> images           = [];
  final List<Map<String, Object?>> categoryMediaMap = [];
  final List<Map<String, Object?>> checksums        = [];

  _PreparedMedia(this.languageSymbol);
}

/// Lance la préparation dans un Isolate. Fonction top-level : son contexte ne
/// contient que ses 3 paramètres (aucun `this`).
Future<_PreparedMedia> _prepareMediaInIsolate(Uint8List bodyBytes, String serverEtag, String serverDate) {
  return runInBackground(() => _prepareMediaRows(bodyBytes, serverEtag, serverDate));
}

_PreparedMedia _prepareMediaRows(Uint8List bodyBytes, String serverEtag, String serverDate) {
  final payload = parseMediaPayload(bodyBytes);

  final languagesData  = (payload['languages']  as List).cast<Map<String, dynamic>>();
  final categoriesData = (payload['categories'] as List).cast<Map<String, dynamic>>();
  final mediaData      = (payload['media']      as List).cast<Map<String, dynamic>>();

  if (languagesData.isEmpty) return _PreparedMedia('');

  final languageSymbol = languagesData.first['code'] as String? ?? '';
  final out = _PreparedMedia(languageSymbol);

  for (final data in languagesData) {
    out.languages.add(
      MediaLanguage.fromApiJson(data, eTag: serverEtag, lastModified: serverDate).toMap(),
    );
  }

  for (final data in categoriesData) {
    _collectCategory(out, data, languageSymbol, parentId: null);
  }

  for (final data in mediaData) {
    _collectMediaItem(out, data, languageSymbol);
  }

  return out;
}

void _collectCategory(
  _PreparedMedia out,
  Map<String, dynamic> data,
  String languageSymbol, {
  required String? parentId,
}) {
  final String key = data['key']?.toString() ?? '';
  if (key.isEmpty) return;

  final String categoryId = '$languageSymbol-$key';

  out.categories.add({
    'CategoryId':     categoryId,
    'Key':            key,
    'Type':           data['type'],
    'Name':           data['name'],
    'LanguageSymbol': languageSymbol,
    'ParentId':       parentId,
  });

  final images = MediaImages.fromApiJson(data['images'], isCategory: true);
  if (images != null && !images.isEmpty) {
    final imgMap = images.toMap();
    imgMap['CategoryId'] = categoryId;
    out.images.add(imgMap);
  }

  final List<dynamic> mediaKeys = (data['media'] is List) ? data['media'] : [];
  for (int i = 0; i < mediaKeys.length; i++) {
    out.categoryMediaMap.add({
      'CategoryId': categoryId,
      'MediaId':    '$languageSymbol-${mediaKeys[i]}',
      'Position':   i,
    });
  }

  final rawSubs = data['subcategories'] as List? ?? [];
  for (final sub in rawSubs) {
    if (sub is Map<String, dynamic>) {
      _collectCategory(out, sub, languageSymbol, parentId: categoryId);
    }
  }
}

void _collectMediaItem(
  _PreparedMedia out,
  Map<String, dynamic> data,
  String languageSymbol,
) {
  final String? rawNk = data['naturalKey'] as String?;
  if (rawNk == null) return;

  final Map<String, dynamic> keyParts = (data['keyParts'] is Map) ? data['keyParts'] : {};
  final String mediaId = '$languageSymbol-$rawNk';

  double duration = 0.0;
  final d = data['duration'];
  if (d is num) duration = d.toDouble();

  final String? rawCategoryKey = data['primaryCategory'] as String?;
  final String? formattedPrimaryCategory = (rawCategoryKey != null && rawCategoryKey.isNotEmpty)
      ? '$languageSymbol-$rawCategoryKey'
      : null;

  out.media.add({
    'MediaId':                    mediaId,
    'NaturalKey':                 rawNk,
    'LanguageAgnosticNaturalKey': data['languageAgnosticNaturalKey'],
    'LanguageSymbol':             languageSymbol,
    'Type':                       keyParts['formatCode']?.toString().toUpperCase(),
    'Duration':                   duration,
    'FirstPublished':             data['firstPublished']?.toString(),
    'IsConventionRelease':        ((data['tags'] as List? ?? []).contains('ConventionRelease')) ? 1 : 0,
    'DocumentId':                 keyParts['docID'],
    'IssueTagNumber':             keyParts['issueDate'],
    'RemoteType':                 keyParts['remoteType'],
    'PrimaryCategory':            formattedPrimaryCategory,
    'KeySymbol':                  keyParts['pubSymbol'],
    'Title':                      data['title'],
    'Track':                      keyParts['track'],
  });

  final images = MediaImages.fromApiJson(data['images'], isCategory: false);
  if (images != null && !images.isEmpty) {
    final imgMap = images.toMap();
    imgMap['MediaId'] = mediaId;
    out.images.add(imgMap);
  }

  final List<dynamic> checksums = (data['checksums'] is List) ? data['checksums'] : [];
  for (int i = 0; i < checksums.length; i++) {
    out.checksums.add({
      'MediaId':  mediaId,
      'Checksum': checksums[i].toString(),
      'Position': i,
    });
  }
}