import 'package:async/async.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/core/api/jw_api.dart';

import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media_images.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/media_actions.dart';
import 'package:everary/shared/dialogs/messages.dart';

abstract class Media {
  String? mediaId;
  String? naturalKey;
  String? keySymbol;
  int? documentId;
  int? issueTagNumber;
  int? track;
  int? bookNumber;
  MepsLanguage mepsLanguage;
  String primaryCategoryKey;
  String primaryCategoryName;
  String title;
  int? version;
  String? mimeType;
  double? bitRate;
  double duration;
  String? checkSum;
  int? fileSize;
  String? filePath;
  int? source;
  DateTime? firstPublished;
  String? remoteType;
  String? lastModified;
  String? timeStamp;
  String? imagePath;
  bool? isConventionRelease;

  MediaImages? images;

  /* Media */
  String? fileUrl;
  CancelableOperation? _downloadOperation;
  CancelableOperation? _updateOperation;
  CancelToken? _cancelToken;

  /// true pendant un téléchargement groupé : pas de notification / message par fichier.
  bool silentDownload = false;

  /// true pendant l'écriture des fichiers + la mise à jour de la base (fin d'un téléchargement /
  /// d'une mise à jour) : l'annulation est alors ignorée pour ne pas laisser un état à moitié fait.
  bool isCommitting = false;

  /// Fichiers distants trouvés lors de la dernière vérification de mise à jour
  /// (utilisés par [update] pour télécharger la bonne version).
  List<dynamic>? remoteFiles;
  int remoteFileIndex = 0;
  bool updateChecked = false;

  final ValueNotifier<double> progressNotifier;
  final ValueNotifier<bool> isDownloadingNotifier;
  final ValueNotifier<bool> isDownloadedNotifier;
  final ValueNotifier<bool> isFavoriteNotifier;
  final ValueNotifier<bool> hasUpdateNotifier;

  Media({
    this.mediaId,
    this.naturalKey,
    this.keySymbol,
    this.documentId,
    MepsLanguage? mepsLanguage,
    this.issueTagNumber,
    this.track,
    this.bookNumber,
    this.primaryCategoryKey = '',
    this.primaryCategoryName = '',
    this.duration = 0.0,
    this.title = '',
    this.version,
    this.mimeType,
    this.bitRate,
    this.imagePath,
    this.checkSum,
    this.fileSize,
    this.filePath,
    this.source,
    this.firstPublished,
    this.lastModified,
    this.timeStamp,
    this.fileUrl,
    this.isConventionRelease,
    this.images,
    ValueNotifier<double>? progressNotifier,
    ValueNotifier<bool>? isDownloadingNotifier,
    ValueNotifier<bool>? isDownloadedNotifier,
    ValueNotifier<bool>? isFavoriteNotifier,
    ValueNotifier<bool>? hasUpdateNotifier
  })  : mepsLanguage = mepsLanguage ?? EverarySettings().libraryLanguage.value,
        progressNotifier = progressNotifier ?? ValueNotifier(0.0),
        isDownloadingNotifier = isDownloadingNotifier ?? ValueNotifier(false),
        isDownloadedNotifier = isDownloadedNotifier ?? ValueNotifier(false),
        isFavoriteNotifier = isFavoriteNotifier ?? ValueNotifier(false),
        hasUpdateNotifier = hasUpdateNotifier ?? ValueNotifier(false);

  Future<void> download(BuildContext context, {int? resolution, Offset? tapPosition});

  Future<void> notifyDownload(String title) async {
    if(EverarySettings().notificationDownload) {
      // Notification de fin avec bouton "Ouvrir"
      final naturalKey = await getNaturalKey();
      await NotificationService().showCompletionNotification(
        id: hashCode,
        title: title,
        body: this.title,
        payload: naturalKey.isNotEmpty ? JwOrgUri.mediaItem(
          wtlocale: mepsLanguage.symbol,
          lank: naturalKey,
        ).toString() : '',
      );
    }
    else {
      BuildContext context = GlobalKeyService.mainPageKey.currentState!.getCurrentState().context;
      showBottomMessageWithAction(this.title, SnackBarAction(label: i18n().action_play.toUpperCase(), onPressed: () {
        showPlayer(context);
      }));
    }
  }

