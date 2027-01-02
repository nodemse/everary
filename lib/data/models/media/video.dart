import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:everary/features/video/pages/video_detail_page.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/models/media/media_images.dart';
import 'package:everary/data/repositories/media_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/video/pages/video_player_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/video_actions.dart';

class Video extends Media {
  int? videoId;
  double? frameRate;
  int? frameHeight;
  int? frameWidth;
  String? label;
  String? specialtyDescription;
  Subtitles? subtitles;

  Video({
    super.mediaId,
    this.videoId,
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
    super.progressNotifier,
    super.isDownloadingNotifier,
    super.isDownloadedNotifier,
    super.isFavoriteNotifier,
    this.frameRate,
    this.frameHeight,
    this.frameWidth,
    this.label,
    this.specialtyDescription,
    this.subtitles,
  });

  factory Video.fromJson({Map<String, dynamic>? json, MediaCategory? category, MediaImages? images, bool? isFavorite}) {
    final keySymbol = json?['KeySymbol'];
    final documentId = json?['DocumentId'] ?? json?['MepsDocumentId'];
    final bookNumber = json?['BookNumber'];
    final issueTagNumber = json?['IssueTagNumber'];
    final track = json?['Track'];

    final mepsLanguage = MepsLanguages.fromJson(json)
        ?? EverarySettings().libraryLanguage.value;
    // Recherche existant
    final existing = MediaRepository().getMediaWithLanguage(
      keySymbol ?? '',
      documentId ?? 0,
      bookNumber ?? 0,
      issueTagNumber ?? 0,
      track ?? 0,
      mepsLanguage,
      false, // isAudio
    );

    if (existing is Video) {
      if (!existing.isDownloadedNotifier.value && json != null) {
        existing.fileSize = json['FileSize'] ?? existing.fileSize;
        existing.filePath = json['FilePath'] ?? existing.filePath;
        existing.imagePath = json['ImagePath'] ?? existing.imagePath;
      }
      existing.mediaId = json?['MediaId'] ?? existing.mediaId;
      existing.naturalKey = json?['LanguageAgnosticNaturalKey'] ?? existing.naturalKey;
      existing.remoteType = json?['RemoteType'] ?? existing.remoteType;
      existing.firstPublished = json?['FirstPublished'] != null ? DateTime.parse(json?['FirstPublished']) : existing.firstPublished;
      existing.primaryCategoryKey = json?['CategoryKey'] ?? json?['PrimaryCategory'] ?? existing.primaryCategoryKey;
      existing.primaryCategoryName = json?['CategoryName'] ?? existing.primaryCategoryName;
      existing.lastModified = json?['ModifiedDateTime'] ?? existing.lastModified;
      existing.isFavoriteNotifier.value = isFavorite ?? existing.isFavoriteNotifier.value;
      existing.images = images ?? existing.images;

      existing.title = json?['Title'] ?? existing.title;
      existing.version = json?['Version'] ?? existing.version;
      existing.mimeType = json?['MimeType'] ?? existing.mimeType;
      existing.bitRate = (json?['BitRate'] ?? existing.bitRate)?.toDouble();
      existing.duration = (json?['Duration'] ?? existing.duration)?.toDouble();
      existing.checkSum = json?['Checksum'] ?? existing.checkSum;
      existing.fileUrl = json?['FileUrl'] ?? existing.fileUrl;
      existing.frameRate = json?['FrameRate'] ?? existing.frameRate;
      existing.frameHeight = json?['FrameHeight'] ?? existing.frameHeight;

      return existing;
    }

    final video = Video(
      mediaId: json?['MediaId'] ?? '',
      videoId: json?['VideoId'] ?? -1,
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
      imagePath: json?['ImagePath'],
      images: images,
      checkSum: json?['Checksum'],
      fileSize: json?['FileSize'],
      filePath: json?['FilePath'],
      source: json?['Source'],
      firstPublished: json?['FirstPublished'] != null ? DateTime.parse(json?['FirstPublished']) : null,
      lastModified: json?['ModifiedDateTime'],
      timeStamp: json?['ModifiedDateTime'],
      fileUrl: json?['FileUrl'],
      isDownloadedNotifier: ValueNotifier((json?['FilePath'] != null) && ((json?['FileSize'] ?? 0) > 0)),
      isFavoriteNotifier: ValueNotifier(
        isFavorite ??
            AppDataService().favorites.value.any(
                  (fav) =>
              fav is Video &&
                  fav.keySymbol == keySymbol &&
                  fav.documentId == documentId &&
                  fav.issueTagNumber == issueTagNumber &&
                  fav.track == track &&
                  fav.mepsLanguage == mepsLanguage,
            ),
      ),
      frameRate: json?['FrameRate'],
      frameHeight: json?['FrameHeight'],
      frameWidth: json?['FrameWidth'],
      label: json?['Label'],
      specialtyDescription: json?['SpecialtyDescription'],
      subtitles: json != null ? Subtitles.fromJson(json) : null
    );

    MediaRepository().addMedia(video);
    return video;
  }

