import 'dart:async';
import 'dart:typed_data';

import 'package:everary/features/widgets/services/home_widget_pin.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/video.dart' as v;
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/publication/pages/publication_search_page.dart';
import 'package:everary/features/video/models/video_player_core_media.dart';
import 'package:everary/features/video/widgets/marker_attachement_actions.dart';
import 'package:everary/features/video/widgets/marker_list_panel.dart';
import 'package:everary/features/video/widgets/video_player_core.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Page d'un document (ou d'un chapitre de Bible) en langue des signes.
///
/// C'est le lecteur vidéo de l'application ([VideoPlayerCore] : mêmes contrôles, même barre d'application,
/// même design) avec, en plus, le panneau des marqueurs à droite, par-dessus la vidéo.
///
/// - document : la vidéo est celle de DocumentMultimedia (ordinaux vides, CategoryType = 1) et ses VideoMarker ;
/// - chapitre de Bible : pareil, et [startVerse] ouvre la vidéo au marqueur du verset (VideoMarkerBibleVerseLocation) ;
/// - extrait de publication ([extract]) : le média de l'extrait avec ses ExtractVideoMarker.
class SignLanguageDocumentPage extends StatefulWidget {
  final Publication publication;
  final int mepsDocumentId;

  /// Chapitre de Bible (les chapitres partagent le MepsDocumentId du livre) + sélection de versets.
  final int? bookNumber;
  final int? chapterNumber;
  final int? startVerse;
  final int? endVerse;

  /// Extrait de publication à lire (média de l'extrait + ses marqueurs).
  final MarkerAttachment? extract;

  /// Déjà résolus par showPageSignLanguage (évite de les recalculer après la transition).
  final SignLanguageVideoInfo? preloadedInfo;
  final v.Video? preloadedVideo;

  const SignLanguageDocumentPage({
    super.key,
    required this.publication,
    required this.mepsDocumentId,
    this.bookNumber,
    this.chapterNumber,
    this.startVerse,
    this.endVerse,
    this.extract,
    this.preloadedInfo,
    this.preloadedVideo,
  });

  @override
  State<SignLanguageDocumentPage> createState() => _SignLanguageDocumentPageState();
}

class _SignLanguageDocumentPageState extends State<SignLanguageDocumentPage> {
  final GlobalKey<VideoPlayerCoreState> _coreKey = GlobalKey<VideoPlayerCoreState>();
  late final int _navBarIndex;

  final ValueNotifier<int> _activeIndex = ValueNotifier(-1);
  final ValueNotifier<bool> _hasNext = ValueNotifier(false);
  final ValueNotifier<bool> _searching = ValueNotifier(false);
  final ValueNotifier<int> _attachmentsVersion = ValueNotifier(0);

  StreamSubscription? _positionSubscription;
  bool _playerAttached = false;

  /// Extrait : pause une seule fois à la fin du dernier paragraphe cité (ensuite l'utilisateur
  /// peut reprendre la lecture et regarder la suite de la vidéo).
  bool _extractEndArmed = true;
  Duration _lastPosition = Duration.zero;

  Document? _document;
  SignLanguageVideoInfo? _info;
  v.Video? _video;
  Duration _initialPosition = Duration.zero;

  bool _loading = true;
  String? _error;

  List<VideoMarker> get _markers => _info?.markers ?? const [];
  bool get _isExtract => widget.extract != null;

  @override
  void initState() {
    super.initState();

    // Comme VideoPlayerPage : la page est enregistrée pour que « retour » gère le plein écran du lecteur.
    final mainPageState = GlobalKeyService.mainPageKey.currentState!;
    _navBarIndex = mainPageState.currentNavigationBottomBarIndex.value;
    mainPageState.videoPageKeys[_navBarIndex].add(_coreKey);

    _init();
  }

  @override
  void dispose() {
    GlobalKeyService.mainPageKey.currentState?.videoPageKeys[_navBarIndex].remove(_coreKey);
    _positionSubscription?.cancel();
    _activeIndex.dispose();
    _hasNext.dispose();
    _searching.dispose();
    _attachmentsVersion.dispose();
    super.dispose();
  }

  // ───────────────────────────── Initialisation ─────────────────────────────

  Future<void> _init() async {
    final dm = widget.publication.documentsManager;
    if (dm == null) return _fail('Publication non initialisée.');

    final bool isBible = widget.bookNumber != null && widget.chapterNumber != null;
    final int index = isBible
        ? dm.getIndexFromBookNumberAndChapterNumber(widget.bookNumber!, widget.chapterNumber!)
        : dm.getIndexFromMepsDocumentId(widget.mepsDocumentId);
    if (index < 0) return _fail('Document introuvable.');

    _document = dm.getDocumentAt(index);

    // Données déjà résolues avant la transition (showPageSignLanguage), sinon on les résout ici
    _info = widget.preloadedInfo ??
        (_isExtract
            ? SignLanguageVideoInfo.fromExtract(
                widget.publication,
                _document!,
                widget.extract!,
                // Marqueurs de l'extrait : lus en ligne
                markers: await SignLanguageRepository.loadExtractMarkers(widget.publication, widget.extract!),
              )
            : await SignLanguageRepository.findForDocument(widget.publication, _document!));

    if (!mounted) return;
    if (_info == null || _info!.multimedia.isEmpty) return _fail('Aucune vidéo pour ce document.');

    _video = widget.preloadedVideo ??
        await SignLanguageRepository.resolveVideo(
          widget.publication,
          _info!.multimedia,
          title: _info!.displayTitle ?? _info!.label,
          duration: _info!.totalDuration,
        );

    _initialPosition = await _computeStartPosition();
    if (!mounted) return;

    _hasNext.value = _markers.length > 1;
    setState(() => _loading = false);

    if (!_isExtract) {
      // Historique (on n'appelle pas Document.changePageAt : il marque le document « lu »
      // et empêcherait le chargement des surlignages si l'on passe ensuite en mode texte)
      if (_document!.isBibleChapter()) {
        HistoryDatabase().insertBibleChapter(
          _document!.getDisplayTitle(),
          widget.publication,
          _document!.bookNumber!,
          _document!.chapterNumberBible!,
          null,
          null,
        );
      } else {
        HistoryDatabase().insertDocument(_document!.title, widget.publication, _document!.mepsDocumentId, null, null);
      }

      unawaited(_loadAttachments());
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  /// Extrait : début du premier paragraphe cité par la référence (« lmd 9:3 » → § 3), sinon début de la vidéo.
  /// Bible : marqueur du verset demandé (verseNumber des marqueurs en ligne).
  Future<Duration> _computeStartPosition() async {
    final info = _info;
    if (info == null || info.markers.isEmpty) return Duration.zero;

    if (_isExtract) return info.extractStart ?? info.markers.first.start;

    final verse = widget.startVerse;
    if (verse != null && _document!.isBibleChapter()) {
      final int? marker = SignLanguageRepository.markerIndexForVerses(info, verse, widget.endVerse);
      if (marker != null) return info.markers[marker].start;
    }
    return Duration.zero;
  }

  Future<void> _loadAttachments() async {
    final info = _info;
    if (info == null) return;
    await SignLanguageRepository.loadAttachments(info);
    if (mounted) _attachmentsVersion.value++;
  }

  // ───────────────────────────── Lecteur ─────────────────────────────

  /// Le lecteur ([VideoPlayerCore]) crée son Player : on s'y branche après le premier affichage.
  void _attachPlayer() {
    if (_playerAttached || !mounted) return;

    final player = _coreKey.currentState?.player;
    if (player == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _attachPlayer());
      return;
    }

    _playerAttached = true;
    _positionSubscription = player.stream.position.listen(_onPosition);
  }

  void _onPosition(Duration position) {
    _pauseAtExtractEnd(position);

    final int index = _indexFor(position);
    if (index != _activeIndex.value) {
      _activeIndex.value = index;
      _hasNext.value = index + 1 < _markers.length;
    }
  }

  /// Extrait : met en pause quand la lecture arrive à la fin du dernier paragraphe cité.
  /// Un saut manuel (clic sur un marqueur, barre de progression) au-delà de la fin ne déclenche pas la pause.
  void _pauseAtExtractEnd(Duration position) {
    final Duration? end = _info?.extractEnd;
    final Duration previous = _lastPosition;
    _lastPosition = position;

    if (!_isExtract || end == null || !_extractEndArmed) return;

    const Duration tolerance = Duration(milliseconds: 100);
    if (position < end - tolerance) return;

    _extractEndArmed = false;
    final bool natural = previous < end && (position - previous) < const Duration(seconds: 2);
    if (natural) unawaited(_pause());
  }

  /// Dernier marqueur dont le début est atteint.
  int _indexFor(Duration position) {
    int result = -1;
    final markers = _markers;
    for (int i = 0; i < markers.length; i++) {
      if (markers[i].start <= position) {
        result = i;
      } else {
        break;
      }
    }
    return result;
  }

  Future<void> _seekTo(Duration position, {bool play = false}) async {
    final player = _coreKey.currentState?.player;
    if (player == null) return;
    await player.seek(position);
    if (play && !player.state.playing) await player.play();
  }

  void _onMarkerTap(int index) => _seekTo(_markers[index].start, play: true);

  /// Précédent : début du marqueur en cours, ou marqueur précédent si on vient de commencer.
  void _previousMarker() {
    final markers = _markers;
    final player = _coreKey.currentState?.player;
    if (markers.isEmpty || player == null) return;

    final int active = _activeIndex.value;
    if (active < 0) {
      _seekTo(Duration.zero);
      return;
    }
    if (active == 0 || player.state.position - markers[active].start > const Duration(seconds: 3)) {
      _seekTo(markers[active].start);
    } else {
      _seekTo(markers[active - 1].start);
    }
  }

  void _nextMarker() {
    final int next = _activeIndex.value + 1;
    if (next < _markers.length) _seekTo(_markers[next].start);
  }

  /// Capture d'image (JPEG) de la vidéo à [position] pour la vignette d'un marqueur de playlist.
  /// Le lecteur est ramené là où il était ensuite ; null si la capture n'est pas possible.
  Future<Uint8List?> _captureFrameAt(Duration position) async {
    final player = _coreKey.currentState?.player;
    if (player == null) return null;

    final bool wasPlaying = player.state.playing;
    final Duration previous = player.state.position;

    try {
      await player.pause();
      await player.seek(position);
      await Future.delayed(const Duration(milliseconds: 800)); // le temps d'afficher l'image
      return await player.screenshot(format: 'image/jpeg');
    }
    catch (_) {
      return null;
    }
    finally {
      try {
        await player.seek(previous);
        if (wasPlaying) await player.play();
      } catch (_) {}
    }
  }

  Future<void> _pause() async {
    await _coreKey.currentState?.player.pause();
  }

  // ───────────────────────────── Actions ─────────────────────────────

  Future<void> _showText() async {
    final doc = _document;
    if (doc == null) return;

    await _pause();
    await widget.publication.setUserVideoPresentation('text');
    if (!mounted) return;

    // Remplacement : on retire la page vidéo avant d'ouvrir le texte
    Navigator.of(context).pop();

    if (doc.isBibleChapter()) {
      await showPageBibleChapter(
        widget.publication,
        doc.bookNumber!,
        doc.chapterNumberBible!,
        firstVerse: widget.startVerse,
        lastVerse: widget.endVerse ?? widget.startVerse,
      );
    } else {
      await showPageDocument(widget.publication, widget.mepsDocumentId);
    }
  }

  /// Valide une recherche : la barre reste dans l'appbar, les résultats s'ouvrent dans la recherche de la publication.
  Future<void> _openSearch(String query) async {
    await _pause();
    if (!mounted) return;
    await showPage(PublicationSearchPage(query: query, publication: widget.publication));
  }

  Future<void> _onAttachmentTap(VideoMarker marker, MarkerAttachment attachment) {
    return openMarkerAttachment(
      context,
      publication: widget.publication,
      info: _info!,
      attachment: attachment,
      pause: _pause,
    );
  }

  List<IconTextButton> _buildActions(BuildContext context) {
    final document = _document;
    final video = _video;

    return [
      // LISTE DE LECTURE
      if (video != null)
        IconTextButton(
          text: i18n().action_add_to_playlist,
          icon: const Icon(JwIcons.list_plus),
          onPressed: (anchorContext) async {
            final info = _info;
            // Document, chapitre ou extrait : choix vidéo complète ou marqueurs.
            if (info == null) {
              showAddItemToPlaylistDialog(context, video);
              return;
            }
            await showAddSignLanguageToPlaylistDialog(
              context,
              info: info,
              video: video,
              title: _titleText(),
              initialMarkerIndex: _activeIndex.value,
              captureFrame: _captureFrameAt,
            );
          },
        ),

      // LANGUES
      if (document != null && !_isExtract)
        IconTextButton(
          text: i18n().action_languages,
          icon: const Icon(JwIcons.language),
          onPressed: (anchorContext) async {
            await _pause();
            if (!mounted) return;

            if (document.isBibleChapter()) {
              final languagePub = await showLanguagePubDialog(context, null, bookNumber: document.bookNumber);
              if (languagePub != null && mounted) {
                showChapterView(context, languagePub.keySymbol, languagePub.mepsLanguage.languageId, document.bookNumber!, document.chapterNumberBible!);
              }
              return;
            }

            final languagePub = await showLanguagePubDialog(context, widget.publication, mepsDocumentId: document.mepsDocumentId);
            if (languagePub != null) {
              showPageDocument(languagePub, document.mepsDocumentId);
            }
          },
        ),

      // HISTORIQUE
      IconTextButton(
        text: i18n().action_history,
        icon: const Icon(JwIcons.arrow_circular_left_clock),
        onPressed: (anchorContext) => HistoryDatabase().showHistoryDialog(anchorContext),
      ),

      // PARTAGER
      if (document != null && !_isExtract)
        IconTextButton(
          text: i18n().action_share,
          icon: const Icon(JwIcons.share),
          onPressed: (anchorContext) => showDocumentShareDialog(context, document),
        ),

      // AJOUTER À L'ÉCRAN D'ACCUEIL
      if (document != null && !_isExtract && HomeWidgetService().isSupported)
        IconTextButton(
          text: i18n().widget_add_to_home,
          icon: const Icon(JwIcons.article),
          onPressed: (anchorContext) => HomeWidgetPin.pinDocument(context, widget.publication, document),
        ),

      // VOIR LE TEXTE (juste après le partage)
      if (!_isExtract)
        IconTextButton(
          text: i18n().action_view_mode_text,
          icon: const Icon(JwIcons.outline),
          onPressed: (anchorContext) => _showText(),
        ),
    ];
  }

  // ───────────────────────────── Interface ─────────────────────────────

  /// Barre d'application avec recherche (la loupe affiche la barre de saisie, comme dans une page de document).
  Widget _buildAppBar(BuildContext context) {
    final info = _info;
    final publication = widget.publication;

    final String title = _titleText();
    final String subtitle = info?.displaySubtitle ?? publication.getShortTitle();

    // Tout en blanc (icônes, titre, sous-titre) : thème sombre local, par-dessus la vidéo
    final base = Theme.of(context);
    final theme = base.copyWith(
      brightness: Brightness.dark,
      primaryColor: AppColors.white,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.white,
        onPrimary: AppColors.black,
        onSurface: AppColors.white,
        onSurfaceVariant: AppColors.white,
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(iconColor: AppColors.white),
      iconTheme: const IconThemeData(color: AppColors.white),
      primaryIconTheme: const IconThemeData(color: AppColors.white),
      textTheme: base.textTheme.apply(bodyColor: AppColors.white, displayColor: AppColors.white),
      primaryTextTheme: base.primaryTextTheme.apply(bodyColor: AppColors.white, displayColor: AppColors.white),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: AppColors.white)),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: AppColors.white)),
    );
    return Theme(
      data: theme.copyWith(
        appBarTheme: theme.appBarTheme.copyWith(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.white,
          iconTheme: const IconThemeData(color: AppColors.white),
          actionsIconTheme: const IconThemeData(color: AppColors.white),
          titleTextStyle: const TextStyle(color: AppColors.white, fontSize: 18),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
      ),
      child: IconTheme(
        data: const IconThemeData(color: AppColors.white),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: AppColors.white),
          child: AppSearchBar(
            foregroundTint: AppColors.white,
            // Fond transparent : sur desktop MainAppBar met sinon un fond opaque que le ColorFiltered peint en blanc
            backgroundColor: Colors.transparent,
            iconsColor: AppColors.white,
            title: title,
            subTitle: subtitle,
            onSearchTextChanged: (text) => publication.wordsSuggestionsController?.fetchSuggestions(text),
            onMagnifyingGlassTap: () => _openSearch(''),
            onSubmit: (text) => _openSearch(text),
            onReset: () => publication.wordsSuggestionsController?.fetchSuggestions(''),
            onSuggestionTap: (item) async {
              final String query = item.item!.query;
              _openSearch(query);
            },
            suggestionsNotifier: publication.wordsSuggestionsController?.suggestionsNotifier ?? ValueNotifier([]),
            setIsSearching: (value) {
              _searching.value = value;
              if (value) _pause();
            },
            additionalActions: _buildActions(context),
          ),
        ),
      ),
    );
  }

  /// Titre affiché en haut : extrait, sinon titre du document, sinon légende de la vidéo, sinon titre du média.
  String _titleText() {
    String clean(String? s) => (s ?? '').trim();

    final candidates = <String>[
      clean(_info?.displayTitle),
      clean(_document?.getDisplayTitle()),
      clean(_info?.label),
      clean(_video?.title),
    ];
    return candidates.firstWhere((t) => t.isNotEmpty, orElse: () => '');
  }

  Widget _buildTitle() {
    final info = _info;

    final String title = _titleText();
    final String subtitle = info?.displaySubtitle ?? widget.publication.getShortTitle();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.white, fontSize: 16, fontWeight: FontWeight.bold, height: 1.1),
        ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.white, fontSize: 13, height: 1.1),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _error != null || _video == null || _info == null) {
      return AppPage(
        isWebview: true,
        backgroundColor: AppColors.black,
        body: Center(
          child: _error != null
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.white, fontSize: 15)),
                )
              : getLoadingWidget(Theme.of(context).primaryColor),
        ),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _attachPlayer());

    return VideoPlayerCore(
      key: _coreKey,
      type: 'video',
      initialMedia: VideoPlayerCoreMedia(media: _video!),
      initialPosition: _initialPosition,
      appBarTitle: _buildTitle(),
      appBarActionsBuilder: _buildActions,
      appBarOverride: _buildAppBar,
      sidePanel: MarkerListPanel(
        publication: widget.publication,
        markers: _markers,
        activeIndex: _activeIndex,
        refresh: _attachmentsVersion,
        extractRange: _info?.extractRange,
        onMarkerTap: _onMarkerTap,
        onAttachmentTap: _onAttachmentTap,
      ),
      onPreviousOverride: _previousMarker,
      onNextOverride: _nextMarker,
      hasNextListenable: _hasNext,
      closeOnEnd: false,
      recordHistory: false,
    );
  }
}