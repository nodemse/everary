import 'package:everary/core/utils/network_utils.dart';
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/media/playback_queue.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/data/databases/pub_collections_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/video/models/video_player_core_media.dart';
import 'package:everary/features/video/pages/video_player_page.dart';
import 'package:everary/features/video/widgets/playlist_marker_panel.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// File de lecture d'une playlist. Elle est indépendante de la page : elle est
/// partagée avec la fenêtre flottante quand le lecteur est réduit.
class PlaylistQueue extends IndexedPlaybackQueue {
  @override
  final List<PlaylistItem> items;

  PlaylistQueue(this.items, int startIndex) : super(items.length, startIndex);

  /// L'action de fin est modifiable dans une playlist (sélecteur du lecteur + prise en compte à la fin).
  @override
  bool get supportsEndAction => true;

  @override
  int get endAction => items[index].endAction ?? 0;

  @override
  Future<void> setEndAction(int value) =>
      UserdataDatabase().updateEndActionPlaylistItem(items[index], value);

  @override
  String? get nextTitle => hasNext ? items[index + 1].label : null;

  @override
  Future<VideoPlayerCoreMedia?> resolveAt(int index) =>
      resolvePlaylistItem(items[index]);
}

/// Résout le premier élément puis affiche le lecteur (VideoPlayerPage) avec la file de lecture.
class PlaylistPlayerPage extends StatefulWidget {
  final List<PlaylistItem> items;
  final int startIndex;

  const PlaylistPlayerPage({
    super.key,
    required this.items,
    this.startIndex = 0,
  });

  @override
  State<PlaylistPlayerPage> createState() => _PlaylistPlayerPageState();
}

class _PlaylistPlayerPageState extends State<PlaylistPlayerPage> {
  late final PlaylistQueue _queue;
  VideoPlayerCoreMedia? _first;

  @override
  void initState() {
    super.initState();
    _queue = PlaylistQueue(widget.items, widget.startIndex);
    _resolveFirst();
  }

  Future<void> _resolveFirst() async {
    final resolved = await _queue.resolveAt(_queue.index);
    if (mounted) setState(() => _first = resolved);
  }

  @override
  Widget build(BuildContext context) {
    final first = _first;
    if (first == null) {
      return Scaffold(
        backgroundColor: AppColors.black,
        body: getLoadingWidget(Theme.of(context).primaryColor),
      );
    }

    return VideoPlayerPage(
      media: first.media,
      initialCoreMedia: first,
      queue: _queue,
    );
  }
}

Duration? _ticksToDuration(int? ticks) {
  if (ticks == null || ticks <= 0) return null;
  return Duration(microseconds: ticks ~/ 10); // 1 tick = 100 ns
}

