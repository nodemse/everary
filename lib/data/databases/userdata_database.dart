import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:everary/features/jwhub/jwhub_publication.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'package:media_metadata/media_metadata.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as path;
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/import_export/userdata_delta_service.dart';
import 'package:uuid/uuid.dart' as uuid;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:everary/core/constants/assets.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/utils/file_utils.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/userdata_backup_isolates.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/everary/everary_tables.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/backup_info.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/data/models/userdata/bookmark.dart';
import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/data/models/userdata/independent_media.dart';
import 'package:everary/data/models/userdata/input_field.dart';
import 'package:everary/data/models/userdata/location.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/daily_text/models/dated_text.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/core/platform/background.dart';
import 'package:everary/core/platform/web_database.dart';

/// Version de base de données attendue par JW Library (exports .jwlibrary et .jwlplaylist).
/// À changer ici si JW Library passe à une nouvelle version.
const int kJwLibraryDbVersion = 16;

/// Version de la base d'Everary. À augmenter à chaque changement de schéma.
const int kEveraryDbVersion = 17;

class UserdataDatabase {
  static final UserdataDatabase _instance = UserdataDatabase._internal();
  factory UserdataDatabase() => _instance;
  UserdataDatabase._internal();

  late Database database;

  /// Change à chaque surlignage ou réponse saisie (la préparation des réunions se relit).
  static final ValueNotifier<int> studyChanges = ValueNotifier(0);

  /// Version de la base d'Everary (17 : une table par fonctionnalité).
  static const int _version = kEveraryDbVersion;

  bool _ready = false;
  Future<void>? _initFuture;

  /// Ouvre la base si ce n'est pas déjà fait (partage l'ouverture en cours, réessaie après un échec).
  Future<void> ensureInitialized() async {
    if (_ready) return;
    final running = _initFuture ??= initialize().whenComplete(() => _initFuture = null);
    await running;
  }

  /// [ensureInitialized] avec une 2e tentative : sur certains appareils la base n'est pas encore
  /// prête (ou son ouverture vient d'échouer) quand la Home demande les favoris.
  Future<void> _ensureInitializedWithRetry() async {
    try {
      await ensureInitialized();
    } catch (_) {
      await Future.delayed(const Duration(milliseconds: 600));
      await ensureInitialized();
    }
  }

  Future<void> initialize() async {
    final userdataFilePath = getUserdataDatabasePath();

    _ready = false;
    database = await openDatabase(
      userdataFilePath,
      version: _version,
      onCreate: (db, version) async {
        await createDbUserdata(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // ==========================================
        // MIGRATION : VERSION 14 -> 15
        // ==========================================
        if (oldVersion < 15) {
          await db.transaction((txn) async {
            // 1. Renommer l'ancienne table
            await txn.execute("ALTER TABLE Location RENAME TO Location_old;");

            // 2. Créer la nouvelle table avec la structure et les contraintes souhaitées
            await txn.execute("""
              CREATE TABLE Location (
                LocationId      INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                BookNumber      INTEGER,
                ChapterNumber   INTEGER,
                DocumentId      INTEGER,
                Track           INTEGER,
                IssueTagNumber  INTEGER NOT NULL DEFAULT 0,
                KeySymbol       TEXT,
                MepsLanguage    INTEGER,
                Type            INTEGER NOT NULL,
                Title           TEXT,
                Specialty       TEXT,
                Edition         TEXT,
                UNIQUE(BookNumber, ChapterNumber, KeySymbol, MepsLanguage, Type),
                CHECK ((
                  Type = 0 AND (
                    (DocumentId IS NOT NULL AND DocumentId != 0)
                    OR (Track IS NOT NULL AND ((KeySymbol IS NOT NULL AND (length(KeySymbol) > 0)) OR (DocumentId IS NOT NULL AND DocumentId != 0)))
                    OR (BookNumber IS NOT NULL AND BookNumber != 0 AND KeySymbol IS NOT NULL AND (length(KeySymbol) > 0) AND (ChapterNumber IS NULL OR ChapterNumber = 0))
                    OR (ChapterNumber IS NOT NULL AND ChapterNumber != 0 AND BookNumber IS NOT NULL AND BookNumber != 0 AND KeySymbol IS NOT NULL AND (length(KeySymbol) > 0))
                  )
                ) OR Type != 0),
                CHECK((
                  Type = 1 
                  AND (BookNumber IS NULL OR BookNumber = 0)
                  AND (ChapterNumber IS NULL OR ChapterNumber = 0)
                  AND (DocumentId IS NULL OR DocumentId = 0)
                  AND KeySymbol IS NOT NULL AND (length(KeySymbol) > 0)
                  AND Track IS NULL
                ) OR Type != 1),
                CHECK((
                  Type IN (2, 3) 
                  AND (BookNumber IS NULL OR BookNumber = 0)
                  AND (ChapterNumber IS NULL OR ChapterNumber = 0)
                ) OR Type NOT IN (2, 3))
              );
            """);

            // 3. Copier les données de l'ancienne table vers la nouvelle
            await txn.execute("""
              INSERT INTO Location (
                LocationId, BookNumber, ChapterNumber, DocumentId, Track, 
                IssueTagNumber, KeySymbol, MepsLanguage, Type, Title, Specialty, Edition
              )
              SELECT 
                LocationId, BookNumber, ChapterNumber, DocumentId, Track, 
                IssueTagNumber, KeySymbol, MepsLanguage, Type, Title, 
                NULL AS Specialty,
                NULL AS Edition
              FROM Location_old;
            """);

            // 4. Supprimer l'ancienne table
            await txn.execute("DROP TABLE Location_old;");

            // 5. Recréer les index
            await txn.execute("""
              CREATE INDEX IF NOT EXISTS IX_Location_KeySymbol_MepsLanguage_BookNumber_ChapterNumber ON 
              Location(KeySymbol, MepsLanguage, BookNumber, ChapterNumber);
            """);

            await txn.execute("""
              CREATE INDEX IF NOT EXISTS IX_Location_MepsLanguage_DocumentId ON 
              Location(MepsLanguage, DocumentId);
            """);

            // Index unique gérant les valeurs NULL pour Specialty et Edition via COALESCE
            await txn.execute("""
              CREATE UNIQUE INDEX IF NOT EXISTS IX_Location_Media ON Location(
                KeySymbol, 
                IssueTagNumber, 
                MepsLanguage, 
                DocumentId, 
                Track, 
                Type, 
                COALESCE(Specialty, ''), 
                COALESCE(Edition, '')
              );
            """);
          });
        }

        // ==========================================
        // MIGRATION : VERSION 15 -> 16
        // ==========================================
        if (oldVersion < 16) {
          await db.transaction((txn) async {
            // 1. Nettoyage des données (Normalisation des chaînes vides en NULL)
            // On fait cela avant toute autre opération pour éviter les violations de contraintes
            // lors de futures insertions ou indexations.
            await txn.execute("""
              UPDATE Location 
              SET Specialty = NULL 
              WHERE Specialty = '';
            """);

            await txn.execute("""
              UPDATE Location 
              SET Edition = NULL 
              WHERE Edition = '';
            """);

            // 2. (Optionnel) Recréer l'index si tu veux forcer la prise en compte 
            // de ces changements dans l'index IX_Location_Media
            await txn.execute("DROP INDEX IF EXISTS IX_Location_Media;");

            await txn.execute("""
              CREATE UNIQUE INDEX IF NOT EXISTS IX_Location_Media ON Location(
                KeySymbol, 
                IssueTagNumber, 
                MepsLanguage, 
                DocumentId, 
                Track, 
                Type, 
                COALESCE(Specialty, ''), 
                COALESCE(Edition, '')
              );
            """);
          });
        }
      }
    );
    // Version 17 : tables Everary (et reprise de l'ancienne table unique). Vérifié à chaque ouverture :
    // une sauvegarde restaurée ou repassée par une ancienne version est ainsi toujours reprise.
    await EverarySchema.ensure(database);
    _ready = true;
  }

  Future<void> close() async {
    _ready = false;
    await database.close();
  }

  String get formattedTimestamp => DateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'").format(DateTime.now().toUtc());

  /// Recharge toute l'app après un changement de la base (utilisé par les deltas).
  Future<void> reloadAll() => _reload_db();

  Future<void> _reload_db() async {
    // Réouverture AVANT de vider les contrôleurs : leurs clearAll() notifient l'UI, qui relance
    // aussitôt loadNotes()/loadTags(). Base encore fermée → DatabaseException(database_closed).
    final context = GlobalKeyService.mainPageKey.currentContext!;
    final notesController = context.read<NotesController>();
    final tagsController = context.read<TagsController>();
    final blockRangesController = context.read<BlockRangesController>();

    await initialize();
    EveraryStore.instance.refresh();

    blockRangesController.clearAll();
    notesController.clearAll();
    tagsController.clearAll();

    if(GlobalKeyService.workShipKey.currentState != null) {
      GlobalKeyService.workShipKey.currentState!.clearCongregation();
    }

    if(GlobalKeyService.personalKey.currentState != null) {
      GlobalKeyService.personalKey.currentState!.clearPlaylist();
    }

    if(GlobalKeyService.predicationKey.currentState != null) {
      GlobalKeyService.predicationKey.currentState!.clearPredicationData();
    }

    for(Publication publication in PublicationRepository().getAllPublications()) {
      if(publication.documentsManager != null) {
        publication.documentsManager!.clearAllBookmarks();
      }
      publication.isFavoriteNotifier.value = false;
    }

    // Les lectures indépendantes partent ensemble (avant : l'une après l'autre)
    notesController.loadNotes();
    tagsController.loadTags();

    final favoritesFuture = fetchFavorites();
    final congregationFuture = GlobalKeyService.workShipKey.currentState?.fetchFirstCongregation();
    AppDataService().favorites.value = await favoritesFuture;
    if (congregationFuture != null) await congregationFuture;

    // Laisse l'UI (animation du dialog de progression) respirer avant la suite, qui est synchrone
    await Future.delayed(Duration.zero);

    if(GlobalKeyService.personalKey.currentState != null) {
      GlobalKeyService.personalKey.currentState!.refreshPlaylist();
    }

    if(GlobalKeyService.predicationKey.currentState != null) {
      GlobalKeyService.predicationKey.currentState!.refreshPredicationData();
    }

    // Ancien marqueur d'une remise à zéro des assemblées, qui n'a plus lieu
    await (await SharedPreferences.getInstance()).remove('has_reset_congregation_v1');


    await createDbUserdata(database, onlyCustomTables: true);

    // Vider les notes, les blockRanges, les bookmarks des documents et datedTexts
    // (par paquets : on rend la main à l'UI entre deux paquets pour que le dialog reste fluide)
    int processed = 0;
    for(Publication publication in PublicationRepository().getAllPublications()) {
      if(publication.documentsManager != null) {
        publication.documentsManager!.clearAllBookmarks();
        publication.documentsManager!.refreshAllBookmarks();
        for(Document document in publication.documentsManager!.documents) {
          document.hasAlreadyBeenRead = false;
          document.userdataLoaded = false;
        }
      }
      else if(publication.datedTextManager != null) {
        for(DatedText datedText in publication.datedTextManager!.datedTexts) {
          datedText.hasAlreadyBeenRead = false;
          datedText.userdataLoaded = false;
        }
      }
      if (++processed % 20 == 0) await Future.delayed(Duration.zero);
    }

    // Retourner à la racine dans tous les onglets
    GlobalKeyService.mainPageKey.currentState?.resetAllTabsExceptCurrent();
  }

  Future<List<dynamic>> fetchFavorites() async {
    List<dynamic> favorites = [];

    try {
      // Sur certains téléphones (ex. Samsung rapide) la Home demande les favoris avant que
      // userData.db soit ouverte (ou après un échec d'ouverture) : on garantit l'ouverture.
      await _ensureInitializedWithRetry();
      // Les médias favoris sont lus dans mediator.db : même garantie d'ouverture
      try {
        await MediatorDatabase().ensureInitialized();
      } catch (e) {
        AppLogger.logger.w('Mediator.db indisponible pour les favoris : $e');
      }
      final rows = await database.rawQuery('''
        SELECT DISTINCT
          loc.BookNumber,
          loc.ChapterNumber,
          loc.DocumentId,
          loc.Track,
          loc.IssueTagNumber,
          loc.KeySymbol,
          loc.MepsLanguage,
          loc.Type,
          loc.Title
        FROM Location loc
        LEFT JOIN TagMap tm ON tm.LocationId = loc.LocationId
        LEFT JOIN Tag tag ON tm.TagId = tag.TagId
        WHERE tag.Type = 0
        ORDER BY tm.Position
      ''');

      final userResults = <Map<String, Object?>>[];
      for (final row in rows) {
        final language = MepsLanguages.fromId(row['MepsLanguage'] as int?);
        if (language == null) continue;
        userResults.add({
          ...row,
          'LanguageSymbol': language.symbol,
          'LanguageVernacularName': language.vernacularName,
          'LanguagePrimaryIetfCode': language.primaryIetfCode,
        });
      }

      final allPublications = PublicationRepository().getAllPublications();

      // Préparer la liste à la bonne taille avec des valeurs null
      final List<dynamic> orderedFavorites = List.filled(userResults.length, null);
      final List<Map<String, Object?>> publicationsToLoad = [];
      final List<Future<void>> mediaTasks = [];

      for (int i = 0; i < userResults.length; i++) {
        final row = userResults[i];
        final type = row['Type'] as int?;

        if (type == 0) {
          //final match = allPublications.firstWhereOrNull((p) => p.symbol == row['KeySymbol'] && p.issueTagNumber == row['IssueTagNumber'] && p.mepsLanguage.id == row['MepsLanguage']);

          // Document ou chapitre de la Bible : affiché à partir de la ligne (titre dans Location.Title).
          orderedFavorites[i] = row;
        }
        else if (type == 1) {
          final match = allPublications.firstWhereOrNull((p) => p.keySymbol == row['KeySymbol'] && p.issueTagNumber == row['IssueTagNumber'] && p.mepsLanguage.languageId == row['MepsLanguage'])
              // Publication de JW Documents : absente du catalogue
              ?? JwDocsPublication.restore('${row['KeySymbol']}', row['MepsLanguage'] as int);

          if (match != null) {
            match.isFavoriteNotifier.value = true;
            orderedFavorites[i] = match;
          }
          else {
            // Stocker avec l’index pour réinsertion ordonnée
            publicationsToLoad.add({...row, 'index': i});
          }
        }
        else if (type == 2 || type == 3) {
          // Médias : requêtes lancées en parallèle (avant : une par une, en série).
          mediaTasks.add(
            MediatorDatabase().getMediaItem(
              keySymbol: row['KeySymbol'] as String?,
              track: row['Track'] as int?,
              documentId: row['DocumentId'] as int?,
              issueTagNumber: row['IssueTagNumber'] as int?,
              mepsLanguage: row['MepsLanguage'],
              isVideo: type == 3,
              isFavorite: true,
            ).then((media) {
              orderedFavorites[i] = media ?? row;
            }).catchError((_) {
              orderedFavorites[i] = row;
            }),
          );
        }
        else {
          orderedFavorites[i] = row; // fallback brut
        }
      }

      await Future.wait(mediaTasks);

      // Charger les publications manquantes via catalog
      if (publicationsToLoad.isNotEmpty) {
        try {
          await CatalogDatabase().database.transaction((txn) async {
            final conditions = publicationsToLoad.map((row) =>
            "(p.KeySymbol = ? AND p.IssueTagNumber = ? AND p.MepsLanguageId = ?)"
            ).join(" OR ");

            final args = publicationsToLoad.expand((row) => [
              row['KeySymbol'], row['IssueTagNumber'], row['MepsLanguage']
            ]).toList();

            final result = await txn.rawQuery('''
                SELECT DISTINCT
                  p.*,
                  pa.LastModified,
                  pa.LastUpdated,
                  pa.CatalogedOn,
                  pa.GenerallyAvailableDate,
                  pa.Size,
                  pa.ExpandedSize,
                  pa.SchemaVersion,
                  pam.PublicationAttributeId,
                  (SELECT ia.NameFragment 
                   FROM PublicationAssetImageMap paim 
                   JOIN ImageAsset ia ON paim.ImageAssetId = ia.Id 
                   WHERE paim.PublicationAssetId = pa.Id  AND (ia.Width = 270 AND ia.Height = 270)
                   LIMIT 1) AS ImageSqr
                  FROM Publication p
                  INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
                  LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
                WHERE $conditions
              ''', args);

            for (final pubRow in publicationsToLoad) {
              final index = pubRow['index'] as int;

              final match = result.firstWhereOrNull((dbRow) =>
              dbRow['KeySymbol'] == pubRow['KeySymbol'] &&
                  dbRow['IssueTagNumber'] == pubRow['IssueTagNumber'] &&
                  dbRow['MepsLanguageId'] == pubRow['MepsLanguage']
              );

              orderedFavorites[index] = match != null ? Publication.fromJson(match, isFavorite: true) : pubRow; // fallback brut
            }
          });
        }
        catch (e) {
          // catalog.db pas encore ouverte (la Home demande les favoris avant) : on garde les lignes brutes,
          // les favoris sont rechargés dès que le catalogue est prêt (voir AppDataService).
          AppLogger.logger.w('Catalogue indisponible pour les favoris (rechargement ultérieur) : $e');
          for (final row in publicationsToLoad) {
            final index = row['index'] as int;
            orderedFavorites[index] ??= row;
          }
        }
      }

      // Supprimer les valeurs null si jamais une ligne a échoué sans fallback
      favorites = orderedFavorites.whereType<dynamic>().toList();
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des favoris', error: e);
    }

    return favorites;
  }

  Future<List<Note>> fetchNotes({int? limit, int? offset}) async {
    final sql = '''
      SELECT
        N.NoteId,
        N.Guid,
        N.Title,
        N.Content,
        N.BlockType,
        N.BlockIdentifier,
        N.LastModified,
        N.Created,
        UM.UserMarkId,
        UM.ColorIndex,
        UM.UserMarkGuid,
        GROUP_CONCAT(DISTINCT TM.TagId) AS TagsId,
        L.LocationId,
        L.BookNumber,
        L.ChapterNumber,
        L.DocumentId,
        L.IssueTagNumber,
        L.KeySymbol,
        L.MepsLanguage,
        L.Track,
        L.Type
    FROM Note N
    LEFT JOIN Location L ON L.LocationId = N.LocationId
    LEFT JOIN UserMark UM ON UM.UserMarkId = N.UserMarkId
    LEFT JOIN TagMap TM ON TM.NoteId = N.NoteId
    GROUP BY N.NoteId
    ORDER BY N.LastModified DESC
    ''';

    final result = await database.rawQuery(sql);
    return result.map((note) => Note.fromMap(note)).toList();
  }

  Future<int?> _getLocationId({
    int? bookNumber,
    int? chapterNumber,
    int? mepsDocumentId,
    int? track,
    int? issueTagNumber,
    String? keySymbol,
    int? mepsLanguageId,
    required int type,
  }) async {
    try {
      Map<String, dynamic> whereClause = {};

      if (bookNumber != null && chapterNumber != null) {
        whereClause['BookNumber'] = bookNumber;
        whereClause['ChapterNumber'] = chapterNumber;
      } else {
        if (mepsDocumentId != null) whereClause['DocumentId'] = mepsDocumentId;
        if (track != null) whereClause['Track'] = track;
      }

      if (issueTagNumber != null) whereClause['IssueTagNumber'] = issueTagNumber;
      if (keySymbol != null) whereClause['KeySymbol'] = keySymbol;
      if (mepsLanguageId != null) whereClause['MepsLanguage'] = mepsLanguageId;
      whereClause['Type'] = type;

      final whereKeys = whereClause.keys.toList();
      final whereString = whereKeys.map((k) => '$k = ?').join(' AND ');
      final whereValues = whereKeys.map((k) => whereClause[k]).toList();

      final result = await database.query(
        'Location',
        columns: ['LocationId'],
        where: whereString,
        whereArgs: whereValues,
      );

      if (result.isNotEmpty) {
        return result.first['LocationId'] as int;
      }

      return null;
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération du LocationId', error: e);
      return null;
    }
  }

  /// Ligne de favori d'un document : même forme que celles produites par [fetchFavorites] pour le type 0.
  Map<String, Object?> _favoriteRowFromDocument(Document d) {
    final bool bible = d.isBibleChapter();
    return {
      'BookNumber': bible ? d.bookNumber : null,
      'ChapterNumber': bible ? d.chapterNumberBible : null,
      'DocumentId': bible ? null : d.mepsDocumentId,
      'Track': null,
      'IssueTagNumber': d.publication.issueTagNumber,
      'KeySymbol': d.publication.keySymbol,
      'MepsLanguage': d.publication.mepsLanguage.languageId,
      'Type': 0,
      'Title': d.getDisplayTitle(),
      'LanguageSymbol': d.publication.mepsLanguage.symbol,
      'LanguageVernacularName': d.publication.mepsLanguage.vernacularName,
      'LanguagePrimaryIetfCode': d.publication.mepsLanguage.primaryIetfCode,
    };
  }

  /// Vrai si ce document (ou chapitre de la Bible) est dans les favoris.
  bool isDocumentFavorite(Document d) {
    final bool bible = d.isBibleChapter();
    return AppDataService().favorites.value.any((f) =>
        f is Map &&
        f['Type'] == 0 &&
        f['KeySymbol'] == d.publication.keySymbol &&
        f['IssueTagNumber'] == d.publication.issueTagNumber &&
        f['MepsLanguage'] == d.publication.mepsLanguage.languageId &&
        (bible
            ? (f['BookNumber'] == d.bookNumber && f['ChapterNumber'] == d.chapterNumberBible)
            : f['DocumentId'] == d.mepsDocumentId));
  }

  /// Vrai si une ligne de favori document (même forme que celles de [fetchFavorites]) est déjà dans les favoris.
  bool isDocumentRowFavorite(Map row) {
    return AppDataService().favorites.value.any((f) =>
        f is Map &&
        f['Type'] == 0 &&
        f['KeySymbol'] == row['KeySymbol'] &&
        (f['IssueTagNumber'] ?? 0) == (row['IssueTagNumber'] ?? 0) &&
        f['MepsLanguage'] == row['MepsLanguage'] &&
        f['BookNumber'] == row['BookNumber'] &&
        f['ChapterNumber'] == row['ChapterNumber'] &&
        f['DocumentId'] == row['DocumentId']);
  }

  Future<void> addInFavorite(dynamic object) async {
    try {
      int? locationId;
      if (object is Publication) {
        locationId = await insertLocation(null, null, null, null, object.issueTagNumber, object.keySymbol, object.mepsLanguage.languageId, type: 1);
      }
      else if (object is Document) {
        bool isBibleChapter = object.isBibleChapter();
        locationId = await insertLocation(object.bookNumber, object.chapterNumberBible, isBibleChapter ? null : object.mepsDocumentId, null, object.publication.issueTagNumber, object.publication.keySymbol, object.publication.mepsLanguage.languageId, type: 0, title: object.getDisplayTitle());
      }
      else if (object is Map && object['Type'] == 0) {
        // Document connu seulement par sa clé (ex. article en ligne de « Nouveautés ») : pas besoin de publication locale
        locationId = await insertLocation(object['BookNumber'] as int?, object['ChapterNumber'] as int?, object['DocumentId'] as int?, null, object['IssueTagNumber'] as int?, object['KeySymbol'] as String?, object['MepsLanguage'] as int?, type: 0, title: object['Title'] as String?);
      }
      else if (object is Audio) {
        final mepsLanguageId = object.mepsLanguage.languageId;
        locationId = await insertLocation(null, null, object.documentId, object.track, object.issueTagNumber, object.keySymbol, mepsLanguageId, type: 2);
      }
      else if (object is Video) {
        final mepsLanguageId = object.mepsLanguage.languageId;
        locationId = await insertLocation(null, null, object.documentId, object.track, object.issueTagNumber, object.keySymbol, mepsLanguageId, type: 3);
      }
      else {
        return;
      }

      // Récupère la position maximale pour ce LocationId
      var maxPositionResult = await database.rawQuery('''
        SELECT MAX(Position) as maxPosition FROM TagMap WHERE LocationId = ?
      ''', [locationId]);

      int maxPosition = maxPositionResult.first['maxPosition'] != null
          ? maxPositionResult.first['maxPosition'] as int : -1;

      int position = maxPosition + 1;

      // Vérifie si le TagId et la Position existent déjà
      while (true) {
        var checkExistsResult = await database.rawQuery('''
        SELECT COUNT(*) as count FROM TagMap WHERE TagId = ? AND Position = ?
      ''', [1, position]); // Remplace 1 par la valeur appropriée pour TagId

        int count = checkExistsResult.first['count'] as int;
        if (count == 0) {
          break; // Trouvé une position unique
        }
        position++; // Incrémente la position pour essayer la suivante
      }

      // Insère dans la table TagMap avec la nouvelle position unique
      await database.rawInsert('''
      INSERT INTO TagMap (TagMapId, LocationId, TagId, Position)
      VALUES (NULL, ?, 1, ?)
    ''', [locationId, position]);

      // Un document est affiché dans les favoris sous forme de ligne (comme celles lues par fetchFavorites).
      final dynamic toAdd = object is Document ? _favoriteRowFromDocument(object) : object;
      AppDataService().favorites.value = List.from(AppDataService().favorites.value)..add(toAdd);
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'ajout aux favoris', error: e);
      throw Exception('Failed to insert into TagMap and Location.');
    }
  }

