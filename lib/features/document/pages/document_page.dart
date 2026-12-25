import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'package:everary/features/jwhub/jwhub_docs_page.dart';
import 'package:everary/features/jwhub/jwhub_reader.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/workship/pages/meeting_program.dart';
import 'package:everary/features/study/verse_tools.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/data/jwpub/verse_study_queries.dart';
import 'package:everary/shared/actions/dialog_audio_actions.dart';
import 'package:everary/shared/services/bars_scroll.dart';
import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/data/databases/userdata_undo_service.dart';
import 'package:flutter/services.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/media/marker.dart';
import 'package:everary/features/video/widgets/marker_attachement_actions.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/data/databases/media_collections_database.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/uri/uri_handler.dart';
import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/models/userdata/location.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/jwpub/bible_chapter_queries.dart';
import 'package:everary/data/jwpub/bible_verse_queries.dart';
import 'package:everary/data/jwpub/jwpub_popup_content.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/online/jworg_service.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/data/models/userdata/bookmark.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/shared/actions/floating_video_actions.dart';
import 'package:everary/features/document/widgets/document_controls_overlay.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/notes/utils/tag_filter.dart';
import 'package:everary/features/predication/controllers/reading_session_actions.dart';
import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/confirm_dialog.dart';
import 'package:everary/shared/dialogs/download_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/publication_dialogs.dart';
import 'package:everary/shared/widgets/loading_widget.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/actions/note_webview_actions.dart';

class DocumentPage extends StatefulWidget {
  final Publication publication;
  final int mepsDocumentId;
  final int? startBlockIdentifierId;
  final int? endBlockIdentifierId;
  final String? textTag;
  final int? bookNumber;
  final int? chapterNumber;
  final int? lastBookNumber;
  final int? lastChapterNumber;
  final int? firstVerseNumber;
  final int? lastVerseNumber;
  final List<String> wordsSelected;

  /// Audio dont le passage chanté / lu doit être suivi dans la page (ex. paroles d'un cantique
  /// ouvertes depuis jw.org) : pendant sa lecture, le paragraphe en cours est mis en évidence.
  final Audio? followAudio;

  /// Titre initial à afficher (ex. titre de l'extrait) en attendant le chargement de la page.
  final String? initialTitle;

  /// Alertes d'information : mêmes pages que les articles, mais le menu se limite à
  /// langue, historique et taille du texte.
  final bool isAlert;

  /// Ouvert depuis la page Culte : le titre propose le calendrier (semaine par jour) pour les réunions.
  final bool fromWorkship;

  const DocumentPage({
    super.key,
    required this.publication,
    required this.mepsDocumentId,
    this.isAlert = false,
    this.startBlockIdentifierId,
    this.endBlockIdentifierId,
    this.textTag,
    this.bookNumber,
    this.chapterNumber,
    this.lastBookNumber,
    this.lastChapterNumber,
    this.firstVerseNumber,
    this.lastVerseNumber,
    this.wordsSelected = const [],
    this.followAudio,
    this.initialTitle,
    this.fromWorkship = false,
  });

  // Constructeur nommé pour une Bible
  const DocumentPage.bible({
    Key? key,
    required Publication bible,
    required int bookNumber,
    required int chapterNumber,
    int? lastBookNumber,
    int? lastChapterNumber,
    int? firstVerseNumber,
    int? lastVerseNumber,
    List<String> wordsSelected = const [],
  }) : this(
         key: key,
         publication: bible,
         mepsDocumentId: 0,
         bookNumber: bookNumber,
         chapterNumber: chapterNumber,
         lastBookNumber: lastBookNumber,
         lastChapterNumber: lastChapterNumber,
         firstVerseNumber: firstVerseNumber,
         lastVerseNumber: lastVerseNumber,
         wordsSelected: wordsSelected,
       );

  @override
  DocumentPageState createState() => DocumentPageState();
}

