import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/media_collections_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';

/// URL de téléchargement : [fileUrl] si fourni, sinon celle du fichier [resolution] de [files]
/// (selon la source elle est dans file.url, url ou progressiveDownloadURL).
String? resolveMediaUrl(String? fileUrl, List<dynamic>? files, int? resolution) {
  if (fileUrl != null && fileUrl.isNotEmpty) return fileUrl;
  if (files == null || files.isEmpty) return null;

  final index = resolution ?? 0;
  if (index < 0 || index >= files.length || files[index] is! Map) return null;

  final file = files[index] as Map;
  final dynamic url = file['file']?['url'] ?? file['url'] ?? file['progressiveDownloadURL'];
  return url is String && url.isNotEmpty ? url : null;
}

Future<Media?> downloadMedia(BuildContext context, Media media, String? fileUrl, List<dynamic>? mediasFilesData, CancelToken cancelToken, bool update, {int? resolution = 0}) async {
  File? mediaTmp;
  File? subtitleTmp;

  try {
    final String? url = resolveMediaUrl(fileUrl, mediasFilesData, resolution);
    if (url == null) {
      throw Exception('URL de téléchargement introuvable pour ${media.title}');
    }

    final directory = PathService().getMediaDirectory(media);
    final mediaFilePath = p.join(directory.path, url.split('/').last.split('?').first);

    // --- Phase 1 : téléchargement direct sur disque via le downloader natif (annulable) ---
    // Le fichier est écrit dans "<nom>.part" : l'ancien fichier n'est pas touché.
    mediaTmp = await JwApi.downloadToFile(
      url,
      '$mediaFilePath.tmpdl',
      cancelToken: cancelToken,
      onProgress: (progress) => media.progressNotifier.value = progress,
    );

    media.progressNotifier.value = -1;

    // Les sous-titres sont aussi téléchargés ici, tant que l'annulation est encore possible
    final int index = resolution ?? 0;
    if (media is Video && mediasFilesData != null && index >= 0 && index < mediasFilesData.length) {
      final dynamic subtitleUrl = mediasFilesData[index]['subtitles']?['url'];
      if (subtitleUrl is String && subtitleUrl.isNotEmpty) {
        subtitleTmp = await JwApi.downloadToFile(
          subtitleUrl,
          p.join(directory.path, 'Subtitles', '${subtitleUrl.split('/').last.split('?').first}.tmpdl'),
          cancelToken: cancelToken,
        );
      }
    }

    // Annulé juste avant la phase d'écriture : on s'arrête, rien n'a été modifié
    if (cancelToken.isCancelled) {
      media.progressNotifier.value = 0.0;
      await _deleteQuietly(mediaTmp);
      await _deleteQuietly(subtitleTmp);
      return null;
    }

    // --- Phase 2 : renommage + base de données, NON annulable ---
    media.isCommitting = true;
    try {
      return await mediaCopy(mediaTmp, fileUrl, mediasFilesData, media, update: update, resolution: resolution, subtitleTmp: subtitleTmp);
    }
    finally {
      media.isCommitting = false;
    }
  }
  catch (e, stack) {
    // Remise à zéro du notifier en cas d'erreur
    media.progressNotifier.value = 0.0;
    await _deleteQuietly(mediaTmp);
    await _deleteQuietly(subtitleTmp);

    // Gestion correcte de l'annulation avec Dio
    if (e is DioException && e.type == DioExceptionType.cancel) {
      AppLogger.logger.i('Téléchargement annulé par l\'utilisateur.');
    } else {
      AppLogger.logger.e('Erreur lors du téléchargement du fichier média', error: e, stackTrace: stack);
    }

    return null;
  }
}

Future<void> _deleteQuietly(File? file) async {
  try {
    if (file != null && await file.exists()) await file.delete();
  } catch (_) {}
}