  /// Vrai si une autre donnée (surlignage, note, marque-page, tag, liste de lecture...) pointe encore vers cette Location.
  Future<bool> _isLocationReferenced(int locationId) async {
    try {
      final tables = await database.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' AND name <> 'Location'");
      for (final t in tables) {
        final String table = t['name'] as String;
        final cols = await database.rawQuery('PRAGMA table_info("$table")');
        for (final c in cols) {
          final String col = c['name'] as String;
          if (col.endsWith('LocationId')) {
            final r = await database.rawQuery('SELECT 1 FROM "$table" WHERE "$col" = ? LIMIT 1', [locationId]);
            if (r.isNotEmpty) return true;
          }
        }
      }
      return false;
    } catch (e) {
      AppLogger.logger.w('Vérification des références de Location impossible, la Location est conservée : $e');
      return true; // dans le doute on ne supprime rien
    }
  }

  Future<void> removeAFavorite(dynamic object) async {
    try {
      int? locationId;

      if (object is Publication) {
        locationId = await _getLocationId(
          issueTagNumber: object.issueTagNumber,
          keySymbol: object.keySymbol,
          mepsLanguageId: object.mepsLanguage.languageId,
          type: 1,
        );
      }
      else if (object is Document) {
        bool isBibleChapter = object.isBibleChapter();
        locationId = await _getLocationId(
          bookNumber: isBibleChapter ? object.bookNumber : null,
          chapterNumber: isBibleChapter ? object.chapterNumberBible : null,
          mepsDocumentId: isBibleChapter ? null : object.mepsDocumentId,
          issueTagNumber: object.publication.issueTagNumber,
          keySymbol: object.publication.keySymbol,
          mepsLanguageId: object.publication.mepsLanguage.languageId,
          type: 0,
        );
      }
      else if (object is Media) {
        final mepsLanguageId = object.mepsLanguage.languageId;

        locationId = await _getLocationId(
          track: object.track,
          issueTagNumber: object.issueTagNumber,
          keySymbol: object.keySymbol,
          mepsLanguageId: mepsLanguageId,
          type: object is Audio ? 2 : 3,
        );
      }
      else if (object is Map<String, dynamic>) {
        locationId = await _getLocationId(
          bookNumber: object['BookNumber'],
          chapterNumber: object['ChapterNumber'],
          mepsDocumentId: object['DocumentId'],
          track: object['Track'],
          issueTagNumber: object['IssueTagNumber'],
          keySymbol: object['KeySymbol'],
          mepsLanguageId: object['MepsLanguage'],
          type: object['Type'],
        );
      }
      else {
        throw Exception('Type non reconnu pour suppression');
      }

      // Suppression SQL
      if (locationId != null) {
        // On retire uniquement le tag « Favoris » (TagId 1). La Location est partagée avec les surlignages, notes,
        // marque-pages... du même document : elle n'est supprimée que si plus rien ne s'y rattache.
        await database.rawDelete('DELETE FROM TagMap WHERE LocationId = ? AND TagId = 1', [locationId]);
        if (!await _isLocationReferenced(locationId)) {
          await database.rawDelete('DELETE FROM Location WHERE LocationId = ?', [locationId]);
        }
      }

      // 🔥 Supprimer dans favorites en réassignant la liste
      final notifier = AppDataService().favorites;
      final current = notifier.value;

      final updated = current.where((item) {
        if (object is Publication && item is Publication) {
          return !(item.keySymbol == object.keySymbol &&
              item.issueTagNumber == object.issueTagNumber &&
              item.mepsLanguage.languageId == object.mepsLanguage.languageId);
        }

        if (object is Media && item is Media) {
          return !((item.keySymbol == object.keySymbol || item.documentId == object.documentId) && item.issueTagNumber == object.issueTagNumber && item.track == object.track);
        }

        if (object is Map && item is Map) {
          return !(item['KeySymbol'] == object['KeySymbol'] &&
              item['IssueTagNumber'] == object['IssueTagNumber'] &&
              item['MepsLanguage'] == object['MepsLanguage'] &&
              item['Type'] == object['Type'] &&
              item['DocumentId'] == object['DocumentId'] &&
              item['BookNumber'] == object['BookNumber'] &&
              item['ChapterNumber'] == object['ChapterNumber'] &&
              item['Track'] == object['Track']);
        }

        if (object is Document && item is Map) {
          if (item['Type'] != 0) return true;
          final bool bible = object.isBibleChapter();
          return !(item['KeySymbol'] == object.publication.keySymbol &&
              item['IssueTagNumber'] == object.publication.issueTagNumber &&
              item['MepsLanguage'] == object.publication.mepsLanguage.languageId &&
              (bible
                  ? (item['BookNumber'] == object.bookNumber && item['ChapterNumber'] == object.chapterNumberBible)
                  : item['DocumentId'] == object.mepsDocumentId));
        }

        return true;
      }).toList();

      // 🔔 Réaffecte la liste → notifyListeners()
      notifier.value = updated;

    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de la suppression des favoris', error: e);
      throw Exception('Failed to remove favorite from database.');
    }
  }

  Future<void> reorderFavorites(int oldIndex, int newIndex) async {
    final notifier = AppDataService().favorites;
    final current = notifier.value;

    if (oldIndex < 0 || oldIndex >= current.length ||
        newIndex < 0 || newIndex >= current.length) {
      throw Exception('Invalid index');
    }

    if (oldIndex == newIndex) return;

    // 🔥 Créer une nouvelle liste pour réordonner correctement
    final updated = List<dynamic>.from(current);

    final movedItem = updated.removeAt(oldIndex);
    updated.insert(newIndex, movedItem);

    // 🔔 Mise à jour UI (obligatoire pour que ValueListenableBuilder se notifie)
    notifier.value = updated;

    // -------------------------------
    // 🔽 DATABASE UPDATE (inchangé)
    // -------------------------------

    final batch = database.batch();

    batch.rawDelete('''
      DELETE FROM TagMap
      WHERE TagId IN (
        SELECT TagId FROM Tag WHERE Type = 0
      )
    ''');

    for (int i = 0; i < updated.length; i++) {
      final item = updated[i];

      if (item is Publication) {
        batch.rawInsert('''
        INSERT INTO TagMap (TagId, LocationId, Position)
        SELECT Tag.TagId, Location.LocationId, ?
        FROM Tag
        JOIN Location ON Location.IssueTagNumber = ? AND Location.KeySymbol = ? AND Location.MepsLanguage = ? AND Location.Type = ?
        WHERE Tag.Type = 0
      ''', [i, item.issueTagNumber, item.keySymbol, item.mepsLanguage.languageId, 1]);
      }

      else if (item is Document) {
        bool isBibleChapter = item.isBibleChapter();
        batch.rawInsert('''
        INSERT INTO TagMap (TagId, LocationId, Position)
        SELECT Tag.TagId, Location.LocationId, ?
        FROM Tag
        JOIN Location ON Location.BookNumber = ? AND Location.ChapterNumber = ? AND Location.DocumentId = ?
                        AND Location.IssueTagNumber = ? AND Location.KeySymbol = ?
                        AND Location.MepsLanguage = ? AND Location.Type = ?
        WHERE Tag.Type = 0
      ''', [
          i,
          item.bookNumber,
          item.chapterNumberBible,
          isBibleChapter ? null : item.mepsDocumentId,
          item.publication.issueTagNumber,
          item.publication.keySymbol,
          item.publication.mepsLanguage.languageId,
          0
        ]);
      }

      else if (item is Audio) {
        final mepsLanguageId = item.mepsLanguage.languageId;

        batch.rawInsert('''
        INSERT INTO TagMap (TagId, LocationId, Position)
        SELECT Tag.TagId, Location.LocationId, ?
        FROM Tag
        JOIN Location ON Location.Track = ? AND Location.IssueTagNumber = ? AND (Location.KeySymbol = ? OR Location.DocumentId = ?) AND Location.MepsLanguage = ? AND Location.Type = ?
        WHERE Tag.Type = 0
      ''', [i, item.track, item.issueTagNumber ?? 0, item.keySymbol, item.documentId, mepsLanguageId, 2]);
      }

      else if (item is Video) {
        final mepsLanguageId = item.mepsLanguage.languageId;

        batch.rawInsert('''
        INSERT INTO TagMap (TagId, LocationId, Position)
        SELECT Tag.TagId, Location.LocationId, ?
        FROM Tag
        JOIN Location ON Location.Track = ? AND Location.IssueTagNumber = ? AND (Location.KeySymbol = ? OR Location.DocumentId = ?) AND Location.MepsLanguage = ? AND Location.Type = ?
        WHERE Tag.Type = 0
      ''', [i, item.track, item.issueTagNumber ?? 0, item.keySymbol, item.documentId, mepsLanguageId, 3]);
      }

      else if (item is Map<String, dynamic>) {
        final track = item['Track'];
        final issueTagNumber = item['IssueTagNumber'];
        final keySymbol = item['KeySymbol'];
        final mepsLanguage = item['MepsLanguage'];
        final type = item['Type'];

        if (track == null) {
          batch.rawInsert('''
          INSERT INTO TagMap (TagId, LocationId, Position)
          SELECT Tag.TagId, Location.LocationId, ?
          FROM Tag
          JOIN Location ON Location.IssueTagNumber = ? AND Location.KeySymbol = ? AND Location.MepsLanguage = ? AND Location.Type = ?
          WHERE Tag.Type = 0
        ''', [i, issueTagNumber, keySymbol, mepsLanguage, type]);
        } else {
          batch.rawInsert('''
          INSERT INTO TagMap (TagId, LocationId, Position)
          SELECT Tag.TagId, Location.LocationId, ?
          FROM Tag
          JOIN Location ON Location.Track = ? AND Location.IssueTagNumber = ? AND Location.KeySymbol = ? AND Location.MepsLanguage = ? AND Location.Type = ?
          WHERE Tag.Type = 0
        ''', [i, track, issueTagNumber, keySymbol, mepsLanguage, type]);
        }
      }
    }

    await batch.commit(noResult: true);
  }

  Future<List<Tag>> fetchTags() async {
    List<Map<String, dynamic>> result = await database.rawQuery('''
      SELECT DISTINCT 
        Tag.TagId, 
        Tag.Name
      FROM Tag
      WHERE Tag.Type = 1
    ''');

    return result.map((tag) => Tag.fromMap(tag, type: 1)).toList();
  }