class DocumentPageState extends State<DocumentPage>
    with SingleTickerProviderStateMixin, RouteAware, WidgetsBindingObserver {
  /* CONTROLLER */
  late WebviewPlusController _controller;

  /// Page de paroles (followAudio) sans aucun texte : affiche « Aucune parole » avec un logo
  /// (même rendu que la page des sous-titres).
  final ValueNotifier<bool> _noLyricsNotifier = ValueNotifier(false);

  final GlobalKey<LoadingWidgetState> loadingKey =
      GlobalKey<LoadingWidgetState>();
  final GlobalKey<DocumentControlsOverlayState> controlsKey =
      GlobalKey<DocumentControlsOverlayState>();

  final List<int> _pageHistory = []; // Historique des pages visitées
  int _currentPageHistory = 0;

  int? lastDocumentId;
  int? lastBookId;
  int? lastChapterId;
  int lastBlockId = 0;

  bool insertBlockIdentifier = false;

  // Données de la 1re page préparées PENDANT le démarrage de la WebView
  // (avant : calculées seulement après onDOMContentLoaded).
  Future<Map<String, dynamic>>? _firstPageDataFuture;
  int _firstPageDataIndex = -1;

  StreamSubscription<mk.Playlist?>? _playlistSub;
  StreamSubscription<Duration>? _positionSub;

  late BlockRangesController _blockRangesController;
  late NotesController _notesController;
  late TagsController _tagsController;

  // La WebView est créée (le contrôleur `late` peut être utilisé) / la page JS a fini son init
  bool _controllerReady = false;
  String? _lastInsetsPayload;
  Timer? _notesDebounce;
  Timer? _insetsTimer;
  Timer? _insetsTimer2;
  bool _isOpeningPublicationLink = false;

  /// Session « en ligne » du mode hors ligne tenue par cette page (voir enterOnlineSession).
  bool _offlineSessionHeld = false;

  /// Session « dialogue ouvert » du mode hors ligne (voir enterOnlineSession).
  bool _dialogSessionHeld = false;

  @override
  void initState() {
    super.initState();
    _blockRangesController = context.read<BlockRangesController>();
    _notesController = context.read<NotesController>();
    _tagsController = context.read<TagsController>();
    // Plus chargés au démarrage : demandés ici (idempotent, instantané s'ils sont déjà chargés).
    _notesController.loadNotes();
    _tagsController.loadTags();

    // Rotation / changement d'insets : la sidebar et les dialogues JS doivent suivre l'app bar et la bottom nav bar
    WidgetsBinding.instance.addObserver(this);
    WebViewSettingsService().keepSystemBars.addListener(_pushSystemInsets);
    GlobalKeyService.everaryAppKey.currentState?.globalFixedKeyboardHeight.addListener(_pushKeyboardInset);

    // Lecture en ligne : la liste des documents est remplacée quand le reste de la publication arrive
    final dm = widget.publication.documentsManager;
    if (dm != null && dm.online) {
      _onlineDm = dm;
      dm.onlineListVersion.addListener(_onOnlineListChanged);
      // Document en ligne déjà accepté : versets, images, liens… ne redemandent plus (mode hors ligne)
      _offlineSessionHeld = true;
      enterOnlineSession();
    }

    _prepareFirstPageData();
    init();
  }

  DocumentsManager? _onlineDm;

  // ── Versions de la liste des documents (lecture en ligne) ─────────────────────────────
  // Le JS désigne les pages par POSITION. Quand WOL réordonne la liste, une position ne désigne plus le même
  // document : chaque message du JS (getPage, getUserdata, changePageAt) porte donc la version de la liste qu'il
  // connaît, et Dart retrouve le document dans la liste de CETTE version (jamais dans la liste actuelle).
  int _listVersion = 0;
  final Map<int, List<Document>> _listSnapshots = {};
  bool _jsListInitialized = false;

  /// Enregistre la liste actuelle sous un nouveau numéro de version (celui que le JS recevra avec elle).
  int _snapshotDocumentList() {
    final dm = widget.publication.documentsManager!;
    final int version = ++_listVersion;
    _listSnapshots[version] = List<Document>.of(dm.documents);
    _listSnapshots.removeWhere((v, _) => v < version - 6); // on ne garde que les dernières versions
    return version;
  }

  /// Position, dans la liste ACTUELLE, du document que le JS désigne par [jsIndex] dans la liste [version].
  int _resolveJsIndex(int jsIndex, dynamic version) {
    final dm = widget.publication.documentsManager;
    if (dm == null || version is! int) return jsIndex;
    final snapshot = _listSnapshots[version];
    if (snapshot == null || jsIndex < 0 || jsIndex >= snapshot.length) return jsIndex;
    final int real = dm.documents.indexOf(snapshot[jsIndex]);
    return real == -1 ? jsIndex : real;
  }

  /// La liste des documents en ligne a été remplacée (ordre de lecture complet) : le JS reçoit le
  /// nouvel index de la page affichée, le nouveau nombre de documents et la nouvelle version, et recharge les voisines.
  void _onOnlineListChanged() {
    final dm = _onlineDm;
    // Avant l'initialisation du JS, rien à prévenir : initFromFlutter enverra la liste à jour
    if (!mounted || dm == null || !_controllerReady || !_jsListInitialized) return;
    final int index = dm.selectedDocumentId;
    final int max = dm.documents.length - 1;
    if (index < 0 || index > max) return;
    final int version = _snapshotDocumentList();
    _controller
        .evaluateJavascript('updateDocumentList($index, $max, $version);')
        .catchError((Object e) => AppLogger.logger.w('updateDocumentList a échoué : $e'));
  }

  /// Recharge la webview avec le contenu actuel du document (ex. alertes dans une autre langue).
  /// Les données de la 1re page préparées au démarrage sont périmées : on les jette, sinon le
  /// rechargement réinjecterait l'ancien contenu.
  Future<void> reloadContent() async {
    _firstPageDataFuture = null;
    _firstPageDataIndex = -1;
    await _controller.reload();
  }

  void _prepareFirstPageData() {
    final dm = widget.publication.documentsManager;
    if (dm == null) return;

    _firstPageDataIndex = dm.selectedDocumentId;
    final future = _getPageData(_firstPageDataIndex);
    _firstPageDataFuture = future;
    // Marque l'erreur comme gérée ici ; elle sera relancée au moment du await.
    future.catchError((_) => <String, dynamic>{});
  }

  @override
  void dispose() {
    if (_dialogSessionHeld) {
      _dialogSessionHeld = false;
      leaveOnlineSession();
    }
    if (_offlineSessionHeld) {
      _offlineSessionHeld = false;
      leaveOnlineSession();
    }
    _onlineDm?.onlineListVersion.removeListener(_onOnlineListChanged);
    _noLyricsNotifier.dispose();
    WebViewSettingsService().keepSystemBars.removeListener(_pushSystemInsets);
    GlobalKeyService.everaryAppKey.currentState?.globalFixedKeyboardHeight.removeListener(_pushKeyboardInset);
    WidgetsBinding.instance.removeObserver(this);
    _notesDebounce?.cancel();
    _insetsTimer?.cancel();
    _insetsTimer2?.cancel();
    _playlistSub?.cancel();
    _positionSub?.cancel();
    _notesController.removeListener(_updateNotesListener);
    _tagsController.removeListener(_updateTagsListener);
    super.dispose();
  }

  // ───────────────────────── Rotation / insets ─────────────────────────
  // Avant : `updateSystemInsets` (JS) n'était JAMAIS appelée. TOP_PADDING / APPBAR_FIXED_HEIGHT / BOTTOMNAVBAR_FIXED_HEIGHT
  // restaient figés aux valeurs de l'init (portrait) : après rotation, la sidebar du WebView ignorait l'app bar et la
  // bottom nav bar et passait derrière elles.
  @override
  void didChangeMetrics() {
    if (!_controllerReady) return;
    // La rotation se termine en plusieurs temps (MediaQuery puis layout de la WebView) : deux passages
    _insetsTimer?.cancel();
    _insetsTimer2?.cancel();
    // 1) tout de suite, après le frame courant (les insets de la plateforme sont déjà à jour) : la sidebar suit
    //    l'app bar sans décalage visible ; 2) confirmation une fois la rotation terminée (envoi ignoré si rien n'a changé)
    WidgetsBinding.instance.addPostFrameCallback((_) => _pushSystemInsets());
    _insetsTimer2 = Timer(const Duration(milliseconds: 300), _pushSystemInsets);
  }

  // L'app est en `adjustNothing` : la WebView n'est jamais redimensionnée par le clavier et window.visualViewport ne
  // bouge pas. Flutter (qui connaît la hauteur du clavier) la transmet donc à la page, qui y cale la fenêtre ancrée
  // en bas, les fenêtres flottantes et le curseur de la note en cours de saisie.
  double _sentKeyboardInset = -1;
  Future<void> _pushKeyboardInset() async {
    if (!mounted || !_controllerReady) return;
    final double kb = GlobalKeyService.everaryAppKey.currentState?.globalFixedKeyboardHeight.value ?? 0.0;
    if ((kb - _sentKeyboardInset).abs() < 1) return;
    _sentKeyboardInset = kb;
    try {
      await _controller.evaluateJavascript('typeof setKeyboardInset === "function" && setKeyboardInset(${kb.round()});');
    } catch (_) {}
  }

  Future<void> _pushSystemInsets() async {
    if (!mounted || !_controllerReady) return;
    // Valeurs COURANTES lues sur la vue (et non figées à l'init) : en paysage, la barre d'état / les encoches changent
    final Map<String, dynamic> insets = {
      'keepSystemBars': WebViewSettingsService().keepSystemBars.value,
      'topPadding': AppDimensions.getTopPadding(),
      'bottomPadding': AppDimensions.getBottomPadding(),
      'appBarHeight': kToolbarHeight,
      'bottomNavBarHeight': AppDimensions.bottomNavBarHeight() > 0 ? kBottomNavigationBarHeight - 1 : 0,
      'audioPlayerHeight': kAudioWidgetHeight,
      'noteWidgetHeight': kNoteHeight,
    };
    final String payload = jsonEncode(insets);
    if (payload == _lastInsetsPayload) return; // inchangé : rien à envoyer
    _lastInsetsPayload = payload;
    try {
      await _controller.evaluateJavascript('updateSystemInsets($payload);');
    } catch (e) {
      AppLogger.logger.w('updateSystemInsets a échoué : $e');
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    if (kDebugMode) {
      // Copier le fichier js et le html depuis les assets
      CopyAssets.copyWebAppFolder().then((value) async {
        if (isMobile()) {
          //await WebviewPlusController.clearAllCache();
        }
        await _controller.reload();
        printTime('Rechargement de la page terminée');
      });
    }
  }

  Future<void> init() async {
    // Audio suivi (paroles…) : ses marqueurs se chargent en parallèle de la page
    if (widget.followAudio != null) unawaited(_loadFollowMarkers());
    if (widget.publication.audiosNotifier.value.isEmpty) {
      widget.publication.fetchMedias().then((value) {
        controlsKey.currentState?.refreshWidget();

        Document? doc;
        if (widget.bookNumber != null && widget.chapterNumber != null) {
          doc = widget.publication.documentsManager!.documents.firstWhereOrNull(
            (document) =>
                document.bookNumber == widget.bookNumber &&
                document.chapterNumberBible == widget.chapterNumber,
          );
        } else {
          doc = widget.publication.documentsManager!.documents.firstWhereOrNull(
            (document) => document.mepsDocumentId == widget.mepsDocumentId,
          );
        }

        if (doc != null) {
          List<Map<String, dynamic>> audioMarkersJson = [];

          if (doc.isBibleChapter()) {
            if (widget.publication.audiosNotifier.value.isNotEmpty) {
              final audio = widget.publication.audiosNotifier.value
                  .firstWhereOrNull(
                    (a) =>
                        a.bookNumber == doc!.bookNumber &&
                        a.track == doc.chapterNumberBible,
                  );
              if (audio != null && audio.markers.isNotEmpty) {
                audioMarkersJson = audio.markers
                    .map((m) => m.toJson())
                    .toList();
              }
            }
          } else {
            if (widget.publication.audiosNotifier.value.isNotEmpty) {
              final audio = widget.publication.audiosNotifier.value
                  .firstWhereOrNull((a) => a.documentId == doc!.mepsDocumentId);
              if (audio != null && audio.markers.isNotEmpty) {
                audioMarkersJson = audio.markers
                    .map((m) => m.toJson())
                    .toList();
              }
            }
          }

          //_controller.evaluateJavascript("updateAudios($audioMarkersJson, ${widget.publication.documentsManager!.getIndexFromMepsDocumentId(widget.mepsDocumentId)});");
        }
      });
    }

    // 1. Force la mise à jour immédiate si une playlist est déjà active au montage
    final currentPlaylist = MediaPlayer().player.state.playlist;
    if (currentPlaylist.medias.isNotEmpty && currentPlaylist.index >= 0) {
      _handlePlaylistChange(currentPlaylist);
    }

    // 1️⃣ Écoute des changements de piste (Playlist) via media_kit
    _playlistSub = MediaPlayer().playlistStream.listen((playlist) {
      if (playlist != null) {
        _handlePlaylistChange(playlist);
      }
    });

    // 2️⃣ Écoute du changement de position (Temps écoulé) via media_kit
    _positionSub = MediaPlayer().player.stream.position.listen((position) {
      if (!mounted) return;

      // Audio suivi explicitement (paroles d'un cantique…) : il passe avant les audios de la publication
      if (widget.followAudio != null) {
        _followAudioPosition(position);
        return;
      }

      if (MediaPlayer().player.state.playlist.index < 0 ||
          MediaPlayer().player.state.playlist.medias.isEmpty)
        return;

      // La lecture vocale suit elle-même le texte
      final playing = MediaPlayer().player.state.playlist;
      if (playing.medias[playing.index].extras?['tts'] == true) return;

      // SÉCURITÉ 1 : On évite de travailler si la page charge
      final loadingState = loadingKey.currentState;
      if (loadingState == null || loadingState.isLoadingPage) return;

      // SÉCURITÉ : Si l'audio a été fermé et la liste vidée, on ne fait rien
      if (widget.publication.audiosNotifier.value.isEmpty) return;

      // SÉCURITÉ : On vérifie proprement si le documentsManager est null
      final docManager = widget.publication.documentsManager;
      if (docManager == null) return;

      final currentDoc = docManager.getCurrentDocument();

      if (currentDoc.isBibleChapter()) {
        if (lastBookId != null &&
            lastChapterId != null &&
            lastBookId == currentDoc.bookNumber &&
            lastChapterId == currentDoc.chapterNumberBible) {
          Audio? audio = widget.publication.audiosNotifier.value
              .firstWhereOrNull(
                (audio) =>
                    audio.bookNumber == currentDoc.bookNumber &&
                    audio.track == currentDoc.chapterNumberBible,
              );
          if (audio != null) {
            Marker? marker = audio.markers.firstWhereOrNull(
              (m) => position >= m.startDuration && position < m.endDuration,
            );

            if (marker != null && marker.verseNumber != null) {
              if (marker.verseNumber != lastBlockId) {
                _jumpToBlockId(marker.verseNumber!, marker.verseNumber!);
                lastBlockId = marker.verseNumber!;
              }
            }
          }
        }
      } else {
        if (lastDocumentId != null &&
            lastDocumentId == currentDoc.mepsDocumentId) {
          Audio? audio = widget.publication.audiosNotifier.value
              .firstWhereOrNull(
                (audio) => audio.documentId == currentDoc.mepsDocumentId,
              );
          if (audio != null) {
            Marker? marker = audio.markers.firstWhereOrNull(
              (m) => position >= m.startDuration && position < m.endDuration,
            );

            if (marker != null && marker.mepsParagraphId != null) {
              if (marker.mepsParagraphId != lastBlockId) {
                _jumpToBlockId(
                  marker.mepsParagraphId!,
                  marker.mepsParagraphId!,
                );
                lastBlockId = marker.mepsParagraphId!;
              }
            }
          }
        }
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Audio suivi (followAudio)
  // ---------------------------------------------------------------------------

  List<Marker> _followMarkers = const [];
  int _followLastPid = -1;

  /// Marqueurs de l'audio suivi : ceux de l'objet, sinon la base locale (audio téléchargé), sinon l'API.
  Future<void> _loadFollowMarkers() async {
    final audio = widget.followAudio;
    if (audio == null) return;
    try {
      List<Marker> markers = audio.markers;
      final id = audio.audioId;
      if (markers.isEmpty && audio.isDownloadedNotifier.value && id != null && id > 0) {
        markers = await MediaCollectionsDatabase().getMarkers(id);
      }
      final pub = audio.keySymbol;
      if (markers.isEmpty && pub != null && pub.isNotEmpty && await hasInternetConnection()) {
        markers = await JwApi.fetchAudioMarkers(
          keySymbol: pub,
          langSymbol: audio.mepsLanguage.symbol,
          issueTagNumber: audio.issueTagNumber,
          documentId: audio.documentId,
          track: audio.track,
          bookNumber: audio.bookNumber,
        );
      }
      if (markers.isNotEmpty) audio.markers = markers; // mis en cache sur l'objet
      _followMarkers = markers.where((m) => m.mepsParagraphId != null).toList()
        ..sort((a, b) => a.startDuration.compareTo(b.startDuration));
    } catch (e) {
      AppLogger.logger.w('Marqueurs audio indisponibles : $e');
    }
  }

  /// Vrai si le lecteur joue CET audio (et pas un autre média). L'audio peut venir de
  /// la liste des audios, du bouton casque ou du dialogue des médias (objets différents) :
  /// on compare ce qui identifie le contenu, en ignorant les champs absents d'un côté.
  bool _isFollowAudioPlaying() {
    final a = widget.followAudio;
    final playlist = MediaPlayer().player.state.playlist;
    if (a == null || playlist.index < 0 || playlist.index >= playlist.medias.length) return false;
    final media = playlist.medias[playlist.index];
    // Même fichier → même audio
    if ((a.filePath != null && a.filePath!.isNotEmpty && media.uri == a.filePath) ||
        (a.fileUrl != null && a.fileUrl!.isNotEmpty && media.uri == a.fileUrl)) {
      return true;
    }
    final extras = media.extras;
    if (extras == null) return false;
    bool same(dynamic x, dynamic y) {
      final empty = (dynamic v) => v == null || v == 0 || v == '';
      return empty(x) || empty(y) || x.toString() == y.toString();
    }
    final key = (extras['keySymbol'] ?? '').toString();
    final aKey = a.keySymbol ?? '';
    // sjjm / sjjc / pksjj… partagent les mêmes paroles : seul le préfixe de la série compte
    final keyOk = key == aKey || (key.contains('sjj') && aKey.contains('sjj')) || (key.contains('sn') && aKey.contains('sn'));
    return keyOk &&
        extras['mepsLanguage'] == a.mepsLanguage.symbol &&
        same(extras['track'], a.track) &&
        same(extras['documentId'], a.documentId) &&
        same(extras['bookNumber'], a.bookNumber) &&
        same(extras['issueTagNumber'], a.issueTagNumber) &&
        (extras['track'] ?? extras['documentId']) != null;
  }

  /// Met en évidence et centre le paragraphe en cours (les autres sont atténués), comme les versets.
  void _followAudioPosition(Duration position) {
    if (_followMarkers.isEmpty || !_isFollowAudioPlaying()) return;
    final loadingState = loadingKey.currentState;
    if (loadingState == null || loadingState.isLoadingPage) return;

    final marker = _followMarkers.firstWhereOrNull(
      (m) => position >= m.startDuration && position < m.endDuration,
    );
    final pid = marker?.mepsParagraphId;
    if (pid == null) {
      _followLastPid = -1; // entre deux strophes / relecture : le prochain paragraphe sera repris
      return;
    }
    if (pid == _followLastPid) return;
    _followLastPid = pid;
    _jumpToBlockId(pid, pid);
  }

  void _handlePlaylistChange(mk.Playlist playlist) {
    if (!mounted) return;
    if (playlist.index < 0 || playlist.medias.isEmpty) {
      lastBlockId = -1;
      lastBookId = -1;
      lastChapterId = -1;
      return;
    }

    if (loadingKey.currentState == null ||
        loadingKey.currentState!.isLoadingPage)
      return;

    // SÉCURITÉ : S'assurer que le notifier d'audios contient bien des éléments
    if (widget.publication.audiosNotifier.value.isEmpty) return;

    // SÉCURITÉ : On vérifie proprement si le documentsManager est null
    final docManager = widget.publication.documentsManager;
    if (docManager == null) return;

    final currentDoc = docManager.getCurrentDocument();

    // Récupération du média courant et de ses extras
    final currentMedia = playlist.medias[playlist.index];
    final extras = currentMedia.extras;
    if (extras?['tts'] == true) return;

    if (extras == null) {
      if (currentDoc.isBibleChapter()) {
        if (lastBookId != -1 && lastChapterId != -1) {
          //_jumpToBlockId(-1, -1);
          lastBookId = -1;
          lastChapterId = -1;
        }
      } else {
        if (lastBlockId != -1) {
          //_jumpToBlockId(-1, -1);
          lastBlockId = -1;
        }
      }
      return;
    }

    if (currentDoc.isBibleChapter()) {
      lastBookId = extras['bookNumber'];
      lastChapterId = extras['track'];

      if (widget.publication.documentsManager!.documents.any(
        (document) =>
            document.bookNumber == lastBookId &&
            document.chapterNumberBible == lastChapterId,
      )) {
        int currentIndex = playlist.index;

        if (currentIndex == -1) {
          //_jumpToBlockId(-1, -1);
        } else {
          Audio audio = widget.publication.audiosNotifier.value[currentIndex];
          if (audio.bookNumber != currentDoc.bookNumber ||
              audio.track != currentDoc.chapterNumberBible) {
            _jumpToPage(
              widget.publication.documentsManager!.documents.indexWhere(
                (document) =>
                    document.bookNumber == audio.bookNumber &&
                    document.chapterNumberBible == audio.track,
              ),
            );
          }
        }
      } else if (lastBlockId != -1) {
        _jumpToBlockId(-1, -1);
        lastBlockId = -1;
      }
    } else {
      lastDocumentId = extras['documentId'];

      if (widget.publication.documentsManager!.documents.any(
        (document) => document.mepsDocumentId == lastDocumentId,
      )) {
        int currentIndex = playlist.index;

        if (currentIndex == -1) {
          _jumpToBlockId(-1, -1);
        } else {
          Audio audio = widget.publication.audiosNotifier.value[currentIndex];
          if (audio.documentId != currentDoc.mepsDocumentId) {
            _jumpToPage(
              widget.publication.documentsManager!.documents.indexWhere(
                (document) => document.mepsDocumentId == audio.documentId,
              ),
            );
          }
        }
      } else if (lastBlockId != -1) {
        _jumpToBlockId(-1, -1);
        lastBlockId = -1;
      }
    }
  }

  String? _lastSentNotes;

  // Dans init ou onLoadStop, tu crées des fonctions pour pouvoir les retirer :
  // Écouteur du NotesController : toute création / modification / suppression de note (ici ou depuis un autre écran)
  // est répercutée dans la WebView (icônes, dashboard, onglets, guide de recherche).
  // Avant : la méthode existait mais n'était branchée nulle part, et `updateAllNotesUI` n'existait pas côté JS.
  void _updateNotesListener() {
    if (!mounted || !_controllerReady) return;
    _notesDebounce?.cancel();
    _notesDebounce = Timer(
      const Duration(milliseconds: 120),
      _sendNotesToWebView,
    );
  }

  Future<void> _sendNotesToWebView() async {
    if (!mounted || !_controllerReady) return;
    final notes = _notesController
        .getNotesByItem(
          document: widget.publication.documentsManager!.getCurrentDocument(),
        )
        .map((note) => note.toMap())
        .toList();
    final jsonNotes = jsonEncode(notes);
    if (jsonNotes == _lastSentNotes) return;
    _lastSentNotes = jsonNotes;

    await _controller.evaluateJavascript("updateAllNotesUI($jsonNotes);");
  }

  void _updateTagsListener() {
    if (!mounted) return;
    final tags = _tagsController.tags.map((t) => t.toMap()).toList();
    final jsonTags = jsonEncode(tags);
    _controller.evaluateJavascript("updateTags($jsonTags);");
  }

  Future<void> changePageAt(int index) async {
    if (index <= widget.publication.documentsManager!.documents.length - 1 &&
        index >= 0) {
      widget.publication.documentsManager!.selectedDocumentId = index;

      int? startBlockIdentifier;
      int? endBlockIdentifier;
      String? textTag;
      if (!insertBlockIdentifier) {
        if (widget.publication.documentsManager!
            .getCurrentDocument()
            .isBibleChapter()) {
          startBlockIdentifier = widget.firstVerseNumber;
          endBlockIdentifier = widget.lastVerseNumber;
        } else {
          startBlockIdentifier = widget.startBlockIdentifierId;
          endBlockIdentifier = widget.endBlockIdentifierId;
          textTag = widget.textTag;
        }
        insertBlockIdentifier = true;
      }

      Document currentDocument = widget.publication.documentsManager!
          .getCurrentDocument();
      controlsKey.currentState?.changePageAt(index);
      await currentDocument.changePageAt(
        startBlockIdentifier,
        endBlockIdentifier,
        recordHistory: !widget.isAlert, // les alertes d'info ne vont pas dans l'historique
      );
    }
  }

  List<Map<String, dynamic>> _audioMarkersFor(Document doc) {
    if (widget.publication.audiosNotifier.value.isEmpty) return [];

    final audio = doc.isBibleChapter()
        ? widget.publication.audiosNotifier.value.firstWhereOrNull(
            (a) =>
                a.bookNumber == doc.bookNumber &&
                a.track == doc.chapterNumberBible,
          )
        : widget.publication.audiosNotifier.value.firstWhereOrNull(
            (a) => a.documentId == doc.mepsDocumentId,
          );

    if (audio != null && audio.markers.isNotEmpty) {
      return audio.markers.map((m) => m.toJson()).toList();
    }
    return [];
  }

  /// [full] = true force l'envoi du HTML même pour une page SVG.
  /// Pour une page affichée en SVG, décoder + traiter tout le HTML est inutile
  /// (c'est le plus gros du temps). Il n'est calculé que si l'utilisateur
  /// bascule en mode texte (JS redemande alors la page avec full = true).
  Future<Map<String, dynamic>> _getPageData(
    int index, {
    bool full = false,
  }) async {
    if (index < 0 ||
        index >= widget.publication.documentsManager!.documents.length) {
      return {
        'title': '',
        'html': '',
        'htmlPending': false,
        'className': '',
        'audiosMarkers': '',
        'isBibleChapter': false,
        'link': '',
        'svgs': '',
        'preferredPresentation': 'text',
        'documentPresentation': 'text',
        'hasVideo': false,
      };
    }

    // Publication lue en ligne : le contenu vient de WOL
    if (widget.publication.documentsManager!.online) {
      return _getOnlinePageData(index);
    }

    final doc = widget.publication.documentsManager!.documents[index];

    // SVG d'abord : c'est une petite requête qui décide du reste.
    await doc.fetchSvgs();

    String svgsList = '';
    if (doc.svgs.isNotEmpty) {
      svgsList = doc.svgs
          .map((svg) => '${widget.publication.path}/${svg['FilePath']}')
          .join(',');
    }

    // Choix de l'utilisateur (par symbole de publication) prioritaire sur le preferredPresentation du document
    final bool showsSvgFirst = widget.publication.showsImageFor(
      documentPresentation: doc.preferredPresentation,
      hasSvgs: svgsList.isNotEmpty,
    );
    final bool lite = showsSvgFirst && !full;

    String html = '';
    if (!lite) {
      // Déchiffrement + décompression : dans un isolate pour les gros documents (voir decodeBlobContentsAsync),
      // pour ne pas figer l'interface pendant le chargement.
      if (doc.isBibleChapter()) {
        html = await decodeBlobContentsAsync(
          doc.getChapterContent(),
          widget.publication.hash!,
        );
      } else {
        html = await decodeBlobContentsAsync([
          doc.content!,
        ], widget.publication.hash!);
      }

      html = processImagesHtmlWithPublication(widget.publication, html);
      // Cahier « Vie et ministère » : heures de passage selon la réunion de l'assemblée
      if (widget.publication.keySymbol.startsWith('mwb')) html = await addMeetingTimes(html);
    }

    // Langue des signes : le document (ou chapitre) a une vidéo à marqueurs -> bouton vidéo dans la toolbar
    bool hasVideo = false;
    try {
      hasVideo =
          (await SignLanguageRepository.findForDocument(
            widget.publication,
            doc,
          )) !=
          null;
    } catch (_) {}

    return {
      'title': doc.getDisplayTitle(),
      'html': html,
      'htmlPending': lite,
      'className': getArticleClass(widget.publication, doc),
      'audiosMarkers': _audioMarkersFor(doc),
      'isBibleChapter': doc.isBibleChapter(),
      'link': '',
      'svgs': svgsList,
      'preferredPresentation': showsSvgFirst ? 'image' : 'text',
      // Présentation "de base" du document (celle de la BDD), pour le bouton de retour côté JS
      'documentPresentation': doc.preferredPresentation == null
          ? 'image'
          : 'text',
      'hasVideo': hasVideo,
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Lecture en ligne (WOL)
  // ─────────────────────────────────────────────────────────────────────────

  /// Images d'une page WOL dans l'ordre d'apparition : <img> et affiches vidéo (div.vjs-poster).
  /// Le texte alt devient le « label » (affiché par le bouton flottant du plein écran).
  List<Multimedia> _wolMultimedias(String html) {
    final result = <Multimedia>[];
    final seen = <String>{};
    final fragment = html_parser.parseFragment(html);

    for (final el in fragment.querySelectorAll(
      'img, .vjs-poster, [data-video]',
    )) {
      String? url;
      String alt = '';

      // Vidéo (data-video="webpubvid://?pub=..&track=..&docid=..&langwritten=.." ) : média vidéo résolu ensuite via le médiateur
      if (el.attributes.containsKey('data-video')) {
        final raw = el.attributes['data-video'] ?? '';
        final q =
            Uri.tryParse(raw)?.queryParameters ?? const <String, String>{};
        if (q.isEmpty || !seen.add('video:$raw')) continue;
        final poster = el.querySelector('img')?.attributes['src'];
        result.add(
          Multimedia(
            id: result.length + 1,
            mimeType: 'video/mp4',
            filePath: poster == null
                ? ''
                : (poster.startsWith('/')
                      ? 'https://wol.jw.org$poster'
                      : poster),
            label:
                (el.attributes['title'] ??
                        el.attributes['aria-label'] ??
                        el.text)
                    .trim(),
            keySymbol: q['pub']?.toLowerCase(),
            track: int.tryParse(q['track'] ?? ''),
            mepsDocumentId: int.tryParse(q['docid'] ?? ''),
            issueTagNumber: int.tryParse(q['issue'] ?? '') ?? 0,
            mepsLanguage: widget.publication.mepsLanguage,
          ),
        );
        continue;
      }

      // Les images d'une vidéo (affiche) sont déjà prises en compte avec la vidéo
      bool insideVideo = false;
      for (dom.Element? p = el.parent; p != null; p = p.parent) {
        if (p.attributes.containsKey('data-video')) {
          insideVideo = true;
          break;
        }
      }
      if (insideVideo) continue;

      if (el.localName == 'img') {
        // Ignore les petites images d'interface (icônes).
        url =
            el.attributes['data-jworg-zoom-src'] ??
            el.attributes['data-img-large-src'] ??
            el.attributes['src'];
        alt = el.attributes['alt'] ?? '';
        if (url == null ||
            (!url.contains('/wol/mp/') &&
                el.attributes['data-img-large-src'] == null &&
                el.attributes['data-jworg-image'] == null))
          continue;
      } else {
        final m = RegExp(
          r'url\((?:&quot;|"|\x27)?([^)"\x27]+?)(?:&quot;|"|\x27)?\)',
        ).firstMatch(el.attributes['style'] ?? '');
        url = m?.group(1);
        alt = el.attributes['aria-label'] ?? el.attributes['title'] ?? '';
      }

      if (url == null || url.isEmpty) continue;
      if (url.startsWith('/')) url = 'https://wol.jw.org$url';
      if (!seen.add(url)) continue;

      result.add(
        Multimedia(
          id: result.length + 1,
          mimeType: 'image/jpeg',
          filePath: url,
          label: alt.trim(),
        ),
      );
    }
    return result;
  }

  /// Même structure que la page hors ligne : DocumentView.js ne voit aucune différence.
  Future<Map<String, dynamic>> _getOnlinePageData(int index) async {
    final dm = widget.publication.documentsManager!;
    final doc = dm.documents[index];

    String html;
    String className;
    String? loadedTitle;
    bool loadFailed = false;
    // Mode image d'un article JW.ORG (#docSubImg) : plus grandes images, traitées comme les SVG
    List<String> imageModeUrls = const [];
    try {
      final page = await dm.loadOnlinePage(index);
      imageModeUrls = page.imageModeUrls;
      // Le titre reçu avec la page fait toujours foi (même si la page vient du cache, où
      // loadOnlinePage ne met pas le document à jour) : il remplace celui de l'extrait.
      // Paroles sans texte : on conserve le titre actuel de la barre d'app
      final bool emptyLyrics =
          widget.followAudio != null && htmlToPlainText(page.innerHtml).trim().isEmpty;
      if (!doc.isBibleChapter() && page.title.isNotEmpty && !emptyLyrics) {
        loadedTitle = page.title;
        doc.title = page.title;
        doc.displayTitle = page.title;
      }
      html = page
          .innerHtml; // sans <article> : le JS enveloppe déjà avec className
      // Le JS enveloppe avec ce className : il faut donc y mettre layout-reading / layout-sidebar
      className = '${page.className} layout-reading layout-sidebar';
      // Images de la page, dans l'ordre du document (plein écran en ligne)
      doc.multimedias = _wolMultimedias(html);
      if (widget.publication.keySymbol.startsWith('mwb')) html = await addMeetingTimes(html);
    } catch (e) {
      final message = const HtmlEscape().convert(
        'Impossible de charger ce contenu en ligne. $e',
      );
      html = '<div class="jwac"><p>$message</p></div>';
      className = 'document html5 jwac layout-reading layout-sidebar';
      loadFailed = true;
    }

    // Paroles : page vide (ou introuvable) → état « Aucune parole »
    if (widget.followAudio != null && dm.selectedDocumentId == index && mounted) {
      _noLyricsNotifier.value = loadFailed || htmlToPlainText(html).trim().isEmpty;
    }

    // Langue des signes en ligne : vidéo + marqueurs de l'API -> bouton vidéo sur les paragraphes (playVideo)
    bool hasVideo = false;
    try {
      hasVideo =
          (await SignLanguageRepository.findForDocument(
            widget.publication,
            doc,
          )) !=
          null;
    } catch (_) {}

    final String title = loadedTitle ?? doc.getDisplayTitle();

    // Mode image : le document « a des SVG » (bouton image / texte de la barre du haut) ;
    // le texte reste la présentation de base, le choix de l'utilisateur (par publication) est prioritaire.
    final bool hadImages = doc.svgs.isNotEmpty;
    doc.svgs = [for (final url in imageModeUrls) {'FilePath': url}];
    doc.preferredPresentation = 'text';
    final bool showsImage = widget.publication.showsImageFor(
      documentPresentation: 'text',
      hasSvgs: imageModeUrls.isNotEmpty,
    );

    // Barre du haut : l'actualise avec le titre reçu (document actuellement affiché uniquement)
    if (dm.selectedDocumentId == index && mounted) {
      if (loadedTitle != null) controlsKey.currentState?.changeTitle([]);
      // Le bouton image / texte apparaît (ou disparaît) selon la présence d'images
      if (hadImages != imageModeUrls.isNotEmpty) controlsKey.currentState?.refreshWidget();
    }

    return {
      'title': title,
      'html': html,
      'htmlPending': false,
      'className': className,
      'audiosMarkers': _audioMarkersFor(doc),
      'isBibleChapter': doc.isBibleChapter(),
      'link': '',
      // URLs absolues des plus grandes images (JS : buildSvgSrc les accepte telles quelles)
      'svgs': imageModeUrls.join(','),
      'preferredPresentation': showsImage ? 'image' : 'text',
      'documentPresentation': 'text',
      'hasVideo': hasVideo,
    };
  }

  Future<Map<String, dynamic>?> _openJwOrgArticleLink(Uri url) async {
    final dm = widget.publication.documentsManager!;
    try {
      final page = await dm.jwOrg.loadArticleUrl(url);
      return await _wolReferenceData(WolResponse(true, [page]));
    } catch (e) {
      AppLogger.logger.w(
        'Lien d’article JW.ORG impossible à ouvrir : $url',
        error: e,
      );
      return null;
    }
  }

  Future<Map<String, dynamic>?> _fetchJwOrgFootnote(String href) async {
    final bibleReference = JwOrgClient.parseBibleFootnoteLink(href);
    if (bibleReference != null) {
      try {
        final dm = widget.publication.documentsManager!;
        final page = await dm.loadOnlinePage(dm.selectedDocumentId);
        final footnote = await dm.jwOrg.loadBibleFootnoteData(
          bibleHtmlApis: page.bibleHtmlApis,
          bible: bibleReference.$1,
          verses: bibleReference.$2,
          footnoteId: bibleReference.$3,
        );
        if (footnote == null ||
            (footnote['content']?.toString().isEmpty ?? true)) {
          AppLogger.logger.w(
            'Note biblique JW.ORG introuvable : ${bibleReference.$3}',
          );
          return null;
        }

        final className = footnote['className']?.toString() ?? 'jwac';
        final dialogClassName = className
            .replaceAll(RegExp(r'\bdocClass-\d+\b'), 'docClass-13')
            .split(RegExp(r'\s+'))
            .where(
              (value) =>
                  value.isNotEmpty &&
                  value != 'layout-reading' &&
                  value != 'layout-sidebar',
            )
            .join(' ');
        return {
          'footnote': {
            'type': 'footnote',
            'content': footnote['content'],
            'className': '$dialogClassName dialog-reading dialog-sidebar',
            'blockRanges': <Map<String, dynamic>>[],
            'notes': <Map<String, dynamic>>[],
          },
        };
      } catch (e) {
        AppLogger.logger.w(
          'Note biblique JW.ORG impossible à charger : ${bibleReference.$3}',
          error: e,
        );
        return null;
      }
    }

    final link = JwOrgClient.parseFootnoteLink(href);
    if (link == null) return null;

    final sourceUrl = link.replace(fragment: '');
    final anchor = link.fragment;
    final page = await widget.publication.documentsManager!.jwOrg
        .loadArticleUrl(sourceUrl);
    final note = html_parser
        .parseFragment(page.innerHtml)
        .querySelector('#$anchor');
    if (note == null) {
      AppLogger.logger.w('Note JW.ORG introuvable : #$anchor dans $sourceUrl');
      return null;
    }

    final className = page.className.replaceAll(
      RegExp(r'\bdocClass-\d+\b'),
      'docClass-13',
    );
    final dialogClassName = className
        .split(RegExp(r'\s+'))
        .where(
          (value) =>
              value.isNotEmpty &&
              value != 'layout-reading' &&
              value != 'layout-sidebar',
        )
        .join(' ');
    return {
      'footnote': {
        'type': 'footnote',
        'content': note.outerHtml,
        'className': '$dialogClassName dialog-reading dialog-sidebar',
        'blockRanges': <Map<String, dynamic>>[],
        'notes': <Map<String, dynamic>>[],
      },
    };
  }

  void _addOnlineMultimedias(Iterable<Multimedia> additions) {
    final dm = widget.publication.documentsManager;
    if (dm?.online != true ||
        dm!.selectedDocumentId < 0 ||
        dm.selectedDocumentId >= dm.documents.length) {
      return;
    }

    final document = dm.getCurrentDocument();
    final knownPaths = document.multimedias
        .map((media) => media.filePath)
        .toSet();
    document.multimedias = [
      ...document.multimedias,
      for (final media in additions)
        if (knownPaths.add(media.filePath)) media,
    ];
  }

  /// Lien WOL (réécrit en `jwpub://p/wol/...` par WolClient.prepareArticleHtml) cliqué dans un article ou un dialogue.
  /// - page déjà dans le lecteur : on y saute (paragraphe / verset visé) ;
  /// - page entière : on ouvre le document / chapitre ;
  /// - sinon (référence, verset, note d'étude) : contenu affiché dans un dialogue.
  Future<Map<String, dynamic>?> _openWolLink(
    String href, {
    dynamic infoPublication,
  }) async {
    final dm = widget.publication.documentsManager!;
    final String path = href.startsWith(wolLinkPrefix)
        ? href.substring(wolLinkPrefix.length)
        : href;
    final ref = WolClient.parseRef(path);
    final int? paragraph = WolClient.paragraphFromFragment(path);

    // Clic depuis un extrait (dialog) : même système que les liens jwpub://p/<LANG>:<docId>
    final bool inDialog = infoPublication != null;
    final int? dialogDocId = infoPublication == null
        ? null
        : int.tryParse('${infoPublication['mepsDocumentId']}');

    // Même document que l'extrait affiché : on se place juste sur le paragraphe, rien n'est ouvert
    if (inDialog &&
        ref.mepsDocumentId != null &&
        ref.mepsDocumentId == dialogDocId) {
      if (paragraph != null) {
        unawaited(
          _jumpToBlockId(paragraph, paragraph, articleId: 'containerDialog'),
        );
      }
      return null;
    }

    // 1. Déjà dans le lecteur
    int index = -1;
    if (ref.isBibleChapter) {
      index = dm.getIndexFromBookNumberAndChapterNumber(
        ref.bookNumber!,
        ref.chapterNumber!,
      );
    } else if (ref.mepsDocumentId != null) {
      index = dm.getIndexFromMepsDocumentId(ref.mepsDocumentId!);
    }
    if (index == -1) index = dm.indexOfOnlinePath(path);

    final bool isRsLink =
        path.contains('/wol/rslink/') || path.contains('/wol/pc/');
    // Liens TC (table des matières) : le path pointe vers le document source mais
    // la réponse contient le document cible -> on doit toujours faire le fetch
    final bool isTcLink = path.contains('/wol/tc/');

    if (index != -1 && !isRsLink && !isTcLink) {
      if (inDialog) {
        // Depuis un extrait : nouvelle page
        unawaited(_openWolPageInNewPage(ref, path, paragraph));
      } else if (index != dm.selectedDocumentId || paragraph != null) {
        // Page principale : changement de page, ou simple centrage du paragraphe (sans await : pas de loader)
        unawaited(
          _jumpToPageClosingDialogs(
            index,
            startBlockId: paragraph,
            endBlockId: paragraph,
          ),
        );
      }
      return null;
    }

    try {
      final response = await dm.wol.fetchResponse(path);

      // Note de bas de page (/wol/fn/) : dialogue « note », sans bandeau noir
      if (path.contains('/wol/fn/') && response.pages.isNotEmpty) {
        final page = response.pages.first;
        return {
          'extractsPublications': [],
          'footnote': {
            'type': 'footnote',
            'content': page.innerHtml,
            'className': '${page.className} dialog-reading dialog-sidebar',
            'blockRanges': [],
            'notes': [],
          },
        };
      }

      // Table des matières (/wol/tc/) : la réponse contient le vrai document cible dans page.url
      // On navigue vers ce document au lieu de l'afficher comme extrait
      if (path.contains('/wol/tc/') && response.pages.isNotEmpty) {
        final page = response.pages.first;
        final targetUrl = page.url;
        final targetDocId = page.mepsDocumentId;
        if (targetUrl != null && targetUrl.isNotEmpty) {
          final targetRef = WolClient.parseRef(targetUrl);
          // Le paragraphe vient de l'URL cible (ex: /wol/d/.../1102021202#p=5), pas du path TC source
          // Si l'URL cible ne contient pas de fragment/range, on ne sélectionne aucun paragraphe
          final targetParagraph = WolClient.paragraphFromFragment(targetUrl);
          if (targetRef.isReadable) {
            // Chercher le document dans le lecteur actuel
            int targetIndex = -1;
            if (targetRef.mepsDocumentId != null) {
              targetIndex = dm.getIndexFromMepsDocumentId(targetRef.mepsDocumentId!);
            }
            if (targetIndex == -1 && targetDocId != null) {
              targetIndex = dm.getIndexFromMepsDocumentId(targetDocId);
            }
            if (targetIndex != -1) {
              // Document trouvé : navigation interne
              if (inDialog) {
                unawaited(_openWolPageInNewPage(targetRef, targetUrl, targetParagraph));
              } else if (targetIndex != dm.selectedDocumentId || targetParagraph != null) {
                unawaited(_jumpToPageClosingDialogs(targetIndex, startBlockId: targetParagraph, endBlockId: targetParagraph));
              }
              return null;
            }
            // Document non trouvé : ouvrir dans une nouvelle page
            if (!mounted) return null;
            unawaited(_openWolPageInNewPage(targetRef, targetUrl, targetParagraph));
            return null;
          }
        }
      }

      // Page entière (pas un extrait) vers un document ou un chapitre : on l'ouvre (sans bloquer le handler)
      if (!response.fromItems && !isRsLink && ref.isReadable) {
        if (!mounted) return null;
        unawaited(_openWolPageInNewPage(ref, path, paragraph));
        return null;
      }

      return await _wolReferenceData(response);
    } catch (e) {
      // Lien rslink (HTML au lieu de JSON) : ouvrir le menu de la publication
      AppLogger.logger.i('Lien rslink détecté, ouverture du menu : $path');
      unawaited(_openRsLinkPublication(path));
      return null;
    }
  }

  /// Ouvre le menu d'une publication depuis un lien rslink (/wol/rslink/...?pub=g18&issuedate=201807&lang=F...).
  /// Si la publication est téléchargée, elle s'ouvre en local ; sinon en ligne.
  Future<void> _openRsLinkPublication(String path) async {
    // Fermer les dialogues avant d'ouvrir la nouvelle page
    await _closeDialogsIfPortrait();

    // Parser les paramètres de l'URL
    final uri = Uri.tryParse('https://wol.jw.org$path');
    if (uri == null) return;

    final keySymbol = uri.queryParameters['pub'];
    final issueDateStr = uri.queryParameters['issuedate'];
    final langSymbol = uri.queryParameters['lang'];

    if (keySymbol == null || keySymbol.isEmpty) return;

    // Convertir issuedate (YYYYMM) en issueTagNumber (YYYYMM00)
    int issueTagNumber = 0;
    if (issueDateStr != null && issueDateStr.isNotEmpty) {
      if (issueDateStr.length == 6) {
        issueTagNumber = int.tryParse('${issueDateStr}00') ?? 0;
      } else {
        issueTagNumber = int.tryParse(issueDateStr) ?? 0;
      }
    }

    // Trouver la langue
    final mepsLanguage = MepsLanguages.fromSymbol(langSymbol) ??
        widget.publication.mepsLanguage;

    // Chercher la publication dans le catalogue
    Publication? pub = await CatalogDatabase().searchPub(
      keySymbol,
      issueTagNumber,
      mepsLanguage.languageId,
    );

    if (!mounted) return;

    if (pub != null) {
      // Publication trouvée : ouvrir son menu (local si téléchargée, sinon en ligne)
      if (pub.isDownloadedNotifier.value) {
        await showPage(PublicationMenuPage(publication: pub));
      } else {
        await showOnlinePublicationMenu(pub);
      }
    } else {
      // Publication non trouvée dans le catalogue : ouvrir en ligne avec le navigateur
      final fullUrl = Uri.parse('https://wol.jw.org$path');
      await launchUrl(fullUrl, mode: LaunchMode.externalApplication);
    }
  }

  /// Ouvre une page WOL (document / chapitre) dans une NOUVELLE page, en sauvegardant / resynchronisant les dialogues.
  Future<void> _openWolPageInNewPage(
    WolRef ref,
    String path,
    int? paragraph,
  ) async {
    await _saveDialogsState();
    if (!mounted) return;
    if (ref.isBibleChapter) {
      await showPageBibleChapter(
        widget.publication,
        ref.bookNumber!,
        ref.chapterNumber!,
        firstVerse: paragraph,
        lastVerse: paragraph,
      );
    } else {
      await showPageDocument(
        widget.publication,
        ref.mepsDocumentId!,
        startParagraphId: paragraph,
        endParagraphId: paragraph,
        path: path,
      );
    }
    await _syncAfterNavigation();
  }

  /// Symbole de la publication d'une page WOL : /wol/b/r30/lp-f/nwtsty/40/7 -> « nwtsty »,
  /// sinon la classe `pub-xxx` de articleClasses (« pub-lff »).
  String _wolKeySymbol(WolPage page) {
    final fromUrl = RegExp(r'/wol/b/[^/]+/[^/]+/([^/]+)/')
        .firstMatch(page.url ?? '')
        ?.group(1);
    if (fromUrl != null) return fromUrl;
    for (final m in RegExp(
      r'(?:^|\s)pub-([A-Za-z0-9_-]+)',
    ).allMatches(page.className)) {
      final v = m.group(1);
      if (v != null && v.isNotEmpty) return v;
    }
    return widget.publication.keySymbol;
  }

  /// Surlignages + notes d'un verset (ou d'une plage de versets) WOL, comme hors ligne.
  Future<Map<String, dynamic>> _wolVerseUserdata(
    WolPage page,
    String symbol,
  ) async {
    final book = page.book;
    final chapter = page.firstChapter;
    final first = page.firstVerse;
    if (book == null || chapter == null || first == null)
      return {'blockRanges': [], 'notes': []};

    final lastChapter = page.lastChapter ?? chapter;
    final last = page.lastVerse ?? first;
    return _bibleVerseUserdata(
      book: book,
      firstChapter: chapter,
      lastChapter: lastChapter,
      firstVerse: first,
      lastVerse: last,
      symbol: symbol,
      mepsLanguageId: widget.publication.mepsLanguage.languageId,
    );
  }

  Future<Map<String, dynamic>> _bibleVerseUserdata({
    required int book,
    required int firstChapter,
    required int lastChapter,
    required int firstVerse,
    required int lastVerse,
    required String symbol,
    required int mepsLanguageId,
  }) async {
    try {
      final ranges = await UserdataDatabase().getBlockRangesFromChapterNumber(
        book,
        firstChapter,
        lastChapter,
        symbol,
        mepsLanguageId,
        startVerse: firstVerse,
        endVerse: lastVerse,
      );
      final notes = _notesController.getNotesByItem(
        firstBookNumber: book,
        lastBookNumber: book,
        firstChapterNumber: firstChapter,
        lastChapterNumber: lastChapter,
        firstBlockIdentifier: firstVerse,
        lastBlockIdentifier: lastVerse,
      );
      return {
        'blockRanges': ranges.map((br) => br.toMap()).toList(),
        'notes': notes.map((n) => n.toMap()).toList(),
      };
    } catch (e) {
      AppLogger.logger.w(
        'Surlignages / notes du verset en ligne impossibles',
        error: e,
      );
      return {'blockRanges': [], 'notes': []};
    }
  }

  static final RegExp _nwtVerseLink = RegExp(r'^jwpub://b/NWTR?/(\d+):(\d+):(\d+)(?:-(\d+):(\d+):(\d+))?');

  /// Verset(s) en ligne au même format que fetchVerses : le JS affiche le dialogue habituel.
  Future<Map<String, dynamic>> _fetchOnlineVerses(
    Map<String, dynamic> payload,
  ) async {
    final dm = widget.publication.documentsManager!;
    final pub = widget.publication;
    final hrefs = <String>[
      payload['clicked'].toString(),
      ...List<String>.from(payload['others'] ?? []),
    ];

    final sections = <Map<String, dynamic>>[];
    WolPage? first;
    String? firstBibleSymbol;
    String? firstBibleTargets;

    for (var i = 0; i < hrefs.length; i++) {
      final h = hrefs[i];
      if (h.startsWith('$jwOrgVerseLinkPrefix/')) {
        final reference = JwOrgClient.parseBibleVerseLink(h);
        if (reference == null) {
          AppLogger.logger.w('Lien de verset JW.ORG invalide : $h');
          continue;
        }
        try {
          final pages = await dm.loadOnlineBibleVerses(
            bible: reference.$1,
            targetVerses: reference.$2,
          );
          if (pages.isEmpty) continue;
          if (first == null) {
            first = pages.first;
            firstBibleSymbol = reference.$1;
            firstBibleTargets = reference.$2;
          }
          sections.add({
            'index': i,
            'display': pages.map((page) => page.title).join(', '),
            'html': pages.map((page) => page.innerHtml).join(),
          });
        } catch (e) {
          AppLogger.logger.w(
            'Verset JW.ORG impossible à charger : $h',
            error: e,
          );
        }
        continue;
      }

      // Lien « jwpub://b/NWTR/19:90:2-19:90:2 » (versets cités dans un commentaire) : ce n'est pas
      // un chemin WOL, le verset est demandé à l'API biblique de jw.org.
      final nwt = _nwtVerseLink.firstMatch(h);
      if (nwt != null) {
        try {
          String code(int group) =>
              '${int.parse(nwt.group(group)!)}${nwt.group(group + 1)!.padLeft(3, '0')}${nwt.group(group + 2)!.padLeft(3, '0')}'.padLeft(8, '0');
          final start = code(1);
          final end = nwt.group(4) == null ? start : code(4);
          final targets = end == start ? start : '$start-$end';

          var apis = (await dm.loadOnlinePage(dm.selectedDocumentId)).bibleHtmlApis;
          if (apis.isEmpty) {
            final ietf = pub.mepsLanguage.primaryIetfCode ?? 'en';
            apis = await dm.jwOrg.loadBibleHtmlApis(Uri.parse('https://www.jw.org/$ietf/'));
          }
          final bible = ['nwtsty', 'nwt', ...apis.keys].where(apis.containsKey).firstOrNull;
          if (bible == null) continue;

          final pages = await dm.jwOrg.loadBibleVersePages(bibleHtmlApis: apis, bible: bible, targetVerses: targets);
          if (pages.isEmpty) continue;
          if (first == null) {
            first = pages.first;
            firstBibleSymbol = bible;
            firstBibleTargets = targets;
          }
          sections.add({
            'index': i,
            'display': pages.map((page) => page.title).join(', '),
            'html': pages.map((page) => page.innerHtml).join(),
          });
        } catch (e) {
          AppLogger.logger.w('Verset impossible à charger : $h', error: e);
        }
        continue;
      }

      final path = h.startsWith(wolVerseLinkPrefix)
          ? h.substring(wolVerseLinkPrefix.length)
          : h;
      try {
        final response = await dm.wol.fetchResponse(path);
        if (response.pages.isEmpty) continue;
        first ??= response.pages.first;
        sections.add({
          'index': i,
          'display': response.pages.map((p) => p.title).join(', '),
          'html': response.pages.map((p) => p.innerHtml).join(),
        });
      } catch (e) {
        AppLogger.logger.w('Verset WOL impossible à charger : $path', error: e);
      }
    }

    if (first == null) return {'verses': [], 'title': ''};

    final symbol = firstBibleSymbol ?? _wolKeySymbol(first);
    final book = first.book;
    final chapter = first.firstChapter;
    final lastChapter = first.lastChapter ?? chapter;
    final firstVerse = first.firstVerse;
    final lastVerse = first.lastVerse ?? firstVerse;
    final userdata = book == null || chapter == null || firstVerse == null
        ? {'blockRanges': <dynamic>[], 'notes': <dynamic>[]}
        : await _bibleVerseUserdata(
            book: book,
            firstChapter: chapter,
            lastChapter: lastChapter ?? chapter,
            firstVerse: firstVerse,
            lastVerse: lastVerse ?? firstVerse,
            symbol: symbol,
            mepsLanguageId: pub.mepsLanguage.languageId,
          );

    return {
      'verses': [
        {
          'type': 'verse',
          'isVerseExisting': true,
          'isSignLanguage': false,
          'signLanguagePresentation': 'video',
          'content': '',
          'sections': sections,
          'multipleLinks': hrefs.length > 1,
          'className': '${first.className} dialog-reading dialog-sidebar',
          'imageUrl': (first.imageUrl != null && first.imageUrl!.isNotEmpty)
              ? first.imageUrl
              : 'icon:book-stack',
          'bibleTitle': first.source ?? first.publicationTitle ?? '',
          'languageText': pub.mepsLanguage.vernacularName,
          'audio': {},
          'keySymbol': symbol,
          'mepsLanguageId': pub.mepsLanguage.languageId,
          'bookNumber': book,
          'chapterNumber': chapter,
          'firstVerseNumber': firstVerse,
          'lastVerseNumber': lastVerse,
          'firstBookNumber': book,
          'lastBookNumber': book,
          'firstChapterNumber': chapter,
          'lastChapterNumber': lastChapter,
          'display': 'full',
          'blockRanges': userdata['blockRanges'],
          'notes': userdata['notes'],
          // Ouverture de la Bible EN LIGNE au clic sur le bandeau (voir openMepsDocument)
          'wolPath': firstBibleSymbol != null
              ? 'jworg://bible/$firstBibleSymbol/$firstBibleTargets'
              : first.url == null
              ? null
              : WolClient.stripFragment(WolClient.cleanPath(first.url)),
        },
      ],
      'title': first.title,
      'allTitles': {
        'large': first.title,
        'medium': first.title,
        'small': first.title,
      },
      'firstBookNumber': book,
      'lastBookNumber': book,
      'firstChapterNumber': chapter,
      'lastChapterNumber': lastChapter,
      'firstVerseNumber': firstVerse,
      'lastVerseNumber': lastVerse,
      'notes': userdata['notes'],
    };
  }

  /// Plage de paragraphes (data-pid) d'un HTML d'extrait : premier et dernier paragraphe.
  (int?, int?) _wolParagraphRange(String html) {
    final ids = RegExp(r'data-pid="(\d+)"')
        .allMatches(html)
        .map((m) => int.parse(m.group(1)!))
        .toList();
    if (ids.isEmpty) return (null, null);
    return (
      ids.reduce((a, b) => a < b ? a : b),
      ids.reduce((a, b) => a > b ? a : b),
    );
  }

  /// Élément « verset » (dialogue Renvois) construit à partir d'une page WOL.
  Future<Map<String, dynamic>> _wolVerseItem(WolPage page) async {
    final pub = widget.publication;
    final symbol = _wolKeySymbol(page);
    final userdata = await _wolVerseUserdata(page, symbol);
    return {
      'type': 'verse-references',
      'content': page.innerHtml,
      'className': '${page.className} dialog-reading dialog-sidebar',
      'imageUrl': (page.imageUrl != null && page.imageUrl!.isNotEmpty)
          ? page.imageUrl
          : 'icon:book-stack',
      'showImage': true,
      'publicationTitle': page.title, // titre : « Matthieu 7:7 »
      'subtitleText': pub.mepsLanguage.vernacularName,
      'verseTitleDisplay': page.title,
      'languageText': pub.mepsLanguage.vernacularName,
      'bibleTitle': page.source ?? page.publicationTitle ?? '',
      'publicationPath': '',
      'keySymbol': symbol,
      'issueTagNumber': 0,
      'mepsLanguageId': pub.mepsLanguage.languageId,
      'mepsDocumentId': null,
      'bookNumber': page.book,
      'chapterNumber': page.firstChapter,
      'firstVerseNumber': page.firstVerse,
      'lastVerseNumber': page.lastVerse ?? page.firstVerse,
      'startParagraphId': null,
      'endParagraphId': null,
      'blockRanges': userdata['blockRanges'],
      'notes': userdata['notes'],
      'canTranslate': false,
      'isSignLanguage': false,
      'wolPath': page.url == null
          ? null
          : WolClient.stripFragment(WolClient.cleanPath(page.url)),
    };
  }

  /// Contenu d'un lien WOL au format attendu par les dialogues du JS :
  /// extraits (et versets, en secours) -> 'extractsPublications' (seule clé lue par fetchExtractPublication côté JS).
  /// Les surlignages et les notes sont chargés comme hors ligne.
  Future<Map<String, dynamic>> _wolReferenceData(WolResponse response) async {
    final pub = widget.publication;
    final items = <Map<String, dynamic>>[];

    for (final page in response.pages) {
      if (page.isVerse) {
        items.add(await _wolVerseItem(page));
        continue;
      }

      _addOnlineMultimedias(_wolMultimedias(page.innerHtml));
      // Extrait de publication : document, et paragraphes lus dans le HTML
      final ref = WolClient.parseRef(page.url ?? page.path);
      final jwOrgMetadata = JwOrgClient.metadataFromClassName(page.className);
      final isJwOrgPage =
          page.path.startsWith('jworg://') ||
          Uri.tryParse(page.url ?? '')?.host.toLowerCase() == 'www.jw.org' ||
          Uri.tryParse(page.url ?? '')?.host.toLowerCase() == 'jw.org';
      final docId =
          (isJwOrgPage ? jwOrgMetadata.mepsDocumentId : null) ??
          ref.mepsDocumentId ??
          WolClient.parseRef(page.path).mepsDocumentId;
      final keySymbol = isJwOrgPage
          ? (jwOrgMetadata.keySymbol ?? _wolKeySymbol(page))
          : _wolKeySymbol(page);
      final issueTagNumber = isJwOrgPage
          ? (jwOrgMetadata.issueTagNumber ?? 0)
          : 0;
      final language = isJwOrgPage
          ? MepsLanguages.fromSymbol(jwOrgMetadata.languageSymbol)
          : null;
      final languageId = language?.languageId ?? pub.mepsLanguage.languageId;
      var publicationTitle = page.publicationTitle ?? '';
      if (publicationTitle.isEmpty && isJwOrgPage && keySymbol.isNotEmpty) {
        if (pub.keySymbol == keySymbol &&
            (issueTagNumber == 0 || pub.issueTagNumber == issueTagNumber)) {
          publicationTitle = pub.getTitle();
        }
        try {
          if (publicationTitle.isEmpty) {
            final owner = issueTagNumber == 0
                ? await CatalogDatabase().searchPublicationByKeySymbol(
                    keySymbol,
                    languageId,
                  )
                : await CatalogDatabase().searchPub(
                    keySymbol,
                    issueTagNumber,
                    languageId,
                  );
            publicationTitle =
                owner?.getTitle() ?? page.breadcrumbTitle ?? keySymbol;
          }
        } catch (e) {
          AppLogger.logger.w(
            'Titre de publication JW.ORG introuvable pour $keySymbol',
            error: e,
          );
        }
      }
      if (publicationTitle.isEmpty && isJwOrgPage) {
        publicationTitle = page.breadcrumbTitle ?? keySymbol;
      }
      final (startP, endP) = _wolParagraphRange(page.innerHtml);

      var blockRanges = <dynamic>[];
      var notes = <dynamic>[];
      if (docId != null) {
        try {
          final ranges = await UserdataDatabase().getBlockRangesFromDocumentId(
            docId,
            languageId,
            startParagraph: startP,
            endParagraph: endP,
          );
          blockRanges = ranges.map((br) => br.toMap()).toList();
          notes = _notesController
              .getNotesByItem(
                mepsDocumentId: docId,
                mepsLanguageId: languageId,
                firstBlockIdentifier: startP,
                lastBlockIdentifier: endP,
              )
              .map((n) => n.toMap())
              .toList();
        } catch (e) {
          AppLogger.logger.w(
            'Surlignages / notes de l\'extrait WOL impossibles',
            error: e,
          );
        }
      }

      items.add({
        'type': 'publication',
        'titleText': page.title, // titre de l'article
        'subtitleText': publicationTitle, // nom de la publication
        'imageUrl': (page.imageUrl != null && page.imageUrl!.isNotEmpty)
            ? page.imageUrl
            : 'icon:book-stack',
        'content': page.innerHtml,
        'className':
            '${page.className.split(RegExp(r'\s+')).where((className) => className != 'layout-reading' && className != 'layout-sidebar').join(' ')} dialog-reading dialog-sidebar',
        'publicationPath': '',
        'blockRanges': blockRanges,
        'notes': notes,
        'keySymbol': keySymbol,
        'issueTagNumber': issueTagNumber,
        'mepsLanguageId': languageId,
        'mepsDocumentId': docId,
        'startParagraphId': startP,
        'endParagraphId': endP,
        'showImage': true,
        'canTranslate': false,
        // Extrait avec vidéo en langue des signes : bascule vidéo / texte du dialogue ; le JS appelle
        // openWolSignLanguageExtract avec le premier élément de signLanguageVideos
        'isSignLanguage': page.videos.isNotEmpty,
        'signLanguagePresentation':
            AppSharedPreferences().getPublicationPresentation('$keySymbol#video') ?? 'video',
        'sourceKeySymbol': keySymbol,
        'signLanguageVideos': page.videos.map((v) => v.toMap()).toList(),
        // Ouverture de la publication EN LIGNE au clic sur le bandeau (voir openMepsDocument)
        'wolPath': isJwOrgPage
            ? (page.path.startsWith('jworg://')
                  ? page.path
                  : JwOrgClient.articlePagePath(Uri.parse(page.url!)))
            : page.url == null
            ? null
            : WolClient.stripFragment(WolClient.cleanPath(page.url)),
      });
    }

    return {'extractsPublications': items};
  }

  /// Guide de recherche (symbole « rsg ») dans la langue de la Bible ouverte, null s'il n'existe pas.
  Future<Publication?> _findResearchGuide() async {
    final int langId = widget.publication.mepsLanguage.languageId;
    return PublicationRepository().getPublicationWithMepsLanguageId(
          'rsg',
          0,
          langId,
        ) ??
        await CatalogDatabase().searchPub('rsg', 0, langId);
  }

  Future<void> _jumpToBlockId(
    int firstBlockId,
    int lastBlockId, {
    String? articleId,
  }) async {
    articleId ??= 'page-center';
    await _controller.evaluateJavascript(
      "jumpToBlockId('$articleId', $firstBlockId, $lastBlockId);",
    );
  }

  Future<void> _jumpToPage(
    int? page, {
    int? startBlockId,
    int? endBlockId,
    String? articleId,
  }) async {
    if (page == null) return;
    articleId ??= 'page-center';
    if (page != widget.publication.documentsManager!.selectedDocumentId) {
      _pageHistory.add(widget.publication.documentsManager!.selectedDocumentId);
      _currentPageHistory = page;

      widget.publication.documentsManager!.selectedDocumentId = page;
      await _controller.evaluateJavascript(
        "jumpToPage($page, $startBlockId, $endBlockId, '$articleId');",
      );

      controlsKey.currentState?.toggleControls(true);
    } else {
      await _controller.evaluateJavascript(
        "jumpToBlockId('$articleId', $startBlockId, $endBlockId);",
      );
    }
  }

  /// Ferme les dialogues, uniquement en mode portrait (la logique d'orientation est côté JS).
  Future<void> _closeDialogsIfPortrait() async {
    await _controller.evaluateJavascript('closeDialogsIfPortrait();');
  }

  /// Relance la recherche des userdata (surlignages, notes) des dialogues ouverts (versets, extraits,
  /// commentaires, notes de bas de page...) : ce sont eux qui affichent d'autres documents que la page.
  Future<void> _refreshDialogsUserdata({bool rerenderBase = false}) async {
    await _controller.evaluateJavascript(
      'refreshDialogsUserdata({rerenderBase: $rerenderBase});',
    );
  }

  /// À appeler JUSTE AVANT de pousser une autre page : mémorise la position de défilement de chaque dialogue.
  Future<void> _saveDialogsState() async {
    try {
      await _controller.evaluateJavascript('saveDialogsState();');
    } catch (_) {}
  }

  /// À appeler au RETOUR d'une page poussée (openMepsDocument...) : invalide et recharge tout ce qui a pu changer
  /// pendant l'absence (notes, surlignages) puis redessine les dialogues à la position sauvegardée.
  Future<void> _syncAfterNavigation() async {
    if (!mounted) return;
    _lastSentNotes = null; // force le renvoi des notes même si la liste de la page n'a pas changé
    // Jamais bloquant : si la WebView ne répond pas tout de suite au retour (page reprise), le handler qui a ouvert
    // le lien se termine quand même et le suivant (autre lien, autre extrait) reste utilisable.
    try {
      await _sendNotesToWebView().timeout(const Duration(seconds: 4));
      await _refreshDialogsUserdata(rerenderBase: true).timeout(const Duration(seconds: 4));
    } catch (e) {
      AppLogger.logger.w('Synchronisation après navigation incomplète : $e');
    }
  }

  /// Saut de page depuis un dialogue : si on arrive sur la page principale (même publication),
  /// on ferme d'abord le dialogue en portrait.
  Future<void> _jumpToPageClosingDialogs(
    int? page, {
    int? startBlockId,
    int? endBlockId,
    String? articleId,
  }) async {
    if ((articleId ?? 'page-center') == 'page-center') {
      await _closeDialogsIfPortrait();
    }
    await _jumpToPage(
      page,
      startBlockId: startBlockId,
      endBlockId: endBlockId,
      articleId: articleId,
    );
  }

  Future<void> _jumpToBlockIdClosingDialogs(
    int firstBlockId,
    int lastBlockId, {
    String? articleId,
  }) async {
    if ((articleId ?? 'page-center') == 'page-center') {
      await _closeDialogsIfPortrait();
    }
    await _jumpToBlockId(firstBlockId, lastBlockId, articleId: articleId);
  }

  Future<bool> _canHandleBackPress() async {
    if (_pageHistory.isNotEmpty) {
      _currentPageHistory = _pageHistory.removeLast();
      await _controller.evaluateJavascript('jumpToPage($_currentPageHistory);');
      return false; // Ne pas quitter l'application
    }
    return true; // Quitter la vue si aucun historique
  }

  Future<bool> handleBackPress({bool fromPopScope = false}) async {
    if (controlsKey.currentState!.isCanPop()) {
      return false;
    } else if (await _controller.evaluateJavascript(
      "closeAllWindowsAndCheck();",
    )) {
      controlsKey.currentState?.setControlsBySave();
      return false;
    } else {
      if (await _canHandleBackPress()) {
        if (fromPopScope) {
          return true;
        } else {
          GlobalKeyService.mainPageKey.currentState!.handleBack(context);
          return false;
        }
      }
    }
    return false;
  }

  void _openFullScreenImageView(String path) {
    // Lecture en ligne : les images sont des URL, dans l'ordre du document
    final dmOnline = widget.publication.documentsManager;
    if (dmOnline != null && dmOnline.online) {
      final medias = dmOnline.getCurrentDocument().multimedias;
      String norm(String u) => u
          .split('?')
          .first
          .replaceFirst(RegExp(r'^https?://[^/]+'), '')
          .toLowerCase();
      final target = norm(path);
      final found = medias.firstWhereOrNull((m) => norm(m.filePath) == target);
      if (found != null) {
        showPage(
          FullScreenImagePage(
            publication: widget.publication,
            multimedias: medias,
            multimedia: found,
          ),
        );
        return;
      }
    }

    // On extrait juste le nom du fichier pour le retrouver dans le manager
    String newPath = path.split('/').last.toLowerCase().trim();

    Multimedia? multimedia = widget.publication.documentsManager!
        .getCurrentDocument()
        .multimedias
        .firstWhereOrNull(
          (img) => img.filePath.toLowerCase().trim().contains(newPath),
        );

    if (multimedia == null) {
      String filePath = path;

      // 1. Nettoyage pour iOS / Android (file:///)
      if (path.startsWith('file:///')) {
        filePath = path.replaceFirst('file:///', '');
      }
      // 2. Nettoyage spécifique pour macOS (app-assets://)
      else if (path.startsWith('app-assets://')) {
        filePath = path.replaceFirst('app-assets://', '');
      }

      Multimedia? multimedia = Multimedia(filePath: filePath);
      showPage(
        FullScreenImagePage(
          publication: null,
          multimedias: [multimedia],
          multimedia: multimedia,
        ),
      );
    } else {
      if (!multimedia.hasSuppressZoom) {
        showPage(
          FullScreenImagePage(
            publication: widget.publication,
            multimedias: widget.publication.documentsManager!
                .getCurrentDocument()
                .multimedias,
            multimedia: multimedia,
          ),
        );
      }
    }
  }

  Future<void> changeThemeCss(String css) async {
    await _controller.evaluateJavascript("setThemeCss(${jsonEncode(css)});");
  }

  Future<void> changeTheme(bool isDark) async {
    await _controller.evaluateJavascript("changeTheme($isDark);");
    // Le thème du document change la couleur de départ : on re-précharge la
    // page avec les nouveaux paramètres (sinon la prochaine ouverture
    // démarrerait normalement, sans la page préchargée).
    preloadDocumentWebview(isDark: isDark);
  }

  Future<void> changeStyleAndColorIndex(int styleIndex, colorIndex) async {
    await _controller.evaluateJavascript(
      "changeStyleAndColorIndex($styleIndex, $colorIndex);",
    );
  }

  Future<void> changeFontSize(double size) async {
    await _controller.evaluateJavascript("changeFontSize($size);");
  }

  Future<void> changeStrings(Map<String, String> strings) async {
    await _controller.evaluateJavascript(
      "changeStrings(${jsonEncode(strings)});",
    );
  }

  Future<void> changeHasBibles(bool hasBibles) async {
    await _controller.evaluateJavascript("updateHasBibles($hasBibles);");
  }

  Future<void> changeFullScreenMode(bool isFullScreen) async {
    await _controller.evaluateJavascript(
      "changeFullScreenMode($isFullScreen);",
    );
  }

  Future<void> changeHideHighlights(bool hide) async {
    await _controller.evaluateJavascript("changeHideHighlights($hide);");
  }

  Future<void> changeReadingMode(bool isReading) async {
    await _controller.evaluateJavascript("changeReadingMode($isReading);");
  }

  Future<void> changePreparingMode(bool isPreparing) async {
    await _controller.evaluateJavascript("changePreparingMode($isPreparing);");
  }

  Future<void> changePronunciationGuideMode(
    bool isPronunciationGuideActive,
  ) async {
    await _controller.evaluateJavascript(
      "switchPronunciationGuideMode($isPronunciationGuideActive);",
    );
  }

  Future<void> changePrimaryColor(Color lightColor, Color darkColor) async {
    final lightPrimaryColor = toHex(lightColor);
    final darkPrimaryColor = toHex(darkColor);

    await _controller.evaluateJavascript(
      "changePrimaryColor('$lightPrimaryColor', '$darkPrimaryColor');",
    );
  }

  /// Retire le focus du champ de texte et la sélection de la page : sinon les poignées de sélection (dessinées par
  /// Android au-dessus de tout) restent affichées par-dessus la page ouverte ensuite (vidéo, image...).
  Future<void> releaseTextSelection() async {
    try {
      await _controller.evaluateJavascript("(function(){try{var a=document.activeElement;if(a&&a!==document.body&&a.blur)a.blur();var s=window.getSelection&&window.getSelection();if(s)s.removeAllRanges();}catch(e){}})();");
    } catch (_) {}
  }

  Future<void> toggleAudioPlayer(bool visible) async {
    await _controller.evaluateJavascript("toggleAudioPlayer($visible);");
    updateBottomBar();
  }

  Future<void> toggleNoteWidget(bool visible) async {
    await _controller.evaluateJavascript("toggleNoteWidget($visible);");
    updateBottomBar();
  }

  Future<void> updateBottomBar() async {
    controlsKey.currentState?.refreshWidget();
  }

  @override
  Widget build(BuildContext context) {
    final webViewContainer = NoSmoothWheel(
      child: WebviewWidget(
        key: ValueKey('document_${widget.mepsDocumentId}'),
        webViewEnvironment: webViewEnvironment,
        // Mêmes paramètres que DailyTextPage / SubtitlesPage / LyricsPage et que
        // preloadDocumentWebview() : la Webview préchargée est adoptée
        // instantanément, et la couleur de départ = celle du document
        // (thème du DOCUMENT, pas du thème Flutter) : aucun flash blanc/noir.
        initialSettings: getDocumentWebviewSettings(),
        initialFile: WebViewSettingsService().getDocumentViewFilePath(),
        initialCss: getDocumentWebviewCss(context),
        contextMenuItems: getContextMenu(),
        onWebViewCreated: (controller) async {
          _controller = controller;
          _controllerReady = true;
          _notesController.removeListener(
            _updateNotesListener,
          ); // jamais deux fois (rechargement de la WebView)
          _notesController.addListener(_updateNotesListener);
          _tagsController.addListener(_updateTagsListener);
          registerWebViewJavaScriptChannel(controller);
        },
        onReceivedError: (controller, request, error, description) {
          AppLogger.logger.e(
            'WebView (document) error: $description on $request',
          );
        },
        onNavigationRequest: (controller, uri) async {
          String url = uri.toString();

          if (url.startsWith('jwpub://')) {
            return false;
          } else if (url.startsWith('webpubdl://')) {
            return false;
          } else if (uri.host == 'www.jw.org' && uri.path == '/finder') {
            JwOrgUri jwOrgUri = JwOrgUri.parse(uri.toString());
            if (jwOrgUri.isPublication) {
              Publication? publication = await CatalogDatabase().searchPub(
                jwOrgUri.pub!,
                jwOrgUri.issue!,
                jwOrgUri.wtlocale,
              );
              if (publication != null) {
                publication.showMenu(context);
              } else {
                if (await hasInternetConnection(context: context)) {
                  // ouvrir le lien dans le navigateur externe
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              }
            } else if (jwOrgUri.isMediaItem) {
              Duration startTime = Duration.zero;
              Duration? endTime;

              if (jwOrgUri.ts != null && jwOrgUri.ts!.isNotEmpty) {
                final parts = jwOrgUri.ts!.split('-');
                if (parts.isNotEmpty) {
                  startTime = JwOrgUri.parseDuration(parts[0]) ?? Duration.zero;
                }
                if (parts.length > 1) {
                  endTime = JwOrgUri.parseDuration(parts[1]);
                }
              }

              Media? media = await MediatorDatabase().getMediaItemFromLank(
                jwOrgUri.lank!,
                jwOrgUri.wtlocale.isEmpty
                    ? widget.publication.mepsLanguage.symbol
                    : jwOrgUri.wtlocale,
              );

              if (media == null) {
                if (await hasInternetConnection(context: context)) {
                  // ouvrir le lien dans le navigateur externe
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
                return false;
              }

              if (media is Audio) {
                media.showPlayer(context, initialPosition: startTime);
              } else {
                media.showPlayer(context, initialPosition: startTime);
              }
            } else if (jwOrgUri.isDocument) {
              int langId =
                  MepsLanguages.fromSymbol(jwOrgUri.wtlocale)?.languageId ??
                  EverarySettings().libraryLanguage.value.languageId;
              showDocumentPage(context, jwOrgUri.docid!, langId);
            } else {
              controlsKey.currentState?.toggleControls(true);

              // Autre lien jw.org : ouvert dans l'application
              await showPageArticle('', url);
            }

            // Annule la navigation pour gérer le lien manuellement
            return false;
          }
          // On vérifie que c'est bien un lien vers le web et qu'on a une connexion internet
          else if (url.startsWith('https://')) {
            controlsKey.currentState?.toggleControls(true);

            if (uri.host.endsWith('jw.org')) {
              // Pages jw.org : ouvertes dans l'application
              await showPageArticle('', url);
            } else if (await hasInternetConnection(context: context)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
            return false;
          } else if (url.endsWith('.html') ||
              url.endsWith('.css') ||
              url.endsWith('.js') ||
              url.endsWith('.png') ||
              url.endsWith('.jpg') ||
              url.endsWith('.jpeg') ||
              url.endsWith('.gif') ||
              url.endsWith('.webp') ||
              url.endsWith('.svg') ||
              url.endsWith('.mp3') ||
              url.endsWith('.mp4') ||
              url.endsWith('.woff2') ||
              url.endsWith('.woff') ||
              url.endsWith('.ttf') ||
              url.endsWith('.otf')) {
            return true;
          }
          return false;
        },
        onDOMContentLoaded: (controller, uri) async {
          final webViewData = WebViewSettingsService();

          final publication = widget.publication;
          final firstIndex =
              widget.publication.documentsManager!.selectedDocumentId;
          // Document affiché : retenu par OBJET, car en ligne la liste des documents peut être réordonnée
          // (menu WOL chargé en arrière-plan) pendant les attentes réseau ci-dessous.
          final Document? firstDocument = firstIndex >= 0 &&
                  firstIndex < widget.publication.documentsManager!.documents.length
              ? widget.publication.documentsManager!.documents[firstIndex]
              : null;

          Map<String, dynamic> firstPageData;
          if (_firstPageDataFuture != null &&
              _firstPageDataIndex == firstIndex) {
            firstPageData = Map<String, dynamic>.from(
              await _firstPageDataFuture!,
            );
            // Les marqueurs audio peuvent être arrivés entre-temps (fetchMedias)
            if (firstDocument != null) {
              firstPageData['audiosMarkers'] = _audioMarkersFor(firstDocument);
            }
          } else {
            firstPageData = await _getPageData(firstIndex);
          }

          final startParagraphId = widget.startBlockIdentifierId;
          final endParagraphId = widget.endBlockIdentifierId;
          final startVerseId = widget.firstVerseNumber;
          final endVerseId = widget.lastVerseNumber;
          final bookNumber = widget.bookNumber;
          final chapterNumber = widget.chapterNumber;
          final lastBookNumber = widget.lastBookNumber;
          final lastChapterNumber = widget.lastChapterNumber;
          final textTag = widget.textTag;
          final wordsSelected = widget.wordsSelected;
          final audioVisible =
              GlobalKeyService
                  .mainPageKey
                  .currentState
                  ?.audioWidgetVisible
                  .value ??
              false;
          final noteVisible =
              GlobalKeyService
                  .mainPageKey
                  .currentState
                  ?.noteWidgetVisible
                  .value ??
              false;
          final isFullscreenMode = isDesktop()
              ? false
              : webViewData.isFullScreenMode;

          final double topPadding = AppDimensions.getTopPadding();
          final double bottomPadding = AppDimensions.getBottomPadding();
          final noteBibleConfig = await buildNoteBibleConfig(); // livres de la Bible pour l'autocomplétion des versets des notes

          // Index envoyés au JS : relus MAINTENANT (après toutes les attentes) et repérés par le document,
          // pas par la position lue au début : sinon la page s'ouvre sur l'ancien index (mauvais titre / historique).
          final dmNow = widget.publication.documentsManager!;
          final int docIndexNow = firstDocument == null ? -1 : dmNow.documents.indexOf(firstDocument);
          final int currentIndexToSend = docIndexNow != -1 ? docIndexNow : dmNow.selectedDocumentId;
          final int maxIndexToSend = dmNow.documents.length - 1;
          if (docIndexNow != -1 && dmNow.selectedDocumentId != docIndexNow) {
            dmNow.selectedDocumentId = docIndexNow;
          }
          // Version de la liste que le JS va connaître : prise au même instant (synchrone) que les index ci-dessus
          final int listVersionToSend = _snapshotDocumentList();
          _jsListInitialized = true;
          final map = {
            'isDark': webViewData.theme == 'cc-theme--dark',
            'newDesign': EverarySettings().isNewDesign,
            'progressiveBars': true,
            'keepSystemBars': WebViewSettingsService().keepSystemBars.value,
            'themeCss': EveraryThemes.webCss(),
            'firstDialogDocked': EverarySettings().firstDialogDocked,
            'fontSize': webViewData.fontSize,
            'isRtl': publication.mepsLanguage.isRtl,
            'lightPrimaryColor': toHex(EverarySettings().lightPrimaryColor),
            'darkPrimaryColor': toHex(EverarySettings().darkPrimaryColor),
            'isDesktop': isDesktop(),
            'platform': getCurrentPlatform(),

            'isFullscreenMode': isFullscreenMode,
            'isReadingMode': webViewData.isReadingMode,
            'hideHighlights': webViewData.hideHighlights,
            'isBlockingHorizontallyMode':
                webViewData.isBlockingHorizontallyMode,
            'isDebugMode': kDebugMode,

            'audioPlayerVisible': audioVisible,
            'noteWidgetVisible': noteVisible,

            'topPadding': topPadding,
            'bottomPadding': bottomPadding,
            'appBarHeight': kToolbarHeight,
            'bottomNavBarHeight': AppDimensions.bottomNavBarHeight() > 0 ? kBottomNavigationBarHeight - 1 : 0,
            'audioPlayerHeight': kAudioWidgetHeight,
            'noteWidgetHeight': kNoteHeight,

            'currentIndex': currentIndexToSend,
            'maxIndex': maxIndexToSend,
            'listVersion': listVersionToSend,
            'startParagraphId': startParagraphId,
            'endParagraphId': endParagraphId,
            'startVerseId': startVerseId,
            'endVerseId': endVerseId,
            'bookNumber': bookNumber,
            'chapterNumber': chapterNumber,
            'lastBookNumber': lastBookNumber,
            'lastChapterNumber': lastChapterNumber,
            'textTag': textTag ?? '',
            'wordsSelected': wordsSelected,
            'currentStyleIndex': webViewData.styleIndex,
            'colorIndex': webViewData.colorIndex,
            'strings': webViewData.getWebViewStrings(),
            'hasBibles': webViewData.hasBibles,
            'bible': noteBibleConfig,
            'publicationPath': publication.path ?? '',
            'shortTitle': publication.getShortTitle(),

            'firstPageData': firstPageData,
          };

          final jsonConfigs = jsonEncode(map);
          await controller.evaluateJavascript("initFromFlutter($jsonConfigs);");
          _lastSentNotes = null;

          // Resynchronise les marges RÉELLES juste après l'init. Celles lues au tout
          // début du démarrage (AppDimensions, pendant la transition de page) peuvent
          // être incomplètes : le bouton flottant restait alors décalé vers le bas
          // jusqu'au prochain changement d'état des barres.
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _pushSystemInsets(),
          );
          Future.delayed(const Duration(milliseconds: 350), _pushSystemInsets);

          // Le spinner est retiré par le handler 'onFirstPageReady' (page affichée).
          // Filet de sécurité : si le JS ne répond pas, on retire quand même le spinner.
          Future.delayed(const Duration(seconds: 5), () {
            if (mounted) loadingKey.currentState?.loadingFinish();
          });
        },
      ),
    );

    return AppPage(
      isWebview: true,
      body: Stack(
        children: [
          Padding(
            padding: isMobile()
                ? EdgeInsets.zero
                : EdgeInsets.only(top: kNavigationBarWidth),
            child: webViewContainer,
          ),

          LoadingWidget(key: loadingKey),

          // Paroles introuvables : fond plein + message avec logo
          if (widget.followAudio != null)
            ValueListenableBuilder<bool>(
              valueListenable: _noLyricsNotifier,
              builder: (context, noLyrics, _) {
                if (!noLyrics) return const SizedBox.shrink();
                return Positioned.fill(
                  child: ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: emptyStateWidget(i18n().message_no_lyrics, JwIcons.caption),
                  ),
                );
              },
            ),

          DocumentControlsOverlay(
            key: controlsKey,
            publication: widget.publication,
            notesController: _notesController,
            handleBackPress: handleBackPress,
            jumpToPage: _jumpToPage,
            jumpToBlockId: _jumpToBlockId,
            wordsSelected: widget.wordsSelected,
            followAudio: widget.followAudio,
            initialTitle: widget.initialTitle,
            isAlert: widget.isAlert,
            fromWorkship: widget.fromWorkship,
            reloadContent: reloadContent,
            firstVerseNumber: widget.firstVerseNumber,
            lastVerseNumber: widget.lastVerseNumber,
          ),
        ],
      ),
    );
  }

  void registerWebViewJavaScriptChannel(WebviewPlusController controller) {
    controlsKey.currentState?.initWebviewPlusController(controller);
    registerNoteImageHandlers(controller); // images des notes (getNoteImage / saveNoteImage / pickNoteImage)

    controller.addJavaScriptHandler(
      handlerName: 'selectWords',
      callback: (args) async {
        if (widget.wordsSelected.isNotEmpty) {
          final wordsSelected = widget.wordsSelected.isNotEmpty
              ? jsonEncode(widget.wordsSelected)
              : '[]';
          final bool goToTheFirstMatch =
              widget.startBlockIdentifierId == null &&
              widget.endBlockIdentifierId == null &&
              widget.firstVerseNumber == null &&
              widget.lastVerseNumber == null;
          controlsKey.currentState?.totalMatchesNotifier.value =
              await controller.evaluateJavascript(
                "selectWords($wordsSelected, $goToTheFirstMatch);",
              );

          if ((controlsKey.currentState?.totalMatchesNotifier.value ?? 0) > 0) {
            controlsKey.currentState?.matchIndexNotifier.value = 1;
          } else {
            controlsKey.currentState?.matchIndexNotifier.value = 0;
          }
        }
      },
    );

    // Mode hors ligne : un dialogue ouvert (extrait, verset…) a le droit à toutes ses requêtes
    controller.addJavaScriptHandler(
      handlerName: 'dialogSession',
      callback: (args) {
        final bool open = args.isNotEmpty && args[0] == true;
        if (open && !_dialogSessionHeld) {
          _dialogSessionHeld = true;
          enterOnlineSession();
        } else if (!open && _dialogSessionHeld) {
          _dialogSessionHeld = false;
          leaveOnlineSession();
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'showFullscreenDialog',
      callback: (args) {
        bool isMaximized = args[0] as bool;
        controlsKey.currentState?.toggleMaximized(isMaximized);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'showConfirmationDialog',
      callback: (args) async {
        final Map<String, dynamic> params = args.isNotEmpty ? args[0] : {};
        final String title = params['title'] ?? 'Confirmation';
        final String message = params['message'] ?? 'Êtes-vous sûr ?';

        bool result = false;

        await showConfirmDialog(
          context,
          title: title,
          content: message,
          onConfirm: () {
            result = true;
          },
        );

        return result;
      },
    );

    // Bouton flottant "revenir au mode de base" (JS) : on mémorise le choix pour la publication
    controller.addJavaScriptHandler(
      handlerName: 'setPresentation',
      callback: (args) async {
        final String mode = args[0] == 'image' ? 'image' : 'text';
        await widget.publication.setUserPresentation(mode);
        controlsKey.currentState?.refreshWidget();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getPage',
      callback: (args) async {
        final bool full = args.length > 1 && args[1] == true;
        final int index = _resolveJsIndex(args[0] as int, args.length > 2 ? args[2] : null);
        return await _getPageData(index, full: full);
      },
    );

    // Le JS prévient Dart quand la 1re page est RÉELLEMENT affichée
    // (texte injecté / image SVG décodée) : le spinner disparaît à ce moment.
    controller.addJavaScriptHandler(
      handlerName: 'onFirstPageReady',
      callback: (args) {
        loadingKey.currentState?.loadingFinish();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'changePageAt',
      callback: (args) async {
        // args : [index, isFirstLoad, version de la liste connue du JS]
        await changePageAt(_resolveJsIndex(args[0] as int, args.length > 2 ? args[2] : null));
      },
    );

    // Position des barres pendant le scroll (voir BarsScroll) : 1 = visibles, 0 = masquées
    controller.addJavaScriptHandler(
      handlerName: 'onBarsProgress',
      callback: (args) {
        BarsScroll.instance.onJsProgress(
          (args[0] as num).toDouble(),
          args[1] == true,
          topTravel: args.length > 2 ? (args[2] as num?)?.toDouble() : null,
          bottomTravel: args.length > 3 ? (args[3] as num?)?.toDouble() : null,
          onShow: () => controlsKey.currentState?.toggleOnScroll(true),
          onHidden: () => controlsKey.currentState?.toggleOnScroll(false),
        );
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'onScroll',
      callback: (args) {
        if (args[1] == "down") {
          controlsKey.currentState?.toggleOnScroll(false);
        } else if (args[1] == "up") {
          controlsKey.currentState?.toggleOnScroll(true);
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'console',
      callback: (args) {
        String message = args[0]; // Le contenu du message

        // Ceci va s'afficher directement dans ton terminal Flutter !
        print('WebConsole : $message');
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getUserdata',
      callback: (args) async {
        final int index = _resolveJsIndex(args[0] as int, args.length > 1 ? args[1] : null);
        DocumentsManager documentManager = widget.publication.documentsManager!;
        Document document = documentManager.getDocumentAt(index);
        await document.loadUserdata();

        final userdata = {
          'blockRanges': _blockRangesController
              .getBlockRangesByDocument(document: document)
              .map((blockRange) => blockRange.toMap())
              .toList(),
          'notes': _notesController
              .getNotesByItem(document: document)
              .map((note) => note.toMap())
              .toList(),
          'tags': _tagsController.tags.map((tag) => tag.toMap()).toList(),
          'inputFields': document.inputFields,
          'bookmarks': documentManager
              .getBookmarksFromDocument(document: document)
              .map((bookmark) => bookmark.toMap())
              .toList(),
        };

        return userdata;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'verseClickNumber',
      callback: (args) async {
        if (args[0] == null) {
          controlsKey.currentState?.changeTitle([]);
        } else {
          controlsKey.currentState?.changeTitle(
            args[0] is List ? List<int>.from(args[0]) : [],
          );
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getFilteredTags',
      callback: (args) {
        String query = args[0] as String;

        List<dynamic> dynamicTags = args[1] as List<dynamic>;
        List<int> tagsId = dynamicTags
            .whereType<int>()
            .cast<int>()
            .toList(); // Reste du code inchangé
        return getFilteredTags(query, tagsId).map((t) => t.toMap()).toList();
      },
    );

    // On ajoute les blockRanges
    controller.addJavaScriptHandler(
      handlerName: 'addBlockRanges',
      callback: (args) {
        String guid = args[0];
        int styleIndex = args[1];
        int colorIndex = args[2];
        List<dynamic> blockRangeParagraphs = args[3];
        // args[4] : localisation cible quand le surlignage est fait dans un dialog (extrait, verset...)
        final Location? target = args.length > 4
            ? locationFromJs(args[4])
            : null;

        _blockRangesController.addBlockRanges(
          guid,
          styleIndex,
          colorIndex,
          blockRangeParagraphs,
          document: target == null
              ? widget.publication.documentsManager!.getCurrentDocument()
              : null,
          location: target,
        );
      },
    );

    // On enlève un blockRange
    controller.addJavaScriptHandler(
      handlerName: 'removeBlockRange',
      callback: (args) async {
        Document document = widget.publication.documentsManager!
            .getCurrentDocument();
        String userMarkGuid = args[0]['UserMarkGuid'];
        String? newUserMarkGuid = args[0]['NewUserMarkGuid'];
        bool showAlertDialog = args[0]['ShowAlertDialog'];
        final bool inDialog = locationFromJs(args[0]['Location']) != null;

        await _blockRangesController.removeBlockRange(userMarkGuid);

        // Toutes les notes associées à ce surlignage (il peut y en avoir plusieurs)
        // Dans un dialog, le surlignage n'appartient pas au document ouvert : on filtre uniquement sur le guid.
        final linkedNotes =
            (inDialog
                    ? _notesController.notes
                    : _notesController.getNotesByItem(document: document))
                .where((n) => n.userMarkGuid == userMarkGuid)
                .toList();

        if (linkedNotes.isNotEmpty) {
          if (showAlertDialog) {
            final String title = i18n().action_delete;
            final String message = linkedNotes.length == 1
                ? 'Voulez-vous supprimer la note "${linkedNotes.first.title}" associé à votre surlignage ?'
                : 'Voulez-vous supprimer les ${linkedNotes.length} notes associées à votre surlignage ?';

            // Affiche un dialog Flutter et retourne la réponse
            final bool? confirmed = await showAppDialog(
              context: context,
              titleText: title,
              contentText: message,
              buttonAxisAlignment: MainAxisAlignment.end,
              buttons: [
                AppDialogButton(
                  label: i18n().action_no,
                  closeDialog: false,
                  onPressed: (buildContext) async {
                    Navigator.of(buildContext).pop(false);
                  },
                ),
                AppDialogButton(
                  label: i18n().action_yes,
                  closeDialog: false,
                  onPressed: (buildContext) async {
                    Navigator.of(buildContext).pop(true);
                  },
                ),
              ],
            );

            for (final note in linkedNotes) {
              if (confirmed == true) {
                controller.evaluateJavascript(
                  'removeNote("${note.guid}", false)',
                );
                _notesController.removeNote(note.guid);
              } else {
                controller.evaluateJavascript(
                  'repositionNote(null, "${note.guid}")',
                );
              }
            }
          } else if (newUserMarkGuid != null) {
            final blockRange = _blockRangesController
                .getBlockRangesByDocument(document: document)
                .firstWhereOrNull((h) => h.userMarkGuid == userMarkGuid);
            if (blockRange != null) {
              for (final note in linkedNotes) {
                _notesController.changeNoteUserMark(
                  note.guid,
                  newUserMarkGuid,
                  blockRange.styleIndex,
                  blockRange.colorIndex,
                );
              }
            }
          }
        }
      },
    );

    // ── ANNULER (Ctrl+Z) : handlers appelés par DocumentView.js ──
    controller.addJavaScriptHandler(
      handlerName: 'getBlockRangeSnapshots',
      callback: (args) {
        final document = widget.publication.documentsManager!
            .getCurrentDocument();
        final List<dynamic>? wanted = args.isNotEmpty
            ? args[0] as List<dynamic>?
            : null;
        final Location? target = args.length > 1
            ? locationFromJs(args[1])
            : null;
        final snapshots = <String, Map<String, dynamic>>{};
        final candidates = target != null
            ? _blockRangesController.getBlockRangesByLocation(target)
            : _blockRangesController.getBlockRangesByDocument(
                document: document,
              );
        for (final b in candidates) {
          if (wanted != null && !wanted.contains(b.userMarkGuid)) continue;
          final s = snapshots.putIfAbsent(
            b.userMarkGuid,
            () => {
              'UserMarkGuid': b.userMarkGuid,
              'StyleIndex': b.styleIndex,
              'ColorIndex': b.colorIndex,
              'Ranges': <Map<String, dynamic>>[],
            },
          );
          (s['Ranges'] as List).add({
            'BlockType': b.blockType,
            'Identifier': b.identifier,
            'StartToken': b.startToken,
            'EndToken': b.endToken,
          });
        }
        return snapshots.values.toList();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'restoreBlockRange',
      callback: (args) async {
        final s = Map<String, dynamic>.from(args[0]);
        final guid = s['UserMarkGuid'] as String;
        if (_blockRangesController.blockRanges.any(
          (b) => b.userMarkGuid == guid,
        ))
          return false;
        final Location? target = locationFromJs(s['Location']);
        await _blockRangesController.addBlockRanges(
          guid,
          s['StyleIndex'],
          s['ColorIndex'],
          List<dynamic>.from(s['Ranges']),
          document: target == null
              ? widget.publication.documentsManager!.getCurrentDocument()
              : null,
          location: target,
        );
        return true;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getNoteSnapshots',
      callback: (args) async =>
          await UserdataUndoService.snapshotNotes(List<String>.from(args[0])),
    );

    controller.addJavaScriptHandler(
      handlerName: 'restoreNote',
      callback: (args) async {
        final note = await _notesController.restoreNote(
          Map<String, dynamic>.from(args[0]),
        );
        return note?.toMap();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'undoStateChanged',
      callback: (args) {
        controlsKey.currentState?.setCanUndo(args[0]['canUndo'] == true);
      },
    );

    // On change le color index d'un highlight
    controller.addJavaScriptHandler(
      handlerName: 'changeBlockRangeStyle',
      callback: (args) {
        String userMarkGuid = args[0]['UserMarkGuid'];
        int styleIndex = args[0]['StyleIndex'];
        int colorIndex = args[0]['ColorIndex'];

        _blockRangesController.changeBlockRangeStyle(
          userMarkGuid,
          styleIndex,
          colorIndex,
        );
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'getNoteByGuid',
      callback: (args) {
        String guid = args[0] as String;
        Note? note = _notesController.getNoteByGuid(guid);

        return {
          'DialogTitle': i18n().label_note,
          'Title': note == null ? '' : note.title,
          'Content': note == null ? '' : note.content,
          'TagsId': note == null ? [] : note.tagsId.join(','),
          'ColorIndex': note == null ? 0 : note.colorIndex,
        };
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addNote',
      callback: (args) async {
        String guid = Uuid().v4();
        String title = args[0]['Title'];
        String? userMarkGuid = args[0]['UserMarkGuid'];
        int blockType = args[0]['BlockType'];
        int blockIdentifier = args[0]['BlockIdentifier'];
        int colorIndex = args[0]['ColorIndex'];
        final Location? target = locationFromJs(args[0]['Location']);

        Note note = await _notesController.addNoteWithGuid(
          guid,
          title,
          userMarkGuid,
          blockType,
          blockIdentifier,
          0,
          colorIndex,
          document: target == null
              ? widget.publication.documentsManager!.getCurrentDocument()
              : null,
          location: target,
        );

        return note.toMap();
      },
    );

    // Note ouverte en plein écran : à la fermeture / réduction, la note affichée dans le document est réactualisée
    controller.addJavaScriptHandler(
      handlerName: 'openNoteFullScreen',
      callback: (args) async {
        final Note? note = _notesController.getNoteByGuid(args[0]['Guid'] as String);
        if (note == null) return;
        await showPage(NotePage(note: note));
        if (!mounted) return;
        _lastSentNotes = null; // force le renvoi même si la liste semble inchangée
        await _sendNotesToWebView();
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'removeNote',
      callback: (args) async {
        String guid = args[0]['Guid'];

        await _notesController.removeNote(guid);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openNoteMenu',
      callback: (args) async {
        final String guid = args[0]['Guid'];
        Note? note = _notesController.getNoteByGuid(guid);
        final double dx = (args[0]['x'] as num).toDouble();
        final double dy = (args[0]['y'] as num).toDouble();

        if (note == null) return null;

        // Définir l'emplacement où afficher le menu basé sur le clic JS
        final RenderBox overlay =
            Overlay.of(context).context.findRenderObject() as RenderBox;
        final RelativeRect position = RelativeRect.fromRect(
          Rect.fromLTWH(dx, dy, 0, 0),
          Offset.zero & overlay.size,
        );

        // null tant qu'aucun choix n'est fait : menu fermé sans rien changer => le JS ne recharge rien
        Map<String, dynamic>? resultToReturn;
        final int originalColorIndex = note.colorIndex;

        await showMenu<String>(
          context: context,
          useRootNavigator: true,
          position: position,
          items: [
            // 0. Option Modifier : passe la carte de la note en mode édition (barre d'outils riche, catégories)
            // Style compact Fluent (appPopupMenuItem) : le menu se ferme tout seul après onTap.
            appPopupMenuItem<String>(
              value: 'edit',
              icon: JwIcons.pencil,
              title: 'Modifier', // TODO : remplacer par la clé i18n « modifier » de l'app
              onTap: () {
                resultToReturn = {'Edit': true, 'Guid': guid};
              },
            ),

            // Ouvrir la note en plein écran (NotePage)
            appPopupMenuItem<String>(
              value: 'fullscreen',
              icon: JwIcons.arrows_outward,
              title: 'Ouvrir la note en plein écran', // fr uniquement (pas de clé i18n)
              onTap: () {
                resultToReturn = {'OpenFull': true, 'Guid': guid};
              },
            ),

            // 1. Option Supprimer
            appPopupMenuItem<String>(
              value: 'delete',
              icon: JwIcons.trash,
              title: i18n().action_delete,
              onTap: () {
                // On vide le guid
                note.guid = '';

                // On prépare l'objet map mis à jour à renvoyer au handler JS
                resultToReturn = note.toMap();

                note.guid = guid;
              },
            ),

            // 2. Option Changer la couleur avec un peu d'espace (padding)
            AppPopupMenuItem<String>(
              enabled: false, // Empêche de fermer le menu au clic
              padding: const EdgeInsets.fromLTRB(
                12,
                8, // 8 en haut : décolle la grille de « Supprimer »
                12,
                12,
              ), // 0 en haut (top), 12 à gauche, droite et en bas
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Grille des 9 couleurs disposées proprement
                  SizedBox(
                    width: 180, // Limite la largeur pour forcer un retour à la ligne
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(9, (index) {
                        return GestureDetector(
                          onTap: () {
                            // Même couleur que l'actuelle : on ferme simplement le menu, sans rien renvoyer
                            if (index != originalColorIndex) {
                              setState(() {
                                note.colorIndex = index;
                              });
                              resultToReturn = note.toMap();
                            }
                            Navigator.of(
                              context,
                              rootNavigator: true,
                            ).pop(); // Ferme proprement le menu root
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: note.getIndicatorColor(
                                context,
                                colorId: index,
                              ),
                              border: Border.all(
                                color: note.colorIndex == index
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        return resultToReturn;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'updateNote',
      callback: (args) {
        String guid = args[0]['Guid'];
        String title = args[0]['Title'];
        String content = args[0]['Content'];

        _notesController.updateNote(guid, title, content);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'changeNoteColor',
      callback: (args) {
        String guid = args[0]['Guid'];
        int styleIndex = args[0]['StyleIndex'];
        int colorIndex = args[0]['ColorIndex'];

        _notesController.changeNoteColor(guid, styleIndex, colorIndex);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addTagIdToNote',
      callback: (args) {
        String guid = args[0]['Guid'];
        int tagId = args[0]['TagId'];

        _notesController.addTagIdToNote(guid, tagId);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'removeTagIdFromNote',
      callback: (args) {
        String guid = args[0]['Guid'];
        int tagId = args[0]['TagId'];

        _notesController.removeTagIdFromNote(guid, tagId);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openTagPage',
      callback: (args) {
        int tagId = args[0]['TagId'];
        Tag tag = _tagsController.tags.firstWhere((tag) => tag.id == tagId);
        showPage(TagPage(tag: tag));
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'addTag',
      callback: (args) async {
        String tagName = args[0]['Name'];
        Tag tag = await _tagsController.addTag(tagName);
        return {'Tag': tag.toMap()};
      },
    );

    // Gestionnaire pour les clics sur les images
    controller.addJavaScriptHandler(
      handlerName: 'onImageClick',
      callback: (args) {
        _openFullScreenImageView(args[0]); // Gérer l'affichage de l'image
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'finishReading',
      callback: (args) {
        final values = Map<String, dynamic>.from(args[0] as Map);
        final document = widget.publication.documentsManager!.getCurrentDocument();
        values['bookNumber'] ??= document.bookNumber;
        values['chapterNumber'] ??= document.chapterNumberBible;
        finishReadingAt(values);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'collect',
      callback: (args) async {
        final values = Map<String, dynamic>.from(args[0] as Map);
        final document = widget.publication.documentsManager!.getCurrentDocument();
        final int id = (values['id'] as num).toInt();
        if (values['isBible'] == true) {
          final book = (values['bookNumber'] as num?)?.toInt() ?? document.bookNumber;
          final chapter = (values['chapterNumber'] as num?)?.toInt() ?? document.chapterNumberBible;
          if (book == null || chapter == null) return;
          await addVerseToCollection(context, BibleRef(book, chapter, id, id));
          return;
        }
        await addToCollection(context, {
          'kind': 'text',
          'title': '${document.publication.getTitle()} · ${document.getDisplayTitle()}',
          'text': '${values['snippet']}'.trim(),
          'url': document.share(hide: true, id: id),
        });
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'everaryVerseTools',
      callback: (args) => showVerseTools(context, Map<String, dynamic>.from(args[0] as Map)),
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchVerseStudy',
      callback: (args) => fetchVerseStudy(context, Map<String, dynamic>.from(args[0] as Map)),
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchVerses',
      callback: (args) async {
        Map<String, dynamic> payload;

        if (args[0] is Map) {
          payload = Map<String, dynamic>.from(args[0]);
        } else if (args[0] is List && args[0].isNotEmpty && args[0][0] is Map) {
          payload = Map<String, dynamic>.from(args[0][0]);
        } else {
          final List<String> hrefs = List<String>.from(
            args[0] is List ? args[0] : [args[0]],
          );
          payload = {
            'clicked': hrefs.first,
            'others': hrefs.length > 1 ? hrefs.sublist(1) : [],
          };
        }

        // Publication lue en ligne : versets récupérés sur WOL ou JW.ORG
        // (sauf les liens jwpub://b/NWTR/… : ils se lisent dans les Bibles téléchargées s'il y en a)
        final useLocalBibles = _nwtVerseLink.hasMatch(payload['clicked'].toString()) &&
            PublicationRepository().getOrderBibles().isNotEmpty;
        if (widget.publication.documentsManager!.online && !useLocalBibles) {
          return await _fetchOnlineVerses(payload);
        }

        return await fetchVerses(payload, widget.publication);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchGuideVerse',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) return null;
        Map<String, dynamic>? extractPublication = await fetchGuideVerse(
          context,
          args[0],
        );
        if (extractPublication != null) {
          return extractPublication;
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchExtractPublication',
      callback: (args) async {
        final href = args[0];
        final infoPublication = args.length > 1 ? args[1] : null;

        // Extrait d'un article de JW Documents
        if (href is String && href.startsWith(jwDocsExtractPrefix)) {
          try {
            final extracts = await fetchJwDocsExtracts(href, prepareJwDocsVerses);
            if ((extracts['extractsPublications'] as List).isNotEmpty) return extracts;
          } catch (e) {
            AppLogger.logger.w('Extrait JW Documents impossible à charger : $e');
            showBottomMessage(e is JwDocsException ? '${i18n().message_no_content} (${e.where})' : '${i18n().message_no_content} (${e.runtimeType})');
            return null;
          }
          // Pas d'extrait : on ouvre le document visé (pas pendant un simple aperçu)
          if (args.length > 2 && args[2] == true) return null;
          final target = jwDocsExtractTarget(href);
          if (target == null || !mounted) {
            showBottomMessage(i18n().message_no_content);
            return null;
          }
          await _closeDialogsIfPortrait();
          if (mounted) openJwDocs(context, title: 'JW Documents', url: target, icon: JwIcons.publications_pile, categoryId: 17);
          return null;
        }

        if (widget.publication.documentsManager!.online && href is String) {
          if (JwOrgClient.parseFootnoteLink(href) != null ||
              JwOrgClient.parseBibleFootnoteLink(href) != null) {
            return await _fetchJwOrgFootnote(href);
          }
          final jwOrgUrl = JwOrgClient.parseArticleLink(href);
          if (jwOrgUrl != null) {
            return await _openJwOrgArticleLink(jwOrgUrl);
          }
          if (href.startsWith('$wolLinkPrefix/wol/')) {
            return await _openWolLink(href, infoPublication: infoPublication);
          }
        }

        Publication? publication;
        int? mepsDocumentId;
        int? dialogLangId; // langue de l'extrait affiché (null = page principale)

        if (infoPublication != null) {
          final rawIssueTag = infoPublication['issueTagNumber'] ?? 0;
          final rawMepsLanguageId = infoPublication['mepsLanguageId'];
          final rawMepsDocumentId = infoPublication['mepsDocumentId'];

          int issueTag = rawIssueTag is int
              ? rawIssueTag
              : int.parse(rawIssueTag.toString());
          int mepsLanguageId = rawMepsLanguageId is int
              ? rawMepsLanguageId
              : int.parse(rawMepsLanguageId.toString());
          mepsDocumentId = rawMepsDocumentId != null
              ? (rawMepsDocumentId is int
                    ? rawMepsDocumentId
                    : int.parse(rawMepsDocumentId.toString()))
              : null;

          dialogLangId = mepsLanguageId;
          publication = PublicationRepository()
              .getByCompositeKeyForDownloadWithMepsLanguageId(
                infoPublication['keySymbol'],
                issueTag,
                mepsLanguageId,
              );
        }

        // Si args[2] est fourni (true depuis le JS), on ne déclenche pas de navigation directe dans fetchExtractPublication
        // afin d'éviter la double ouverture au retour (gérée proprement par openPublicationLink).
        final bool previewOnly = args.length > 2 ? (args[2] == true) : false;

        Map<String, dynamic>? extractPublication =
            await fetchExtractPublication(
              context,
              'document',
              widget.publication,
              publication,
              mepsDocumentId,
              href,
              (page, startBlockId, endBlockId, articleId) =>
                  _jumpToPageClosingDialogs(
                    page,
                    startBlockId: startBlockId,
                    endBlockId: endBlockId,
                    articleId: articleId,
                  ),
              (firstBlockId, lastBlockId, {articleId}) =>
                  _jumpToBlockIdClosingDialogs(
                    firstBlockId,
                    lastBlockId,
                    articleId: articleId,
                  ),
              previewOnly: previewOnly,
              inDialog: infoPublication != null,
              dialogMepsLanguageId: dialogLangId,
              onBeforeOpenPage: _saveDialogsState,
              onAfterOpenPage: _syncAfterNavigation,
            );
        return extractPublication;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchCommentaries',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) return null;
        Map<String, dynamic>? versesCommentaries = await fetchCommentaries(
          context,
          widget.publication,
          args[0],
          _jumpToPageClosingDialogs,
          _jumpToBlockIdClosingDialogs,
          previewOnly: args.length > 1 && args[1] == true,
        );
        return versesCommentaries;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchFootnote',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) {
          final response = await _fetchJwOrgFootnote(args[0].toString());
          return response?['footnote'];
        }
        Map<String, dynamic> footnote = await fetchFootnote(
          context,
          widget.publication,
          args[0],
        );
        return footnote;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchVersesReference',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) {
          final h = args[0].toString();
          final bibleReference = JwOrgClient.parseBibleVerseReferenceLink(h);
          if (bibleReference != null) {
            try {
              final pages = await widget.publication.documentsManager!
                  .loadOnlineBibleVerses(
                    bible: bibleReference.$1,
                    targetVerses: bibleReference.$2,
                  );
              return {
                'verseReferences': await Future.wait(pages.map(_wolVerseItem)),
              };
            } catch (e) {
              AppLogger.logger.w(
                'Renvois bibliques JW.ORG impossibles à charger',
                error: e,
              );
              return {'verseReferences': []};
            }
          }

          if (h.startsWith('$jwOrgVerseLinkPrefix/')) {
            final reference = JwOrgClient.parseBibleVerseLink(h);
            if (reference == null) return {'verseReferences': []};
            try {
              final pages = await widget.publication.documentsManager!
                  .loadOnlineBibleVerses(
                    bible: reference.$1,
                    targetVerses: reference.$2,
                  );
              return {
                'verseReferences': await Future.wait(pages.map(_wolVerseItem)),
              };
            } catch (e) {
              AppLogger.logger.w(
                'Renvoi biblique JW.ORG impossible à charger',
                error: e,
              );
              return {'verseReferences': []};
            }
          }

          // Verset WOL cliqué dans un chapitre ou un dialogue : dialogue « Renvois »
          if (!h.startsWith('$wolVerseLinkPrefix/wol/')) return null;
          try {
            final response = await widget.publication.documentsManager!.wol
                .fetchResponse(h.substring(wolVerseLinkPrefix.length));
            final items = <Map<String, dynamic>>[];
            for (final page in response.pages) {
              items.add(await _wolVerseItem(page));
            }
            return {'verseReferences': items};
          } catch (e) {
            AppLogger.logger.w('Renvoi WOL impossible à charger', error: e);
            return {'verseReferences': []};
          }
        }
        Map<String, dynamic> versesReference = await fetchVersesReference(
          context,
          widget.publication,
          args[0],
        );
        return versesReference;
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'fetchVerseInfo',
      callback: (args) async {
        try {
          AppLogger.logger.d('fetchVerseInfo: START');
        Document document = widget.publication.documentsManager!
            .getCurrentDocument();

        // En ligne, les informations éditoriales ne sont pas disponibles localement,
        // mais les surlignages et notes personnelles restent liés à la référence biblique.
        if (widget.publication.documentsManager!.online) {
          final request = args.isNotEmpty && args[0] is Map
              ? Map<String, dynamic>.from(args[0] as Map)
              : <String, dynamic>{};
          final book =
              int.tryParse(request['bookNumber']?.toString() ?? '') ??
              document.bookNumber;
          final chapter =
              int.tryParse(request['chapterNumber']?.toString() ?? '') ??
              document.chapterNumberBible;
          final verse = int.tryParse(request['id']?.toString() ?? '');
          final mepsLanguageId =
              int.tryParse(request['mepsLanguageId']?.toString() ?? '') ??
              widget.publication.mepsLanguage.languageId;
          final symbol =
              request['keySymbol']?.toString() ?? widget.publication.keySymbol;
          final userdata = book == null || chapter == null || verse == null
              ? {'blockRanges': <dynamic>[], 'notes': <dynamic>[]}
              : await _bibleVerseUserdata(
                  book: book,
                  firstChapter: chapter,
                  lastChapter: chapter,
                  firstVerse: verse,
                  lastVerse: verse,
                  symbol: symbol,
                  mepsLanguageId: mepsLanguageId,
                );
          return {
            'title':
                '${document.getDisplayTitle()}:${request['id']?.toString() ?? ''}',
            'commentary': [],
            'medias': [],
            'versions': [],
            'guide': [],
            'footnotes': [],
            'blockRanges': userdata['blockRanges'],
            'notes': userdata['notes'],
          };
        }

        final request = args.isNotEmpty && args[0] is Map
            ? Map<String, dynamic>.from(args[0] as Map)
            : <String, dynamic>{};
        final book =
            int.tryParse(request['bookNumber']?.toString() ?? '') ??
            document.bookNumber;
        final chapter =
            int.tryParse(request['chapterNumber']?.toString() ?? '') ??
            document.chapterNumberBible;
        final verse = int.tryParse(request['id']?.toString() ?? '');
        if (book == null || chapter == null || verse == null) {
          throw const FormatException(
            'Coordonnées du verset invalides pour afficher ses informations.',
          );
        }

        // Préparation des segments
        AppLogger.logger.d('fetchVerseInfo: getting bible segments...');
        final bibleSegments = await BibleCluesInfo().getBibleVerseId(
          book,
          chapter,
          verse,
        );
        int verseId = bibleSegments['NWTR']?['end'] ?? 0;
        AppLogger.logger.d('fetchVerseInfo: verseId=$verseId, starting parallel fetches...');

        Future<List<Map<String, dynamic>>> verseCommentaries =
            fetchVerseCommentaries(context, widget.publication, verseId, false);
        Future<List<Map<String, dynamic>>> verseMedias = fetchVerseMedias(
          context,
          widget.publication,
          verseId,
        );
        Future<List<Map<String, dynamic>>> verseVersions =
            fetchOtherVersesVersions(
              context,
              widget.publication,
              book,
              chapter,
              verse,
              bibleSegments,
            );
        Future<List<Map<String, dynamic>>> verseResearchGuide =
            fetchVerseResearchGuide(
              context,
              widget.publication,
              verseId,
              false,
            );
        Future<List<Map<String, dynamic>>> verseFootnotes = fetchVerseFootnotes(
          context,
          widget.publication,
          book,
          chapter,
          verse,
          verseId,
        );

        AppLogger.logger.d('fetchVerseInfo: awaiting commentary...');
        final commentaryResult = await verseCommentaries;
        AppLogger.logger.d('fetchVerseInfo: awaiting medias...');
        final mediasResult = await verseMedias;
        AppLogger.logger.d('fetchVerseInfo: awaiting versions...');
        final versionsResult = await verseVersions;
        AppLogger.logger.d('fetchVerseInfo: awaiting guide...');
        final guideResult = await verseResearchGuide;
        AppLogger.logger.d('fetchVerseInfo: awaiting footnotes...');
        final footnotesResult = await verseFootnotes;
        AppLogger.logger.d('fetchVerseInfo: all awaits done, building result...');

        final verseInfo = {
          'title': BibleCluesInfo().getVerse(book, chapter, verse),
          'commentary': commentaryResult,
          'medias': mediasResult,
          'versions': versionsResult,
          'guide': guideResult,
          'footnotes': footnotesResult,
          'notes': context
              .read<NotesController>()
              .getNotesByItem(
                firstBookNumber: book,
                lastBookNumber: book,
                firstChapterNumber: chapter,
                lastChapterNumber: chapter,
                firstBlockIdentifier: verse,
                lastBlockIdentifier: verse,
              )
              .map((n) => n.toMap())
              .toList(),
        };

        AppLogger.logger.d('fetchVerseInfo: returning result');
        return verseInfo;
        } catch (e, stackTrace) {
        AppLogger.logger.e('fetchVerseInfo: ERROR', error: e, stackTrace: stackTrace);
        rethrow;
        }
      },
    );

    // Dialog de base d'une Bible : aperçu du chapitre + infos de tous les versets (requêtes groupées)
    controller.addJavaScriptHandler(
      handlerName: 'fetchChapterInfo',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) return null;
        final int index = (args[0] as num).toInt();
        return await fetchChapterInfo(context, widget.publication, index);
      },
    );

    // Dialog de base d'une Bible : versets qui ont un guide de recherche (en arrière-plan)
    controller.addJavaScriptHandler(
      handlerName: 'fetchChapterGuideInfo',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) return <dynamic>[];
        final int index = (args[0] as num).toInt();
        return await fetchChapterGuideInfo(context, widget.publication, index);
      },
    );

    // Contenu du guide de recherche : seulement quand on clique sur « Guide de recherche »
    controller.addJavaScriptHandler(
      handlerName: 'fetchVerseGuide',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) return null;
        final int index = (args[0]['index'] as num).toInt();
        final int verse = (args[0]['verse'] as num).toInt();
        return await fetchVerseGuide(context, widget.publication, index, verse);
      },
    );

    // Dialog de base d'une Bible : le guide de recherche (rsg) existe dans la langue de la Bible mais n'est pas téléchargé
    controller.addJavaScriptHandler(
      handlerName: 'fetchResearchGuideStatus',
      callback: (args) async {
        if (widget.publication.documentsManager!.online)
          return {'needsDownload': false};
        try {
          final guide = await _findResearchGuide();
          return {
            'needsDownload': guide != null && !guide.isDownloadedNotifier.value,
          };
        } catch (e) {
          return {'needsDownload': false};
        }
      },
    );

    // Bouton « Télécharger » du message du guide de recherche
    controller.addJavaScriptHandler(
      handlerName: 'downloadResearchGuide',
      callback: (args) async {
        try {
          final guide = await _findResearchGuide();
          if (guide == null) return false;
          if (guide.isDownloadedNotifier.value) return true;
          // Même dialog de progression que partout (Annuler / Masquer), sans ouvrir la publication ensuite
          await showDownloadProgressDialog(context, guide);
          return guide.isDownloadedNotifier.value;
        } catch (e) {
          AppLogger.logger.e(
            'Téléchargement du guide de recherche impossible',
            error: e,
          );
          return false;
        }
      },
    );

    // Dialog de base d'un article : notes de bas de page du document
    controller.addJavaScriptHandler(
      handlerName: 'fetchDocumentFootnotes',
      callback: (args) async {
        if (widget.publication.documentsManager!.online) return null;
        final int index = (args[0] as num).toInt();
        return await fetchDocumentFootnotes(widget.publication, index);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openMepsDocument',
      callback: (args) async {
        Map<String, dynamic>? document = args[0];
        if (document != null && document['jwdocsLank'] != null) {
          await _closeDialogsIfPortrait();
          if (!mounted) return;
          openJwDocs(context,
              title: '${document['titleText']}',
              url: jwDocsLink('${document['jwdocsLank']}', '${document['jwdocsLanguage']}'),
              icon: JwIcons.publications_pile,
              categoryId: 17);
          return;
        }
        if (document != null) {
          if (document['mepsDocumentId'] != null) {
            // Conversion de mepsDocumentId et mepsLanguageId
            String keySymbol = document['keySymbol'];
            int? issueTag =
                (document['issueTagNumber'] is int
                    ? document['issueTagNumber']
                    : int.tryParse(document['issueTagNumber'].toString())) ??
                0;
            int? mepsDocumentId = document['mepsDocumentId'] is int
                ? document['mepsDocumentId']
                : int.tryParse(document['mepsDocumentId'].toString());
            int? mepsLanguageId = document['mepsLanguageId'] is int
                ? document['mepsLanguageId']
                : int.tryParse(document['mepsLanguageId'].toString());

            // Correction : Conversion de startParagraphId et endParagraphId
            // J'utilise .toString() pour garantir que même si ce n'est pas un String initialement (mais non-int), on essaie de le parser.
            int? startParagraphId = document['startParagraphId'] != null
                ? (document['startParagraphId'] is int
                      ? document['startParagraphId']
                      : int.tryParse(document['startParagraphId'].toString()))
                : null;

            int? endParagraphId = document['endParagraphId'] != null
                ? (document['endParagraphId'] is int
                      ? document['endParagraphId']
                      : int.tryParse(document['endParagraphId'].toString()))
                : null;

            // Appel de la vue de document avec les IDs convertis
            if (widget.publication.keySymbol == keySymbol &&
                widget.publication.issueTagNumber == issueTag &&
                mepsLanguageId == widget.publication.mepsLanguage.languageId) {
              // Même publication : on ferme le dialogue (uniquement en portrait) pour voir la page
              await _closeDialogsIfPortrait();

              if (mepsDocumentId != null &&
                  mepsDocumentId !=
                      widget.publication.documentsManager!
                          .getCurrentDocument()
                          .mepsDocumentId) {
                int index = widget.publication.documentsManager!
                    .getIndexFromMepsDocumentId(mepsDocumentId);
                if (startParagraphId != null) {
                  await _jumpToPage(
                    index,
                    startBlockId: startParagraphId,
                    endBlockId: endParagraphId ?? startParagraphId,
                  );
                } else {
                  await _jumpToPage(index);
                }
              } else if (startParagraphId != null) {
                await _jumpToBlockId(
                  startParagraphId,
                  endParagraphId ?? startParagraphId,
                );
              }
            } else if (widget.publication.documentsManager!.online &&
                document['type'] != 'verse' &&
                document['type'] != 'verse-references' &&
                document['type'] != 'commentary') {
              // Lecture en ligne : la publication s'ouvre aussi en ligne (WOL), comme les autres
              await _saveDialogsState();
              if (!mounted) return;

              // La publication de l'extrait est connue (catalogue) : on l'ouvre elle-même (téléchargée ou en ligne)
              final Publication? ownerPub = mepsLanguageId == null
                  ? null
                  : await getPublication(mepsDocumentId!, mepsLanguageId);
              if (!mounted) return;
              if (ownerPub != null && mepsLanguageId != null) {
                await showDocumentPage(
                  context,
                  mepsDocumentId!,
                  mepsLanguageId,
                  startParagraphId: startParagraphId,
                  endParagraphId: endParagraphId,
                  launchInWeb: false,
                  // Titre de l'article en haut, nom de la publication en sous-titre
                  // NB: Dans le JSON, titleText = titre de l'article, subtitleText = nom de la pub
                  title: document['titleText']?.toString(),
                  subtitle: document['subtitleText']?.toString(),
                );
                await _syncAfterNavigation();
                return;
              }

              final articleUrl = JwOrgClient.parseArticlePagePath(
                document['wolPath']?.toString() ?? '',
              );
              if (articleUrl != null) {
                await showPageArticle(
                  document['titleText']?.toString() ?? '',
                  articleUrl.toString(),
                  language: MepsLanguages.fromId(mepsLanguageId),
                  publicationTitle: document['subtitleText']?.toString(),
                );
                await _syncAfterNavigation();
                return;
              }

              // Publication hors catalogue : le document s'ouvre en ligne dans la publication en cours
              await showPageDocument(
                widget.publication,
                mepsDocumentId!,
                startParagraphId: startParagraphId,
                endParagraphId: endParagraphId,
                path:
                    document['wolPath']?.toString() ??
                    widget.publication.documentsManager!.wol.documentPath(
                      mepsDocumentId,
                    ),
                // Titre de l'article en haut, nom de la publication en sous-titre
                // NB: Dans le JSON, titleText = titre de l'article, subtitleText = nom de la pub
                title: document['titleText']?.toString(),
                subtitle: document['subtitleText']?.toString(),
              );
              await _syncAfterNavigation();
            } else {
              // Position exacte des dialogues sauvegardée AVANT la navigation, restaurée au retour
              await _saveDialogsState();
              if (!mounted) return;

              await showDocumentPage(
                context,
                mepsDocumentId!,
                mepsLanguageId!,
                startParagraphId: startParagraphId,
                endParagraphId: endParagraphId,
                launchInWeb: false,
                // Titre de l'article en haut, nom de la publication en sous-titre
                // NB: Dans le JSON, titleText = titre de l'article, subtitleText = nom de la pub
                title: document['titleText']?.toString(),
                subtitle: document['subtitleText']?.toString(),
              );

              // Retour de la nouvelle page : notes + userdata des dialogues rechargés, dialogues redessinés à leur position
              await _syncAfterNavigation();
            }
          } else if (widget.publication.documentsManager!.online &&
              document['type'] != 'verse' &&
              document['type'] != 'verse-references' &&
              document['type'] != 'commentary') {
            final articleUrl = JwOrgClient.parseArticlePagePath(
              document['wolPath']?.toString() ?? '',
            );
            if (articleUrl != null) {
              await _saveDialogsState();
              await showPageArticle(
                document['titleText']?.toString() ?? '',
                articleUrl.toString(),
                language: MepsLanguages.fromId(
                  int.tryParse('${document['mepsLanguageId']}'),
                ),
                publicationTitle: document['subtitleText']?.toString(),
              );
              await _syncAfterNavigation();
            }
          } else if (document['type'] != null &&
              (document['type'] == 'verse' ||
                  document['type'] == 'verse-references' ||
                  document['type'] == 'commentary')) {
            Map<String, dynamic> verse = args.length == 1 ? args[0] : args[1];
            String keySymbol = document['keySymbol'];
            int mepsLanguageId = document['mepsLanguageId'];
            int bookNumber1 = verse['firstBookNumber'] ?? verse['bookNumber'];
            int bookNumber2 = verse['lastBookNumber'] ?? bookNumber1;
            int chapterNumber1 =
                verse['firstChapterNumber'] ?? verse['chapterNumber'];
            int chapterNumber2 = verse['lastChapterNumber'] ?? chapterNumber1;

            int? firstVerseNumber =
                verse['firstVerseNumber'] ?? verse['verseNumber'];
            int? lastVerseNumber = verse['lastVerseNumber'] ?? firstVerseNumber;

            if (widget.publication.keySymbol == keySymbol &&
                mepsLanguageId == widget.publication.mepsLanguage.languageId) {
              // Même publication : on ferme le dialogue (uniquement en portrait) pour voir la page
              await _closeDialogsIfPortrait();

              bool hasSameChapter =
                  bookNumber1 == bookNumber2 &&
                  chapterNumber1 == chapterNumber2;
              // on réutilise le lastVerseNumber calculé plus haut (verse['lastVerseNumber'] ?? firstVerseNumber)
              final int? endVerse = hasSameChapter ? lastVerseNumber : null;

              if (bookNumber1 !=
                      widget.publication.documentsManager!
                          .getCurrentDocument()
                          .bookNumber ||
                  chapterNumber1 !=
                      widget.publication.documentsManager!
                          .getCurrentDocument()
                          .chapterNumberBible) {
                int index = widget.publication.documentsManager!
                    .getIndexFromBookNumberAndChapterNumber(
                      bookNumber1,
                      chapterNumber1,
                    );
                if (firstVerseNumber != null) {
                  await _jumpToPage(
                    index,
                    startBlockId: firstVerseNumber,
                    endBlockId: endVerse ?? firstVerseNumber,
                  );
                } else {
                  await _jumpToPage(index);
                }
              } else if (firstVerseNumber != null) {
                await _jumpToBlockId(
                  firstVerseNumber,
                  endVerse ?? firstVerseNumber,
                );
              }
            } else if (widget.publication.documentsManager!.online) {
              // Lecture en ligne : on ouvre LA BIBLE du verset (et non la publication en cours),
              // téléchargée si on l'a, sinon en ligne (WOL)
              await _saveDialogsState();
              if (!mounted) return;

              Publication? bible = PublicationRepository()
                  .getByCompositeKeyForDownloadWithMepsLanguageId(
                    keySymbol,
                    0,
                    mepsLanguageId,
                  );
              bible ??= await CatalogDatabase().searchPub(
                keySymbol,
                0,
                mepsLanguageId,
              );

              if (bible != null) {
                final bool ready =
                    bible.isDownloadedNotifier.value ||
                    await ensureOnlinePublication(bible) != null;
                if (ready) {
                  await showPageBibleChapter(
                    bible,
                    bookNumber1,
                    chapterNumber1,
                    lastBookNumber: bookNumber2,
                    lastChapterNumber: chapterNumber2,
                    firstVerse: firstVerseNumber,
                    lastVerse: lastVerseNumber,
                  );
                }
              } else {
                await showChapterView(
                  context,
                  keySymbol,
                  mepsLanguageId,
                  bookNumber1,
                  chapterNumber1,
                  lastBookNumber: bookNumber2,
                  lastChapterNumber: chapterNumber2,
                  firstVerseNumber: firstVerseNumber,
                  lastVerseNumber: lastVerseNumber,
                );
              }

              await _syncAfterNavigation();
            } else {
              await _saveDialogsState();

              await showChapterView(
                context,
                keySymbol,
                mepsLanguageId,
                bookNumber1,
                chapterNumber1,
                lastBookNumber: bookNumber2,
                lastChapterNumber: chapterNumber2,
                firstVerseNumber: firstVerseNumber,
                lastVerseNumber: lastVerseNumber,
              );

              // Retour de la nouvelle page : notes + userdata des dialogues rechargés
              await _syncAfterNavigation();
            }
          }
        }
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'onInputChange',
      callback: (args) {
        String tag = args[0]['tag'];
        String value = args[0]['value'];
        widget.publication.documentsManager!
            .getCurrentDocument()
            .updateOrInsertInputFieldValue(tag, value);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'bookmark',
      callback: (args) async {
        final arg = args[0];

        final int? id = arg['id'];
        final String snippet = arg['snippet'];

        final docManager = widget.publication.documentsManager!;
        final currentDoc = docManager.getCurrentDocument();

        Bookmark? bookmark;

        if (currentDoc.isBibleChapter()) {
          // Cas d’un verset
          int? blockIdentifier = id;
          int blockType = blockIdentifier != null ? 2 : 0;

          bookmark = await showBookmarkDialog(
            context,
            widget.publication,
            webViewController: _controller,
            bookNumber: currentDoc.bookNumber,
            chapterNumber: currentDoc.chapterNumberBible,
            title:
                '${currentDoc.displayTitle} ${currentDoc.chapterNumberBible}:$blockIdentifier',
            snippet: snippet.trim(),
            blockType: blockType,
            blockIdentifier: blockIdentifier,
          );
        } else {
          // Cas d’un paragraphe classique
          int? blockIdentifier = id;
          int blockType = blockIdentifier != null ? 1 : 0;

          bookmark = await showBookmarkDialog(
            context,
            widget.publication,
            webViewController: _controller,
            mepsDocumentId: currentDoc.mepsDocumentId,
            title: currentDoc.displayTitle,
            snippet: snippet.trim(),
            blockType: blockType,
            blockIdentifier: blockIdentifier,
          );
        }

        if (bookmark != null) {
          if (bookmark.location.bookNumber != null &&
              bookmark.location.chapterNumber != null) {
            final page = docManager.documents.indexWhere(
              (doc) =>
                  doc.bookNumber == bookmark!.location.bookNumber &&
                  doc.chapterNumberBible == bookmark.location.chapterNumber,
            );

            if (page !=
                widget.publication.documentsManager!.selectedDocumentId) {
              if (bookmark.blockIdentifier != null) {
                await _jumpToPage(
                  page,
                  startBlockId: bookmark.blockIdentifier,
                  endBlockId: bookmark.blockIdentifier,
                );
              } else {
                await _jumpToPage(page);
              }
            } else if (bookmark.blockIdentifier != null) {
              _jumpToBlockId(
                bookmark.blockIdentifier!,
                bookmark.blockIdentifier!,
              );
            }
          } else if (bookmark.location.mepsDocumentId != null) {
            final page = docManager.documents.indexWhere(
              (doc) => doc.mepsDocumentId == bookmark!.location.mepsDocumentId,
            );
            if (page !=
                widget.publication.documentsManager!.selectedDocumentId) {
              if (bookmark.blockIdentifier != null) {
                await _jumpToPage(
                  page,
                  startBlockId: bookmark.blockIdentifier,
                  endBlockId: bookmark.blockIdentifier,
                );
              } else {
                await _jumpToPage(page);
              }
            } else if (bookmark.blockIdentifier != null) {
              _jumpToBlockId(
                bookmark.blockIdentifier!,
                bookmark.blockIdentifier!,
              );
            }
          } else if (bookmark.blockIdentifier != null) {
            _jumpToBlockId(
              bookmark.blockIdentifier!,
              bookmark.blockIdentifier!,
            );
          }
        }
      },
    );

    // Gestionnaire pour attribuer le paragraphe/verset lu à une VISITE
    controller.addJavaScriptHandler(
      handlerName: 'visit',
      callback: (args) async {
        final arg = args[0];
        final int blockId = arg['id'];
        final bool isBible = arg['isBible'];
        final document = widget.publication.documentsManager!
            .getCurrentDocument();

        await logVisitSessionFromReading(
          context,
          keySymbol: widget.publication.keySymbol,
          issueTagNumber: widget.publication.issueTagNumber,
          mepsLanguageId: widget.publication.mepsLanguage.languageId,
          documentId: document.mepsDocumentId,
          publicationTitle: widget.publication.title,
          documentTitle: document.getDisplayTitle(),
          blockType: isBible
              ? 2
              : 1, // 1 = paragraphe, 2 = verset — voir note ci-dessous
          blockId: blockId,
        );
      },
    );

    // Gestionnaire pour attribuer le paragraphe/verset lu à un COURS BIBLIQUE
    controller.addJavaScriptHandler(
      handlerName: 'bibleStudy',
      callback: (args) async {
        final arg = args[0];
        final int blockId = arg['id'];
        final bool isBible = arg['isBible'];
        final document = widget.publication.documentsManager!
            .getCurrentDocument();

        await logBibleStudySessionFromReading(
          context,
          keySymbol: widget.publication.keySymbol,
          issueTagNumber: widget.publication.issueTagNumber,
          mepsLanguageId: widget.publication.mepsLanguage.languageId,
          documentId: document.mepsDocumentId,
          publicationTitle: widget.publication.title,
          documentTitle: document.getDisplayTitle(),
          blockType: isBible
              ? 2
              : 1, // 1 = paragraphe, 2 = verset — voir note ci-dessous
          blockId: blockId,
        );
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'share',
      callback: (args) async {
        final arg = args[0];
        final int id = arg['id'];

        showDocumentShareDialog(
          context,
          widget.publication.documentsManager!.getCurrentDocument(),
          id: id,
        );
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'copyText',
      callback: (args) async {
        Clipboard.setData(ClipboardData(text: args[0]['text']));
      },
    );

    // Toolbar d'un paragraphe / verset (langue des signes) : vidéo flottante au marqueur correspondant
    controller.addJavaScriptHandler(
      handlerName: 'playVideo',
      callback: (args) async {
        final arg = args[0];
        final bool isBible = arg['isBible'] == true;
        final int id = arg['id'];

        try {
          final doc = widget.publication.documentsManager!.getCurrentDocument();
          final info = await SignLanguageRepository.findForDocument(
            widget.publication,
            doc,
          );
          if (info == null) return;

          final Duration? start =
              await SignLanguageRepository.startForTextTarget(
                info,
                isBible: isBible,
                id: id,
              );
          final video = await SignLanguageRepository.resolveVideo(
            widget.publication,
            info.multimedia,
            title: info.displayTitle,
            duration: info.totalDuration,
          );
          if (!mounted) return;
          await openFloatingVideoAt(context, video, start ?? Duration.zero);
          // Force le rafraîchissement de la fenêtre flottante après un court délai
          // (la WebView peut bloquer le repaint immédiat)
          if (mounted) {
            await Future.delayed(const Duration(milliseconds: 100));
            GlobalKeyService.mainPageKey.currentState?.refreshFloatingWindow();
          }
        } catch (e) {
          AppLogger.logger.e(
            'Impossible d\'ouvrir la vidéo au paragraphe',
            error: e,
          );
        }
      },
    );

    // Extrait vidéo (langue des signes) : lu directement depuis Extract / ExtractMultimedia / ExtractVideoMarker
    controller.addJavaScriptHandler(
      handlerName: 'openSignLanguageExtract',
      callback: (args) async {
        try {
          final arg = args[0];
          final int? extractId = arg['extractId'] is int
              ? arg['extractId'] as int
              : int.tryParse('${arg['extractId']}');
          if (extractId == null) return;

          Publication publication = widget.publication;
          final String? keySymbol = arg['sourceKeySymbol']?.toString();
          if (keySymbol != null && keySymbol != publication.keySymbol) {
            final int issueTag =
                int.tryParse('${arg['sourceIssueTagNumber'] ?? 0}') ?? 0;
            final int? languageId = int.tryParse(
              '${arg['sourceMepsLanguageId']}',
            );
            if (languageId != null) {
              publication =
                  PublicationRepository()
                      .getByCompositeKeyForDownloadWithMepsLanguageId(
                        keySymbol,
                        issueTag,
                        languageId,
                      ) ??
                  publication;
            }
          }

          final attachment = await SignLanguageRepository.loadExtractAttachment(
            publication,
            extractId,
          );
          if (attachment == null || !mounted) return;

          await showPageSignLanguageExtract(
            context,
            publication: publication,
            mepsDocumentId: widget.publication.documentsManager!
                .getCurrentDocument()
                .mepsDocumentId,
            extract: attachment,
          );
        } catch (e) {
          AppLogger.logger.e('Impossible d\'ouvrir l\'extrait vidéo', error: e);
        }
      },
    );

    // Extrait WOL avec vidéo (langue des signes) : vidlink -> vidéo + marqueurs en ligne, lue de startTime à startTime + duration
    controller.addJavaScriptHandler(
      handlerName: 'openWolSignLanguageExtract',
      callback: (args) async {
        try {
          final arg = args[0];
          final dm = widget.publication.documentsManager;
          if (dm == null) return;

          final video = WolVideo(
            jsonSrc: arg['jsonSrc'].toString(),
            pub: (arg['pub'] ?? '').toString(),
            track: int.tryParse('${arg['track']}'),
            start: Duration(milliseconds: int.tryParse('${arg['startMs']}') ?? 0),
            duration: Duration(milliseconds: int.tryParse('${arg['durationMs']}') ?? 0),
          );

          final media = await dm.wol.fetchVideo(video);
          if (media == null || !mounted) return;

          final attachment = SignLanguageRepository.attachmentFromOnlineVideo(
            media,
            title: (arg['title'] ?? media.title).toString(),
            subtitle: arg['subtitle']?.toString(),
            from: video.start,
            length: video.duration,
          );

          await showPageSignLanguageExtract(
            context,
            publication: widget.publication,
            mepsDocumentId: dm.getCurrentDocument().mepsDocumentId,
            extract: attachment,
          );
        } catch (e) {
          AppLogger.logger.e('Impossible d\'ouvrir l\'extrait vidéo WOL', error: e);
        }
      },
    );

    // Choix texte / vidéo fait dans une boîte de dialogue (verset ou extrait signé) : mémorisé pour la publication
    controller.addJavaScriptHandler(
      handlerName: 'setSignLanguagePresentation',
      callback: (args) async {
        final arg = args[0];
        final String? keySymbol = arg['keySymbol']?.toString();
        final String mode = arg['mode'] == 'text' ? 'text' : 'video';
        if (keySymbol == null || keySymbol.isEmpty) return;
        await AppSharedPreferences().setPublicationPresentation(
          '$keySymbol#video',
          mode,
        );
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'playAudio',
      callback: (args) async {
        final arg = args[0];

        final bool isBible = arg['isBible'];
        final int id = arg['id'];

        try {
          // Trouver l'audio correspondant au document dans une liste
          Audio? audio;

          if (isBible) {
            audio = widget.publication.audiosNotifier.value.firstWhereOrNull(
              (audio) =>
                  audio.bookNumber ==
                      widget.publication.documentsManager!
                          .getCurrentDocument()
                          .bookNumber &&
                  audio.track ==
                      widget.publication.documentsManager!
                          .getCurrentDocument()
                          .chapterNumberBible,
            );
          } else {
            audio = widget.publication.audiosNotifier.value.firstWhereOrNull(
              (audio) =>
                  audio.documentId ==
                  widget.publication.documentsManager!
                      .getCurrentDocument()
                      .mepsDocumentId,
            );
          }

          if (audio != null) {
            // Trouver le marqueur correspondant au paragraphId dans la liste des marqueurs
            Marker? marker;
            if (isBible) {
              marker = audio.markers.firstWhereOrNull(
                (marker) => marker.verseNumber == id,
              );
            } else {
              marker = audio.markers.firstWhereOrNull(
                (marker) => marker.mepsParagraphId == id,
              );
            }

            if (marker != null) {
              // Extraire le startTime du marqueur et vérifier s'il est valide
              String startTime = marker.startTime;
              if (startTime.isEmpty) {
                AppLogger.logger.w(
                  'Le startTime est vide pour le marqueur id: $id',
                );
                return;
              }

              // Analyser la durée
              Duration duration = parseDuration(startTime);

              // Trouver l'index du document
              int? index;
              if (isBible) {
                index = widget.publication.audiosNotifier.value.indexWhere(
                  (audio) =>
                      audio.bookNumber ==
                          widget.publication.documentsManager!
                              .getCurrentDocument()
                              .bookNumber &&
                      audio.track ==
                          widget.publication.documentsManager!
                              .getCurrentDocument()
                              .chapterNumberBible,
                );
              } else {
                index = widget.publication.audiosNotifier.value.indexWhere(
                  (audio) =>
                      audio.documentId ==
                      widget.publication.documentsManager!
                          .getCurrentDocument()
                          .mepsDocumentId,
                );
              }

              if (index != -1) {
                // Afficher le lien du lecteur audio et se positionner au bon startTime
                showAudioPlayerPublicationLink(
                  context,
                  widget.publication,
                  index,
                  start: duration,
                );
              }
            }
          }
        } catch (e) {
          AppLogger.logger.e('Erreur lors de la lecture de l\'audio', error: e);
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'playVerseAudio',
      callback: (args) async {
        dynamic audio = args[0]['audio'];
        dynamic verse = args[0]['verse'];

        int verseNumber = verse['verseNumber'];
        String url = audio['url'];
        Duration startDuration = Duration.zero;
        Duration? endDuration;

        dynamic markers = audio['markers'];

        if (markers != null) {
          for (int i = 0; i < markers.length; i++) {
            if (markers[i]['verseNumber'] == verseNumber) {
              startDuration = parseDuration(markers[i]['startTime']);
              Duration duration = parseDuration(markers[i]['duration']);
              endDuration = startDuration + duration;
              break;
            }
          }
        }

        Publication bible = PublicationRepository().getOrderBibles().first;

        // Remplacement de audio_service.MediaItem par une Map d'extras compatible media_kit
        Map<String, dynamic> extras = {
          'id': '0',
          'album': bible.title,
          'title': BibleCluesInfo().getVerse(
            verse['bookNumber'],
            verse['chapterNumber'],
            verseNumber,
          ),
          'artworkUri': Uri.file(bible.imageSqr!)
              .toString(), // Converti en String pour la consistance
          'stream': true, // Indique au widget qu'il s'agit d'un flux réseau
        };

        showAudioPlayerForLink(
          context,
          url,
          extras,
          initialPosition: startDuration,
          endPosition: endDuration,
        );
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'search',
      callback: (args) async {
        String query = args[0]['query'];
        showPage(SearchPage(query: query));
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'searchVerse',
      callback: (args) async {
        String book = widget.publication.documentsManager!
            .getCurrentDocument()
            .bookNumber
            .toString();
        String chapter = widget.publication.documentsManager!
            .getCurrentDocument()
            .chapterNumberBible
            .toString();
        String verseNumber = args[0]['query'].toString();

        String query = BibleCluesInfo().getVerse(
          int.parse(book),
          int.parse(chapter),
          int.parse(verseNumber),
        );

        // 2. Naviguer vers la nouvelle page et attendre la fermeture de celle-ci
        await showPage(SearchPage(query: query));
      },
    );

    // Appui long sur une vidéo : popup menu « Télécharger la vidéo »
    controller.addJavaScriptHandler(
      handlerName: 'videoLongPressHandler',
      callback: (args) {
        if (args.length >= 3 &&
            args[0] is String &&
            args[1] is num &&
            args[2] is num) {
          showVideoFloatingMenuAtPosition(
            context,
            args[0] as String,
            widget.publication.mepsLanguage.symbol,
            (args[1] as num).toDouble(),
            (args[2] as num).toDouble(),
          );
        }
      },
    );

    // Traduction à la demande d'un extrait (bouton « Traduire » d'un dialog)
    controller.addJavaScriptHandler(
      handlerName: 'translateExtract',
      callback: (args) async {
        try {
          final data = args[0];
          return await translateExtractHtml(
            data['html'] as String,
            data['sourceLang'] as String,
            data['targetLang'] as String,
          );
        } catch (e) {
          return {'translatedText': ''};
        }
      },
    );

    // Gestionnaire pour les modifications des champs de formulaire
    controller.addJavaScriptHandler(
      handlerName: 'onVideoClick',
      callback: (args) async {
        String link = args[0];

        // Extraire les paramètres
        Uri uri = Uri.parse(link);
        String? pub = uri.queryParameters['pub']?.toLowerCase();
        int? issue = uri.queryParameters['issue'] != null
            ? int.parse(uri.queryParameters['issue']!)
            : null;
        int? docId = uri.queryParameters['docid'] != null
            ? int.parse(uri.queryParameters['docid']!)
            : null;
        int? track = uri.queryParameters['track'] != null
            ? int.parse(uri.queryParameters['track']!)
            : null;
        String? langwritten =
            uri.queryParameters['langwritten'] ??
            uri.queryParameters['wtlocale'] ??
            widget.publication.mepsLanguage.symbol;
        int? langId = uri.queryParameters['langId'] != null
            ? int.parse(uri.queryParameters['langId']!)
            : null;

        Media? media;
        if (pub == null && issue == null && docId == null) {
          JwOrgUri? jwOrgUri = JwOrgUri.parse(link);
          if (jwOrgUri.isMediaItem) {
            handleUri(
              jwOrgUri,
              currentContext: context,
              openInCurrentContext: true,
            );
            return;
          }
        }

        media = await MediatorDatabase().getMediaItem(
          keySymbol: pub,
          track: track,
          documentId: docId,
          issueTagNumber: issue,
          mepsLanguage: langId ?? langwritten,
          isVideo: true,
        );

        if (media != null) {
          media.showPlayer(context);
        } else {
          final video = await JwApi.getVideoFromPub(
            pub: pub,
            issue: issue,
            docId: docId,
            track: track,
            langId: langId ?? 0,
          );

          if (video != null) {
            video.showPlayer(context);
          } else {
            // dialog pour importer le média
            showImportMedia(
              context,
              keySymbol: pub,
              documentId: docId,
              issueTagNumber: issue,
              mepsLanguageId: langId,
            );
          }
        }
      },
    );

    // Handler pour récupérer l'image de couverture d'une vidéo WOL (lien vidlink)
    // Appelé par DocumentView.js pour transformer les <video data-json-src="/wol/vidlink/...">
    controller.addJavaScriptHandler(
      handlerName: 'fetchVideoCover',
      callback: (args) async {
        final String jsonSrc = args[0];
        if (jsonSrc.isEmpty) return null;

        final wol = WolClient(widget.publication.mepsLanguage);
        final metadata = await wol.fetchVideoMetadata(jsonSrc);
        return metadata;
      },
    );

    // Redonne le focus natif à la WebView (après un bouton de l'app bar Flutter) pour que focus() / le clavier fonctionnent.
    // Windows (WebView2) : le menu / la barre Flutter reprend le focus APRÈS la fermeture de son animation,
    // donc on le redemande plusieurs fois, en retirant d'abord le focus au widget Flutter courant.
    controller.addJavaScriptHandler(
      handlerName: 'requestWebViewFocus',
      callback: (args) async {
        Future<void> give() async {
          if (!mounted) return;
          try {
            FocusManager.instance.primaryFocus?.unfocus();
            await _controller.requestFocus();
          } catch (_) {}
        }

        await give();
        if (isDesktop()) {
          for (final ms in const [150, 350, 700]) {
            Future.delayed(Duration(milliseconds: ms), give);
          }
        }
      },
    );

    // Lien vers une publication sans extrait à afficher (page entière) : on propose d'ouvrir la publication à la bonne page.
    controller.addJavaScriptHandler(
      handlerName: 'openPublicationLink',
      callback: (args) async {
        if (_isOpeningPublicationLink) return;
        _isOpeningPublicationLink = true;

        try {
          final String? link = args.isNotEmpty ? args[0]?.toString() : null;
          final infoPublication = args.length > 1 ? args[1] : null;
          if (infoPublication == null) return;

          int? toInt(dynamic v) =>
              v == null ? null : (v is int ? v : int.tryParse(v.toString()));

          final String keySymbol = infoPublication['keySymbol'].toString();
          final int issueTag = toInt(infoPublication['issueTagNumber']) ?? 0;
          final int? mepsLanguageId = toInt(infoPublication['mepsLanguageId']);
          int? mepsDocumentId = toInt(infoPublication['mepsDocumentId']);
          if (mepsLanguageId == null) return;

          int? startParagraph;
          int? endParagraph;

          // Découpage du lien (ex: jwpub://p/E:43000023/55-55)
          if (link != null && link.isNotEmpty) {
            String cleanLink = link.replaceFirst('jwpub://', '');
            List<String> parts = cleanLink.split('/');

            // Priorité au mepsDocumentId présent dans le lien
            if (parts.length > 1 && parts[1].contains(':')) {
              mepsDocumentId =
                  int.tryParse(parts[1].split(':')[1]) ?? mepsDocumentId;
            }

            if (parts.length > 2) {
              String lastPart = parts.last.split(
                ':',
              )[0]; // Ignore tout après ":"

              if (lastPart.contains('-')) {
                List<String> paragraphParts = lastPart.split('-');
                startParagraph = int.tryParse(paragraphParts[0]);
                endParagraph = int.tryParse(paragraphParts[1]);
              } else if (RegExp(r'^\d+$').hasMatch(lastPart)) {
                startParagraph = int.tryParse(lastPart);
                endParagraph = startParagraph;
              }
            }
          }

          final Publication? publication = PublicationRepository()
              .getByCompositeKeyForDownloadWithMepsLanguageId(
                keySymbol,
                issueTag,
                mepsLanguageId,
              );

          if (publication != null &&
              publication.isDownloadedNotifier.value &&
              mepsDocumentId != null) {
            await _saveDialogsState();
            await showDocumentPage(
              context,
              mepsDocumentId,
              mepsLanguageId,
              startParagraphId: startParagraph,
              endParagraphId: endParagraph,
              launchInWeb: false,
              // Titre de l'article en haut, nom de la publication en sous-titre
              // NB: Dans le JSON, titleText = titre de l'article, subtitleText = nom de la pub
              title: infoPublication['titleText']?.toString(),
              subtitle: infoPublication['subtitleText']?.toString(),
            );
            await _syncAfterNavigation();
          } else {
            showDocumentDialog(
              context,
              keySymbol.toLowerCase(),
              mepsDocumentId?.toString(),
              null,
              issueTag == 0 ? null : issueTag.toString(),
              publication?.mepsLanguage.symbol ??
                  widget.publication.mepsLanguage.symbol,
              null,
            );
          }
        } finally {
          await Future.delayed(const Duration(milliseconds: 300));
          if (mounted) {
            _isOpeningPublicationLink = false;
          }
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'showDocumentDialog',
      callback: (args) async {
        String href = args[0];

        // Extraire les paramètres
        final uri = Uri.parse(href);

        final pub = uri.queryParameters['pub']?.toLowerCase();
        final docId = uri.queryParameters['docid'];
        final track = uri.queryParameters['track'];
        final issue = uri.queryParameters['issue'];
        final fileformat = uri.queryParameters['fileformat'];
        final langwritten =
            uri.queryParameters['langwritten'] ??
            widget.publication.mepsLanguage.symbol;

        if ((pub != null || docId != null)) {
          // PDF : renvoyé au JS (pages en images) pour être affiché dans le dialogue d'extrait
          if (isPdfDownloadFormat(fileformat)) {
            return await fetchPdfDialogData(context, pub, docId, track, issue, langwritten);
          }
          showDocumentDialog(
            context,
            pub,
            docId,
            track,
            issue,
            langwritten,
            fileformat,
          );
        }
        return null;
      },
    );

    // Bouton « Ouvrir en grand » du dialogue PDF : ouvre le PDF dans la page PDF complète
    controller.addJavaScriptHandler(
      handlerName: 'openPdfDocument',
      callback: (args) async {
        await openPdfDocumentFromLink(context, args[0] as String, widget.publication.mepsLanguage.symbol);
      },
    );

    // Bouton « Télécharger une bible » (affiché quand aucune Bible n'est disponible)
    controller.addJavaScriptHandler(
      handlerName: 'openBibleDownload',
      callback: (args) async {
        // À ADAPTER : même dialogue que le bouton « Langues » de la barre du haut.
        // Remplacez par la navigation vers la section Bible si vous préférez.
        await showLanguagePubDialog(context, null);
        WebViewSettingsService().updateHasBibles();
      },
    );

    // Liens des notes (NoteView.js) : verset jwpub://b/NWTR/43:11:55-43:11:55 et liens web
    controller.addJavaScriptHandler(
      handlerName: 'openVerse',
      callback: (args) async {
        await openNoteVerse(context, Map<String, dynamic>.from(args[0]));
      },
    );

    registerNoteLinkHandlers(controller);

    controller.addJavaScriptHandler(
      handlerName: 'pickNoteLink',
      callback: (args) async {
        return await pickNoteLink(
          context,
          args[0]['kind'] as String,
          // clavier resté ouvert : on rend le focus natif à la WebView avant de retirer le champ invisible
          restoreWebViewFocus: () async {
            if (!mounted) return;
            await _controller.requestFocus();
            await _controller.showSoftKeyboard();
          },
        );
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openJwLink',
      callback: (args) async {
        await openNoteJwLink(context, args[0]['href'] as String);
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'openLink',
      callback: (args) async {
        await openNoteLink(context, args[0]['url'] as String);
      },
    );

    registerDialogAudioHandlers(controller, () => context);

    controller.addJavaScriptHandler(
      handlerName: 'openCustomizeVersesDialog',
      callback: (args) async {
        bool hasChanges = await showCustomizeVersesDialog(context);
        if (hasChanges) {
          WebViewSettingsService().updateHasBibles();
        }
      },
    );

    controller.addJavaScriptHandler(
      handlerName: 'imageLongPressHandler',
      callback: (args) {
        if (args.length >= 3 &&
            args[0] is String &&
            args[1] is num &&
            args[2] is num) {
          final String imageUrl = args[0] as String;
          // Les coordonnées sont des doubles (num)
          final double clientX = (args[1] as num).toDouble();
          final double clientY = (args[2] as num).toDouble();

          if (imageUrl.startsWith('file:///')) {
            showFloatingMenuAtPosition(context, imageUrl, clientX, clientY);
          }
        }
      },
    );
  }
}