Future<VideoPlayerCoreMedia?> resolvePlaylistItem(PlaylistItem item) async {
  final location = item.location;
  final independentMedia = item.independentMedia;

  // Bornes de découpe
  final Duration? trimStart = _ticksToDuration(item.startTrimOffsetTicks);
  Duration? trimEnd = _ticksToDuration(item.endTrimOffsetTicks);
  if (trimStart != null && trimEnd != null && trimEnd <= trimStart) {
    trimEnd = null;
  }

  final Duration? ticksDuration = _ticksToDuration(item.durationTicks);
  final double durationSeconds = ticksDuration?.inSeconds.toDouble() ?? 0.0;

  // ── Vidéo en langue des signes (Location de publication + marqueurs) ─────
  // Lien avec l'API comme dans le lecteur de langue des signes : clés de la vidéo, jamais de documentId.
  // Tout est dans les marqueurs (PlaylistItemMarker) : de début du premier à fin du dernier.
  final signLanguage = await UserdataDatabase().getPlaylistItemSignLanguage(
    item.playlistItemId,
  );
  if (signLanguage != null) {
    final Video video = await SignLanguageRepository.videoFromLocation(
      signLanguage.location,
      title: item.label,
    );

    Duration? markersStart;
    Duration? markersEnd;
    for (final marker in signLanguage.markers) {
      final Duration start =
          _ticksToDuration(marker['StartTimeTicks'] as int?) ?? Duration.zero;
      final Duration length =
          _ticksToDuration(marker['DurationTicks'] as int?) ?? Duration.zero;
      final Duration end = start + length;
      if (markersStart == null || start < markersStart) markersStart = start;
      if (length > Duration.zero && (markersEnd == null || end > markersEnd)) {
        markersEnd = end;
      }
    }

    final coreMedia = VideoPlayerCoreMedia(
      media: video,
      trimStart: markersStart,
      trimEnd:
          markersEnd != null &&
              markersStart != null &&
              markersEnd > markersStart
          ? markersEnd
          : null,
    );

    // Vidéo complète : le panneau des marqueurs s'affiche. Un élément qui vient d'un marqueur n'en a pas.
    if (signLanguage.markers.isEmpty) {
      final info = await _loadSignLanguageInfo(signLanguage.location);
      if (info != null) signLanguagePlaylistInfo[coreMedia] = info;
    }

    return coreMedia;
  }

  // ── Média issu d'une publication / JW.org ────────────────────────────────
  if (location != null && !location.isNull()) {
    Media? media = await MediatorDatabase().getMediaItem(
      keySymbol: location.keySymbol,
      track: location.track,
      documentId: location.mepsDocumentId,
      issueTagNumber: location.issueTagNumber,
      mepsLanguage: location.mepsLanguageId,
      isVideo: location.type == 3,
    );

    if (media == null) {
      if (location.type == 3) {
        media = Video(
          title: item.label ?? 'Video',
          duration: durationSeconds,
          keySymbol: location.keySymbol,
          issueTagNumber: location.issueTagNumber,
          mepsLanguage:
              MepsLanguages.fromId(location.mepsLanguageId) ??
              EverarySettings().libraryLanguage.value,
          documentId: location.mepsDocumentId,
          track: location.track,
        );
      } else if (location.type == 2) {
        media = Audio(
          title: item.label ?? 'Audio',
          duration: durationSeconds,
          keySymbol: location.keySymbol,
          issueTagNumber: location.issueTagNumber,
          mepsLanguage:
              MepsLanguages.fromId(location.mepsLanguageId) ??
              EverarySettings().libraryLanguage.value,
          documentId: location.mepsDocumentId,
          track: location.track,
        );
      }
    }

    media ??= Video(title: item.label ?? 'Média', duration: durationSeconds);

    return VideoPlayerCoreMedia(
      media: media,
      trimStart: trimStart,
      trimEnd: trimEnd,
    );
  }

  // ── Fichier personnel (image / vidéo / audio) ───────────────────────────
  if (independentMedia != null && !independentMedia.isNull()) {
    final String? filePath = independentMedia.getMediaFile()?.path;

    if (independentMedia.mimeType?.contains('image') == true &&
        filePath != null) {
      final Duration imgDuration = ticksDuration ?? const Duration(seconds: 4);

      final fakeImage = Video(
        title: item.label ?? 'Image',
        duration: imgDuration.inSeconds.toDouble(),
        filePath: filePath,
      );
      fakeImage.isDownloadedNotifier.value = true;

      return VideoPlayerCoreMedia(
        media: fakeImage,
        imagePath: filePath,
        imageDuration: imgDuration,
      );
    }

    final fakeMedia = Video(
      title: item.label ?? 'Média',
      duration: durationSeconds,
      filePath: filePath,
    );
    fakeMedia.isDownloadedNotifier.value = filePath != null;

    return VideoPlayerCoreMedia(
      media: fakeMedia,
      trimStart: trimStart,
      trimEnd: trimEnd,
    );
  }

  return VideoPlayerCoreMedia(
    media: Video(title: item.label ?? 'Média', duration: durationSeconds),
  );
}

/// Marqueurs (VideoMarker) de la vidéo d'une Location de playlist, lus dans la publication téléchargée.
/// null si la publication n'est pas disponible : la vidéo se lit alors sans panneau.
Future<SignLanguageVideoInfo?> _loadSignLanguageInfo(
  Map<String, dynamic> location,
) async {
  try {
    int? asInt(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}');

    final int? book = asInt(location['BookNumber']);
    final int? chapter = asInt(location['ChapterNumber']);
    final int? documentId = asInt(location['DocumentId']);
    final int? languageId = asInt(location['MepsLanguage']);
    final String keySymbol = (location['KeySymbol'] ?? '').toString();
    if (languageId == null) return null;

    final bool isBible =
        book != null && book != 0 && chapter != null && chapter != 0;

    final Publication? publication = isBible
        ? await PubCollectionsDatabase().getBibleBookFromAvailable(
            book,
            keySymbol,
            languageId,
          )
        : (documentId == null
              ? null
              : await PubCollectionsDatabase().getDocumentFromAvailable(
                  documentId,
                  languageId,
                ));
    if (publication == null || !publication.isDownloadedNotifier.value) {
      return null;
    }

    if (publication.documentsManager == null) {
      publication.documentsManager = isBible
          ? DocumentsManager(
              publication: publication,
              initBookNumber: book,
              initChapterNumber: chapter,
            )
          : DocumentsManager(
              publication: publication,
              initMepsDocumentId: documentId,
            );
      await publication.documentsManager!.initializeDatabaseAndData();
    }

    final dm = publication.documentsManager!;
    final int index = isBible
        ? dm.getIndexFromBookNumberAndChapterNumber(book, chapter)
        : dm.getIndexFromMepsDocumentId(documentId!);
    if (index < 0) return null;

    final info = await SignLanguageRepository.findForDocument(
      publication,
      dm.getDocumentAt(index),
    );
    return (info == null || info.markers.isEmpty) ? null : info;
  } catch (e) {
    debugPrint('Panneau des marqueurs indisponible : $e');
    return null;
  }
}