/// Remplace l'ancien fichier par le nouveau (déjà téléchargé sur disque) puis met à jour la base.
/// L'ancien fichier n'est supprimé qu'au dernier moment, juste avant que le nouveau prenne sa place.
Future<Media?> mediaCopy(File mediaTmp, String? fileUrl, List<dynamic>? mediasFilesData, Media media, {bool update = false, int? resolution = 0, File? subtitleTmp}) async {
  final directory = PathService().getMediaDirectory(media);

  final String mediaUrl = resolveMediaUrl(fileUrl, mediasFilesData, resolution) ?? (throw Exception('URL du média introuvable'));
  final mediaFilePath = p.join(directory.path, mediaUrl.split('/').last.split('?').first);

  final int index = resolution ?? 0;
  final dynamic subtitleInfo = (media is Video && mediasFilesData != null) ? mediasFilesData[index]['subtitles'] : null;

  String subtitleFilePath = '';
  if (subtitleInfo != null && subtitleTmp != null) {
    final subtitlesDirectory = Directory(p.join(directory.path, 'Subtitles'));
    if (!await subtitlesDirectory.exists()) {
      await subtitlesDirectory.create(recursive: true);
    }
    subtitleFilePath = p.join(subtitlesDirectory.path, (subtitleInfo['url'] as String).split('/').last.split('?').first);
  }

  // Remplacement : l'ancien fichier (et ses sous-titres / lignes en base) part maintenant
  if (update) {
    await removeMedia(media);
  }
  await mediaTmp.rename(mediaFilePath);
  if (subtitleTmp != null && subtitleFilePath.isNotEmpty) {
    await subtitleTmp.rename(subtitleFilePath);
  }

  AppLogger.logger.i('Fichiers copiés dans : $mediaFilePath');

  media.filePath = mediaFilePath;

  if(mediasFilesData != null) {
    dynamic fileMap = mediasFilesData[index];

    media.title = fileMap['title'] ?? media.title;
    media.version = 1;
    media.mimeType = fileMap['mimetype'] ?? '';
    media.bitRate = fileMap['bitRate'] ?? 0;
    media.duration = fileMap['duration'] ?? 0;
    media.checkSum = fileMap['file']?['checksum'] ?? fileMap['checksum'] ?? '';
    media.fileSize = fileMap['filesize'] ?? 0;
    media.lastModified = fileMap['file']?['modifiedDatetime'] ?? fileMap['modifiedDatetime'] ?? '';
    media.fileUrl = mediaUrl;
    media.source = 0;
    if(media is Video) {
      media.frameRate = (fileMap['frameRate'] as num?)?.toDouble() ?? 0.0;
      media.frameHeight = fileMap['frameHeight'] ?? 0;
      media.frameWidth = fileMap['frameWidth'] ?? 0;
      media.label = fileMap['label'] ?? '';
      media.specialtyDescription = fileMap['specialtyDescription'] ?? fileMap['specialtyDescr'];

      if(subtitleInfo != null) {
        media.subtitles = Subtitles(
          checkSum: fileMap['subtitles']['checksum'],
          timeStamp: fileMap['subtitles']['modifiedDatetime'],
          mepsLanguage: media.mepsLanguageSymbol,
          filePath: subtitleFilePath,
        );
      }
    }
  }

  return await MediaCollectionsDatabase().insertMedia(media, file: resolution);
}

Future<void> removeMedia(Media media) async {
  if(media.filePath != null && media.filePath!.isNotEmpty) {
    File file = File(media.filePath!);
    if (await file.exists()) {
      try {
        await file.delete(); // Delete media file
      }
      catch (e) {
        AppLogger.logger.e('Erreur lors de la suppression du fichier de média', error: e);
      }
    }
    else {
      AppLogger.logger.w('Le fichier de média ${file.path} n’existe pas.');
    }
  }

  // On enlève aussi les fichiers de sous-titres
  if (media is Video && media.subtitlesFilePath != null && media.subtitlesFilePath!.isNotEmpty) {
    final subtitlesFile = File(media.subtitlesFilePath!);
    if (await subtitlesFile.exists()) {
      try {
        await subtitlesFile.delete(); // Delete subtitle file
      }
      catch (e) {
        AppLogger.logger.e('Erreur lors de la suppression du fichier de sous-titres', error: e);
      }
    }
  }

  await MediaCollectionsDatabase().deleteMedia(media);
}