  /// Exemple d’helper spécifique aux vidéos
  String? get subtitlesFilePath => subtitles?.filePath;

  /// [skipConnectionCheck] : à mettre à true quand l'appelant a déjà vérifié
  /// la connexion une seule fois (téléchargement groupé) pour éviter
  /// d'afficher les dialogs une fois par fichier.
  @override
  Future<void> download(BuildContext context, {int? resolution, Offset? tapPosition, bool skipConnectionCheck = false}) async {
    if (isDownloadingNotifier.value || isDownloadedNotifier.value) return;

    // Position du menu des résolutions : là où on a appuyé, sinon au centre de l'écran (jamais en haut à gauche)
    final screenSize = MediaQuery.of(context).size;
    final menuPosition = tapPosition ?? Offset(screenSize.width / 2, screenSize.height / 2);

    final lang = mepsLanguage.symbol;

    // 1. Liste des résolutions pour le menu
    // Sans connexion (ou en cas d'erreur réseau), on garde un menu vide :
    // seule l'option « Importer un fichier » sera proposée.
    List<dynamic> files = [];

    // Vérification silencieuse (sans context => aucun dialogue)
    final isOnline = await hasInternetConnection();

    // En ligne : dialogues habituels (mode hors-ligne, données mobiles), sauf si
    // l'appelant les a déjà affichés (skipConnectionCheck).
    // Si l'utilisateur refuse, on ne quitte pas : le menu d'import reste accessible.
    final canDownload = isOnline &&
        (skipConnectionCheck || await hasInternetConnection(context: context, type: 'download'));

    if (canDownload) {
      try {
        files = await JwApi.fetchVideoResolutions(
          naturalKey:     naturalKey,
          keySymbol:      keySymbol,
          issueTagNumber: issueTagNumber,
          documentId:     documentId,
          track:          track,
          langSymbol:     lang,
          langId:         mepsLanguage.languageId,
        ) ?? [];
      } catch (e) {
        AppLogger.logger.w('Impossible de récupérer les résolutions : $e');
      }
    }
    
    // 2. Sélection de la résolution
    final selectedIndex = await showVideoDownloadMenu(
      context,
      this,
      files,
      menuPosition,
    );
    if (selectedIndex == null || selectedIndex < 0) return; // -1 = import géré par le menu

    // 3. + 4. Métadonnées, URL finale et téléchargement
    await downloadFromFiles(context, files, selectedIndex);
  }