enum _StreamChoice { cancel, downloadedOnly, once }

/// Vrai si l'élément peut être lu sans internet (image, fichier perso ou média téléchargé).
Future<bool> _isAvailableOffline(PlaylistItem item) async {
  try {
    final core = await resolvePlaylistItem(item);
    if (core == null) return false;
    if (core.isImage) return true;
    final media = core.media;
    return media.isDownloadedNotifier.value && media.filePath != null;
  } catch (_) {
    return false;
  }
}

Future<_StreamChoice> _askStreamChoice(
  BuildContext context, {
  required String title,
  required String message,
  required bool allowOnce,
}) async {
  _StreamChoice choice = _StreamChoice.cancel;

  await showAppDialog<void>(
    context: context,
    titleText: title,
    contentText: message,
    buttonDirection: Axis.vertical,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_play_downloaded.toUpperCase(),
        closeDialog: false,
        onPressed: (buildContext) {
          choice = _StreamChoice.downloadedOnly;
          Navigator.of(buildContext).pop();
        },
      ),
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: false,
        onPressed: (buildContext) => Navigator.of(buildContext).pop(),
      ),
      if (allowOnce)
        AppDialogButton(
          label: i18n().action_just_once_uppercase,
          closeDialog: false,
          onPressed: (buildContext) {
            choice = _StreamChoice.once;
            Navigator.of(buildContext).pop();
          },
        ),
    ],
  );

  return choice;
}

// ─────────────────────────────────────────────────────────────────────────────
// Fonction utilitaire
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showPlaylistPlayer(
  List<PlaylistItem> playlist, {
  int startIndex = 0,
  bool randomMode = false,
  BuildContext? context,
}) async {
  if (playlist.isEmpty) {
    debugPrint('⚠️ Playlist vide — lecture annulée');
    return;
  }

  List<PlaylistItem> effectivePlaylist = List.from(playlist);

  if (randomMode) {
    effectivePlaylist.shuffle();
  }

  int effectiveStart = startIndex.clamp(0, effectivePlaylist.length - 1);

  // ── Connexion : hors ligne ou données mobiles non autorisées ─────────────
  final List<ConnectivityResult> connectivity = await currentConnectivity();
  final bool offline = connectivity.contains(ConnectivityResult.none);
  final bool blockedCellular =
      !offline &&
      connectivity.contains(ConnectivityResult.mobile) &&
      !connectivity.contains(ConnectivityResult.wifi) &&
      !connectivity.contains(ConnectivityResult.ethernet) &&
      !EverarySettings().streamUsingCellularData;

  final BuildContext? ctx =
      context ??
      GlobalKeyService.mainPageKey.currentState?.getCurrentState().context;

  if ((offline || blockedCellular) && ctx != null && ctx.mounted) {
    final List<bool> available = await Future.wait(
      effectivePlaylist.map(_isAvailableOffline),
    );

    // On ne demande rien si tout est déjà téléchargé / local.
    if (available.contains(false)) {
      if (!ctx.mounted) return;

      final _StreamChoice choice = await _askStreamChoice(
        ctx,
        title: offline
            ? i18n().message_no_internet_connection_title
            : i18n().settings_stream_over_cellular,
        message: offline
            ? i18n().message_no_internet_connection
            : i18n().message_no_wifi_connection_missing_items,
        allowOnce: !offline,
      );

      if (choice == _StreamChoice.cancel) return;

      if (choice == _StreamChoice.downloadedOnly) {
        final PlaylistItem startItem = effectivePlaylist[effectiveStart];
        final List<PlaylistItem> downloaded = [
          for (int i = 0; i < effectivePlaylist.length; i++)
            if (available[i]) effectivePlaylist[i],
        ];

        if (downloaded.isEmpty) {
          showBottomMessage(i18n().playlist_no_downloaded_items);
          return;
        }

        effectivePlaylist = downloaded;
        final int idx = downloaded.indexOf(startItem);
        effectiveStart = idx < 0 ? 0 : idx;
      }
      // _StreamChoice.once : on lit tout en streaming, cette fois seulement.
    }
  }

  showPage(
    PlaylistPlayerPage(items: effectivePlaylist, startIndex: effectiveStart),
  );
}
