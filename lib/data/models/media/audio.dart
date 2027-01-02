import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/marker.dart';
import 'package:everary/data/models/media/media_images.dart';
import 'package:everary/data/repositories/media_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/audio/controllers/media_player.dart';

class Audio extends Media {
  int? audioId;
  List<Marker> markers;

  Audio({
    super.mediaId,
    this.audioId,
    super.naturalKey,
    super.keySymbol,
    super.primaryCategoryKey,
    super.primaryCategoryName,
    super.documentId,
    super.mepsLanguage,
    super.issueTagNumber,
    super.track,
    super.bookNumber,
    super.title,
    super.version,
    super.mimeType,
    super.bitRate,
    super.duration,
    super.images,
    super.imagePath,
    super.checkSum,
    super.fileSize,
    super.filePath,
    super.source,
    super.firstPublished,
    super.lastModified,
    super.timeStamp,
    super.fileUrl,
    this.markers = const [],
    super.progressNotifier,
    super.isDownloadingNotifier,
    super.isDownloadedNotifier,
    super.isFavoriteNotifier,
  });

  factory Audio.fromJson({Map<String, dynamic>? json, MediaImages? images, String? languageSymbol, bool? isFavorite}) {
    final keySymbol = json?['KeySymbol'];
    final documentId = json?['DocumentId'];
    final bookNumber = json?['BookNumber'];
    final issueTagNumber = json?['IssueTagNumber'];
    final track = json?['Track'];

    final mepsLanguage = MepsLanguages.resolve(languageSymbol)
        ?? MepsLanguages.fromJson(json)
        ?? EverarySettings().libraryLanguage.value;
    // Markers fournis par l'API ("markers") ou par un JSON interne ("Markers")
    final markers = Marker.listFromJson(json?['Markers'] ?? json?['markers']);

    // Recherche existant
    final existing = MediaRepository().getMediaWithLanguage(
      keySymbol ?? '',
      documentId ?? 0,
      bookNumber ?? 0,
      issueTagNumber ?? 0,
      track ?? 0,
      mepsLanguage,
      true, // isAudio
    );

    if (existing is Audio) {
      if (!existing.isDownloadedNotifier.value && json != null) {
        existing.fileSize = json['FileSize'] ?? existing.fileSize;
        existing.filePath = json['FilePath'] ?? existing.filePath;
        existing.imagePath = json['ImagePath'] ?? existing.imagePath;
      }
      existing.audioId = json?['AudioId'] ?? existing.audioId;
      existing.mediaId = json?['MediaId'] ?? existing.mediaId;
      existing.naturalKey = json?['LanguageAgnosticNaturalKey'] ?? existing.naturalKey;
      existing.firstPublished = json?['FirstPublished'] != null ? DateTime.parse(json?['FirstPublished']) : existing.firstPublished;
      existing.primaryCategoryKey = json?['CategoryKey'] ?? json?['PrimaryCategory'] ?? existing.primaryCategoryKey;
      existing.primaryCategoryName = json?['CategoryName'] ?? existing.primaryCategoryName;
      existing.lastModified = json?['ModifiedDateTime'] ?? existing.lastModified;
      existing.isFavoriteNotifier.value = isFavorite ?? existing.isFavoriteNotifier.value;
      existing.images = images ?? existing.images;
      if (markers.isNotEmpty) existing.markers = markers;

      return existing;
    }

    final audio = Audio(
      mediaId: json?['MediaId'] ?? '',
      audioId: json?['AudioId'] ?? -1,
      naturalKey: json?['LanguageAgnosticNaturalKey'],
      keySymbol: keySymbol,
      documentId: documentId,
      issueTagNumber: issueTagNumber,
      track: track,
      mepsLanguage: mepsLanguage,
      primaryCategoryKey: json?['CategoryKey'] ?? json?['PrimaryCategory'] ?? '',
      primaryCategoryName: json?['CategoryName'] ?? '',
      bookNumber: json?['BookNumber'] ?? 0,
      title: json?['Title'] ?? '',
      version: json?['Version'],
      mimeType: json?['MimeType'],
      bitRate: (json?['BitRate'] ?? 0).toDouble(),
      duration: (json?['Duration'] ?? 0).toDouble(),
      imagePath: json?['Image'] ?? json?['ImagePath'],
      images: images,
      checkSum: json?['Checksum'],
      fileSize: json?['FileSize'],
      filePath: json?['FilePath'],
      source: json?['Source'],
      firstPublished: json?['FirstPublished'] != null ? DateTime.parse(json?['FirstPublished']) : null,
      lastModified: json?['ModifiedDateTime'],
      timeStamp: json?['ModifiedDateTime'],
      fileUrl: json?['FileUrl'],
      markers: markers,
      isDownloadedNotifier: ValueNotifier((json?['FilePath'] != null) && ((json?['FileSize'] ?? 0) > 0)),
      isFavoriteNotifier: ValueNotifier(
        isFavorite ??
            AppDataService().favorites.value.any(
                  (fav) =>
              fav is Audio &&
                  fav.keySymbol == keySymbol &&
                  fav.documentId == documentId &&
                  fav.issueTagNumber == issueTagNumber &&
                  fav.track == track &&
                  fav.mepsLanguage == mepsLanguage,
            ),
      ),
    );

    MediaRepository().addMedia(audio);
    return audio;
  }

  /// [skipConnectionCheck] : à mettre à true quand l'appelant a déjà vérifié
  /// la connexion une seule fois (téléchargement groupé) pour éviter
  /// d'afficher le dialog une fois par fichier.
  @override
  Future<void> download(BuildContext context, {int? resolution, Offset? tapPosition, bool skipConnectionCheck = false}) async {
    if (skipConnectionCheck || await hasInternetConnection(context: context, type: 'download')) {
      if (naturalKey == null) {
        super.performDownload(context, null);
      }
      else {
        String link = JwApi.getMediaUrl(mepsLanguageSymbol, naturalKey!);
        final response = await JwApi.httpGet(link, responseType: ResponseType.json);
        if (response.statusCode == 200) {
          super.performDownload(context, response.data['media'][0]['files']);
        }
      }
    }
  }

  @override
  Future<void> showPlayer(BuildContext context, {Duration initialPosition = Duration.zero, List<Media> medias = const [], bool playNow = false}) async {
    if(isDownloadedNotifier.value) {
      unawaited(notifyIfUpdateAvailable(context));
      MediaPlayer().playAudio(this, initialPosition: initialPosition);
    }
    else {
      if(await hasInternetConnection(context: context, type: 'stream')) {
        MediaPlayer().playAudio(this, initialPosition: initialPosition);
      }
    }
  }
}