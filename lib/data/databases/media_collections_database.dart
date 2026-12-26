import 'dart:io';

import 'package:collection/collection.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/marker.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/tile.dart';

/// Format unique des ModifiedDateTime : sans fraction de seconde (2026-11-06T18:30:13Z).
/// Une valeur null / vide / illisible est renvoyée telle quelle.
String? normalizeModifiedDateTime(String? value) {
  if (value == null || value.isEmpty) return value;
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  return parsed.toUtc().toIso8601String().replaceFirst(RegExp(r'\.\d+'), '');
}

class MediaCollectionsDatabase {
  static final MediaCollectionsDatabase _instance =
      MediaCollectionsDatabase._internal();
  factory MediaCollectionsDatabase() => _instance;
  MediaCollectionsDatabase._internal();

  late Database database;
  List<Audio> audios = [];
  List<Video> videos = [];

  Future<void> initialize() async {
    final mediaCollectionsPath = getMediaCollectionsDatabasePath();
    database = await openDatabase(
      mediaCollectionsPath,
      version: 1,
      onCreate: (db, version) async {
        await createDbMediaCollection(db);
      },
    );
    await fetchDownloadMedias();
  }

  Future<void> fetchDownloadMedias() async {
    try {
      List<Map<String, dynamic>> audiosResult = await database.rawQuery('''
        SELECT Audio.*, MediaKey.* FROM Audio
        LEFT JOIN MediaKey ON Audio.MediaKeyId = MediaKey.MediaKeyId
        ''');

      if (audiosResult.isNotEmpty) {
        audios = audiosResult.map((a) => Audio.fromJson(json: a)).toList();
        for (final a in audios) {
          a.filePath = _toFullPath(a, a.filePath);
          a.imagePath = _toFullImagePath(a.imagePath);
        }
        await _loadMarkers(audios);
      }

      List<Map<String, dynamic>> videosResult = await database.rawQuery('''
        SELECT Video.*, MediaKey.*, Subtitle.SubtitleId, Subtitle.ModifiedDateTime AS SubtitleModifiedDateTime, Subtitle.Checksum AS SubtitleChecksum, Subtitle.FilePath AS SubtitleFilePath FROM Video
        LEFT JOIN MediaKey ON Video.MediaKeyId = MediaKey.MediaKeyId
        LEFT JOIN Subtitle ON Video.VideoId = Subtitle.VideoId
        ''');

      if (videosResult.isNotEmpty) {
        videos = videosResult.map((a) => Video.fromJson(json: a)).toList();
        for (int i = 0; i < videos.length; i++) {
          final v = videos[i];
          v.filePath = _toFullPath(v, v.filePath);
          v.imagePath = _toFullImagePath(v.imagePath);

          // Sous-titres : on ne résout que le chemin venant réellement de la table Subtitle
          final String? storedSubtitle =
              videosResult[i]['SubtitleFilePath'] as String?;
          if (v.subtitles != null &&
              storedSubtitle != null &&
              storedSubtitle.isNotEmpty) {
            v.subtitles!.filePath = _toFullSubtitlePath(v, storedSubtitle);
          }
        }
      }
    } catch (e, stackTrace) {
      AppLogger.logger.e(
        'Erreur lors de la récupération des médias (Vidéos et Audios)',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Charge tous les markers en une seule requête et les attache aux audios.
  Future<void> _loadMarkers(List<Audio> audios) async {
    final rows = await database.query(
      "AudioMarker",
      orderBy: "AudioId, StartTimeTicks",
    );

    final byAudio = <int, List<Marker>>{};
    for (final row in rows) {
      byAudio
          .putIfAbsent(row['AudioId'] as int, () => [])
          .add(Marker.fromDb(row));
    }

    for (final audio in audios) {
      audio.markers = byAudio[audio.audioId] ?? const [];
    }
  }

  /// Recharge les markers d'un seul audio.
  Future<List<Marker>> getMarkers(int audioId) async {
    final rows = await database.query(
      "AudioMarker",
      where: "AudioId = ?",
      whereArgs: [audioId],
      orderBy: "StartTimeTicks",
    );
    return rows.map(Marker.fromDb).toList();
  }

  Audio getAudio(Audio a) {
    Audio? audio = audios.firstWhereOrNull(
      (element) =>
          element.keySymbol == a.keySymbol &&
          element.documentId == a.documentId &&
          element.track == a.track,
    );
    if (audio != null) {
      return audio;
    }
    return a;
  }

  List<Audio> getAudiosFromPub(Publication publication) {
    String keySymbol = publication.keySymbol;
    int issueTagNumber = publication.issueTagNumber;
    String mepsLanguage = publication.mepsLanguage.symbol;

    return audios
        .where(
          (element) =>
              element.keySymbol == keySymbol &&
              element.issueTagNumber == issueTagNumber &&
              element.mepsLanguageSymbol == mepsLanguage,
        )
        .toList();
  }

  Future<void> open() async {
    if (!database.isOpen) {
      final mediaCollectionsPath = getMediaCollectionsDatabasePath();
      database = await openDatabase(mediaCollectionsPath, version: 1);
    }
  }

  Future<void> close() async {
    await database.close();
  }

  Future<void> createDbMediaCollection(Database db) async {
    return await db.transaction((txn) async {
      // Creating tables for audio, video, subtitle, and media key
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS "Audio" (
          "AudioId" INTEGER NOT NULL,
          "MediaKeyId" INTEGER,
          "Title" TEXT,
          "Version" INTEGER,
          "MimeType" TEXT,
          "BitRate" REAL,
          "Duration" REAL,
          "Checksum" TEXT,
          "FileSize" INTEGER,
          "FilePath" TEXT NOT NULL,
          "Source" INTEGER NOT NULL DEFAULT 0,
          "ModifiedDateTime" TEXT,
          PRIMARY KEY("AudioId" AUTOINCREMENT),
          FOREIGN KEY("MediaKeyId") REFERENCES "MediaKey"("MediaKeyId")
        );
      ''');

      await txn.execute('''
        CREATE TABLE IF NOT EXISTS "AudioMarker" (
          "AudioMarkerId" INTEGER NOT NULL,
          "AudioId" INTEGER NOT NULL,
          "Label" TEXT,
          "Caption" TEXT,
          "StartTimeTicks" INTEGER NOT NULL,
          "DurationTicks" INTEGER NOT NULL,
          "BeginTransitionTicks" INTEGER,
          "EndTransitionTicks" INTEGER,
          "MepsParagraphId" INTEGER,
          "VerseNumber" INTEGER,
          PRIMARY KEY("AudioMarkerId"),
          FOREIGN KEY("AudioId") REFERENCES "Audio"("AudioId")
        );
      ''');

      await txn.execute('''
        CREATE TABLE IF NOT EXISTS "MediaKey" (
          "MediaKeyId" INTEGER NOT NULL,
          "KeySymbol" TEXT,
          "CategoryKey" TEXT,
          "ImagePath" TEXT,
          "MediaType" INTEGER NOT NULL,
          "DocumentId" INTEGER NOT NULL DEFAULT -1,
          "MepsLanguage" TEXT NOT NULL,
          "IssueTagNumber" INTEGER NOT NULL DEFAULT -1,
          "Track" INTEGER NOT NULL DEFAULT -1,
          "BookNumber" INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY("MediaKeyId" AUTOINCREMENT)
        );
      ''');

      await txn.execute('''
        CREATE TABLE IF NOT EXISTS "Subtitle" (
          "SubtitleId" INTEGER NOT NULL,
          "VideoId" INTEGER NOT NULL,
          "Checksum" TEXT NOT NULL,
          "ModifiedDateTime" TEXT NOT NULL,
          "MepsLanguage" TEXT NOT NULL,
          "FilePath" TEXT NOT NULL,
          PRIMARY KEY("SubtitleId"),
          FOREIGN KEY("VideoId") REFERENCES "Video"("VideoId")
        );
      ''');

      await txn.execute('''
        CREATE TABLE IF NOT EXISTS "Video" (
          "VideoId" INTEGER NOT NULL,
          "MediaKeyId" INTEGER,
          "Title" TEXT,
          "Version" INTEGER,
          "MimeType" TEXT,
          "BitRate" REAL,
          "FrameRate" REAL,
          "Duration" REAL,
          "Checksum" TEXT,
          "FileSize" INTEGER,
          "FrameHeight" INTEGER,
          "FrameWidth" INTEGER,
          "Label" TEXT,
          "SpecialtyDescription" TEXT,
          "FilePath" TEXT NOT NULL,
          "Source" INTEGER NOT NULL DEFAULT 0,
          "ModifiedDateTime" TEXT,
          PRIMARY KEY("VideoId" AUTOINCREMENT),
          FOREIGN KEY("MediaKeyId") REFERENCES "MediaKey"("MediaKeyId")
        );
      ''');
    });
  }

  /// En base on ne garde que le NOM du fichier (ex: w_LSF_20260900_02_r240P.mp4) si celui-ci est dans le
  /// dossier média ; ainsi le dossier peut changer (autre PC, autre stockage) sans casser les chemins.
  /// Un fichier situé ailleurs (ex: audio de publication) garde son chemin complet.
  String? _toStoredPath(Media media, String? path) {
    if (path == null || path.isEmpty || !p.isAbsolute(path)) return path;
    final dir = PathService().getMediaDirectory(media).path;
    return p.equals(p.dirname(path), dir) ? p.basename(path) : path;
  }

  /// Inverse de [_toStoredPath] : un nom de fichier seul est résolu dans le dossier média courant.
  /// Les anciens chemins complets (déjà absolus) sont laissés tels quels.
  String? _toFullPath(Media media, String? path) {
    if (path == null || path.isEmpty || p.isAbsolute(path)) return path;
    return p.join(PathService().getMediaDirectory(media).path, path);
  }

  /// Image : même principe, seul le NOM est stocké (ex: w_LSF_20260900_02_r240P.png) si le fichier est dans le dossier Tiles.
  String _toStoredImagePath(String path) {
    if (path.isEmpty || path.startsWith('http') || !p.isAbsolute(path)) {
      return path;
    }
    final dir = PathService().tilesDirectory.path;
    return p.equals(p.dirname(path), dir) ? p.basename(path) : path;
  }

  /// Inverse de [_toStoredImagePath] : un nom seul est résolu dans le dossier Tiles courant.
  String? _toFullImagePath(String? path) {
    if (path == null ||
        path.isEmpty ||
        path.startsWith('http') ||
        p.isAbsolute(path)) {
      return path;
    }
    return p.join(PathService().tilesDirectory.path, path);
  }

  /// Sous-titres : même principe, seul le NOM est stocké (ex: ljf_F_011.vtt) si le fichier est dans
  /// le dossier Subtitles du média. Un fichier situé ailleurs garde son chemin complet.
  String? _toStoredSubtitlePath(Media media, String? path) {
    if (path == null || path.isEmpty || !p.isAbsolute(path)) return path;
    final dir = p.join(
      PathService().getMediaDirectory(media).path,
      'Subtitles',
    );
    return p.equals(p.dirname(path), dir) ? p.basename(path) : path;
  }

  /// Inverse de [_toStoredSubtitlePath] : un nom seul est résolu dans le dossier Subtitles courant.
  /// Les anciens chemins complets (déjà absolus) sont laissés tels quels.
  String? _toFullSubtitlePath(Media media, String? path) {
    if (path == null || path.isEmpty || p.isAbsolute(path)) return path;
    return p.join(
      PathService().getMediaDirectory(media).path,
      'Subtitles',
      path,
    );
  }

  Future<Media?> insertMedia(Media media, {int? file = 0}) async {
    final existingMediaKey = await database.query(
      "MediaKey",
      where: "KeySymbol = ? AND MediaType = ? AND DocumentId = ? AND MepsLanguage = ? AND IssueTagNumber = ? AND Track = ?",
      whereArgs: [
        media.keySymbol ?? '',
        media is Audio ? 2 : 1,
        media.documentId ?? 0,
        media.mepsLanguage.symbol,
        media.issueTagNumber ?? 0,
        media.track ?? 0,
      ],
    );

    // Image locale déjà présente (ex. pochette lue dans le fichier importé) : on la garde au lieu de télécharger
    final String? localImage = media.imagePath;
    String imagePath = '';
    if (localImage != null &&
        localImage.isNotEmpty &&
        !localImage.startsWith('http') &&
        File(localImage).existsSync()) {
      imagePath = localImage;
    } else {
      String? imageUrl = media is Audio
          ? media.images?.squareFullSizeImageUrl ??
                media.images?.squareImageUrl ??
                media.imagePath
          : media.images?.wideFullSizeImageUrl ??
                media.images?.wideImageUrl ??
                media.imagePath;
      if (imageUrl != null && imageUrl.startsWith('https')) {
        try {
          Tile? tile = await TilesCacheDatabase().getOrDownloadImage(imageUrl);
          imagePath = tile?.file.path ?? '';
        } catch (_) {}
      }
    }

    media.imagePath = imagePath;

    int mediaKeyId;
    if (existingMediaKey.isNotEmpty) {
      mediaKeyId = existingMediaKey.first['MediaKeyId'] as int;
    } else {
      mediaKeyId = await database.insert("MediaKey", {
        "KeySymbol": media.keySymbol ?? '',
        "CategoryKey": media.primaryCategoryKey,
        "ImagePath": _toStoredImagePath(imagePath),
        "MediaType": media is Audio ? 2 : 1,
        "DocumentId": media.documentId ?? 0,
        "MepsLanguage": media.mepsLanguage.symbol,
        "IssueTagNumber": media.issueTagNumber ?? 0,
        "Track": media.track ?? 0,
        "BookNumber": media.bookNumber ?? 0,
      });
    }

    if (media is Audio) {
      return await insertAudio(media, mediaKeyId);
    } else if (media is Video) {
      return await insertVideo(media, file ?? 0, mediaKeyId);
    }
    return null;
  }

  Future<Audio> insertAudio(Audio audio, int mediaKeyId) async {
    final audioId = await database.transaction((txn) async {
      // Évite les doublons (et les markers en double) lors d'une mise à jour / réinsertion
      await _deleteAudioRows(txn, mediaKeyId);

      // Insérer une ligne dans la table Audio
      final id = await txn.insert("Audio", {
        "MediaKeyId": mediaKeyId,
        "Title": audio.title,
        "Version": audio.version,
        "MimeType": audio.mimeType,
        "BitRate": audio.bitRate,
        "Duration": audio.duration,
        "Checksum": audio.checkSum,
        "FileSize": audio.fileSize,
        "FilePath": _toStoredPath(audio, audio.filePath),
        "Source": audio.source,
        "ModifiedDateTime": normalizeModifiedDateTime(audio.lastModified),
      });

      // Insérer les markers (s'il y en a)
      await _insertMarkers(txn, id, audio.markers);

      return id;
    });

    audio.audioId = audioId;

    AppLogger.logger.i(
      'Audio inséré avec succès: ${audio.filePath} (${audio.markers.length} markers)',
    );

    return audio;
  }

  /// Insère une liste de markers pour un audio donné.
  Future<void> _insertMarkers(
    DatabaseExecutor db,
    int audioId,
    List<Marker> markers,
  ) async {
    if (markers.isEmpty) return;

    final batch = db.batch();
    for (final marker in markers) {
      batch.insert("AudioMarker", marker.toDb(audioId));
    }
    await batch.commit(noResult: true);
  }

  /// Supprime les lignes Audio (et leurs AudioMarker) liées à un MediaKeyId.
  Future<void> _deleteAudioRows(DatabaseExecutor db, int mediaKeyId) async {
    final audioRows = await db.query(
      "Audio",
      columns: ["AudioId"],
      where: "MediaKeyId = ?",
      whereArgs: [mediaKeyId],
    );

    for (final row in audioRows) {
      await db.delete(
        "AudioMarker",
        where: "AudioId = ?",
        whereArgs: [row["AudioId"]],
      );
    }

    await db.delete("Audio", where: "MediaKeyId = ?", whereArgs: [mediaKeyId]);
  }

  Future<Video> insertVideo(Video video, int file, int mediaKeyId) async {
    // Insérer une ligne dans la table Video
    int videoId = await database.insert("Video", {
      "MediaKeyId": mediaKeyId,
      "Title": video.title,
      "Version": 1,
      "MimeType": video.mimeType,
      "BitRate": video.bitRate,
      "FrameRate": video.frameRate,
      "Duration": video.duration,
      "Checksum": video.checkSum,
      "FileSize": video.fileSize,
      "FrameHeight": video.frameHeight,
      "FrameWidth": video.frameWidth,
      "Label": video.label,
      "SpecialtyDescription": video.specialtyDescription ?? '',
      "FilePath": _toStoredPath(video, video.filePath),
      "Source": video.source,
      "ModifiedDateTime": normalizeModifiedDateTime(video.lastModified),
    });

    // Insérer une ligne dans la table Subtitle (si fourni)
    if (video.subtitles != null) {
      if (video.subtitles!.filePath != null &&
          video.subtitles!.filePath!.isNotEmpty) {
        await database.insert("Subtitle", {
          "VideoId": videoId,
          "Checksum": video.subtitles!.checkSum,
          "ModifiedDateTime": normalizeModifiedDateTime(
            video.subtitles!.timeStamp,
          ),
          "MepsLanguage": video.subtitles!.mepsLanguage,
          "FilePath": _toStoredSubtitlePath(video, video.subtitles!.filePath),
        });
      } else {
        video.subtitles = null; // Pas de sous-titres à insérer
      }
    }

    AppLogger.logger.i(
      'Vidéo insérée avec succès: ${video.filePath} ${video.subtitles?.filePath ?? "et pas de sous-titres"}',
    );

    return video;
  }

  Future<void> deleteMedia(Media media) async {
    // Récupérer le MediaKeyId avant suppression
    final keyResult = await database.query(
      "MediaKey",
      columns: ["MediaKeyId"],
      where: "KeySymbol = ? AND MediaType = ? AND DocumentId = ? AND MepsLanguage = ? AND IssueTagNumber = ? AND Track = ?",
      whereArgs: [
        media.keySymbol ?? '',
        media is Audio ? 2 : 1,
        media.documentId ?? 0,
        media.mepsLanguage.symbol,
        media.issueTagNumber ?? 0,
        media.track ?? 0,
      ],
    );

    if (keyResult.isEmpty) return; // rien à supprimer

    final mediaKeyId = keyResult.first["MediaKeyId"] as int;

    // Supprimer les dépendances
    if (media is Audio) {
      await _deleteAudioRows(database, mediaKeyId);
      media.markers = const [];
    } else if (media is Video) {
      // Récupérer les id de la vidéo
      final videoId = await database.query(
        "Video",
        columns: ["VideoId"],
        where: "MediaKeyId = ?",
        whereArgs: [mediaKeyId],
      );

      if (videoId.isNotEmpty) {
        final videoIdResult = videoId.first["VideoId"] as int;

        // Supprimer les dépendances
        await database.delete(
          "Video",
          where: "VideoId = ?",
          whereArgs: [videoIdResult],
        );

        await database.delete(
          "Subtitle",
          where: "VideoId = ?",
          whereArgs: [videoIdResult],
        );
      }
    }

    // Enfin, supprimer la clé
    await database.delete(
      "MediaKey",
      where: "MediaKeyId = ?",
      whereArgs: [mediaKeyId],
    );
  }

  /// Insère un audio de publication (+ ses markers si le JSON en contient).
  /// `audio['markers']` doit être au format de l'API (duration, startTime, mepsParagraphId...).
  Future<void> downloadPubAudioFile(
    dynamic audio,
    int mediaKeyId,
    String audioFilePath,
    Database db,
  ) async {
    final audioId = await db.insert("Audio", {
      "MediaKeyId": mediaKeyId,
      "Title": audio['title'],
      "Version": 0, // Remplacer par la version si nécessaire
      "MimeType": audio['mimetype'] ?? '',
      "BitRate": audio['bitRate'] ?? 0,
      "Duration": audio['duration'] ?? 0,
      "Checksum": audio['file']['checksum'] ?? '',
      "FileSize": audio['filesize'] ?? 0,
      "FilePath": audioFilePath,
      "Source": 0,
      "ModifiedDateTime":
          normalizeModifiedDateTime(audio['file']['modifiedDatetime']) ?? "",
    });

    final markers = Marker.listFromJson(audio['markers']);
    await _insertMarkers(db, audioId, markers);

    AppLogger.logger.i(
      'Audio téléchargé avec succès: $audioFilePath (${markers.length} markers)',
    );
  }

  Future<void> deletePubAudioFile(int mediaKeyId, Database db) async {
    await _deleteAudioRows(db, mediaKeyId);

    await db.delete(
      "MediaKey",
      where: "MediaKeyId = ?",
      whereArgs: [mediaKeyId],
    );

    AppLogger.logger.i('Audio supprimé avec succès');
  }
}