  Future<bool> performDownload(BuildContext context, List<dynamic>? mediasFilesData, {int? resolution = 0}) async {
    if(!isDownloadingNotifier.value) {
      isDownloadingNotifier.value = true;
      progressNotifier.value = 0;

      final cancelToken = CancelToken();
      _cancelToken = cancelToken;

      _downloadOperation = CancelableOperation.fromFuture(
        downloadMedia(context, this, fileUrl, mediasFilesData, cancelToken, false, resolution: resolution),
        onCancel: () {
          isDownloadingNotifier.value = false;
          isDownloadedNotifier.value = false;
          progressNotifier.value = 0;
          // Annuler la notification
          NotificationService().cancelNotification(hashCode);
        },
      );

      Media? media = await _downloadOperation!.valueOrCancellation();

      if (media != null) {
        isDownloadingNotifier.value = false;
        isDownloadedNotifier.value = true;
        progressNotifier.value = 1.0;
        if (!silentDownload) notifyDownload(i18n().message_download_complete);

        GlobalKeyService.libraryKey.currentState?.refreshDownloadTab();
        GlobalKeyService.libraryKey.currentState?.refreshPendingUpdateTab();
        return true;
      }
      else {
        // Téléchargement annulé ou échoué (valueOrCancellation() retourne null)
        await NotificationService().cancelNotification(hashCode);
        isDownloadingNotifier.value = false;
        return false; // <-- ÉCHEC/ANNULATION
      }
    }
    return false;
  }

  Future<void> cancelDownload(BuildContext context, {void Function(double progress)? update}) async {
    if (isCommitting) return; // écriture en cours : trop tard pour annuler
    if (isDownloadingNotifier.value && _cancelToken != null && _downloadOperation != null) {
      _cancelToken!.cancel();
      _downloadOperation!.cancel();
      _cancelToken = null;
      _downloadOperation = null;
      if (!silentDownload) showBottomMessage(i18n().message_download_cancel);
    }
    if (isDownloadingNotifier.value) {
      isDownloadingNotifier.value = false;
      isDownloadedNotifier.value = false;
      progressNotifier.value = 0;
    }
  }

  Future<bool> update(BuildContext context, {List<dynamic>? mediasFilesData}) async {
    // La mise à jour peut avoir été déduite des dates (hasUpdate()) sans que la version en ligne
    // ait été récupérée : on la récupère maintenant (remoteFiles, remoteFileIndex, fileUrl).
    if (!isDownloadingNotifier.value && mediasFilesData == null && (remoteFiles == null || remoteFiles!.isEmpty)) {
      try {
        await JwApi.checkMediaUpdate(this);
      } catch (_) {}

      if ((remoteFiles == null || remoteFiles!.isEmpty) && (fileUrl == null || fileUrl!.isEmpty)) {
        showBottomMessage('Impossible de récupérer la mise à jour'); // TODO i18n
        return false;
      }
    }

    if(!isDownloadingNotifier.value) {
      progressNotifier.value = 0;
      isDownloadingNotifier.value = true;
      // Pas de isDownloadedNotifier = false : l'ancienne version est toujours téléchargée pendant la
      // mise à jour (sinon l'item disparaît de la liste des téléchargements).

      final cancelToken = CancelToken();
      _cancelToken = cancelToken;

      _updateOperation = CancelableOperation.fromFuture(
        downloadMedia(context, this, fileUrl, mediasFilesData ?? remoteFiles, cancelToken, true, resolution: remoteFileIndex),
        onCancel: () {
          isDownloadingNotifier.value = false;
          isDownloadedNotifier.value = true;
          hasUpdateNotifier.value = true;
          progressNotifier.value = 0;
          // Annuler la notification
          NotificationService().cancelNotification(hashCode);
        },
      );

      Media? media = await _updateOperation!.valueOrCancellation();

      if (media != null) {
        isDownloadingNotifier.value = false;
        isDownloadedNotifier.value = true;
        hasUpdateNotifier.value = false;
        progressNotifier.value = 1.0;
        if (lastModified != null) timeStamp = lastModified;
        notifyDownload(i18n().message_catalog_success);

        return true; // <-- SUCCÈS
      }
      else {
        // Téléchargement annulé ou échoué : l'ancienne version est toujours là
        await NotificationService().cancelNotification(hashCode);
        isDownloadingNotifier.value = false;
        if (filePath != null && filePath!.isNotEmpty) {
          isDownloadedNotifier.value = true;
          hasUpdateNotifier.value = true;
        }
        progressNotifier.value = 0;
        return false; // <-- ÉCHEC/ANNULATION
      }
    }
    return false;
  }