  Future<Tag?> addTag(String name, int? type) async {
    try {
      // Vérifie si un tag avec le même nom et type existe déjà
      List<Map<String, dynamic>> existing = await database.query(
        'Tag',
        where: 'Name = ? AND Type = ?',
        whereArgs: [name, type ?? 1],
      );

      if (existing.isNotEmpty) {
        // Le tag existe déjà, retourne null ou l'instance existante si tu préfères
        AppLogger.logger.w('Tag déjà existant avec le nom "$name" et type ${type ?? 1}');

        BuildContext context = GlobalKeyService.mainPageKey.currentState!.getCurrentState().context;

        await showAppDialog(
          context: context,
          titleText: i18n().message_tag_already_exist_title,
          contentText: i18n().message_tag_already_exist_content(name),
          buttonAxisAlignment: MainAxisAlignment.end,
          buttons: [
            AppDialogButton(
              label: i18n().action_ok,
            ),
          ],
        );

        return null;
      }

      // Insère le tag
      int tagId = await database.insert('Tag', {
        'Type': type ?? 1,
        'Name': name
      });

      Tag tag;
      if (type == 2) {
         tag = Playlist.fromMap({'TagId': tagId, 'Type': type ?? 2, 'Name': name});
      }
      else {
        tag = Tag.fromMap({'TagId': tagId, 'Type': type ?? 1, 'Name': name});
      }

      return tag;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'ajout du tag', error: e);
      return null;
    }
  }

  Future<void> renameTag(int tagId, int type, String name) async {
    try {
      // Mise à jour dans la base de données
      await database.update(
        'Tag',
        {'Name': name},
        where: 'TagId = ? AND Type = ?',
        whereArgs: [tagId, type],
      );
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la mise à jour du tag', error: e);
    }
  }

  Future<bool> removeTag(int tagId, int type, {List<PlaylistItem>? items}) async {
    try {
      int count = 0;

      // Mise à jour de la liste locale `tags`
      if (type == 1) {
        count = await database.delete(
          'Tag',
          where: 'TagId = ? AND Type = ?',
          whereArgs: [tagId, type],
        );

        // On enlève aussi les associations dans les TagMap
        await database.delete(
          'TagMap',
          where: 'TagId = ?',
          whereArgs: [tagId],
        );
      }
      else if (type == 2) {
        items ??= await getPlaylistItemByPlaylistId(tagId);

        // On attend que tous les PlaylistItem soient supprimés
        for (var item in items) {
          deletePlaylistItem(item);
        }

        count = await database.delete(
          'Tag',
          where: 'TagId = ? AND Type = ?',
          whereArgs: [tagId, type],
        );
      }

      return count > 0;
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de la suppression du tag', error: e);
      return false;
    }
  }

  Future<int?> insertLocationWithItem({Document? document, DatedText? datedText, Media? media, bool language = true}) async {
    if(document == null && datedText == null && media == null) return null;
    int? locationId;

    if(media != null) {
      final int? mepsLanguageId = language ? media.mepsLanguage.languageId : null;
      locationId = await insertLocation(null, null, media.documentId, media.track, media.issueTagNumber, media.keySymbol, mepsLanguageId, type: media is Audio ? 2 : 3);
    }
    else {
      Publication publication = datedText?.publication ?? document!.publication;
      int mepsDocumentId = document?.mepsDocumentId ?? datedText!.mepsDocumentId;

      locationId = await insertLocation(document?.bookNumber, document?.chapterNumberBible, mepsDocumentId, null, publication.issueTagNumber, publication.keySymbol, language ? publication.mepsLanguage.languageId : null);
    }
    
    return locationId;
  }

  Future<int?> insertLocation(
      int? bookNumber,
      int? chapterNumber,
      int? mepsDocumentId,
      int? track,
      int? issueTagNumber,
      String? keySymbol,
      int? mepsLanguageId, {
        int type = 0,
        String? title,
        Transaction? transaction,
      }) async {
    if (bookNumber == null && chapterNumber == null && mepsDocumentId == null && track == null && issueTagNumber == null && keySymbol == null && mepsLanguageId == null) return null;

    try {
      Map<String, dynamic> insertValues = {}; // Utiliser ce Map pour l'INSERT

      // 1. Définir les valeurs pour l'INSERT
      if (bookNumber != null && chapterNumber != null) {
        insertValues.addAll({
          'BookNumber': bookNumber,
          'ChapterNumber': chapterNumber,
        });
      } else {
        if (mepsDocumentId != null) insertValues['DocumentId'] = mepsDocumentId;
        if (track != null) insertValues['track'] = track;
      }

      if (issueTagNumber != null) insertValues['IssueTagNumber'] = issueTagNumber;
      if (keySymbol != null) insertValues['KeySymbol'] = keySymbol;
      // Laisser mepsLanguageId dans insertValues s'il est non-null, sinon il sera null (par défaut)
      if (mepsLanguageId != null) insertValues['MepsLanguage'] = mepsLanguageId;

      insertValues['Type'] = type;

      // 2. Construire la clause WHERE pour la recherche (SELECT)
      // Elle doit être basée sur les mêmes valeurs, mais gérée différemment pour NULL

      final List<String> whereClauses = [];
      final List<dynamic> whereArgs = [];

      // Ajouter toutes les conditions de recherche standard
      insertValues.forEach((key, value) {
        // Pour les valeurs non-null, utiliser l'égalité standard
        if (value != null) {
          whereClauses.add('$key = ?');
          whereArgs.add(value);
        }
        else {
          if (key == 'MepsLanguage' && mepsLanguageId == null) {
            whereClauses.add('$key IS NULL');
          }

        }
      });

      // Pour une construction de WHERE plus robuste, il est mieux de la reconstruire
      // explicitement en gérant le cas MepsLanguage = NULL.

      final Map<String, dynamic> whereClause = {};

      if (bookNumber != null && chapterNumber != null) {
        whereClause.addAll({
          'BookNumber': bookNumber,
          'ChapterNumber': chapterNumber,
        });
      } else {
        if (mepsDocumentId != null) whereClause['DocumentId'] = mepsDocumentId;
        if (track != null) whereClause['track'] = track;
      }

      if (issueTagNumber != null) whereClause['IssueTagNumber'] = issueTagNumber;
      if (keySymbol != null) whereClause['KeySymbol'] = keySymbol;

      // Gestion de MepsLanguage :
      if (mepsLanguageId != null) {
        whereClause['MepsLanguage'] = mepsLanguageId;
      }

      whereClause['Type'] = type;

      final List<String> finalWhereClauses = [];
      final List<dynamic> finalWhereValues = [];

      whereClause.forEach((key, value) {
        finalWhereClauses.add('$key = ?');
        finalWhereValues.add(value);
      });

      // Ajoutez la condition IS NULL pour MepsLanguage si l'ID est null
      if (mepsLanguageId == null) {
        finalWhereClauses.add('MepsLanguage IS NULL');
      }

      final whereString = finalWhereClauses.join(' AND ');
      final whereValues = finalWhereValues;

      // Choisir le bon objet pour requête
      final dbExecutor = transaction ?? database;

      final List<Map<String, dynamic>> existing = await dbExecutor.query(
        'Location',
        columns: ['LocationId'],
        where: whereString,
        whereArgs: whereValues,
      );

      if (existing.isNotEmpty) {
        final int existingId = existing.first['LocationId'] as int;
        if (title != null && title.isNotEmpty) {
          await dbExecutor.update('Location', {'Title': title}, where: 'LocationId = ? AND (Title IS NULL OR Title = \'\')', whereArgs: [existingId]);
        }
        return existingId;
      }

      if (title != null && title.isNotEmpty) insertValues['Title'] = title;

      if (mepsLanguageId != null) {
        insertValues['MepsLanguage'] = mepsLanguageId;
      } else {
        // Si l'ID est null, l'insertion sans la clé est implicitement NULL
        // selon l'implémentation de `insert`, ou vous pouvez forcer :
        insertValues['MepsLanguage'] = null; // SQLite gère bien l'insertion de null
      }

      final locationId = await dbExecutor.insert('Location', insertValues);
      return locationId;
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de insertLocation', error: e);
      throw Exception('Échec de l\'insertion ou de la récupération de la Location');
    }
  }

  Future<List<InputField>> getInputFields(String query) async {
    try {
      final likeQuery = '%$query%';
      final result = await database.rawQuery('''
      SELECT InputField.TextTag, InputField.Value, Location.*
      FROM InputField
      LEFT JOIN Location ON InputField.LocationId = Location.LocationId
      WHERE InputField.Value LIKE ?
    ''', [likeQuery]);

      return result.map((note) => InputField.fromMap(note)).toList();
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des InputFields', error: e);
      throw Exception('Failed to load input fields for the given query.');
    }
  }

  Future<List<Map<String, dynamic>>> getInputFieldsFromDocumentId(int documentId) async {
    try {
      // Retrieve the unique LocationId
      List<Map<String, dynamic>> inputFieldsData = await database.rawQuery('''
          SELECT TextTag, Value
          FROM InputField
          LEFT JOIN Location ON InputField.LocationId = Location.LocationId
          WHERE Location.DocumentId = ?
          ''', [documentId]
      );

      return inputFieldsData.map((inputField) => Map<String, dynamic>.from(inputField)).toList();

    } 
    catch (e) {
      AppLogger.logger.e('Erreur dans updateOrInsertInputField', error: e);
      throw Exception('Échec lors de l\'insertion ou la mise à jour d\'un InputField : ${e.toString()}');
    }
  }

  Future<void> deleteInputFields(Document document, List<String> tags) async {
    try {
      final int? locationId = await insertLocationWithItem(document: document, language: false);
      await database.delete(
        'InputField',
        where: 'LocationId = ? AND TextTag IN (${List.filled(tags.length, '?').join(',')})',
        whereArgs: [locationId, ...tags],
      );
      studyChanges.value++;
    }
    catch (e) {
      AppLogger.logger.e('Erreur dans deleteInputFields', error: e);
    }
  }

  Future<void> updateOrInsertInputField(Document document, String tag, String value) async {
    try {
      // Étape 1 : Obtenir ou insérer le LocationId via insertLocation
      final int? locationId = await insertLocationWithItem(document: document, language: false);

      // Étape 2 : Insérer ou mettre à jour l'entrée InputField
      await database.rawInsert('''
      INSERT INTO InputField (LocationId, TextTag, Value)
      VALUES (?, ?, ?)
      ON CONFLICT(LocationId, TextTag) DO UPDATE SET
        Value = excluded.Value
    ''', [locationId, tag, value]);
      studyChanges.value++;
    } 
    catch (e) {
      AppLogger.logger.e('Erreur dans updateOrInsertInputField', error: e);
      throw Exception('Échec lors de l\'insertion ou la mise à jour d\'un InputField : ${e.toString()}');
    }
  }

  Future<List<BlockRange>> getBlockRangesFromChapterNumber(
      int bookId,
      int firstChapterNumber, // Renommé pour plus de clarté
      int endChapterNumber,
      String keySymbol,
      int mepsLanguageId,
      {int? startVerse, int? endVerse}
      ) async {
    try {
      // Utilisation de BETWEEN pour inclure tous les chapitres de la plage
      List<dynamic> arguments = [bookId, firstChapterNumber, endChapterNumber, keySymbol, mepsLanguageId];

      String whereClause = '''
      WHERE Location.BookNumber = ? 
      AND Location.ChapterNumber BETWEEN ? AND ? 
      AND Location.KeySymbol = ? 
      AND Location.MepsLanguage = ?
    ''';

      if (startVerse != null) {
        whereClause += ' AND BlockRange.Identifier >= ?';
        arguments.add(startVerse);
      }

      // 2. Filtrer par verset de fin
      if (endVerse != null) {
        whereClause += ' AND BlockRange.Identifier <= ?';
        arguments.add(endVerse);
      }

      String sqlQuery = '''
        SELECT BlockRange.*, UserMark.*, Location.*
        FROM Location
        INNER JOIN UserMark ON Location.LocationId = UserMark.LocationId
        INNER JOIN BlockRange ON UserMark.UserMarkId = BlockRange.UserMarkId
        $whereClause
        ORDER BY Location.ChapterNumber ASC, BlockRange.Identifier ASC
      ''';

      List<Map<String, dynamic>> blockRanges = await database.rawQuery(sqlQuery, arguments);

      return blockRanges.map((blockRange) => BlockRange.fromMap(blockRange)).toList();

    }
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des block ranges par numéro de chapitre', error: e);
      throw Exception('Failed to load block ranges for the chapters $firstChapterNumber to $endChapterNumber');
    }
  }

  Future<List<BlockRange>> getBlockRangesFromDocumentId(int documentId, int mepsLanguageId, {int? startParagraph, int? endParagraph}) async {
    try {
      List<dynamic> arguments = [documentId, mepsLanguageId];
      String whereClause = 'WHERE Location.DocumentId = ? AND Location.MepsLanguage = ?';

      // 1. Ajouter le filtre de début de paragraphe (Identifier >= startParagraph)
      if (startParagraph != null) {
        whereClause += ' AND BlockRange.Identifier >= ?';
        arguments.add(startParagraph);
      }

      // 2. Ajouter le filtre de fin de paragraphe (Identifier <= endParagraph)
      if (endParagraph != null) {
        whereClause += ' AND BlockRange.Identifier <= ?';
        arguments.add(endParagraph);
      }

      // La requête SQL complète avec la clause WHERE construite
      String sqlQuery = '''
          SELECT BlockRange.*, UserMark.*, Location.*
          FROM Location
          INNER JOIN UserMark ON Location.LocationId = UserMark.LocationId
          INNER JOIN BlockRange ON UserMark.UserMarkId = BlockRange.UserMarkId
          $whereClause
      ''';

      List<Map<String, dynamic>> blockRanges = await database.rawQuery(sqlQuery, arguments);

      return blockRanges.map((blockRange) => BlockRange.fromMap(blockRange)).toList();

    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des block ranges par ID de document', error: e);
      throw Exception('Failed to load block ranges for the given DocumentId and MepsLanguage.');
    }
  }

  Future<void> removeBlockRangeWithGuid(String userMarkGuid) async {
    try {
      // Supprimer d'abord les BlockRange associés
      await database.rawDelete('''
        DELETE FROM BlockRange WHERE UserMarkId IN (
          SELECT UserMarkId FROM UserMark WHERE UserMarkGuid = ?
        )
      ''', [userMarkGuid]);

      // Ensuite supprimer l'UserMark
      await database.rawDelete('''
        DELETE FROM UserMark WHERE UserMarkGuid = ?
      ''', [userMarkGuid]);
      studyChanges.value++;

    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la suppression du highlight avec UserMarkGuid', error: e);
      throw Exception('Failed to remove highlight with UserMarkGuid.');
    }
  }

  Future<void> changeBlockRangeStyleWithGuid(String userMarkGuid, int styleIndex, int colorIndex) async {
    try {
      await database.rawUpdate('''
        UPDATE UserMark 
        SET ColorIndex = ?, StyleIndex = ?
        WHERE UserMarkGuid = ?
      ''', [colorIndex, styleIndex, userMarkGuid]);

      // on enregistre dans la base de donnée les nouveau highlight
      if(WebViewSettingsService().styleIndex != styleIndex || WebViewSettingsService().colorIndex != colorIndex) {
        WebViewSettingsService().updateStyleAndColorIndex(styleIndex, colorIndex);
        AppSharedPreferences().setStyleIndex(styleIndex);
        AppSharedPreferences().setColorIndex(colorIndex);
      }

    }
    catch (e) {
      AppLogger.logger.e('Erreur lors du changement de style du highlight avec UserMarkGuid', error: e);
      throw Exception('Failed to change style for block range with UserMarkGuid.');
    }
  }

  Future<List<BlockRange>> addBlockRanges(String userMarkGuid, int styleIndex, int colorIndex, List<dynamic> blockRangesParagraphs, {Document? document, DatedText? datedText, Location? location}) async {
    List<BlockRange> blockRanges = [];

    if(document == null && datedText == null && location == null) return [];

    try {
      // `location` : cible explicite (extrait de publication / verset affiché dans un dialog)
      int? locationId = location != null
          ? await insertLocation(location.bookNumber, location.chapterNumber, location.mepsDocumentId, null, location.issueTagNumber, location.keySymbol, location.mepsLanguageId)
          : await insertLocationWithItem(document: document, datedText: datedText);

      final userMarkId = await database.insert('UserMark', {
        'ColorIndex': colorIndex,
        'LocationId': locationId,
        'StyleIndex': styleIndex,
        'UserMarkGuid': userMarkGuid,
        'Version': 1,
      });

      // Étape 3 : Insérer dans la table BlockRange
      for(Map<String, dynamic> b in blockRangesParagraphs) {
        int blockType = b['BlockType'];
        int identifier = int.parse(b['Identifier'].toString());
        int startToken = b['StartToken'];
        int endToken = b['EndToken'];

        await database.insert('BlockRange', {
          'BlockType': blockType,
          'Identifier': identifier,
          'StartToken': startToken,
          'EndToken': endToken,
          'UserMarkId': userMarkId
        });

        BlockRange blockRange = BlockRange(
            userMarkGuid: userMarkGuid,
            startToken: startToken,
            endToken: endToken,
            colorIndex: colorIndex,
            styleIndex: styleIndex,
            blockType: blockType,
            identifier: identifier,
            location: location ?? Location(
                type: 0,
                bookNumber: document?.bookNumber,
                chapterNumber: document?.chapterNumberBible,
                mepsDocumentId: datedText?.mepsDocumentId ?? document?.mepsDocumentId,
                mepsLanguageId: datedText?.publication.mepsLanguage.languageId ?? document?.publication.mepsLanguage.languageId,
                issueTagNumber: datedText?.publication.issueTagNumber ?? document?.publication.issueTagNumber,
                keySymbol: datedText?.publication.keySymbol ?? document?.publication.keySymbol,
            )
        );

        blockRanges.add(blockRange);
      }
      studyChanges.value++;

      // on enregistre dans la base de donnée les nouveau highlight
      if(WebViewSettingsService().styleIndex != styleIndex || WebViewSettingsService().colorIndex != colorIndex) {
        WebViewSettingsService().updateStyleAndColorIndex(styleIndex, colorIndex);
        AppSharedPreferences().setStyleIndex(styleIndex);
        AppSharedPreferences().setColorIndex(colorIndex);
      }

      return blockRanges;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'ajout des block ranges', error: e);
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getBookmarksFromDocumentId(int documentId, int mepsLanguageId) async {
    try {
      // Retrieve the unique LocationId
      List<Map<String, dynamic>> bookmarksData = await database.rawQuery('''
          SELECT Slot, BlockType, BlockIdentifier
          FROM Bookmark
          LEFT JOIN Location ON Bookmark.LocationId = Location.LocationId
          WHERE Location.DocumentId = ?
          ''', [documentId]
      );

      return bookmarksData.map((bookmark) => Map<String, dynamic>.from(bookmark)).toList();
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des bookmarks par ID de document', error: e);
      throw Exception('Failed to load notes for the given DocumentId and MepsLanguage.');
    }
  }

  Future<List<Map<String, dynamic>>> getBookmarksFromChapterNumber(int bookNumber, int chapterNumber, String keySymbol) async {
    try {
      // Retrieve the unique LocationId
      List<Map<String, dynamic>> inputFieldsData = await database.rawQuery('''
          SELECT Slot, BlockType, BlockIdentifier
          FROM Bookmark
          LEFT JOIN Location ON Bookmark.LocationId = Location.LocationId
          WHERE Location.BookNumber = ? AND Location.ChapterNumber = ? AND Location.KeySymbol = ?
          ''', [bookNumber, chapterNumber, keySymbol]
      );

      return inputFieldsData.map((bookmark) => Map<String, dynamic>.from(bookmark)).toList();
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des bookmarks par numéro de chapitre', error: e);
      throw Exception('Failed to load notes for the given DocumentId and MepsLanguage.');
    }
  }

  Future<List<Map<String, dynamic>>> getNotesFromDocumentId(int documentId, int mepsLanguageId, {int? startParagraph, int? endParagraph}) async {
    try {
      List<dynamic> arguments = [documentId, mepsLanguageId];
      String whereClause = 'WHERE Location.DocumentId = ? AND Location.MepsLanguage = ?';

      // 1. Ajouter le filtre de début de paragraphe (Identifier >= startParagraph)
      if (startParagraph != null) {
        whereClause += ' AND Note.BlockIdentifier >= ?';
        arguments.add(startParagraph);
      }

      // 2. Ajouter le filtre de fin de paragraphe (Identifier <= endParagraph)
      if (endParagraph != null) {
        whereClause += ' AND Note.BlockIdentifier <= ?';
        arguments.add(endParagraph);
      }

      // La requête SQL complète avec la clause WHERE construite
      String sqlQuery = '''
      SELECT 
        Note.Guid,
        Note.Title,
        Note.Content,
        Note.BlockType,
        Note.BlockIdentifier,
        UserMark.ColorIndex,
        UserMark.UserMarkGuid,
        GROUP_CONCAT(Tag.TagId) AS TagsId
      FROM Location
      INNER JOIN Note ON Location.LocationId = Note.LocationId
      LEFT JOIN TagMap ON Note.NoteId = TagMap.NoteId
      LEFT JOIN Tag ON TagMap.TagId = Tag.TagId
      LEFT JOIN UserMark ON Note.UserMarkId = UserMark.UserMarkId
      $whereClause
      GROUP BY Note.NoteId
    ''';

      List<Map<String, dynamic>> notesData = await database.rawQuery(sqlQuery, arguments);

      return notesData;

    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des notes par ID de document', error: e);
      throw Exception('Failed to load notes for the given DocumentId and MepsLanguage.');
    }
  }

  Future<List<Map<String, dynamic>>> getNotesFromChapterNumber(int bookId, int chapterId, String keySymbol, int mepsLanguageId, {int? startVerse, int? endVerse}) async {
    try {
      List<dynamic> arguments = [bookId, chapterId, keySymbol, mepsLanguageId];
      String whereClause = 'WHERE Location.BookNumber = ? AND Location.ChapterNumber = ? AND Location.KeySymbol = ? AND Location.MepsLanguage = ?';

      // 1. Ajouter le filtre de début de verset si 'startVerse' est fourni
      if (startVerse != null) {
        whereClause += ' AND Note.BlockIdentifier >= ?';
        arguments.add(startVerse);
      }

      // 2. Ajouter le filtre de fin de verset si 'endVerse' est fourni
      if (endVerse != null) {
        whereClause += ' AND Note.BlockIdentifier <= ?';
        arguments.add(endVerse);
      }

      String sqlQuery = '''
      SELECT 
        Note.Guid,
        Note.Title,
        Note.Content,
        Note.BlockIdentifier,
        Note.BlockType,
        UserMark.ColorIndex,
        UserMark.UserMarkGuid,
        GROUP_CONCAT(Tag.TagId) AS TagsId
      FROM Location
      INNER JOIN Note ON Location.LocationId = Note.LocationId
      LEFT JOIN TagMap ON Note.NoteId = TagMap.NoteId
      LEFT JOIN Tag ON TagMap.TagId = Tag.TagId
      LEFT JOIN UserMark ON Note.UserMarkId = UserMark.UserMarkId
      $whereClause
      GROUP BY Note.NoteId
    ''';

      List<Map<String, dynamic>> notesData = await database.rawQuery(sqlQuery, arguments);

      return notesData;

    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des notes par ID de document', error: e);
      throw Exception('Failed to load notes for the given DocumentId and MepsLanguage.');
    }
  }

  Future<Note> addNoteToDocId(String guid, String title, String? userMarkGuid, int blockType, int identifier, int styleIndex, int colorIndex, {Document? document, DatedText? datedText, Location? location}) async {
    try {
      int? userMarkId;
      int? locationId;

      // Récupérer UserMark si userMarkGuid est fourni
      if (userMarkGuid != null) {
        final userMarkResults = await database.query(
          'UserMark',
          where: 'UserMarkGuid = ?',
          whereArgs: [userMarkGuid],
        );

        if (userMarkResults.isNotEmpty) {
          final userMark = userMarkResults.first;
          userMarkId = userMark['UserMarkId'] as int?;
          locationId = userMark['LocationId'] as int?;
        }
      }

      // Si on n’a pas encore de locationId, on l’obtient via insertLocation
      locationId ??= location != null
          ? await insertLocation(location.bookNumber, location.chapterNumber, location.mepsDocumentId, null, location.issueTagNumber, location.keySymbol, location.mepsLanguageId)
          : await insertLocationWithItem(document: document, datedText: datedText);

      final timestamp = DateTime.now().toIso8601String();

      // Insérer dans la table Note
      await database.insert('Note', {
        'Guid': guid,
        'UserMarkId': userMarkId,
        'LocationId': locationId,
        'Title': title,
        'Content': '',
        'LastModified': timestamp,
        'Created': timestamp,
        'BlockType': blockType,
        'BlockIdentifier': identifier,
      });

      return Note(
        guid: guid,
        title: title,
        content: '',
        lastModified: timestamp,
        created: timestamp,
        blockType: blockType,
        blockIdentifier: identifier,
        colorIndex: colorIndex,
        tagsId: [],
        userMarkGuid: userMarkGuid,
        location: location ?? Location(
          type: 0,
          bookNumber: document?.bookNumber,
          chapterNumber: document?.chapterNumberBible,
          mepsDocumentId: datedText?.mepsDocumentId ?? document?.mepsDocumentId,
          mepsLanguageId: datedText?.publication.mepsLanguage.languageId ?? document?.publication.mepsLanguage.languageId,
          issueTagNumber: datedText?.publication.issueTagNumber ?? document?.publication.issueTagNumber,
          keySymbol: datedText?.publication.keySymbol ?? document?.publication.keySymbol,
        )
      );

    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de l\'ajout de la note pour le DocumentId et BlockIdentifier donnés', error: e, stackTrace: stackTrace);
      throw Exception('Failed to add note for the given DocumentId and BlockIdentifier.');
    }
  }

  Future<void> removeNoteWithGuid(String noteGuid) async {
    try {
      final contentRows = await database.query('Note', columns: ['Content'], where: 'Guid = ?', whereArgs: [noteGuid], limit: 1);
      final Set<String> noteImages = extractNoteImageFiles(contentRows.isNotEmpty ? contentRows.first['Content'] as String? : null);

      await database.rawDelete('''
        DELETE FROM TagMap WHERE NoteId IN (SELECT NoteId FROM Note WHERE Guid = ?)
      ''', [noteGuid]);

      await database.rawDelete('''
      DELETE FROM Note WHERE Guid = ?
    ''', [noteGuid]);

      await removeUnusedNoteImages(noteImages);   // ses images (IndependentMedia) si plus rien ne les utilise
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la suppression de la note avec Guid', error: e);
      throw Exception('Failed to remove note with Guid.');
    }
  }

  Future<Note> addNote({
    String? title,
    String? content,
    List<int>? tagsIds,
    int? styleIndex,
    int? colorIndex,
    int? blockType,
    int? identifier,
    Document? document,
    DatedText? datedText,
    Media? media,
  }) async {
    try {
      // ---- NORMALISATION DES NULLS ----
      final safeTitle = title ?? '';
      final safeContent = content ?? '';
      final safeTagsIds = tagsIds ?? const [];
      final safeStyleIndex = styleIndex ?? 0;
      final safeColorIndex = colorIndex ?? 0;
      final safeBlockType = blockType ?? 0;

      int? locationId = await insertLocationWithItem(document: document, datedText: datedText, media: media);
      final timestamp = DateTime.now().toIso8601String();

      int? userMarkId;
      String? userMarkGuid;

      if (locationId != null) {
        userMarkGuid = uuid.Uuid().v4(); // Generates a version 4 UUID

        userMarkId = await database.insert('UserMark', {
          'ColorIndex': safeColorIndex,
          'LocationId': locationId,
          'StyleIndex': safeStyleIndex,
          'UserMarkGuid': userMarkGuid,
          'Version': 1,
        });
      }

      final guid = uuid.Uuid().v4(); // Generates a version 4 UUID

      // --- INSERT NOTE ---
      int noteId = await database.insert('Note', {
        'Guid': guid,
        'UserMarkId': userMarkId,
        'LocationId': locationId,
        'Title': safeTitle,
        'Content': safeContent,
        'LastModified': timestamp,
        'Created': timestamp,
        'BlockType': safeBlockType,
        'BlockIdentifier': identifier,
      });

      // --- TAGS MAP ---
      for (int categoryId in safeTagsIds) {
        final maxPositionResult = await database.query(
          'TagMap',
          where: 'TagId = ?',
          whereArgs: [categoryId],
          orderBy: 'Position DESC',
          limit: 1,
        );

        int newPosition = 0;
        if (maxPositionResult.isNotEmpty) {
          newPosition = (maxPositionResult.first['Position'] as int) + 1;
        }

        await database.insert('TagMap', {
          'NoteId': noteId,
          'TagId': categoryId,
          'Position': newPosition,
        });
      }

      int? mepsLanguageId = datedText?.publication.mepsLanguage.languageId ?? document?.publication.mepsLanguage.languageId ?? media?.mepsLanguage.languageId;

      // --- RETURN NOTE ---
      return Note(
        guid: guid,
        title: safeTitle,
        content: safeContent,
        lastModified: timestamp,
        created: timestamp,
        blockType: safeBlockType,
        blockIdentifier: identifier,
        colorIndex: safeColorIndex,
        tagsId: safeTagsIds,
        userMarkGuid: userMarkGuid,
        location: Location(
          type: document != null || datedText != null ? 0 : media != null ? media is Audio ? 2 : media is Video ? 3 : 0 : 0,
          bookNumber: document?.bookNumber,
          chapterNumber: document?.chapterNumberBible,
          mepsDocumentId: datedText?.mepsDocumentId ?? document?.mepsDocumentId ?? media?.documentId,
          mepsLanguageId: mepsLanguageId,
          issueTagNumber: datedText?.publication.issueTagNumber ?? document?.publication.issueTagNumber ?? media?.issueTagNumber,
          keySymbol: datedText?.publication.keySymbol ?? document?.publication.keySymbol ?? media?.keySymbol,
          track: media?.track,
        ),
      );
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'ajout de la note', error: e);
      throw Exception('Failed to add note for the given DocumentId and BlockIdentifier.');
    }
  }

  Future<void> updateNoteWithGuid(String guid, String title, String content) async {
    try {
      final oldRows = await database.query('Note', columns: ['Content'], where: 'Guid = ?', whereArgs: [guid], limit: 1);
      await database.rawUpdate('''
      UPDATE Note 
      SET Title = ?, Content = ?, LastModified = ?
      WHERE Guid = ?
    ''', [title, content, formattedTimestamp, guid]);

      // Images retirées du texte (NotePage comme DocumentView) : nettoyage différé
      _scheduleNoteImageCleanup(extractNoteImageFiles(oldRows.isNotEmpty ? oldRows.first['Content'] as String? : null).difference(extractNoteImageFiles(content)));
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la mise à jour de la note avec Guid', error: e);
      throw Exception('Failed to update note with Guid.');
    }
  }


  // ---------------------------------------------------------------------------------------------------------------
  // Images de notes : stockées dans IndependentMedia comme pour les playlists (fichier « uuid.ext » dans userData).
  // Le HTML de la note ne garde que <img data-file="uuid.ext"> : c'est là qu'on retrouve le nom du fichier.
  // Pas de table de liaison : l'usage d'une image se déduit du HTML des notes.
  // ---------------------------------------------------------------------------------------------------------------

  /// Compresse légèrement (côté max 1600 px, JPEG 80 ; PNG gardé seulement s'il est vraiment transparent ; SVG / GIF intacts),
  /// l'écrit dans userData sous « {uuid v4}.{ext} » (même nommage que insertIndependentMediaInPlaylist) et l'enregistre dans
  /// IndependentMedia. Retourne {'file': FilePath, 'mime': MimeType}.
  Future<Map<String, String>> addNoteImage(Uint8List bytes, String originalName) async {
    final String ext = path.extension(originalName).replaceFirst('.', '');
    final NoteImageResult c = await runInBackground(() => compressNoteImage(bytes, ext));   // hors du thread UI

    final Directory dir = PathService().userDataDirectory;
    final String name = '${const Uuid().v4()}.${c.ext}';
    final File file = File(path.join(dir.path, name));
    await file.writeAsBytes(c.bytes, flush: true);
    final String hash = await sha256hashOfFile(file.path);

    final existing = await database.query('IndependentMedia', where: 'Hash = ?', whereArgs: [hash], limit: 1);
    if (existing.isNotEmpty) {                          // même image déjà stockée : on la réutilise
      final String existingPath = existing.first['FilePath'] as String;
      if (existingPath != name && await file.exists()) await file.delete();
      return {'file': existingPath, 'mime': existing.first['MimeType'] as String};
    }

    await database.insert('IndependentMedia', {
      'OriginalFilename': originalName.isEmpty ? name : originalName,
      'FilePath': name,
      'MimeType': c.mime,
      'Hash': hash,
    });
    return {'file': name, 'mime': c.mime};
  }

  /// data URL d'une image de note (la WebView ne lit pas le dossier userData).
  Future<String?> getNoteImageDataUrl(String filePath) async {
    final String name = path.basename(filePath);          // basename : pas de ../
    final File file = File(path.join(PathService().userDataDirectory.path, name));
    if (!await file.exists()) return null;
    final rows = await database.query('IndependentMedia', columns: ['MimeType'], where: 'FilePath = ?', whereArgs: [name], limit: 1);
    final String mime = rows.isNotEmpty ? rows.first['MimeType'] as String : (lookupMimeType(file.path) ?? 'image/jpeg');
    return 'data:$mime;base64,${base64Encode(await file.readAsBytes())}';
  }

  final Set<String> _pendingImageCleanup = {};
  Timer? _imageCleanupTimer;

  /// Nettoyage différé (20 s après la dernière modification) : laisse le temps d'« annuler » dans l'éditeur.
  /// removeUnusedNoteImages revérifie la base au moment du nettoyage : une image remise entre-temps est conservée.
  void _scheduleNoteImageCleanup(Iterable<String> files) {
    if (files.isEmpty) return;
    _pendingImageCleanup.addAll(files);
    _imageCleanupTimer?.cancel();
    _imageCleanupTimer = Timer(const Duration(seconds: 20), () {
      final batch = _pendingImageCleanup.toList();
      _pendingImageCleanup.clear();
      removeUnusedNoteImages(batch);
    });
  }

  /// Supprime d'IndependentMedia (ligne + fichier) les images données qui ne sont plus utilisées :
  /// ni dans le HTML d'une note, ni par un élément de playlist (média ou miniature).
  /// Ne touche qu'aux fichiers réellement enregistrés dans IndependentMedia.
  Future<void> removeUnusedNoteImages(Iterable<String> files) async {
    for (final String raw in files) {
      try {
        final String name = path.basename(raw);
        final rows = await database.query('IndependentMedia', columns: ['IndependentMediaId'], where: 'FilePath = ?', whereArgs: [name], limit: 1);
        if (rows.isEmpty) continue;
        final int mediaId = rows.first['IndependentMediaId'] as int;

        final used = await database.rawQuery('''
          SELECT 1 FROM Note WHERE Content LIKE ?
          UNION ALL SELECT 1 FROM PlaylistItemIndependentMediaMap WHERE IndependentMediaId = ?
          UNION ALL SELECT 1 FROM PlaylistItem WHERE ThumbnailFilePath = ?
          LIMIT 1
        ''', ['%data-file="$name"%', mediaId, name]);
        if (used.isNotEmpty) continue;

        await database.delete('IndependentMedia', where: 'IndependentMediaId = ?', whereArgs: [mediaId]);
        final File f = File(path.join(PathService().userDataDirectory.path, name));
        if (await f.exists()) await f.delete();
      } catch (e) {
        AppLogger.logger.e('removeUnusedNoteImages($raw): $e');
      }
    }
  }

  Future<void> changeNoteUserMark(String guid, String userMarkGuid) async {
    try {
      // Récupérer l'ID du UserMark
      List<Map<String, dynamic>> userMarkResult = await database.rawQuery('''
        SELECT UserMarkId FROM UserMark WHERE UserMarkGuid = ?
      ''', [userMarkGuid]);

      if (userMarkResult.isEmpty) {
        throw Exception('UserMarkGuid not found');
      }

      final int userMarkId = userMarkResult.first['UserMarkId'];

      // Mise à jour de la note avec le UserMark et LastModified
      await database.rawUpdate('''
        UPDATE Note
        SET UserMarkId = ?, LastModified = ?
        WHERE Guid = ?
      ''', [userMarkId, formattedTimestamp, guid]);
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors du changement de UserMark pour la note avec Guid', error: e);
      throw Exception('Failed to change UserMark for note.');
    }
  }

  Future<void> updateNoteColorWithGuid(String guid, int styleIndex, int colorIndex) async {
    try {
      await database.rawUpdate('''
        UPDATE UserMark
        SET ColorIndex = ?
        WHERE UserMarkId = (
          SELECT UserMarkId FROM Note WHERE Guid = ?
        )
      ''', [colorIndex, guid]);

      await database.rawUpdate('''
        UPDATE Note
        SET LastModified = ?
        WHERE Guid = ?
      ''', [formattedTimestamp, guid]);
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors du changement de couleur pour la note avec Guid', error: e);
      throw Exception('Failed to change color for note with Guid.');
    }
  }

  Future<void> addTagToNoteWithGuid(String guid, int tagId) async {
    try {
      // Récupérer le NoteId depuis le Guid
      final noteIdResult = await database.rawQuery('''
        SELECT NoteId FROM Note WHERE Guid = ?
      ''', [guid]);

      if (noteIdResult.isEmpty) {
        throw Exception('Note avec le Guid $guid introuvable.');
      }

      final noteId = noteIdResult.first['NoteId'] as int;

      // Récupérer la position max actuelle pour ce TagId
      final positionResult = await database.rawQuery('''
        SELECT MAX(Position) as maxPosition FROM TagMap WHERE TagId = ?
      ''', [tagId]);

      final maxPosition = positionResult.first['maxPosition'] as int? ?? -1;
      final newPosition = maxPosition + 1;

      // Mettre à jour la date de modification de la note
      await database.rawUpdate('''
        UPDATE Note 
        SET LastModified = ?
        WHERE NoteId = ?
      ''', [formattedTimestamp, noteId]);

      // Insérer le nouveau TagMap avec la position calculée
      await database.rawInsert('''
        INSERT INTO TagMap (NoteId, TagId, Position)
        VALUES (?, ?, ?)
      ''', [noteId, tagId, newPosition]);
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'ajout d\'un tag à la note avec Guid', error: e);
      throw Exception('Failed to add tag to note with Guid $guid.');
    }
  }

  Future<void> removeTagFromNoteWithGuid(String guid, int tagId) async {
    try {
      // Récupérer le NoteId depuis le Guid
      final noteIdResult = await database.rawQuery('''
        SELECT NoteId FROM Note WHERE Guid = ?
      ''', [guid]);

      if (noteIdResult.isEmpty) {
        throw Exception('Note avec le Guid $guid introuvable.');
      }

      final noteId = noteIdResult.first['NoteId'] as int;

      // Supprimer l'association dans TagMap
      await database.rawDelete('''
        DELETE FROM TagMap
        WHERE NoteId = ? AND TagId = ?
      ''', [noteId, tagId]);

      // Mettre à jour la date de modification de la note
      await database.rawUpdate('''
        UPDATE Note 
        SET LastModified = ?
        WHERE NoteId = ?
      ''', [formattedTimestamp, noteId]);
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la suppression d\'un tag de la note avec Guid', error: e);
      throw Exception('Failed to remove tag from note with Guid $guid.');
    }
  }

  Future<Note> updateNote(Note note, String title, String content, {int? colorIndex, List<int>? tagsId}) async {
    try {
      String? userMarkGuid = note.userMarkGuid;

      if (userMarkGuid != null) {
        await database.update(
          'UserMark',
          {'ColorIndex': colorIndex ?? note.colorIndex},
          where: 'UserMarkGuid = ?',
          whereArgs: [userMarkGuid],
        );
      }

      final oldRows = await database.query('Note', columns: ['Content'], where: 'Guid = ?', whereArgs: [note.guid], limit: 1);

      // Mettre à jour l'entrée dans la table Note avec le nouvel title et content
      String lastModified = DateTime.now().toIso8601String();
      await database.update(
        'Note',
        {
          'Title': title,
          'Content': content,
          'LastModified': lastModified,
        },
        where: 'Guid = ?',
        whereArgs: [note.guid],
      );

      _scheduleNoteImageCleanup(extractNoteImageFiles(oldRows.isNotEmpty ? oldRows.first['Content'] as String? : null).difference(extractNoteImageFiles(content)));

      // Mettre à jour et retourner l'objet note
      note.title = title;
      note.content = content;
      note.colorIndex = colorIndex ?? note.colorIndex;
      note.lastModified = lastModified;

      return note;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la mise à jour de la note', error: e);
      return note;
    }
  }

  Future<List<Note>> getNotesByTag(int tagId) async {
    List<Map<String, dynamic>> result = await database.rawQuery('''
    SELECT 
      N.NoteId,
      N.Guid,
      N.Title,
      N.Content,
      N.BlockType,
      N.BlockIdentifier,
      N.LastModified,
      N.Created,
      UM.UserMarkId,
      UM.ColorIndex,
      UM.UserMarkGuid,
      GROUP_CONCAT(DISTINCT T.TagId) AS TagsId,
      L.LocationId,
      L.BookNumber,
      L.ChapterNumber,
      L.DocumentId,
      L.IssueTagNumber,
      L.KeySymbol,
      L.MepsLanguage,
      TM_Pos.Position -- Colonne Position ajoutée pour le tri
    FROM Note N
    
    -- 1. INNER JOIN : Filtre les notes par tagId et récupère la Position pour le tri
    INNER JOIN TagMap TM_Pos 
      ON N.NoteId = TM_Pos.NoteId AND TM_Pos.TagId = ?
    
    -- 2. LEFT JOINs : Récupère les autres données (Location, tous les tags, UserMark)
    LEFT JOIN Location L ON L.LocationId = N.LocationId
    LEFT JOIN TagMap TM ON N.NoteId = TM.NoteId 
    LEFT JOIN Tag T ON TM.TagId = T.TagId
    LEFT JOIN UserMark UM ON N.UserMarkId = UM.UserMarkId
    
    -- Toutes les colonnes non agrégées doivent être dans le GROUP BY
    GROUP BY 
      N.NoteId, N.Guid, N.Title, N.Content, N.BlockType, N.BlockIdentifier, 
      N.LastModified, N.Created, UM.UserMarkId, UM.ColorIndex,
      UM.UserMarkGuid, L.LocationId, L.BookNumber, L.ChapterNumber,
      L.DocumentId, L.IssueTagNumber, L.KeySymbol, L.MepsLanguage,
      TM_Pos.Position
      
    -- 3. ORDER BY : Utilise la colonne Position maintenant accessible
    ORDER BY TM_Pos.Position ASC;
  ''', [tagId]); // Le paramètre est passé à TM_Pos.TagId = ?

    // Le reste du code Dart est correct pour le mapping
    return result.map((map) => Note.fromMap(map)).toList();
  }

  /// GUID des notes d'un tag, dans l'ordre de TagMap.Position.
  Future<List<String>> getNoteGuidsOrderForTag(int tagId) async {
    final rows = await database.rawQuery('''
      SELECT N.Guid FROM TagMap TM
      INNER JOIN Note N ON N.NoteId = TM.NoteId
      WHERE TM.TagId = ?
      ORDER BY TM.Position ASC
    ''', [tagId]);
    return rows.map((r) => r['Guid'] as String).toList();
  }

  Future<void> reorderNotesInTag(int tagId, List<String> noteGuidsInNewOrder) async {
    await database.transaction((txn) async {
      // Résoudre les NoteId à partir des GUID, dans le nouvel ordre
      final List<int> noteIds = [];
      for (final guid in noteGuidsInNewOrder) {
        final r = await txn.query('Note',
            columns: ['NoteId'], where: 'Guid = ?', whereArgs: [guid], limit: 1);
        if (r.isNotEmpty) noteIds.add(r.first['NoteId'] as int);
      }

      // 1. Positions temporaires négatives (évite le conflit UNIQUE)
      for (int i = 0; i < noteIds.length; i++) {
        await txn.update('TagMap', {'Position': -(i + 1)},
            where: 'TagId = ? AND NoteId = ?', whereArgs: [tagId, noteIds[i]]);
      }

      // 2. Positions finales
      for (int i = 0; i < noteIds.length; i++) {
        await txn.update('TagMap', {'Position': i},
            where: 'TagId = ? AND NoteId = ?', whereArgs: [tagId, noteIds[i]]);
      }
    });
  }

  Future<List<Bookmark>> getBookmarksFromPub(Publication publication) async {
    try {
      final bookmarks = await database.rawQuery('''
      SELECT DISTINCT 
        Bookmark.Slot,
        Bookmark.Title,
        Bookmark.Snippet,
        Bookmark.BlockType,
        Bookmark.BlockIdentifier,
        LocationTarget.BookNumber,
        LocationTarget.ChapterNumber,
        LocationTarget.DocumentId
      FROM Bookmark
      JOIN Location AS PublicationLocation 
        ON Bookmark.PublicationLocationId = PublicationLocation.LocationId
      JOIN Location AS LocationTarget 
        ON Bookmark.LocationId = LocationTarget.LocationId
      WHERE 
        PublicationLocation.KeySymbol = ? AND 
        PublicationLocation.IssueTagNumber = ? AND 
        PublicationLocation.MepsLanguage = ? AND 
        PublicationLocation.Type = 1
    ''', [
        publication.keySymbol,
        publication.issueTagNumber,
        publication.mepsLanguage.languageId
      ]);

      return bookmarks.map((map) => Bookmark.fromMap(map)).toList();
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des signets pour la publication donnée', error: e);
      throw Exception('Failed to load bookmarks for the given publication.');
    }
  }

  Future<Bookmark?> addBookmark(
      Publication publication,
      int? mepsDocumentId,
      int? bookNumber,
      int? chapterNumber,
      String title,
      String snippet,
      int slot,
      int blockType,
      int? blockIdentifier,
      ) async {
    String keySymbol = publication.keySymbol;
    int issueTagNumber = publication.issueTagNumber;
    int mepsLanguageId = publication.mepsLanguage.languageId;

    try {
      int locationId;
      int publicationLocationId;

      if (bookNumber != null && chapterNumber != null) {
        Map<String, dynamic> location = {
          'BookNumber': bookNumber,
          'ChapterNumber': chapterNumber,
          'IssueTagNumber': issueTagNumber,
          'KeySymbol': keySymbol,
          'MepsLanguage': mepsLanguageId,
          'Type': 0,
          'Title': title
        };

        // Vérifie si l'entrée existe déjà
        final List<Map<String, dynamic>> existing = await database.query(
          'Location',
          columns: ['LocationId'],
          where: 'BookNumber = ? AND ChapterNumber = ? AND IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 0',
          whereArgs: [
            bookNumber,
            chapterNumber,
            issueTagNumber,
            keySymbol,
            mepsLanguageId
          ],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          locationId = existing.first['LocationId'] as int;
        }
        else {
          locationId = await database.insert('Location', location);
        }
      }
      else {
        Map<String, dynamic> location = {
          'DocumentId': mepsDocumentId,
          'IssueTagNumber': issueTagNumber,
          'KeySymbol': keySymbol,
          'MepsLanguage': mepsLanguageId,
          'Type': 0,
        };

        final List<Map<String, dynamic>> existing = await database.query(
          'Location',
          columns: ['LocationId'],
          where: 'DocumentId = ? AND IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 0',
          whereArgs: [
            mepsDocumentId,
            issueTagNumber,
            keySymbol,
            mepsLanguageId
          ],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          locationId = existing.first['LocationId'] as int;
        }
        else {
          locationId = await database.insert('Location', location);
        }
      }

      // Vérifier si publicationLocationId existe déjà
      List<Map<String, dynamic>> existingPubLocation = await database.query(
        'Location',
        columns: ['LocationId'],
        where:
        'IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 1',
        whereArgs: [issueTagNumber, keySymbol, mepsLanguageId],
        limit: 1,
      );

      if (existingPubLocation.isNotEmpty) {
        publicationLocationId = existingPubLocation.first['LocationId'];
      }
      else {
        publicationLocationId = await database.insert('Location', {
          'IssueTagNumber': issueTagNumber,
          'KeySymbol': keySymbol,
          'MepsLanguage': mepsLanguageId,
          'Type': 1,
          'Title': ""
        });
      }

      await database.insert('Bookmark', {
        'LocationId': locationId,
        'PublicationLocationId': publicationLocationId,
        'Slot': slot,
        'Title': title,
        'Snippet': snippet,
        'BlockType': blockType,
        'BlockIdentifier': blockIdentifier,
      });

      final bookmark = Bookmark(
        slot: slot,
        title: title,
        snippet: snippet,
        blockType: blockType,
        blockIdentifier: blockIdentifier,
        location: Location(
            bookNumber: bookNumber,
            chapterNumber: chapterNumber,
            mepsDocumentId: mepsDocumentId,
            issueTagNumber: issueTagNumber,
            keySymbol: keySymbol,
            mepsLanguageId: publication.mepsLanguage.languageId,
            type: 0
        ),
      );
      AppDataService().bookmarksVersion.value++;
      return bookmark;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'ajout du bookmark', error: e);
      return null;
    }
  }

  Future<Bookmark?> updateBookmark(
      Publication publication,
      int slot,
      int? mepsDocumentId,
      int? bookNumber,
      int? chapterNumber,
      String title,
      String snippet,
      int blockType,
      int? blockIdentifier,
      ) async {
    String keySymbol = publication.keySymbol;
    int issueTagNumber = publication.issueTagNumber;
    int mepsLanguageId = publication.mepsLanguage.languageId;

    try {
      // 1. Rechercher le signet via les infos de publication + slot
      List<Map<String, dynamic>> existingBookmark = await database.rawQuery('''
      SELECT Bookmark.BookmarkId
      FROM Bookmark
      JOIN Location ON Bookmark.LocationId = Location.LocationId
      WHERE 
        Bookmark.Slot = ? AND
        Location.IssueTagNumber = ? AND
        Location.KeySymbol = ? AND
        Location.MepsLanguage = ? AND
        Location.Type = 0
      LIMIT 1
    ''', [slot, issueTagNumber, keySymbol, mepsLanguageId]);

      if (existingBookmark.isEmpty) {
        AppLogger.logger.i('Aucun signet trouvé pour cette publication et ce slot.');
        return null;
      }

      final int bookmarkId = existingBookmark.first['BookmarkId'];

      int locationId;

      // 3. Gérer la nouvelle Location à utiliser (comme dans addBookmark)
      if (bookNumber != null && chapterNumber != null) {
        Map<String, dynamic> location = {
          'BookNumber': bookNumber,
          'ChapterNumber': chapterNumber,
          'IssueTagNumber': issueTagNumber,
          'KeySymbol': keySymbol,
          'MepsLanguage': mepsLanguageId,
          'Type': 0,
          'Title': title,
        };

        final List<Map<String, dynamic>> existing = await database.query(
          'Location',
          columns: ['LocationId'],
          where:
          'BookNumber = ? AND ChapterNumber = ? AND IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 0',
          whereArgs: [
            bookNumber,
            chapterNumber,
            issueTagNumber,
            keySymbol,
            mepsLanguageId
          ],
          limit: 1,
        );

        locationId = existing.isNotEmpty
            ? existing.first['LocationId'] as int
            : await database.insert('Location', location);
      } 
      else {
        Map<String, dynamic> location = {
          'DocumentId': mepsDocumentId,
          'IssueTagNumber': issueTagNumber,
          'KeySymbol': keySymbol,
          'MepsLanguage': mepsLanguageId,
          'Type': 0,
        };

        final List<Map<String, dynamic>> existing = await database.query(
          'Location',
          columns: ['LocationId'],
          where:
          'DocumentId = ? AND IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 0',
          whereArgs: [
            mepsDocumentId,
            issueTagNumber,
            keySymbol,
            mepsLanguageId
          ],
          limit: 1,
        );

        locationId = existing.isNotEmpty
            ? existing.first['LocationId'] as int
            : await database.insert('Location', location);
      }

      // 4. Vérifier ou créer PublicationLocationId
      final existingPubLocation = await database.query(
        'Location',
        columns: ['LocationId'],
        where:
        'IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 1',
        whereArgs: [issueTagNumber, keySymbol, mepsLanguageId],
        limit: 1,
      );

      final publicationLocationId = existingPubLocation.isNotEmpty
          ? existingPubLocation.first['LocationId'] as int
          : await database.insert('Location', {
        'IssueTagNumber': issueTagNumber,
        'KeySymbol': keySymbol,
        'MepsLanguage': mepsLanguageId,
        'Type': 1,
        'Title': ""
      });

      // 5. Mettre à jour le signet
      await database.update(
        'Bookmark',
        {
          'LocationId': locationId,
          'PublicationLocationId': publicationLocationId,
          'Title': title,
          'Snippet': snippet,
          'BlockType': blockType,
          'BlockIdentifier': blockIdentifier,
        },
        where: 'BookmarkId = ?',
        whereArgs: [bookmarkId],
      );

      // 6. Retourner le nouveau Bookmark
      final bookmark = Bookmark(
        slot: slot,
        title: title,
        snippet: snippet,
        blockType: blockType,
        blockIdentifier: blockIdentifier,
        location: Location(
          bookNumber: bookNumber,
          chapterNumber: chapterNumber,
          mepsDocumentId: mepsDocumentId,
          issueTagNumber: issueTagNumber,
          keySymbol: keySymbol,
          mepsLanguageId: mepsLanguageId,
          type: 0,
        ),
      );
      AppDataService().bookmarksVersion.value++;
      return bookmark;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la mise à jour du bookmark', error: e);
      return null;
    }
  }

  Future<bool> removeBookmark(Publication publication, Bookmark bookmark) async {
    try {
      List<Map<String, dynamic>> locationResult = [];

      if (bookmark.location.bookNumber != null && bookmark.location.chapterNumber != null) {
        locationResult = await database.rawQuery(
            '''
              SELECT Location.LocationId
              FROM Location
              LEFT JOIN Bookmark ON Location.LocationId = Bookmark.LocationId
              WHERE BookNumber = ? AND ChapterNumber = ? AND IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 0
              LIMIT 1
          ''',
            [
              bookmark.location.bookNumber,
              bookmark.location.chapterNumber,
              publication.issueTagNumber,
              publication.keySymbol,
              publication.mepsLanguage.languageId,
            ]
        );
      }
      else if(bookmark.location.mepsDocumentId != null) {
        locationResult = await database.rawQuery(
            '''
            SELECT Location.LocationId
            FROM Location
            LEFT JOIN Bookmark ON Location.LocationId = Bookmark.LocationId
            WHERE DocumentId = ? AND IssueTagNumber = ? AND KeySymbol = ? AND MepsLanguage = ? AND Type = 0
            LIMIT 1
          ''',
            [
              bookmark.location.mepsDocumentId,
              publication.issueTagNumber,
              publication.keySymbol,
              publication.mepsLanguage.languageId,
            ]
        );
      }

      if (locationResult.isEmpty) {
        AppLogger.logger.i('Aucun emplacement trouvé pour ce signet.');
        return false;
      }

      int locationId = locationResult.first['LocationId'];

      // Supprimer le signet correspondant
      int deletedCount = await database.delete(
        'Bookmark',
        where: 'LocationId = ? AND Slot = ?',
        whereArgs: [locationId, bookmark.slot],
      );

      if (deletedCount > 0) {
        AppLogger.logger.i('Bookmark supprimé avec succès.');
        AppDataService().bookmarksVersion.value++;
        return true;
      }
      else {
        AppLogger.logger.i('Aucun signet correspondant trouvé.');
        return false;
      }
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la suppression du bookmark', error: e);
      return false;
    }
  }

  Future<List<Playlist>> getPlaylists({int? limit}) async {
    String limitClause = '';
    if (limit != null) {
      limitClause = 'LIMIT $limit';
    }

    // Utilisation d'une CTE pour trouver le PlaylistItemId associé à la Position minimale (0, 1, etc.) pour chaque TagId
    List<Map<String, dynamic>> result = await database.rawQuery('''
      WITH MinPositionMap AS (
        SELECT 
          TagId, 
          PlaylistItemId, 
          Position
        FROM TagMap
        -- Utilisation d'une fonction fenêtre pour classer les éléments TagMap par position dans chaque groupe de TagId
        WHERE Position = (
          SELECT MIN(Position) 
          FROM TagMap AS TM_Inner 
          WHERE TM_Inner.TagId = TagMap.TagId
        )
      )
      SELECT 
        Tag.TagId, 
        Tag.Name,
        PlaylistItem.ThumbnailFilePath
      FROM Tag
      LEFT JOIN MinPositionMap ON Tag.TagId = MinPositionMap.TagId
      LEFT JOIN PlaylistItem ON MinPositionMap.PlaylistItemId = PlaylistItem.PlaylistItemId
      WHERE Tag.Type = 2
      $limitClause
    ''');

    return result.map((playlist) => Playlist.fromMap(playlist)).toList();
  }

  Future<List<PlaylistItem>> getPlaylistItemByPlaylistId(int playlistId, {Database? database}) async {
    Database db = database ?? this.database;
    List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT 
        PlaylistItem.*,
        TagMap.Position,
        Location.*,
        IndependentMedia.*,
        PlaylistItemIndependentMediaMap.DurationTicks,
        PlaylistItemLocationMap.MajorMultimediaType,
        PlaylistItemLocationMap.BaseDurationTicks,
    
        -- Colonnes du thumbnail (jointure supplémentaire)
        ThumbnailMedia.OriginalFileName AS ThumbnailOriginalFileName,
        ThumbnailMedia.FilePath AS ThumbnailFilePath,
        ThumbnailMedia.MimeType AS ThumbnailMimeType,
        ThumbnailMedia.Hash AS ThumbnailHash
    
      FROM PlaylistItem
      INNER JOIN TagMap 
        ON PlaylistItem.PlaylistItemId = TagMap.PlaylistItemId
      INNER JOIN Tag 
        ON TagMap.TagId = Tag.TagId
      LEFT JOIN PlaylistItemLocationMap 
        ON PlaylistItem.PlaylistItemId = PlaylistItemLocationMap.PlaylistItemId
      LEFT JOIN Location 
        ON PlaylistItemLocationMap.LocationId = Location.LocationId
      LEFT JOIN PlaylistItemIndependentMediaMap 
        ON PlaylistItem.PlaylistItemId = PlaylistItemIndependentMediaMap.PlaylistItemId
      LEFT JOIN IndependentMedia 
        ON PlaylistItemIndependentMediaMap.IndependentMediaId = IndependentMedia.IndependentMediaId
    
      -- Jointure pour récupérer le thumbnail
      LEFT JOIN IndependentMedia AS ThumbnailMedia ON PlaylistItem.ThumbnailFilePath = ThumbnailMedia.FilePath
    
      WHERE Tag.TagId = ?
      ORDER BY TagMap.Position ASC;
    ''', [playlistId]);

    return result.map((map) => PlaylistItem.fromMap(map)).toList();
  }

  Future<void> reorderPlaylistItemInPlaylist(int playlistId, List<int> playlistItemIdsInNewOrder) async {
    await database.transaction((txn) async {
      // --- 1. Dégager toutes les positions pour éviter les conflits UNIQUE ---
      for (int i = 0; i < playlistItemIdsInNewOrder.length; i++) {
        final int noteId = playlistItemIdsInNewOrder[i];

        // Attribuer une position temporaire négative (ex: -1, -2, -3...)
        // Ce Position Id temporaire doit aussi être UNIQUE pour éviter une autre violation.
        final int tempPosition = -(i + 1);

        final Map<String, dynamic> tempValues = {
          'Position': tempPosition,
        };

        await txn.update(
          'TagMap',
          tempValues,
          where: 'TagId = ? AND PlaylistItemId = ?',
          whereArgs: [playlistId, noteId],
        );
      }

      // --- 2. Ranger toutes les positions à leur valeur finale correcte ---
      for (int i = 0; i < playlistItemIdsInNewOrder.length; i++) {
        final int noteId = playlistItemIdsInNewOrder[i];
        final int newPosition = i;

        final Map<String, dynamic> finalValues = {
          'Position': newPosition,
        };

        // Exécution de la mise à jour sur la table TagMap
        await txn.update(
          'TagMap',
          finalValues,
          where: 'TagId = ? AND PlaylistItemId = ?',
          whereArgs: [playlistId, noteId],
        );
      }
    });
  }

  Future<bool> _isIndependentMediaUsedElsewhere({
    required String filePath,
    required int excludedPlaylistItemId}) async {

    // Le média peut être soit le média principal, soit le thumbnail d'un autre item.
    final List<Map<String, Object?>> results = await database.rawQuery('''
      SELECT
        PlaylistItemId
      FROM
        PlaylistItem
      WHERE
        ThumbnailFilePath = ?
        AND PlaylistItemId != ?
  
      UNION ALL
  
      SELECT
        T1.PlaylistItemId
      FROM
        PlaylistItemIndependentMediaMap AS T1
      LEFT JOIN
        IndependentMedia AS T2
        ON T1.IndependentMediaId = T2.IndependentMediaId
      WHERE
        T2.FilePath = ?
        AND T1.PlaylistItemId != ?
  
      LIMIT 1;
    ''', [
      // Paramètres pour la première partie (Thumbnail)
      filePath,
      excludedPlaylistItemId,
      // Paramètres pour la deuxième partie (IndependentMedia)
      filePath,
      excludedPlaylistItemId
    ]);

    return results.isNotEmpty;
  }

  Future<void> deletePlaylistItem(PlaylistItem playlistItem) async {
    final id = playlistItem.playlistItemId;

    // 1. Supprimer les liaisons dans PlaylistItemIndependentMediaMap
    await database.delete(
      'PlaylistItemIndependentMediaMap',
      where: 'PlaylistItemId = ?',
      whereArgs: [id],
    );

    // 2. Gestion du média principal (IndependentMedia)
    if (playlistItem.independentMedia != null && !playlistItem.independentMedia!.isNull()) {
      final media = playlistItem.independentMedia!;

      // VÉRIFICATION : Est-ce que ce média est utilisé par un autre PlaylistItem ?
      final isUsedElsewhere = await _isIndependentMediaUsedElsewhere(
        filePath: media.filePath!,
        excludedPlaylistItemId: id, // id est non null ici
      );

      if (!isUsedElsewhere) {
        // S'il n'est utilisé nulle part ailleurs, on le supprime de la DB et du système de fichiers
        await database.delete(
          'IndependentMedia',
          where: 'Hash = ? AND FilePath = ?',
          whereArgs: [media.hash, media.filePath],
        );

        // Supprimer le fichier
        media.removeMediaFile();
      }
    }

    // 3. Supprimer les marqueurs (langue des signes) puis les liaisons dans PlaylistItemLocationMap
    await _deletePlaylistItemMarkers(id);
    await database.delete(
      'PlaylistItemLocationMap',
      where: 'PlaylistItemId = ?',
      whereArgs: [id],
    );

    // 4. Gestion de la vignette (thumbnail)
    if (playlistItem.thumbnail != null && !playlistItem.thumbnail!.isNull()) {
      final thumbnail = playlistItem.thumbnail!;

      // VÉRIFICATION : Est-ce que ce thumbnail est utilisé par un autre PlaylistItem ?
      final isUsedElsewhere = await _isIndependentMediaUsedElsewhere(
        filePath: thumbnail.filePath!,
        excludedPlaylistItemId: id, // id est non null ici
      );

      if (!isUsedElsewhere) {
        // S'il n'est utilisé nulle part ailleurs, on le supprime de la DB et du système de fichiers
        await database.delete(
          'IndependentMedia',
          where: 'Hash = ? AND FilePath = ?',
          whereArgs: [thumbnail.hash, thumbnail.filePath],
        );

        // Supprimer le fichier
        thumbnail.removeMediaFile();
      }
    }

    // 5. Supprimer les TagMap liés au PlaylistItem
    await database.delete(
      'TagMap',
      where: 'PlaylistItemId = ?',
      whereArgs: [id],
    );

    // 6. Enfin, supprimer le PlaylistItem
    await database.delete(
      'PlaylistItem',
      where: 'PlaylistItemId = ?',
      whereArgs: [id],
    );
  }

  Future<void> renamePlaylistItem(PlaylistItem item, String name) async {
    // Met à jour la base
    await database.update(
      'PlaylistItem',
      {'Label': name},
      where: 'PlaylistItemId = ?',
      whereArgs: [item.playlistItemId],
    );

    // Met à jour l'objet en mémoire
    item.label = name;
  }

  // Fonction helper pour éviter la répétition du fallback par défaut
  Future<img.Image> _loadDefaultThumbnail(Directory userDataDir) async {
    final defaultPath = '${userDataDir.path}/default_thumbnail.png';
    final defaultBytes = await File(defaultPath).readAsBytes();
    final img.Image? defaultImage = img.decodeImage(defaultBytes);
    if (defaultImage == null) throw Exception("Impossible de décoder l'image par défaut");
    return img.copyResize(defaultImage, width: 250, height: 250);
  }

  Future<Duration?> getMediaDuration(String mediaPath) async {
    Metadata? metadata = await MediaMetadata.read(mediaPath);
    if(metadata != null) {
      if(metadata.duration != null) {
        return metadata.duration!;
      }
    }
    return null;
  }

  Future<Uint8List?> getMediaThumbnail(String mediaPath) async {
    return null;
  }

  Future<IndependentMedia> insertThumbnailInPlaylist(String filePath) async {
    String mimeType = lookupMimeType(filePath) ?? 'image/jpeg';
    final Directory userDataDir = PathService().userDataDirectory;
    final Uuid uuid = Uuid();
    img.Image? thumbnail;

    final String nameWithoutExtension = path.basenameWithoutExtension(filePath);
    Uint8List? imageBytes;

    if (filePath.isNotEmpty) {
      if (filePath.startsWith('https')) {
        ensureNetworkAllowed(); // mode hors ligne : pas de téléchargement d'image
        final http.Response response = await http.get(Uri.parse(filePath));
        imageBytes = response.bodyBytes;
      } 
      else if (mimeType.startsWith('image/')) {
        imageBytes = await File(filePath).readAsBytes();
      }

      // --- CASE 1: IMAGE CLASSIQUE ---
      if (mimeType.startsWith('image/')) {
        final img.Image? originalImage = img.decodeImage(imageBytes!);
        if (originalImage == null) throw Exception("Impossible de décoder l'image source");
        thumbnail = resizeAndCropCenter(originalImage, 250);
      }
      else if (mimeType.startsWith('audio/') || mimeType.startsWith('video/')) {
        Metadata? metadata = await MediaMetadata.read(filePath, createThumbnail: true);
        if(metadata != null) {
          if(metadata.imageMetadata != null) {
            thumbnail = img.decodeImage(metadata.imageMetadata!.data!);
          }
        }
      }
    }

    thumbnail ??= await _loadDefaultThumbnail(userDataDir);

    // --- Sauvegarde du thumbnail final ---
    final String thumbnailName = uuid.v4();
    final String thumbnailPath = '${userDataDir.path}/$thumbnailName';
    final File thumbnailFile = File(thumbnailPath);

    await thumbnailFile.writeAsBytes(img.encodeJpg(thumbnail));
    final String hash = await sha256hashOfFile(thumbnailPath);

    await database.insert(
      'IndependentMedia',
      {
        'OriginalFilename': nameWithoutExtension,
        'FilePath': thumbnailName,
        'MimeType': 'image/jpeg',
        'Hash': hash,
      },
    );

    return IndependentMedia(
      originalFileName: nameWithoutExtension,
      filePath: thumbnailName,
      mimeType: 'image/jpeg',
      hash: hash,
    );
  }

  Future<int> insertIndependentMediaInPlaylist(Playlist playlist, String filepath) async {
    // 1. Convertir proprement l'URI ou la chaîne brute en chemin local Windows/OS
    final String cleanPath = filepath.startsWith('file://') 
        ? Uri.parse(filepath).toFilePath() 
        : filepath;

    // 2. Utiliser cleanPath pour toutes tes opérations sur le système de fichiers
    final String mimeType = lookupMimeType(cleanPath) ?? 'image/jpeg';
    final String fileExtension = cleanPath.split('.').last;

    final IndependentMedia thumbnail = await insertThumbnailInPlaylist(cleanPath);
    final File originalFile = File(cleanPath);
    final Directory userDataDir = PathService().userDataDirectory;

    final String independentMediaName = '${Uuid().v4()}.$fileExtension';
    final String independentMediaPath = path.join(userDataDir.path, independentMediaName);
    await originalFile.copy(independentMediaPath);

    final String hash = await sha256hashOfFile(independentMediaPath);

    final IndependentMedia independentMedia = IndependentMedia(
      originalFileName: originalFile.uri.pathSegments.last,
      filePath: independentMediaName,
      mimeType: mimeType,
      hash: hash,
    );

    // Durée par défaut (images = 4s)
    int durationTicks = 40000000;

    // --- Lecture de la durée réelle via FFprobeKit (Audio & Vidéo) ---
    if (mimeType.startsWith('audio/') || mimeType.startsWith('video/')) {
      final duration = await getMediaDuration(independentMediaPath);
      if (duration != null) {
        durationTicks = duration.inMicroseconds * 10; // 1 microseconde = 10 ticks
      }
    }

    final PlaylistItem playlistItem = PlaylistItem(
      playlistItemId: -1,
      endAction: EverarySettings().playlistEndAction,
      label: originalFile.uri.pathSegments.last,
      thumbnail: thumbnail,
      independentMedia: independentMedia,
      durationTicks: durationTicks,
    );

    return insertPlaylistItem(playlistItem, playlist: playlist);
  }

  Future<int> insertMediaItemInPlaylist(Playlist playlist, Media media) async {
    IndependentMedia thumbnail = await insertThumbnailInPlaylist(media.images?.squareImageUrl ?? media.images?.wideImageUrl ?? '');

    PlaylistItem playlistItem = PlaylistItem(
        playlistItemId: -1,
        label: media.title,
        thumbnail: thumbnail,
        majorMultimediaType: media is Video ? 2 : 0,
        baseDurationTicks: durationSecondsToTicks(media.duration),
        location: Location(
          keySymbol: media.keySymbol,
          track: media.track,
          mepsDocumentId: media.documentId,
          issueTagNumber: media.issueTagNumber,
          mepsLanguageId: 3,
          type: media is Audio ? 2 : 3,
        ),
        endAction: EverarySettings().playlistEndAction,
        independentMedia: null,
    );

    return insertPlaylistItem(playlistItem, playlist: playlist);
  }

  Future<int> insertPlaylistItem(PlaylistItem playlistItem, {required Playlist playlist, Database? db}) async {
    Database database = db ?? this.database;
    return await database.transaction<int>((txn) async {
      // 1️⃣ Insérer thumbnail(ou ignorer si existe) IndependentMedia
      if (playlistItem.thumbnail != null) {
        if(!playlistItem.thumbnail!.isNull()) {
          // Vérifier si le média existe déjà par hash ou FilePath
          final existingMedia = await txn.query(
            'IndependentMedia',
            where: 'Hash = ? AND FilePath = ?',
            whereArgs: [playlistItem.thumbnail!.hash, playlistItem.thumbnail!.filePath],
            limit: 1,
          );

          if (existingMedia.isNotEmpty) {
            existingMedia.first['IndependentMediaId'] as int;
          }
          else {
            await txn.insert(
              'IndependentMedia',
              {
                'OriginalFilename': playlistItem.thumbnail!.originalFileName,
                'FilePath': playlistItem.thumbnail!.filePath,
                'MimeType': playlistItem.thumbnail!.mimeType,
                'Hash': playlistItem.thumbnail!.hash,
              },
            );
          }
        }
      }

      // 2️⃣ Insérer PlaylistItem
      final playlistItemId = await txn.insert(
        'PlaylistItem',
        {
          'Label': (playlistItem.label?.isNotEmpty ?? false) ? playlistItem.label! : 'Média',
          'StartTrimOffsetTicks': playlistItem.startTrimOffsetTicks,
          'EndTrimOffsetTicks': playlistItem.endTrimOffsetTicks,
          'Accuracy': playlistItem.accuracy,
          'EndAction': playlistItem.endAction,
          'ThumbnailFilePath': playlistItem.thumbnail?.filePath,
        },
      );

      int? independentMediaId;
      if (playlistItem.independentMedia != null) {
        if(!playlistItem.independentMedia!.isNull()) {
          // Vérifier si le média existe déjà par hash ou FilePath
          final existingMedia = await txn.query(
            'IndependentMedia',
            where: 'Hash = ? AND FilePath = ?',
            whereArgs: [playlistItem.independentMedia!.hash, playlistItem.independentMedia!.filePath],
            limit: 1,
          );

          if (existingMedia.isNotEmpty) {
            independentMediaId = existingMedia.first['IndependentMediaId'] as int;
          }
          else {
            independentMediaId = await txn.insert(
              'IndependentMedia',
              {
                'OriginalFilename': playlistItem.independentMedia!.originalFileName,
                'FilePath': playlistItem.independentMedia!.filePath,
                'MimeType': playlistItem.independentMedia!.mimeType,
                'Hash': playlistItem.independentMedia!.hash,
              },
            );
          }
        }
      }

      // Récupérer la dernière position
      final maxPositionResult = await txn.query(
        'TagMap',
        where: 'TagId = ?',
        whereArgs: [playlist.id],
        orderBy: 'Position DESC',
        limit: 1,
      );

      // Vérifier si un résultat existe pour cette catégorie
      int newPosition = 0;  // Si aucune position n'existe, commencer à 0
      if (maxPositionResult.isNotEmpty) {
        // Convertir 'Position' en int avant d'incrémenter
        newPosition = (maxPositionResult.first['Position'] as int) + 1;
      }

      // 3️⃣ Insérer TagMap (position dans playlist)
      await txn.insert(
        'TagMap',
        {
          'PlaylistItemId': playlistItemId,
          'TagId': playlist.id,
          'Position': newPosition,
        },
      );

      // 4️⃣ Lier IndependentMedia (si inséré ou existant)
      if (independentMediaId != null) {
        await txn.insert(
          'PlaylistItemIndependentMediaMap',
          {
            'PlaylistItemId': playlistItemId,
            'IndependentMediaId': independentMediaId,
            'DurationTicks': playlistItem.durationTicks ?? 40000000,
          },
        );
      }

      // 5️⃣ Lier Location si présente
      if (playlistItem.location != null) {
        int? locationId = await insertLocation(null, null,
            playlistItem.location!.mepsDocumentId,
            playlistItem.location!.track,
            playlistItem.location!.issueTagNumber,
            playlistItem.location!.keySymbol,
            playlistItem.location!.mepsLanguageId,
            type: playlistItem.location!.type,
            transaction: txn
        );
        if (locationId != null && locationId != -1) {
          await txn.insert(
            'PlaylistItemLocationMap',
            {
              'PlaylistItemId': playlistItemId,
              'LocationId': locationId,
              'MajorMultimediaType': playlistItem.majorMultimediaType, // adapter si besoin
              'BaseDurationTicks': playlistItem.baseDurationTicks ?? 0,
            },
          );
        }
      }

      return playlistItemId;
    });
  }

  // ───────────── Langue des signes : vidéo (Location) + marqueurs ─────────────

    /// Ajoute une vidéo en langue des signes à une playlist.
  ///
  /// - la vidéo est enregistrée comme une publication : Location (+ PlaylistItemLocationMap) ;
  ///   chapitre de Bible : BookNumber + ChapterNumber, document : DocumentId + piste ;
  /// - StartTrimOffsetTicks / EndTrimOffsetTicks restent NULL : tout est dans PlaylistItemMarker ;
  /// - un marqueur (ou plusieurs) = une ligne PlaylistItemMarker, rattachée au paragraphe
  ///   (PlaylistItemMarkerParagraphMap) ou aux versets de la Bible (PlaylistItemMarkerBibleVerseMap) ;
  /// - vidéo complète : aucun marqueur.
  Future<int> insertSignLanguageItemInPlaylist(Playlist playlist, SignLanguagePlaylistSelection selection) async {
    final SignLanguageVideoInfo info = selection.info;
    final Document document = info.document;
    final bool isBible = document.isBibleChapter();

    final List<VideoMarker> markers = [for (final i in selection.markerIndexes) info.markers[i]];

    // Ordinaux de paragraphes des marqueurs : lus dans le jwpub (chargés une fois pour le document),
    // ou déjà présents quand les marqueurs viennent de l'API en ligne (loadAttachments ne fait alors rien)
    if (!isBible && markers.isNotEmpty) {
      await SignLanguageRepository.loadAttachments(info);
    }

    // Bible : numéros de versets des marqueurs → BibleVerseId (VerseId de PlaylistItemMarkerBibleVerseMap).
    // Calculé avant la transaction car asynchrone.
    final Map<int, List<int>> verseIdsByMarker = {};
    if (isBible) {
      for (final marker in markers) {
        final Set<int> ids = {};
        for (final verse in marker.verseNumbers) {
          final range = await SignLanguageRepository.bibleVerseRange(
            info.publication,
            document.bookNumber!,
            document.chapterNumberBible!,
            verse,
            verse,
          );
          if (range != null && range.start > 0) ids.add(range.start);
        }
        verseIdsByMarker[marker.id] = ids.toList();
      }
    }

    int ticks(Duration d) => d.inMicroseconds * 10; // 1 tick = 100 ns

    // Vignette ; une erreur (réseau, lecteur) n'empêche pas l'ajout
    //  - marqueur : capture de la vidéo au début du (premier) marqueur ;
    //  - sinon (ou si la capture échoue) : image de la vidéo, puis du document, puis de la publication.
    IndependentMedia? thumbnail;
    File? captureFile;
    try {
      String? imagePath;

      if (markers.isNotEmpty && selection.captureFrame != null) {
        final Uint8List? bytes = await selection.captureFrame!(markers.first.start);
        if (bytes != null && bytes.isNotEmpty) {
          captureFile = File('${Directory.systemTemp.path}/${const Uuid().v4()}.jpg');
          await captureFile.writeAsBytes(bytes);
          imagePath = captureFile.path;
        }
      }

      // Sinon : on essaie chaque image à tour de rôle (vidéo, document, publication) jusqu'à en obtenir une.
      // Un chemin de fichier absent (ou un dossier : getImagePath sans image) est ignoré, pas essayé.
      final video = selection.video;
      final List<String?> candidates = [
        imagePath,
        video.imagePath,
        video.images?.squareImageUrl,
        video.images?.squareFullSizeImageUrl,
        video.images?.wideImageUrl,
        document.getImagePath(),
        info.publication.imageSqr,
        info.publication.networkImageSqr,
      ];

      for (final candidate in candidates) {
        if (candidate == null || candidate.isEmpty) continue;
        final bool isUrl = candidate.startsWith('http');
        if (!isUrl && !File(candidate).existsSync()) continue;

        try {
          thumbnail = await insertThumbnailInPlaylist(candidate);
          break;
        }
        catch (e) {
          AppLogger.logger.w('Image de vignette inutilisable ($candidate) : $e');
        }
      }
    }
    catch (e) {
      AppLogger.logger.w('Vignette de la vidéo en langue des signes indisponible : $e');
    }
    finally {
      try {
        await captureFile?.delete();
      } catch (_) {}
    }

    // Clés de la vidéo (Multimedia de la publication)
    final Map<String, dynamic> mm = info.multimedia;
    int? asInt(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}');

    final String keySymbol = (mm['KeySymbol'] ?? info.publication.keySymbol).toString();
    final int issueTagNumber = asInt(mm['IssueTagNumber']) ?? info.publication.issueTagNumber;
    final int mepsLanguageId = asInt(mm['MepsLanguageIndex']) ?? info.publication.mepsLanguage.languageId;
    final int? track = asInt(mm['Track']);

    // Libellé et durée affichés dans la playlist
    final String label = markers.length == 1 && markers.first.label.trim().isNotEmpty ? markers.first.label.trim() : selection.title;
    final Duration shownDuration = markers.isEmpty
        ? (selection.video.duration > 0 ? Duration(seconds: selection.video.duration.round()) : info.totalDuration)
        : markers.fold<Duration>(Duration.zero, (sum, m) => sum + m.duration);

    return await database.transaction<int>((txn) async {
      // 1️⃣ Vignette
      if (thumbnail != null && !thumbnail.isNull()) {
        final existing = await txn.query(
          'IndependentMedia',
          where: 'Hash = ? AND FilePath = ?',
          whereArgs: [thumbnail.hash, thumbnail.filePath],
          limit: 1,
        );
        if (existing.isEmpty) {
          await txn.insert('IndependentMedia', {
            'OriginalFilename': thumbnail?.originalFileName,
            'FilePath': thumbnail?.filePath,
            'MimeType': thumbnail?.mimeType,
            'Hash': thumbnail?.hash,
          });
        }
      }

      // 2️⃣ PlaylistItem : pas de découpe (Start/EndTrimOffsetTicks NULL)
      final int playlistItemId = await txn.insert('PlaylistItem', {
        'Label': label.isNotEmpty ? label : 'Média',
        'StartTrimOffsetTicks': null,
        'EndTrimOffsetTicks': null,
        'Accuracy': 1,
        'EndAction': EverarySettings().playlistEndAction,
        'ThumbnailFilePath': thumbnail != null && !thumbnail.isNull() ? thumbnail.filePath : null,
      });

      // 3️⃣ Position dans la playlist
      final maxPosition = await txn.query('TagMap', where: 'TagId = ?', whereArgs: [playlist.id], orderBy: 'Position DESC', limit: 1);
      final int position = maxPosition.isEmpty ? 0 : (maxPosition.first['Position'] as int) + 1;
      await txn.insert('TagMap', {'PlaylistItemId': playlistItemId, 'TagId': playlist.id, 'Position': position});

      // 4️⃣ Location : la vidéo est enregistrée comme une publication
      final int? locationId = isBible
          ? await insertLocation(document.bookNumber, document.chapterNumberBible, null, null, issueTagNumber, keySymbol, mepsLanguageId, type: 0, transaction: txn)
          : await insertLocation(null, null, document.mepsDocumentId, track, issueTagNumber, keySymbol, mepsLanguageId, type: 0, transaction: txn);

      if (locationId != null && locationId != -1) {
        await txn.insert('PlaylistItemLocationMap', {
          'PlaylistItemId': playlistItemId,
          'LocationId': locationId,
          'MajorMultimediaType': 2,
          'BaseDurationTicks': ticks(shownDuration),
        });
      }

      // 5️⃣ Marqueurs
      final Set<int> usedStarts = {};
      for (final marker in markers) {
        final int start = ticks(marker.start);
        if (!usedStarts.add(start)) continue; // UNIQUE(PlaylistItemId, StartTimeTicks)

        final int markerId = await txn.insert('PlaylistItemMarker', {
          'PlaylistItemId': playlistItemId,
          'Label': marker.label.isNotEmpty ? marker.label : label,
          'StartTimeTicks': start,
          'DurationTicks': ticks(marker.duration),
          'EndTransitionDurationTicks': 0,
        });

        if (isBible) {
          for (final verseId in verseIdsByMarker[marker.id] ?? const <int>[]) {
            await txn.insert('PlaylistItemMarkerBibleVerseMap', {'PlaylistItemMarkerId': markerId, 'VerseId': verseId}, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
        else {
          for (final ordinal in marker.ordinals) {
            await txn.insert('PlaylistItemMarkerParagraphMap', {
              'PlaylistItemMarkerId': markerId,
              'MepsDocumentId': document.mepsDocumentId,
              'ParagraphIndex': ordinal,
              'MarkerIndexWithinParagraph': 0,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
      }

      return playlistItemId;
    });
  }

  /// Vidéo en langue des signes d'un élément de playlist : sa Location (clés de la vidéo) et ses marqueurs.
  /// null si l'élément n'est pas une vidéo de publication en langue des signes.
  Future<({Map<String, dynamic> location, List<Map<String, dynamic>> markers})?> getPlaylistItemSignLanguage(int playlistItemId) async {
    try {
      final rows = await database.rawQuery('''
        SELECT l.*
        FROM PlaylistItemLocationMap m
        INNER JOIN Location l ON l.LocationId = m.LocationId
        WHERE m.PlaylistItemId = ?
        LIMIT 1
      ''', [playlistItemId]);
      if (rows.isEmpty) return null;

      final location = Map<String, dynamic>.from(rows.first);
      final bool hasKey = (location['KeySymbol'] ?? '').toString().isNotEmpty;
      final bool isBible = location['BookNumber'] != null && location['ChapterNumber'] != null;
      final bool hasTrack = (location['Track'] ?? location['track']) != null;
      if ((location['Type'] ?? 0) != 0 || !hasKey || !(isBible || hasTrack)) return null;

      final markers = await database.rawQuery(
        'SELECT * FROM PlaylistItemMarker WHERE PlaylistItemId = ? ORDER BY StartTimeTicks',
        [playlistItemId],
      );

      return (location: location, markers: markers.map((m) => Map<String, dynamic>.from(m)).toList());
    }
    catch (e) {
      AppLogger.logger.w('Lecture de la vidéo en langue des signes de la playlist impossible : $e');
      return null;
    }
  }

  /// Supprime les marqueurs d'un élément de playlist (et leurs liens paragraphes / versets).
  Future<void> _deletePlaylistItemMarkers(int playlistItemId, {DatabaseExecutor? executor}) async {
    final DatabaseExecutor db = executor ?? database;
    const String ids = 'SELECT PlaylistItemMarkerId FROM PlaylistItemMarker WHERE PlaylistItemId = ?';
    await db.rawDelete('DELETE FROM PlaylistItemMarkerBibleVerseMap WHERE PlaylistItemMarkerId IN ($ids)', [playlistItemId]);
    await db.rawDelete('DELETE FROM PlaylistItemMarkerParagraphMap WHERE PlaylistItemMarkerId IN ($ids)', [playlistItemId]);
    await db.delete('PlaylistItemMarker', where: 'PlaylistItemId = ?', whereArgs: [playlistItemId]);
  }

  /// Copie les marqueurs d'un élément vers un autre (duplication).
  Future<void> _copyPlaylistItemMarkers(Transaction txn, int fromId, int toId) async {
    final markers = await txn.query('PlaylistItemMarker', where: 'PlaylistItemId = ?', whereArgs: [fromId]);
    for (final marker in markers) {
      final values = Map<String, Object?>.from(marker)
        ..remove('PlaylistItemMarkerId')
        ..['PlaylistItemId'] = toId;
      final int newMarkerId = await txn.insert('PlaylistItemMarker', values);
      final int oldMarkerId = marker['PlaylistItemMarkerId'] as int;

      await txn.rawInsert('INSERT INTO PlaylistItemMarkerBibleVerseMap (PlaylistItemMarkerId, VerseId) SELECT ?, VerseId FROM PlaylistItemMarkerBibleVerseMap WHERE PlaylistItemMarkerId = ?', [newMarkerId, oldMarkerId]);
      await txn.rawInsert('INSERT INTO PlaylistItemMarkerParagraphMap (PlaylistItemMarkerId, MepsDocumentId, ParagraphIndex, MarkerIndexWithinParagraph) SELECT ?, MepsDocumentId, ParagraphIndex, MarkerIndexWithinParagraph FROM PlaylistItemMarkerParagraphMap WHERE PlaylistItemMarkerId = ?', [newMarkerId, oldMarkerId]);
    }
  }

  Future<PlaylistItem> updateEndActionPlaylistItem(PlaylistItem playlistItem, int endAction) async {
    await database.update(
      'PlaylistItem',
      {'EndAction': endAction},
      where: 'PlaylistItemId = ?',
      whereArgs: [playlistItem.playlistItemId],
    );

    playlistItem.endAction = endAction;

    return playlistItem;
  }

  /// Duplique un élément de playlist (juste après l'original).
  /// Les médias/vignettes sont partagés (même FilePath), seule la ligne
  /// PlaylistItem et ses liaisons sont copiées. Retourne l'id du nouvel élément.
  Future<int?> duplicatePlaylistItem(PlaylistItem item) async {
    final int id = item.playlistItemId;

    return await database.transaction<int?>((txn) async {
      final tagRows = await txn.query(
        'TagMap',
        columns: ['TagId', 'Position'],
        where: 'PlaylistItemId = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (tagRows.isEmpty) return null;
      final int tagId = tagRows.first['TagId'] as int;
      final int position = tagRows.first['Position'] as int;

      final itemRows = await txn.query('PlaylistItem', where: 'PlaylistItemId = ?', whereArgs: [id], limit: 1);
      if (itemRows.isEmpty) return null;

      final Map<String, Object?> values = Map<String, Object?>.from(itemRows.first)..remove('PlaylistItemId');
      final int newId = await txn.insert('PlaylistItem', values);

      await txn.rawInsert('''
        INSERT INTO PlaylistItemIndependentMediaMap (PlaylistItemId, IndependentMediaId, DurationTicks)
        SELECT ?, IndependentMediaId, DurationTicks
        FROM PlaylistItemIndependentMediaMap WHERE PlaylistItemId = ?
      ''', [newId, id]);

      await txn.rawInsert('''
        INSERT INTO PlaylistItemLocationMap (PlaylistItemId, LocationId, MajorMultimediaType, BaseDurationTicks)
        SELECT ?, LocationId, MajorMultimediaType, BaseDurationTicks
        FROM PlaylistItemLocationMap WHERE PlaylistItemId = ?
      ''', [newId, id]);

      await _copyPlaylistItemMarkers(txn, id, newId);

      // Décale les éléments suivants (2 étapes à cause de UNIQUE(TagId, Position))
      const int offset = 1000000;
      await txn.rawUpdate(
        'UPDATE TagMap SET Position = Position + ? WHERE TagId = ? AND Position > ?',
        [offset, tagId, position],
      );
      await txn.rawUpdate(
        'UPDATE TagMap SET Position = Position - ? + 1 WHERE TagId = ? AND Position >= ?',
        [offset, tagId, offset],
      );

      await txn.insert('TagMap', {
        'PlaylistItemId': newId,
        'TagId': tagId,
        'Position': position + 1,
      });

      return newId;
    });
  }

  /// Enregistre les bornes de découpe (en ticks, 1 s = 10 000 000 ticks).
  /// `null` = pas de découpe de ce côté.
  Future<void> updatePlaylistItemTrim(PlaylistItem item, {int? startTicks, int? endTicks}) async {
    await database.update(
      'PlaylistItem',
      {'StartTrimOffsetTicks': startTicks, 'EndTrimOffsetTicks': endTicks},
      where: 'PlaylistItemId = ?',
      whereArgs: [item.playlistItemId],
    );

    item.startTrimOffsetTicks = startTicks;
    item.endTrimOffsetTicks = endTicks;
  }

  Future<void> reorderPlaylistPositions(Playlist playlist, List<PlaylistItem> orderedItems) async {
    // On applique le traitement dans une transaction sécurisée
    await database.transaction((txn) async {
      final batch = txn.batch();

      // 1. On nettoie proprement toutes les entrées existantes pour cette playlist spécifique
      batch.rawDelete('''
        DELETE FROM TagMap
        WHERE TagId = ?
      ''', [playlist.id]);

      // 2. On réinsère chaque élément un par un avec sa nouvelle position
      for (int i = 0; i < orderedItems.length; i++) {
        final item = orderedItems[i];
        final newPosition = i;

        batch.rawInsert('''
          INSERT INTO TagMap (TagId, PlaylistItemId, Position)
          VALUES (?, ?, ?)
        ''', [playlist.id, item.playlistItemId, newPosition]);
      }

      // On valide l'ensemble du batch dans la transaction
      await batch.commit(noResult: true);
    });

    // 3. Mise à jour des objets en mémoire uniquement si la BDD est validée
    for (int i = 0; i < orderedItems.length; i++) {
      orderedItems[i].position = i;
    }
  }

  Future<PlaylistItem> updateThumbnailPlaylistItem(PlaylistItem playlistItem, File thumbnailFile) async {
    await database.update(
      'PlaylistItem',
      {'ThumbnailFilePath': thumbnailFile.path},
      where: 'PlaylistItemId = ?',
      whereArgs: [playlistItem.playlistItemId],
    );

    playlistItem.thumbnail!.filePath = thumbnailFile.path;
    return playlistItem;
  }

  /// TOUTES LES FONCTIONALITÉS EN PLUS DE Everary DANS LE MEME USERDATA QUE JW LIBRARY
  Future<List<Congregation>> getCongregations() async {
    final List<Map<String, dynamic>> maps = await database.query('Congregation');
    return maps.map((map) => Congregation.fromMap(map)).toList();
  }

  Future<int> insertCongregation(Congregation congregation) async {
    return await database.insert(
      'Congregation',
      congregation.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateCongregation(String guid, Congregation congregation) async {
    return await database.update(
      'Congregation',
      congregation.toMap(),
      where: 'Guid = ?',
      whereArgs: [guid],
    );
  }

  Future<int> deleteCongregation(String guid) async {
    return await database.delete(
      'Congregation',
      where: 'Guid = ?',
      whereArgs: [guid],
    );
  }

  Future<Person?> addPerson({
    required String firstName,
    required String lastName,
    String? dateOfBirthDay,
    int? congregationId,
    String? address,
    String? phoneNumber,
    String? email,
    String? dateBaptism,
    String? comment,
    int me = 0,
  }) async {
    try {
      Map<String, dynamic> data = {
        'FirstName': firstName,
        'LastName': lastName,
        'DateOfBirthDay': dateOfBirthDay,
        'CongregationId': congregationId,
        'Address': address,
        'PhoneNumber': phoneNumber,
        'Email': email,
        'DateBaptism': dateBaptism,
        'Comment': comment,
        'Me': me,
      };

      final int personId = await database.insert('Person', data);

      return Person(
        personId: personId,
        firstName: firstName,
        lastName: lastName,
        dateOfBirthDay: dateOfBirthDay,
        congregationId: congregationId,
        address: address,
        phoneNumber: phoneNumber,
        email: email,
        dateBaptism: dateBaptism,
        comment: comment,
        me: me == 1,
      );
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'ajout de la personne', error: e);
      return null;
    }
  }

  /// OTHER FUNCTION

  Future<String> getLastModifiedDate() async {
    try {
      List<Map<String, dynamic>> result = await database.rawQuery(
        'SELECT LastModified FROM LastModified',
      );
      return result.first['LastModified'];
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération de la date de dernière modification', error: e);
    }
    return formattedTimestamp;
  }

  /// Cherche un nom de playlist unique en ajoutant un suffixe (2), (3), etc. si nécessaire.
  Future<String> _getUniquePlaylistName(String baseName) async {
    String uniqueName = baseName;
    int counter = 1;

    // Chercher les playlists existantes avec un nom similaire
    // On suppose que la base de données _database est initialisée et accessible ici.
    List<Map<String, Object?>> existingNames = await database.rawQuery('''
      SELECT Name 
      FROM Tag 
      WHERE Type = 2 AND Name LIKE ?
    ''', ['$baseName%']); // Commence par le nom de base

    // Stocker tous les noms exacts ou numérotés existants pour la vérification
    Set<String> takenNames = existingNames.map((row) => row['Name'] as String).toSet();

    // Boucle pour trouver un nom non utilisé (ex: "Ma Playlist", "Ma Playlist (2)", etc.)
    while (takenNames.contains(uniqueName)) {
      counter++;
      uniqueName = '$baseName ($counter)';
    }

    return uniqueName;
  }

  Future<Playlist?> importPlaylistFromFile(File file) async {
    Playlist? playlist;
    String? tempDbToCleanup;
    try {
      // 1) (Re)création du dossier user data
      final Directory userDataDir = PathService().userDataDirectory;
      if (!await userDataDir.exists()) {
        await userDataDir.create(recursive: true);
      }

      // 2) Dezipper l'archive (dans un isolate)
      final Directory tempDir = PathService().tempDirectory;
      // Nom unique : évite les conflits entre deux imports successifs
      final String tempDbPath = '${tempDir.path}/userData_${const Uuid().v4()}.db';
      tempDbToCleanup = tempDbPath;
      final bool hasDb = await runUnzipPlaylist(file.path, userDataDir.path, tempDbPath);
      final File? jwPlaylistDbFile = hasDb ? File(tempDbPath) : null;

      // 3) Si on a une base à importer : fusion "replace"
      if (jwPlaylistDbFile != null) {
        final Database jwPlaylistDb = await openReadOnlyDatabase(jwPlaylistDbFile.path);

        // Chercher la première playlist
        final List<Map<String, Object?>> firstPlaylistResult = await jwPlaylistDb.rawQuery('''
          SELECT TagId, Name 
          FROM Tag 
          ORDER BY TagId ASC 
          LIMIT 1
        ''');

        if (firstPlaylistResult.isEmpty) {
          await jwPlaylistDb.close();
          return playlist;
        }

        final int? playlistItemId = firstPlaylistResult.first['TagId'] as int?;
        final String? playlistName = firstPlaylistResult.first['Name'] as String?;

        if (playlistItemId == null || playlistName == null) {
          await jwPlaylistDb.close();
          return playlist;
        }

        final List<PlaylistItem> playlistItems = await getPlaylistItemByPlaylistId(playlistItemId, database: jwPlaylistDb);

        await jwPlaylistDb.close();

        try {
          // 🔹 1. Vérification et renommage de la playlist si nécessaire pour obtenir un nom unique
          final String finalPlaylistName = await _getUniquePlaylistName(playlistName);

          // 🔹 2. Insertion directe du Tag sans transaction avec le nom unique
          final int tagId = await database.rawInsert('''
            INSERT INTO Tag (Type, Name)
            VALUES (?, ?)
          ''', [2, finalPlaylistName]); // Utiliser le nom unique ici

          playlist = Playlist(
            id: tagId,
            type: 2,
            name: finalPlaylistName,
          );

          for (final PlaylistItem playlistItem in playlistItems) {
            await insertPlaylistItem(playlistItem, playlist: playlist);
          }
        }
        catch (e) {
          AppLogger.logger.e('Erreur lors de l\'importation de la playlist', error: e);

          if(GlobalKeyService.personalKey.currentState != null) {
            GlobalKeyService.personalKey.currentState!.refreshPlaylist();
          }
          rethrow;
        }

        // 4) Nettoyage du fichier temporaire
        try {
          if (await jwPlaylistDbFile.exists()) {
            await jwPlaylistDbFile.delete();
          }
        }
        catch (cleanupError) {
          AppLogger.logger.w('Erreur lors du nettoyage du fichier temporaire', error: cleanupError);

          if(GlobalKeyService.personalKey.currentState != null) {
            GlobalKeyService.personalKey.currentState!.refreshPlaylist();
          } 
        }

        if(GlobalKeyService.personalKey.currentState != null) {
          GlobalKeyService.personalKey.currentState!.refreshPlaylist();
        }
      }
    }
    catch (e, st) {
      AppLogger.logger.e('Erreur lors de l\'importation de la playlist', error: e, stackTrace: st);

      if(GlobalKeyService.personalKey.currentState != null) {
        GlobalKeyService.personalKey.currentState!.refreshPlaylist();
      } 
    }
    finally {
      // Nettoyage garanti du fichier temporaire (succès, erreur ou retour anticipé)
      if (tempDbToCleanup != null) {
        try {
          final File tmp = File(tempDbToCleanup);
          if (await tmp.exists()) await tmp.delete();
        } catch (_) {}
      }
    }

    return playlist;
  }

  Future<File?> exportPlaylistToFile(Playlist playlist, {List<PlaylistItem>? items}) async {
    // 1. Charger les éléments si non fournis
    items ??= await getPlaylistItemByPlaylistId(playlist.id);

    // 2. Créer un répertoire temporaire uniquement pour la DB SQLite
    final appTemp = PathService().tempDirectory;
    final tempDir = Directory(path.join(appTemp.path, 'playlist_export_temp'));

    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    await tempDir.create(recursive: true);

    final dbPath = path.join(tempDir.path, 'userData.db');
    final List<String> mediaPaths = [];
    Database? db;

    try {
      // 3. Créer la base de données d'export
      // Les listes de lecture sont ouvertes par JW Library : base à SA version
      db = await openDatabase(dbPath, version: kJwLibraryDbVersion, onCreate: (db, version) async {
        await createDbUserdata(db, isPlaylist: true);
      });

      // 4. Créer le Tag (Playlist) dans la DB d'export
      final int tagId = await db.rawInsert(
        'INSERT INTO Tag (Type, Name) VALUES (?, ?)',
        [2, playlist.name],
      );

      final Playlist newPlaylist = Playlist(
        id: tagId,
        type: 2,
        name: playlist.name,
      );

      // 5. Insérer les éléments et ajouter les fichiers à l'archive
      for (final PlaylistItem playlistItem in items) {
        await insertPlaylistItem(playlistItem, playlist: newPlaylist, db: db);

        // Les fichiers medias seront lus et zippes dans l'isolate
        final File? thumbFile = playlistItem.thumbnail?.getMediaFile();
        if (thumbFile != null) mediaPaths.add(thumbFile.path);

        final File? mediaFile = playlistItem.independentMedia?.getMediaFile();
        if (mediaFile != null) mediaPaths.add(mediaFile.path);
      }

      // --- FINALISATION DE LA DB ---
      // Il faut fermer la DB avant de calculer le hash et de la lire
      await db.close();
      db = null;

      final File userDataFile = File(dbPath);
      if (await userDataFile.exists()) {
        final String safeName = playlist.name.replaceAll(RegExp(r'[<>:"/\\|?*\s]'), '_');
        final String fileName = '$safeName.jwlplaylist';
        final String currentDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
        final String deviceName = await getDeviceName();
        final String formattedTimestamp = DateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'").format(DateTime.now().toUtc());
        const int schemaVersion = kJwLibraryDbVersion;

        final Map<String, dynamic> manifestData = {
          "name": fileName,
          "creationDate": currentDate,
          "version": 1,
          "type": 1,
          "userDataBackup": {
            "lastModifiedDate": formattedTimestamp,
            "deviceName": deviceName,
            "databaseName": "userData.db",
            "hash": "__HASH__", // remplace dans l'isolate
            "schemaVersion": schemaVersion,
          }
        };

        // Hash + compression + ecriture dans un isolate
        final File outputFile = File(path.join(appTemp.path, fileName));
        await runPlaylistZip(dbPath, mediaPaths, outputFile.path, jsonEncode(manifestData));

        return outputFile;
      } 
      else {
        AppLogger.logger.w('Le fichier userData.db n\'a pas été trouvé après exportation');
        throw Exception("Le fichier userData.db n'a pas été trouvé");
      }

    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'exportation', error: e);
      rethrow;
    } 
    finally {
      // Nettoyage : supprimer le dossier temporaire contenant la DB SQLite
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
      // Sécurité au cas où la DB n'a pas été fermée dans le try
      if (db != null && db.isOpen) {
        await db.close();
      }
    }
  }

  /// Remplace TOUTES les données utilisateur par celles du backup.
  ///
  /// Plus rapide et plus sûr qu'avant :
  ///  1. la décompression (partie lente) se fait dans un isolate, dans un dossier temporaire,
  ///     PENDANT que l'app continue de fonctionner sur l'ancienne base ;
  ///  2. le remplacement lui-même n'est qu'un renommage de dossier (quasi instantané) ;
  ///  3. si l'archive est invalide, rien n'est touché (avant, les données étaient supprimées d'abord).
  Future<bool> importBackup(File file) async {
    final Directory userDataDir = PathService().userDataDirectory;
    final Directory stagingDir = Directory('${userDataDir.path}_import_tmp');

    try {
      // 1. Décompression hors thread UI, vers un dossier temporaire
      final bool hasDb = await runUnzipBackupToStaging(file.path, stagingDir.path);
      if (!hasDb) {
        AppLogger.logger.e('Backup invalide : userData.db introuvable dans l\'archive');
        if (await stagingDir.exists()) await stagingDir.delete(recursive: true);
        return false;
      }

      // 2. Swap : fermeture de la base, suppression de l'ancien dossier, renommage du nouveau
      try {
        await database.close();
      }
      catch (e) {
        AppLogger.logger.e('Erreur lors de la fermeture de la base de données', error: e);
      }

      if (await userDataDir.exists()) {
        await userDataDir.delete(recursive: true);
      }
      await stagingDir.rename(userDataDir.path);
      if (kIsWeb) await fileToDatabase(getUserdataDatabasePath());

      AppLogger.logger.i('Fichier userData.db importé avec succès. Chemin : ${getUserdataDatabasePath()}');
      await _reload_db();
      UserdataDeltaService().scheduleMarkCurrentAsSynced(); // en arrière-plan : le dialogue se ferme tout de suite
      return true;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'importation du fichier userData.db', error: e);
      try {
        if (await stagingDir.exists()) await stagingDir.delete(recursive: true);
      } catch (_) {}
      return false;
    }
  }

  Future<File?> exportBackup({int levelCompression = DeflateLevel.defaultCompression, bool isJwLibrary = false, bool requestPermission = true}) async {
    // Vérifier que la base de données est ouverte
    if (!database.isOpen) {
      AppLogger.logger.w('La base de données n\'est pas ouverte. Impossible d\'exporter la sauvegarde.');
      return null;
    }

    // Demander la permission de stockage
    if (requestPermission && !kIsWeb) {
      PermissionStatus status = await Permission.manageExternalStorage.request();
      if (!status.isGranted) {
        AppLogger.logger.w('Permission de stockage non accordée. Impossible d\'exporter la sauvegarde.');
        return null;
      }
    }

    // Créer un répertoire temporaire pour la sauvegarde
    final appTemp = PathService().tempDirectory;
    final tempDir = Directory('${appTemp.path}/userdata_backup_temp');

    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    await tempDir.create(recursive: true);

    Directory userDataDir = PathService().userDataDirectory;

    try {
      String currentDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
      String deviceName = await getDeviceName();
      String fileName = 'UserdataBackup_${currentDate}_$deviceName.jwlibrary';

      String lastModifiedDate = await getLastModifiedDate();
      DateTime lastModifiedDateTime = DateTime.parse(lastModifiedDate);
      
      // Fichier DB original
      File userDataFile = File(path.join(userDataDir.path, 'userData.db'));
      if (kIsWeb) await databaseToFile(userDataFile.path);
      String dbPathToZip = userDataFile.path;

      // --- LOGIQUE DE MODIFICATION DES COULEURS ---
      if (isJwLibrary) {
        // 1. Créer une copie temporaire pour ne pas toucher à la DB ouverte
        String tempDbPath = path.join(tempDir.path, 'userData_mod.db');
        await userDataFile.copy(tempDbPath);

        // 2. Appliquer les modifications sur la copie
        await _modifyColorIndexesInTempDb(tempDbPath);
        if (kIsWeb) await databaseToFile(tempDbPath);

        dbPathToZip = tempDbPath;
      } else {
        // Mode normal : on zippe le fichier original directement
        dbPathToZip = userDataFile.path;
      }

      final int version = isJwLibrary ? kJwLibraryDbVersion : await database.getVersion();

      Map<String, dynamic> manifestData = {
        "name": fileName,
        "creationDate": currentDate,
        "version": 1,
        "type": 0,
        "userDataBackup": {
          "lastModifiedDate": lastModifiedDateTime.toLocal().toIso8601String(),
          "deviceName": deviceName,
          "databaseName": "userData.db",
          "hash": "__HASH__", // remplace dans l'isolate
          "schemaVersion": version,
        }
      };
      // Compression + hash + ecriture dans un isolate (l'UI reste fluide)
      final File outputFile = File(path.join(appTemp.path, fileName));
      await runBackupZip(BackupZipParams(
        userDataDirPath: userDataDir.path,
        dbFilePath: dbPathToZip,
        outputZipPath: outputFile.path,
        manifestJson: jsonEncode(manifestData),
        level: levelCompression,
      ));

      return outputFile;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'exportation de la sauvegarde', error: e);
      rethrow;
    }
    finally {
      // Nettoyage : supprimer le dossier temporaire
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  }

  /// Fonction isolée qui ouvre la DB temporaire et met à jour les ColorIndex
  Future<void> _modifyColorIndexesInTempDb(String tempDbPath) async {
    Database? tempDb;
    try {
      // Ouverture de la base temporaire en mode autonome
      tempDb = await openDatabase(tempDbPath);

      // JW Library n'ouvre que sa version de base ; les tables Everary restent, elles ne le gênent pas.
      await tempDb.setVersion(kJwLibraryDbVersion);

      // Mapping de tes couleurs { ancienne: nouvelle }
      final Map<int, int> colorMapping = {
        7: 4,
        8: 5,
        // Tu peux ajouter d'autres correspondances ici
      };


      // Construction de la requête CASE WHEN dynamiquement
      StringBuffer buffer = StringBuffer();
      buffer.write("UPDATE UserMark SET ColorIndex = CASE ColorIndex ");
      
      colorMapping.forEach((oldColor, newColor) {
        buffer.write("WHEN $oldColor THEN $newColor ");
      });
      
      // Si la couleur n'est pas dans le mapping, on garde la valeur actuelle
      buffer.write("ELSE ColorIndex END ");
      
      // Optionnel : on restreint la requête pour ne cibler que les lignes concernées
      String whereClause = colorMapping.keys.join(', ');
      buffer.write("WHERE ColorIndex IN ($whereClause);");

      // Exécution de la modification
      await tempDb.execute(buffer.toString());
      AppLogger.logger.i('ColorIndex mis à jour avec succès dans la base de sauvegarde.');

      // JW Library n'affiche que du texte simple : on retire le HTML des notes (titre et contenu)
      final notes = await tempDb.rawQuery('SELECT NoteId, Title, Content FROM Note');
      final batch = tempDb.batch();
      for (final note in notes) {
        final String? title = note['Title'] as String?;
        final String? content = note['Content'] as String?;
        final String? plainTitle = title == null ? null : htmlToPlainText(title);
        final String? plainContent = content == null ? null : htmlToPlainText(content);
        if (plainTitle != title || plainContent != content) {
          batch.update('Note', {'Title': plainTitle, 'Content': plainContent},
              where: 'NoteId = ?', whereArgs: [note['NoteId']]);
        }
      }
      await batch.commit(noResult: true);
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la modification des couleurs dans la DB temporaire', error: e);
      rethrow;
    } finally {
      // Toujours refermer la base de données temporaire !
      if (tempDb != null && tempDb.isOpen) {
        await tempDb.close();
      }
    }
  }

  Future<String> getDeviceName() async {
    try {
      DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        return '${androidInfo.manufacturer}_${androidInfo.model}'; // Nom du modèle de l'appareil Android
      }
      else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        return iosInfo.name;
      }
      else if (Platform.isWindows) {
        WindowsDeviceInfo windowsInfo = await deviceInfo.windowsInfo;
        return windowsInfo.computerName;
      }
      else if (Platform.isMacOS) {
        MacOsDeviceInfo macOsInfo = await deviceInfo.macOsInfo;
        return macOsInfo.computerName;
      }
      else if (Platform.isLinux) {
        LinuxDeviceInfo linuxInfo = await deviceInfo.linuxInfo;
        return linuxInfo.name;
      }
      else {
        return '';
      }
    }
    catch (e) {
      return '';
    }
  }

  Future<void> deleteBackup() async {
    await database.close();
    Directory userDataDir = PathService().userDataDirectory;
    if (await userDataDir.exists()) {
      await userDataDir.delete(recursive: true);
    }

    await CopyAssets.copyFileFromAssetsToDirectory(Assets.userDataDefaultThumbnail, '${userDataDir.path}/default_thumbnail.png');

    await _reload_db();
      UserdataDeltaService().scheduleMarkCurrentAsSynced(); // en arrière-plan : le dialogue se ferme tout de suite
  }

  Future<void> createDbUserdata(
    Database db, {
    bool isPlaylist = false,
    bool onlyCustomTables = false, // Si true, crée UNIQUEMENT tes 8 tables si elles manquent
  }) async {
    final String formattedTimestamp =
        '${DateTime.now().toIso8601String().substring(0, 19)}Z';

    return await db.transaction((txn) async {
      // --- Fonction utilitaire pour vérifier si une table existe déjà ---
      Future<bool> tableExists(String tableName) async {
        final res = await txn.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
          [tableName],
        );
        return res.isNotEmpty;
      }

      // --- Fonction utilitaire pour créer les triggers en toute sécurité ---
      Future<void> createTriggerIfNotExists(
          String triggerName, String sql) async {
        final res = await txn.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='trigger' AND name=?",
          [triggerName],
        );
        if (res.isEmpty) {
          await txn.execute(sql);
        }
      }

      // =========================================================================
      // 1. CRÉATION CONDITIONNELLE DES 8 NOUVELLES TABLES (Ordre respectant les FK)
      // =========================================================================

      // 1. Table Person
      if (!await tableExists("Person")) {
        await txn.execute("""
          CREATE TABLE "Person" (
            "PersonId"  INTEGER NOT NULL,
            "FirstName" TEXT NOT NULL,
            "LastName"  TEXT NOT NULL,
            "DateOfBirthDay"  TEXT,
            "CongregationId"  INTEGER,
            "Address" TEXT,
            "PhoneNumber" TEXT,
            "Email" TEXT,
            "DateBaptism" TEXT,
            "Comment" TEXT,
            "Me"  INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY("PersonId"),
            FOREIGN KEY("CongregationId") REFERENCES "Congregation"("CongregationId"),
            CHECK("Me" IN (0, 1))
          );
        """);
      }

      // 2. Table PersonStatus
      if (!await tableExists("PersonStatus")) {
        await txn.execute("""
          CREATE TABLE "PersonStatus" (
            "PersonStatusId"  INTEGER NOT NULL,
            "PersonId"  INTEGER NOT NULL,
            "StatusType"  INT NOT NULL,
            "StartDate" TEXT NOT NULL,
            "EndDate" TEXT,
            "GoalHours" REAL,
            PRIMARY KEY("PersonStatusId"),
            FOREIGN KEY("PersonId") REFERENCES "Person"("PersonId")
          );
        """);
      }

      // 3. Table PersonRole
      if (!await tableExists("PersonRole")) {
        await txn.execute("""
          CREATE TABLE "PersonRole" (
            "PersonRoleId"  INTEGER NOT NULL,
            "PersonId"  INTEGER NOT NULL,
            "RoleType"  INT NOT NULL,
            "StartDate" TEXT NOT NULL,
            "EndDate" TEXT,
            PRIMARY KEY("PersonRoleId"),
            FOREIGN KEY("PersonId") REFERENCES "Person"("PersonId")
          );
        """);
      }

      // 4. Table PersonContactLink
      if (!await tableExists("PersonContactLink")) {
        await txn.execute("""
          CREATE TABLE "PersonContactLink" (
            "PersonId" INTEGER PRIMARY KEY,
            "DeviceContactId" TEXT NOT NULL
          );
        """);
      }

      // 5. Table NewVisit
      if (!await tableExists("NewVisit")) {
        await txn.execute("""
          CREATE TABLE "NewVisit" (
            "NewVisitId"  INTEGER NOT NULL,
            "PersonId"  INTEGER NOT NULL,
            "ProclaimerId"  INTEGER NOT NULL,
            PRIMARY KEY("NewVisitId"),
            FOREIGN KEY("PersonId") REFERENCES "Person"("PersonId"),
            FOREIGN KEY("ProclaimerId") REFERENCES "Person"("PersonId")
          );
        """);
      }

      // 6. Table NewVisitMap
      if (!await tableExists("NewVisitMap")) {
        await txn.execute("""
          CREATE TABLE "NewVisitMap" (
            "NewVisitMapId" INTEGER NOT NULL,
            "NewVisitId"  INTEGER NOT NULL,
            "Date"  TEXT NOT NULL,
            "LocationId"  INTEGER NOT NULL,
            "BlockType" INTEGER NOT NULL,
            "BlockIdentifier" INTEGER,
            "AccompanyingPerson"  INTEGER,
            "Notes" TEXT,
            PRIMARY KEY("NewVisitMapId"),
            FOREIGN KEY("NewVisitId") REFERENCES "NewVisit"("NewVisitId"),
            FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId"),
            CHECK(("BlockType" = 0 AND "BlockIdentifier" IS NULL) OR (("BlockType" BETWEEN 1 AND 2) AND "BlockIdentifier" IS NOT NULL))
          );
        """);
      }

      // 7. Table BibleStudy
      if (!await tableExists("BibleStudy")) {
        await txn.execute("""
          CREATE TABLE "BibleStudy" (
            "BibleStudyId"  INTEGER NOT NULL,
            "StudentId" INTEGER NOT NULL,
            "TeacherId" INTEGER NOT NULL,
            "DurationTicks" INTEGER NOT NULL,
            "Date"  TEXT NOT NULL,
            PRIMARY KEY("BibleStudyId"),
            FOREIGN KEY("StudentId") REFERENCES "Person"("PersonId"),
            FOREIGN KEY("TeacherId") REFERENCES "Person"("PersonId")
          );
        """);
      }

      // 8. Table BibleStudyMap
      if (!await tableExists("BibleStudyMap")) {
        await txn.execute("""
          CREATE TABLE "BibleStudyMap" (
            "BibleStudyMapId" INTEGER NOT NULL,
            "BibleStudyId"  INTEGER NOT NULL,
            "LocationId"  INTEGER NOT NULL,
            "BlockType" INTEGER NOT NULL,
            "BlockIdentifier" INTEGER,
            "DurationTicks" INTEGER NOT NULL,
            "Date"  TEXT NOT NULL,
            "AccompanyingPerson"  INTEGER,
            "IsCompleted" INTEGER NOT NULL DEFAULT 0,
            "Notes" TEXT,
            PRIMARY KEY("BibleStudyMapId"),
            FOREIGN KEY("BibleStudyId") REFERENCES "BibleStudy"("BibleStudyId"),
            FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId"),
            FOREIGN KEY("AccompanyingPerson") REFERENCES "Person"("PersonId"),
            CHECK(("BlockType" = 0 AND "BlockIdentifier" IS NULL) OR (("BlockType" BETWEEN 1 AND 2) AND "BlockIdentifier" IS NOT NULL))
          );
        """);
      }

      if (!await tableExists("Congregation")) {
        await txn.execute("""
          CREATE TABLE IF NOT EXISTS "Congregation" (
            "CongregationId"  INTEGER NOT NULL,
            "Guid"  TEXT NOT NULL,
            "Name"  TEXT NOT NULL,
            "FormattedName" TEXT,
            "Address" TEXT,
            "LanguageCode"  TEXT NOT NULL,
            "Latitude"  REAL NOT NULL,
            "Longitude" REAL NOT NULL,
            "WeekendWeekday"  INTEGER,
            "WeekendTime" TEXT,
            "MidweekWeekday"  INTEGER,
            "MidweekTime" TEXT,
            PRIMARY KEY("CongregationId")
          );
        """);
      }

      if (!await tableExists("MinistryTimeEntry")) {
        await txn.execute("""
          CREATE TABLE "MinistryTimeEntry" (
            "MinistryTimeEntryId" INTEGER NOT NULL,
            "PersonId"            INTEGER NOT NULL,
            "Date"                TEXT NOT NULL,
            "DurationTicks"       INTEGER NOT NULL DEFAULT 0,
            "CreditTicks"         INTEGER NOT NULL DEFAULT 0,
            "Notes"               TEXT,
            PRIMARY KEY("MinistryTimeEntryId" AUTOINCREMENT),
            FOREIGN KEY("PersonId") REFERENCES "Person"("PersonId")
          );
        """);
      }

      if (!await tableExists("MinistryTimeEntryPerson")) {
        await txn.execute("""
          CREATE TABLE "MinistryTimeEntryPerson" (
            "MinistryTimeEntryId" INTEGER NOT NULL,
            "PersonId"            INTEGER NOT NULL,
            PRIMARY KEY("MinistryTimeEntryId", "PersonId"),
            FOREIGN KEY("MinistryTimeEntryId") REFERENCES "MinistryTimeEntry"("MinistryTimeEntryId") ON DELETE CASCADE,
            FOREIGN KEY("PersonId") REFERENCES "Person"("PersonId") ON DELETE CASCADE
          );
        """);
      }

      if (!await tableExists("MinistryTimeEntryBibleStudent")) {
        await txn.execute("""
          CREATE TABLE "MinistryTimeEntryBibleStudent" (
            "MinistryTimeEntryId" INTEGER NOT NULL,
            "PersonId"            INTEGER NOT NULL,
            PRIMARY KEY("MinistryTimeEntryId", "PersonId"),
            FOREIGN KEY("MinistryTimeEntryId") REFERENCES "MinistryTimeEntry"("MinistryTimeEntryId") ON DELETE CASCADE,
            FOREIGN KEY("PersonId") REFERENCES "Person"("PersonId") ON DELETE CASCADE
          );
        """);
      }

      // --- TRIGGERS DES 8 TABLES ---
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_BibleStudy", """ CREATE TRIGGER TR_Update_LastModified_Insert_BibleStudy INSERT ON BibleStudy BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_BibleStudy", """ CREATE TRIGGER TR_Update_LastModified_Update_BibleStudy UPDATE ON BibleStudy BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_BibleStudy", """ CREATE TRIGGER TR_Update_LastModified_Delete_BibleStudy DELETE ON BibleStudy BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_BibleStudyMap", """ CREATE TRIGGER TR_Update_LastModified_Insert_BibleStudyMap INSERT ON BibleStudyMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_BibleStudyMap", """ CREATE TRIGGER TR_Update_LastModified_Update_BibleStudyMap UPDATE ON BibleStudyMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_BibleStudyMap", """ CREATE TRIGGER TR_Update_LastModified_Delete_BibleStudyMap DELETE ON BibleStudyMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_NewVisit", """ CREATE TRIGGER TR_Update_LastModified_Insert_NewVisit INSERT ON NewVisit BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_NewVisit", """ CREATE TRIGGER TR_Update_LastModified_Update_NewVisit UPDATE ON NewVisit BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_NewVisit", """ CREATE TRIGGER TR_Update_LastModified_Delete_NewVisit DELETE ON NewVisit BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_NewVisitMap", """ CREATE TRIGGER TR_Update_LastModified_Insert_NewVisitMap INSERT ON NewVisitMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_NewVisitMap", """ CREATE TRIGGER TR_Update_LastModified_Update_NewVisitMap UPDATE ON NewVisitMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_NewVisitMap", """ CREATE TRIGGER TR_Update_LastModified_Delete_NewVisitMap DELETE ON NewVisitMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_Person", """ CREATE TRIGGER TR_Update_LastModified_Insert_Person INSERT ON Person BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_Person", """ CREATE TRIGGER TR_Update_LastModified_Update_Person UPDATE ON Person BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_Person", """ CREATE TRIGGER TR_Update_LastModified_Delete_Person DELETE ON Person BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_PersonRole", """ CREATE TRIGGER TR_Update_LastModified_Insert_PersonRole INSERT ON PersonRole BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_PersonRole", """ CREATE TRIGGER TR_Update_LastModified_Update_PersonRole UPDATE ON PersonRole BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_PersonRole", """ CREATE TRIGGER TR_Update_LastModified_Delete_PersonRole DELETE ON PersonRole BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_PersonStatus", """ CREATE TRIGGER TR_Update_LastModified_Insert_PersonStatus INSERT ON PersonStatus BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_PersonStatus", """ CREATE TRIGGER TR_Update_LastModified_Update_PersonStatus UPDATE ON PersonStatus BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_PersonStatus", """ CREATE TRIGGER TR_Update_LastModified_Delete_PersonStatus DELETE ON PersonStatus BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await txn.execute("""CREATE INDEX IF NOT EXISTS "IX_MinistryTimeEntry_PersonId_Date" ON "MinistryTimeEntry" ("PersonId", "Date"); """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_MinistryTimeEntry", """ CREATE TRIGGER TR_Update_LastModified_Insert_MinistryTimeEntry INSERT ON MinistryTimeEntry BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_MinistryTimeEntry", """ CREATE TRIGGER TR_Update_LastModified_Update_MinistryTimeEntry UPDATE ON MinistryTimeEntry BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_MinistryTimeEntry", """ CREATE TRIGGER TR_Update_LastModified_Delete_MinistryTimeEntry DELETE ON MinistryTimeEntry BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await txn.execute("""CREATE INDEX IF NOT EXISTS "IX_MinistryTimeEntryBibleStudent_PersonId" ON "MinistryTimeEntryBibleStudent" ("PersonId"); """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_MinistryTimeEntryBibleStudent", """ CREATE TRIGGER TR_Update_LastModified_Insert_MinistryTimeEntryBibleStudent INSERT ON MinistryTimeEntryBibleStudent BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_MinistryTimeEntryBibleStudent", """ CREATE TRIGGER TR_Update_LastModified_Update_MinistryTimeEntryBibleStudent UPDATE ON MinistryTimeEntryBibleStudent BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_MinistryTimeEntryBibleStudent", """ CREATE TRIGGER TR_Update_LastModified_Delete_MinistryTimeEntryBibleStudent DELETE ON MinistryTimeEntryBibleStudent BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      
      // =========================================================================
      // Si on veut SEULEMENT créer les nouvelles tables, on s'arrête ici !
      if (onlyCustomTables) {
        return;
      }

      // =========================================================================
      // 2. TABLES STANDARDS JW LIBRARY (exécuté seulement si onlyCustomTables = false)
      // =========================================================================

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "BlockRange" (
          "BlockRangeId"  INTEGER NOT NULL,
          "BlockType" INTEGER NOT NULL,
          "Identifier"  INTEGER NOT NULL,
          "StartToken"  INTEGER,
          "EndToken"  INTEGER,
          "UserMarkId"  INTEGER NOT NULL,
          PRIMARY KEY("BlockRangeId"),
          FOREIGN KEY("UserMarkId") REFERENCES "UserMark"("UserMarkId"),
          CHECK("BlockType" BETWEEN 1 AND 2)
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "Bookmark" (
          "BookmarkId"  INTEGER NOT NULL,
          "LocationId"  INTEGER NOT NULL,
          "PublicationLocationId" INTEGER NOT NULL,
          "Slot"  INTEGER NOT NULL,
          "Title" TEXT NOT NULL,
          "Snippet" TEXT,
          "BlockType" INTEGER NOT NULL DEFAULT 0,
          "BlockIdentifier" INTEGER,
          PRIMARY KEY("BookmarkId"),
          CONSTRAINT "PublicationLocationId_Slot" UNIQUE("PublicationLocationId","Slot"),
          FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId"),
          FOREIGN KEY("PublicationLocationId") REFERENCES "Location"("LocationId"),
          CHECK(("BlockType" = 0 AND "BlockIdentifier" IS NULL) OR (("BlockType" BETWEEN 1 AND 2) AND "BlockIdentifier" IS NOT NULL))
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "IndependentMedia" (
          "IndependentMediaId"  INTEGER NOT NULL,
          "OriginalFilename"  TEXT NOT NULL,
          "FilePath"  TEXT NOT NULL UNIQUE,
          "MimeType"  TEXT NOT NULL,
          "Hash"  TEXT NOT NULL,
          PRIMARY KEY("IndependentMediaId"),
          CHECK(length("OriginalFilename") > 0),
          CHECK(length("FilePath") > 0),
          CHECK(length("MimeType") > 0),
          CHECK(length("Hash") > 0)
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "InputField" (
          "LocationId"  INTEGER NOT NULL,
          "TextTag" TEXT NOT NULL,
          "Value" TEXT NOT NULL,
          CONSTRAINT "LocationId_TextTag" PRIMARY KEY("LocationId","TextTag"),
          FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId")
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "LastModified" (
          "LastModified"  TEXT NOT NULL
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "Location" (
          "LocationId"  INTEGER NOT NULL,
          "BookNumber"  INTEGER,
          "ChapterNumber" INTEGER,
          "DocumentId"  INTEGER,
          "Track" INTEGER,
          "IssueTagNumber"  INTEGER NOT NULL DEFAULT 0,
          "KeySymbol" TEXT,
          "MepsLanguage"  INTEGER,
          "Type"  INTEGER NOT NULL,
          "Title" TEXT,
          "Specialty" TEXT,
          "Edition" TEXT,
          UNIQUE("BookNumber","ChapterNumber","KeySymbol","MepsLanguage","Type"),
          UNIQUE("KeySymbol","IssueTagNumber","MepsLanguage","DocumentId","Track","Type"),
          PRIMARY KEY("LocationId"),
          CHECK(("Type" = 0 AND (("DocumentId" IS NOT NULL AND "DocumentId" != 0) OR ("Track" IS NOT NULL AND (("KeySymbol" IS NOT NULL AND (length("KeySymbol") > 0)) OR ("DocumentId" IS NOT NULL AND "DocumentId" != 0))) OR ("BookNumber" IS NOT NULL AND "BookNumber" != 0 AND "KeySymbol" IS NOT NULL AND (length("KeySymbol") > 0) AND ("ChapterNumber" IS NULL OR "ChapterNumber" = 0)) OR ("ChapterNumber" IS NOT NULL AND "ChapterNumber" != 0 AND "BookNumber" IS NOT NULL AND "BookNumber" != 0 AND "KeySymbol" IS NOT NULL AND (length("KeySymbol") > 0)))) OR "Type" != 0),
          CHECK(("Type" = 1 AND ("BookNumber" IS NULL OR "BookNumber" = 0) AND ("ChapterNumber" IS NULL OR "ChapterNumber" = 0) AND ("DocumentId" IS NULL OR "DocumentId" = 0) AND "KeySymbol" IS NOT NULL AND (length("KeySymbol") > 0) AND "Track" IS NULL) OR "Type" != 1),
          CHECK(("Type" IN (2, 3) AND ("BookNumber" IS NULL OR "BookNumber" = 0) AND ("ChapterNumber" IS NULL OR "ChapterNumber" = 0)) OR "Type" NOT IN (2, 3))
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "Note" (
          "NoteId"  INTEGER NOT NULL,
          "Guid"  TEXT NOT NULL UNIQUE,
          "UserMarkId"  INTEGER,
          "LocationId"  INTEGER,
          "Title" TEXT,
          "Content" TEXT,
          "LastModified"  TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
          "Created" TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now')),
          "BlockType" INTEGER NOT NULL DEFAULT 0,
          "BlockIdentifier" INTEGER,
          PRIMARY KEY("NoteId"),
          FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId"),
          FOREIGN KEY("UserMarkId") REFERENCES "UserMark"("UserMarkId"),
          CHECK(("BlockType" = 0 AND "BlockIdentifier" IS NULL) OR (("BlockType" BETWEEN 1 AND 2) AND "BlockIdentifier" IS NOT NULL))
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "PlaylistItemAccuracy" (
          "PlaylistItemAccuracyId"  INTEGER NOT NULL,
          "Description" TEXT NOT NULL UNIQUE,
          PRIMARY KEY("PlaylistItemAccuracyId")
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "PlaylistItem" (
          "PlaylistItemId"  INTEGER NOT NULL,
          "Label" TEXT NOT NULL,
          "StartTrimOffsetTicks"  INTEGER,
          "EndTrimOffsetTicks"  INTEGER,
          "Accuracy"  INTEGER NOT NULL,
          "EndAction" INTEGER NOT NULL,
          "ThumbnailFilePath" TEXT,
          PRIMARY KEY("PlaylistItemId"),
          FOREIGN KEY("Accuracy") REFERENCES "PlaylistItemAccuracy"("PlaylistItemAccuracyId"),
          FOREIGN KEY("ThumbnailFilePath") REFERENCES "IndependentMedia"("FilePath"),
          CHECK(length("Label") > 0),
          CHECK("EndAction" IN (0, 1, 2, 3))
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "PlaylistItemIndependentMediaMap" (
          "PlaylistItemId"  INTEGER NOT NULL,
          "IndependentMediaId"  INTEGER NOT NULL,
          "DurationTicks" INTEGER NOT NULL,
          PRIMARY KEY("PlaylistItemId","IndependentMediaId"),
          FOREIGN KEY("IndependentMediaId") REFERENCES "IndependentMedia"("IndependentMediaId"),
          FOREIGN KEY("PlaylistItemId") REFERENCES "PlaylistItem"("PlaylistItemId")
        ) WITHOUT ROWID;
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "PlaylistItemLocationMap" (
          "PlaylistItemId"  INTEGER NOT NULL,
          "LocationId"  INTEGER NOT NULL,
          "MajorMultimediaType" INTEGER NOT NULL,
          "BaseDurationTicks" INTEGER,
          PRIMARY KEY("PlaylistItemId","LocationId"),
          FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId"),
          FOREIGN KEY("PlaylistItemId") REFERENCES "PlaylistItem"("PlaylistItemId")
        ) WITHOUT ROWID;
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "PlaylistItemMarker" (
          "PlaylistItemMarkerId"  INTEGER NOT NULL,
          "PlaylistItemId"  INTEGER NOT NULL,
          "Label" TEXT NOT NULL,
          "StartTimeTicks"  INTEGER NOT NULL,
          "DurationTicks" INTEGER NOT NULL,
          "EndTransitionDurationTicks"  INTEGER NOT NULL,
          UNIQUE("PlaylistItemId","StartTimeTicks"),
          PRIMARY KEY("PlaylistItemMarkerId"),
          FOREIGN KEY("PlaylistItemId") REFERENCES "PlaylistItem"("PlaylistItemId")
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "PlaylistItemMarkerBibleVerseMap" (
          "PlaylistItemMarkerId"  INTEGER NOT NULL,
          "VerseId" INTEGER NOT NULL,
          PRIMARY KEY("PlaylistItemMarkerId","VerseId"),
          FOREIGN KEY("PlaylistItemMarkerId") REFERENCES "PlaylistItemMarker"("PlaylistItemMarkerId")
        ) WITHOUT ROWID;
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "PlaylistItemMarkerParagraphMap" (
          "PlaylistItemMarkerId"  INTEGER NOT NULL,
          "MepsDocumentId"  INTEGER NOT NULL,
          "ParagraphIndex"  INTEGER NOT NULL,
          "MarkerIndexWithinParagraph"  INTEGER NOT NULL,
          PRIMARY KEY("PlaylistItemMarkerId","MepsDocumentId","ParagraphIndex","MarkerIndexWithinParagraph"),
          FOREIGN KEY("PlaylistItemMarkerId") REFERENCES "PlaylistItemMarker"("PlaylistItemMarkerId")
        ) WITHOUT ROWID;
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "Tag" (
          "TagId" INTEGER NOT NULL,
          "Type"  INTEGER NOT NULL,
          "Name"  TEXT NOT NULL,
          PRIMARY KEY("TagId"),
          UNIQUE("Type","Name"),
          CHECK(length("Name") > 0),
          CHECK("Type" IN (0, 1, 2))
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "TagMap" (
          "TagMapId"  INTEGER NOT NULL,
          "PlaylistItemId"  INTEGER,
          "LocationId"  INTEGER,
          "NoteId"  INTEGER,
          "TagId" INTEGER NOT NULL,
          "Position"  INTEGER NOT NULL,
          CONSTRAINT "TagId_LocationId" UNIQUE("TagId","LocationId"),
          CONSTRAINT "TagId_NoteId" UNIQUE("TagId","NoteId"),
          CONSTRAINT "TagId_PlaylistItemId" UNIQUE("TagId","PlaylistItemId"),
          CONSTRAINT "TagId_Position" UNIQUE("TagId","Position"),
          PRIMARY KEY("TagMapId"),
          FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId"),
          FOREIGN KEY("NoteId") REFERENCES "Note"("NoteId"),
          FOREIGN KEY("PlaylistItemId") REFERENCES "PlaylistItem"("PlaylistItemId"),
          FOREIGN KEY("TagId") REFERENCES "Tag"("TagId"),
          CHECK(("NoteId" IS NULL AND "LocationId" IS NULL AND "PlaylistItemId" IS NOT NULL) OR ("LocationId" IS NULL AND "PlaylistItemId" IS NULL AND "NoteId" IS NOT NULL) OR ("PlaylistItemId" IS NULL AND "NoteId" IS NULL AND "LocationId" IS NOT NULL))
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "UserMark" (
          "UserMarkId"  INTEGER NOT NULL,
          "ColorIndex"  INTEGER NOT NULL,
          "LocationId"  INTEGER NOT NULL,
          "StyleIndex"  INTEGER NOT NULL,
          "UserMarkGuid"  TEXT NOT NULL UNIQUE,
          "Version" INTEGER NOT NULL,
          PRIMARY KEY("UserMarkId"),
          FOREIGN KEY("LocationId") REFERENCES "Location"("LocationId")
        );
      """);

      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "android_metadata" (
          "locale"  TEXT
        );
      """);

      // Données initiales
      final List<Map<String, dynamic>> lastModCount =
          await txn.rawQuery("SELECT COUNT(*) as count FROM LastModified");
      if ((lastModCount.first['count'] as int) == 0) {
        await txn.execute("""
          INSERT INTO "LastModified" ("LastModified") VALUES (?);
        """, [formattedTimestamp]);
      }

      final List<Map<String, dynamic>> accuracyCount =
          await txn.rawQuery("SELECT COUNT(*) as count FROM PlaylistItemAccuracy");
      if ((accuracyCount.first['count'] as int) == 0) {
        await txn.execute("""
          INSERT INTO "PlaylistItemAccuracy" ("PlaylistItemAccuracyId", "Description") VALUES (1, 'Accurate'), (2, 'NeedsUserVerification');
        """);
      }

      if (!isPlaylist) {
        final List<Map<String, dynamic>> tagCount =
            await txn.rawQuery("SELECT COUNT(*) as count FROM Tag");
        if ((tagCount.first['count'] as int) == 0) {
          await txn.execute("""
            INSERT INTO "Tag" ("TagId", "Type", "Name") VALUES (1, 0, 'Favorite');
          """);
        }

        final locale = getSafeLocale();

        await txn.execute("""
          UPDATE "android_metadata" SET "locale" = '$locale';
        """);
      }

      // Index
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_BlockRange_UserMarkId" ON "BlockRange" ("UserMarkId"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_Location_KeySymbol_MepsLanguage_BookNumber_ChapterNumber" ON "Location" ("KeySymbol", "MepsLanguage", "BookNumber", "ChapterNumber"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_Location_MepsLanguage_DocumentId" ON "Location" ("MepsLanguage", "DocumentId"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_Note_LastModified_LocationId" ON "Note" ("LastModified", "LocationId"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_Note_LocationId_BlockIdentifier" ON "Note" ("LocationId", "BlockIdentifier"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_PlaylistItemIndependentMediaMap_IndependentMediaId" ON "PlaylistItemIndependentMediaMap" ("IndependentMediaId"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_PlaylistItemLocationMap_LocationId" ON "PlaylistItemLocationMap" ("LocationId"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_PlaylistItem_ThumbnailFilePath" ON "PlaylistItem" ("ThumbnailFilePath"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_TagMap_LocationId_TagId_Position" ON "TagMap" ("LocationId", "TagId", "Position"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_TagMap_NoteId_TagId_Position" ON "TagMap" ("NoteId", "TagId", "Position"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_TagMap_PlaylistItemId_TagId_Position" ON "TagMap" ("PlaylistItemId", "TagId", "Position"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_TagMap_TagId" ON "TagMap" ("TagId"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_Tag_Name_Type_TagId" ON "Tag" ("Name", "Type", "TagId"); """);
      await txn.execute(""" CREATE INDEX IF NOT EXISTS "IX_UserMark_LocationId" ON "UserMark" ("LocationId"); """);
      await txn.execute(""" CREATE UNIQUE INDEX IF NOT EXISTS "IX_Location_Media" ON "Location" ("KeySymbol", "IssueTagNumber", "MepsLanguage", "DocumentId", "Track", "Type", COALESCE("Specialty", ''),  COALESCE("Edition", '')); """);

      // Triggers JW Library
      await createTriggerIfNotExists("TR_Raise_Error_Before_Delete_LastModified", """ CREATE TRIGGER TR_Raise_Error_Before_Delete_LastModified BEFORE DELETE ON LastModified BEGIN SELECT RAISE (FAIL, 'DELETE FROM LastModified not allowed'); END; """);
      await createTriggerIfNotExists("TR_Raise_Error_Before_Insert_LastModified", """ CREATE TRIGGER TR_Raise_Error_Before_Insert_LastModified BEFORE INSERT ON LastModified BEGIN SELECT RAISE (FAIL, 'INSERT INTO LastModified not allowed'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Delete_BlockRange", """ CREATE TRIGGER TR_Update_LastModified_Delete_BlockRange DELETE ON BlockRange BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_Bookmark", """ CREATE TRIGGER TR_Update_LastModified_Delete_Bookmark DELETE ON Bookmark BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_IndependentMedia", """ CREATE TRIGGER TR_Update_LastModified_Delete_IndependentMedia DELETE ON IndependentMedia BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_InputField", """ CREATE TRIGGER TR_Update_LastModified_Delete_InputField DELETE ON InputField BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_Note", """ CREATE TRIGGER TR_Update_LastModified_Delete_Note DELETE ON Note BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_PlaylistItem", """ CREATE TRIGGER TR_Update_LastModified_Delete_PlaylistItem DELETE ON PlaylistItem BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_Tag", """ CREATE TRIGGER TR_Update_LastModified_Delete_Tag DELETE ON Tag BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_TagMap", """ CREATE TRIGGER TR_Update_LastModified_Delete_TagMap DELETE ON TagMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Delete_UserMark", """ CREATE TRIGGER TR_Update_LastModified_Delete_UserMark DELETE ON UserMark BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Insert_BlockRange", """ CREATE TRIGGER TR_Update_LastModified_Insert_BlockRange INSERT ON BlockRange BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_Bookmark", """ CREATE TRIGGER TR_Update_LastModified_Insert_Bookmark INSERT ON Bookmark BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_IndependentMedia", """ CREATE TRIGGER TR_Update_LastModified_Insert_IndependentMedia INSERT ON IndependentMedia BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_InputField", """ CREATE TRIGGER TR_Update_LastModified_Insert_InputField INSERT ON InputField BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_Note", """ CREATE TRIGGER TR_Update_LastModified_Insert_Note INSERT ON Note BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_PlaylistItem", """ CREATE TRIGGER TR_Update_LastModified_Insert_PlaylistItem INSERT ON PlaylistItem BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_Tag", """ CREATE TRIGGER TR_Update_LastModified_Insert_Tag INSERT ON Tag BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_TagMap", """ CREATE TRIGGER TR_Update_LastModified_Insert_TagMap INSERT ON TagMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Insert_UserMark", """ CREATE TRIGGER TR_Update_LastModified_Insert_UserMark INSERT ON UserMark BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);

      await createTriggerIfNotExists("TR_Update_LastModified_Update_BlockRange", """ CREATE TRIGGER TR_Update_LastModified_Update_BlockRange UPDATE ON BlockRange BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_Bookmark", """ CREATE TRIGGER TR_Update_LastModified_Update_Bookmark UPDATE ON Bookmark BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_IndependentMedia", """ CREATE TRIGGER TR_Update_LastModified_Update_IndependentMedia UPDATE ON IndependentMedia BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_InputField", """ CREATE TRIGGER TR_Update_LastModified_Update_InputField UPDATE ON InputField BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_Note", """ CREATE TRIGGER TR_Update_LastModified_Update_Note UPDATE ON Note BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_PlaylistItem", """ CREATE TRIGGER TR_Update_LastModified_Update_PlaylistItem UPDATE ON PlaylistItem BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_Tag", """ CREATE TRIGGER TR_Update_LastModified_Update_Tag UPDATE ON Tag BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_TagMap", """ CREATE TRIGGER TR_Update_LastModified_Update_TagMap UPDATE ON TagMap BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
      await createTriggerIfNotExists("TR_Update_LastModified_Update_UserMark", """ CREATE TRIGGER TR_Update_LastModified_Update_UserMark UPDATE ON UserMark BEGIN UPDATE LastModified SET LastModified = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'); END; """);
    });
  }
}

Future<BackupInfo?> getBackupInfo(File file) async {
  try {
    final result = await runReadBackupManifest(file.path);
    if (result == null) return null;

    return BackupInfo(
      backupName: result[0],
      deviceName: result[1],
      lastModified: DateTime.parse(result[2]),
    );
  }
  catch (e) {
    AppLogger.logger.e('Erreur lors de la récupération des infos de la sauvegarde', error: e);
    return null;
  }
}

/// Noms de fichiers (IndependentMedia) des images d'un contenu de note : <img data-file="uuid.ext">.
Set<String> extractNoteImageFiles(String? html) =>
    html == null ? <String>{} : RegExp(r'data-file="([A-Za-z0-9._-]+)"').allMatches(html).map((m) => m.group(1)!).toSet();

/// Résultat de [compressNoteImage].
class NoteImageResult {
  final Uint8List bytes;
  final String ext;
  final String mime;
  const NoteImageResult(this.bytes, this.ext, this.mime);
}

/// Compression légère d'une image de note (fonction de premier niveau : exécutée dans un isolate).
/// SVG et GIF (animés) : conservés tels quels. JPEG / PNG / WebP / BMP : côté max [maxSide], JPEG qualité [quality],
/// PNG uniquement si l'image a de la vraie transparence. Jamais plus lourd que l'original quand rien n'est redimensionné.
NoteImageResult compressNoteImage(Uint8List bytes, String ext, {int maxSide = 1600, int quality = 80}) {
  ext = ext.toLowerCase().replaceAll('.', '');
  if (ext == 'jpeg') ext = 'jpg';
  if (ext == 'svg') return NoteImageResult(bytes, 'svg', 'image/svg+xml');
  if (ext == 'gif') return NoteImageResult(bytes, 'gif', 'image/gif');

  final img.Image? decoded = img.decodeImage(bytes);
  if (decoded == null) return NoteImageResult(bytes, ext, lookupMimeType('x.$ext') ?? 'image/jpeg');   // format non décodable : tel quel

  img.Image image = img.bakeOrientation(decoded);
  final bool resized = image.width > maxSide || image.height > maxSide;
  if (resized) {
    image = img.copyResize(
      image,
      width: image.width >= image.height ? maxSide : null,
      height: image.height > image.width ? maxSide : null,
      interpolation: img.Interpolation.average,
    );
  }

  bool transparent = false;
  if (image.hasAlpha) {
    for (final p in image) {
      if (p.a < p.maxChannelValue) { transparent = true; break; }
    }
  }

  final Uint8List out = transparent ? img.encodePng(image, level: 9) : img.encodeJpg(image, quality: quality);
  if (!resized && out.length >= bytes.length && (ext == 'jpg' || ext == 'png')) {
    return NoteImageResult(bytes, ext, ext == 'png' ? 'image/png' : 'image/jpeg');
  }
  return NoteImageResult(out, transparent ? 'png' : 'jpg', transparent ? 'image/png' : 'image/jpeg');
}