  /// Télécharge la meilleure résolution <= [preferredHeight], sans aucun menu.
  /// [isCancelled] est vérifié avant de lancer le vrai téléchargement.
  /// Ne vérifie pas la connexion : l'appelant doit le faire une fois en amont.
  Future<void> downloadBest(
    BuildContext context, {
    int preferredHeight = 720,
    bool Function()? isCancelled,
  }) async {
    if (isDownloadingNotifier.value || isDownloadedNotifier.value) return;

    final lang = mepsLanguage.symbol;

    final files = await JwApi.fetchVideoResolutions(
      naturalKey:     naturalKey,
      keySymbol:      keySymbol,
      issueTagNumber: issueTagNumber,
      documentId:     documentId,
      track:          track,
      langSymbol:     lang,
      langId:         mepsLanguage.languageId,
    );

    if (files == null || files.isEmpty) {
      AppLogger.logger.w('Aucun fichier vidéo trouvé.');
      return;
    }
    if (isCancelled?.call() ?? false) return;

    int best = -1;
    int bestHeight = -1;
    for (int i = 0; i < files.length; i++) {
      final label = files[i]['label'] as String?;
      final h = int.tryParse(RegExp(r'\d+').firstMatch(label ?? '')?.group(0) ?? '') ?? 0;
      if (h <= preferredHeight && h > bestHeight) {
        best = i;
        bestHeight = h;
      }
    }
    if (best == -1) best = 0;

    await downloadFromFiles(context, files, best);
  }

  /// Télécharge directement le fichier [index] de [files] (sans menu de résolution).
  /// Utilisé par le téléchargement groupé : la résolution est choisie une seule fois.
  Future<void> downloadFromFiles(BuildContext context, List<dynamic> files, int index) async {
    if (isDownloadingNotifier.value || isDownloadedNotifier.value) return;
    if (index < 0 || index >= files.length) return;

    final selected = files[index] as Map<String, dynamic>;
    if (selected['title']?.isNotEmpty == true)            title       = selected['title'];
    if (selected['languageAgnosticNaturalKey']?.isNotEmpty == true) naturalKey = selected['languageAgnosticNaturalKey'];
    if (selected['primaryCategory']?.isNotEmpty == true)  primaryCategoryKey = selected['primaryCategory'];
    fileUrl = selected['file']?['url'] ?? selected['url'];

    await performDownload(context, files, resolution: index);
  }

  @override
  Future<void> showPlayer(BuildContext context, {Duration initialPosition = Duration.zero, List<Media> medias = const [], bool playNow = false}) async {
    // Comme JW Library : on passe d'abord par la page de la vidéo, sauf pour reprendre à un moment précis
    if (!playNow && initialPosition == Duration.zero) {
      await showPage(VideoDetailPage(media: this, medias: medias));
      return;
    }
    if(isDownloadedNotifier.value) {
      unawaited(notifyIfUpdateAvailable(context));
      // Exemple de mapping/filtrage si Video est un type spécifique dans la liste
      showPage(VideoPlayerPage(
          media: this,
          medias: medias.whereType<Video>().toList(),
          initialPosition: initialPosition
      ));
    }
    else {
      if(await hasInternetConnection(context: context, type: 'stream')) {
        showPage(VideoPlayerPage(
            media: this,
            medias: medias.whereType<Video>().toList(),
            initialPosition: initialPosition
        ));
      }
    }
  }
}

class Subtitles {
  final int subtitleId;
  final int videoId;
  String? checkSum;
  String? timeStamp;
  String? mepsLanguage;
  String? filePath;

  Subtitles({
    this.subtitleId = -1,
    this.videoId = -1,
    this.checkSum,
    this.timeStamp,
    this.mepsLanguage,
    this.filePath,
  });

  factory Subtitles.fromJson(Map<String, dynamic> json) {
    return Subtitles(
      subtitleId: json['SubtitleId'] ?? -1,
      videoId: json['VideoId'] ?? -1,
      checkSum: json['SubtitleChecksum'] ?? json['Checksum'],
      timeStamp: json['SubtitleModifiedDateTime'] ?? json['ModifiedDateTime'],
      mepsLanguage: json['MepsLanguage'],
      filePath: json['SubtitleFilePath'] ?? json['FilePath'] ?? '',
    );
  }
}