  Future<void> cancelUpdate(BuildContext context, {void Function(double progress)? update}) async {
    if (isCommitting) return; // écriture / base de données en cours : trop tard pour annuler
    if (isDownloadingNotifier.value && _cancelToken != null && _updateOperation != null) {
      _cancelToken!.cancel();
      _updateOperation!.cancel();
      _cancelToken = null;
      _updateOperation = null;
      showBottomMessage(i18n().message_update_cancel);
    }
    if (isDownloadingNotifier.value) {
      isDownloadingNotifier.value = false;
      isDownloadedNotifier.value = true;
      hasUpdateNotifier.value = true;
      progressNotifier.value = 0;
    }
  }

  Future<void> remove(BuildContext context, {bool silent = false}) async {
    progressNotifier.value = -1;
    await removeMedia(this);

    imagePath = null;
    filePath = null;
    isDownloadingNotifier.value = false;
    isDownloadedNotifier.value = false;
    hasUpdateNotifier.value = false;
    progressNotifier.value = 0;

    if (!silent) showBottomMessage(i18n().message_delete_item(title));
  }

  /// Dit à l'utilisateur qu'une mise à jour existe (comme pour les publications).
  /// Vérifie ce média auprès de l'API s'il ne l'a pas encore été.
  Future<void> notifyIfUpdateAvailable(BuildContext context) async {
    if (!isDownloadedNotifier.value || isDownloadingNotifier.value) return;

    final Color primary = Theme.of(context).primaryColor;

    if (!hasUpdateNotifier.value && !updateChecked) {
      updateChecked = true;
      try {
        await JwApi.checkMediaUpdate(this);
      } catch (_) {}
    }
    if (!hasUpdateNotifier.value) return;

    showBottomMessageWithAction(
      'Une mise à jour est disponible : $title', // TODO i18n
      SnackBarAction(
        label: i18n().action_update.toUpperCase(),
        textColor: primary,
        onPressed: () {
          BuildContext ctx = context;
          try {
            ctx = GlobalKeyService.mainPageKey.currentState!.getCurrentState().context;
          } catch (_) {}
          update(ctx);
        },
      ),
    );
  }

  Future<void> showPlayer(BuildContext context, {Duration initialPosition = Duration.zero, List<Media> medias, bool playNow});

  /// Une mise à jour est disponible : vérifiée auprès de l'API (notifier)
  /// ou déduite des ModifiedDateTime (hasUpdate()). Source unique pour les widgets.
  bool get updateAvailable => hasUpdateNotifier.value || hasUpdate();

  bool hasUpdate() {
    if (lastModified == null || timeStamp == null) {
      return false;
    }

    // Comparaison à la seconde près : la base stocke les ModifiedDateTime sans fraction de seconde
    // (normalizeModifiedDateTime), alors que l'API peut en renvoyer une.
    final DateTime? lastModDate = _toSeconds(lastModified!);
    final DateTime? pubDate = _toSeconds(timeStamp!);
    if (lastModDate == null || pubDate == null) return false;

    return lastModDate.isAfter(pubDate);
  }

  static DateTime? _toSeconds(String value) {
    final d = DateTime.tryParse(value)?.toUtc();
    if (d == null) return null;
    return DateTime.utc(d.year, d.month, d.day, d.hour, d.minute, d.second);
  }

  String getCategoryName() {
    return primaryCategoryName.isNotEmpty ? primaryCategoryName : primaryCategoryKey;
  }

  String get mepsLanguageSymbol => mepsLanguage.symbol;

  String getUniqueKey() {
    String type = this is Audio ? "AUDIO" : "VIDEO";
    return '${keySymbol ?? ''}_${documentId ?? 0}_${bookNumber ?? 0}_${issueTagNumber ?? 0}_${track ?? 0}_${mepsLanguage.symbol}_$type';
  }

  Future<String> getNaturalKey() async {
    if(naturalKey != null && naturalKey!.isNotEmpty) {
      return naturalKey!;
    }
    else {
      final media = await MediatorDatabase().getMediaItem(keySymbol: keySymbol, documentId: documentId, issueTagNumber: issueTagNumber, track: track, mepsLanguage: mepsLanguage.symbol, isVideo : this is! Audio);
      naturalKey = media?.naturalKey;
      return media?.naturalKey ?? '';
    }
  }
}