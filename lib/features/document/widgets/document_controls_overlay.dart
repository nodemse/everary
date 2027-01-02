import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/features/document/widgets/study_pane.dart';
import 'package:everary/core/utils/select_words_script.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/features/jwhub/jwhub_docs_page.dart';
import 'package:everary/features/study/read_aloud.dart';
import 'package:everary/features/widgets/services/home_widget_pin.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/shared/services/bars_scroll.dart';
import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/congregation/chronometer_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/api/translate_api.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/features/jwhub/jwhub_actions.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/features/jwhub/jwhub_files.dart';
import 'package:everary/features/jwhub/jwhub_reader.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/document/pages/document_medias_page.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/document/widgets/document_navigator_dialog.dart';
import 'package:everary/features/publication/pages/publication_search_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/publication_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

class DocumentControlsOverlay extends StatefulWidget {
  final Publication publication;
  final Function() handleBackPress;
  final Function(int page, {int? startBlockId, int? endBlockId, String? articleId}) jumpToPage;
  final NotesController notesController;
  final Function(int startBlockId, int endBlockId, {String? articleId}) jumpToBlockId;
  final List<String> wordsSelected;
  /// Audio dont la page affiche le texte (paroles d'un cantique…) : le bouton casque joue CET audio.
  final Audio? followAudio;
  /// Titre initial à afficher (ex. titre de l'extrait) en attendant le chargement de la page.
  final String? initialTitle;
  /// Alertes d'information : le menu se limite à langue, historique et taille du texte.
  final bool isAlert;

  /// Ouvert depuis la page Culte (calendrier de semaines pour les réunions).
  final bool fromWorkship;
  /// Recharge la webview avec le contenu actuel du document (changement de langue des alertes).
  final Future<void> Function()? reloadContent;
  /// Numéro du premier verset à afficher dans le titre initial (ex. Jean 17:4).
  final int? firstVerseNumber;
  /// Numéro du dernier verset (si plage de versets).
  final int? lastVerseNumber;

  const DocumentControlsOverlay({super.key, required this.publication, required this.notesController, required this.handleBackPress, required this.jumpToPage, required this.jumpToBlockId, required this.wordsSelected, this.followAudio, this.initialTitle, this.isAlert = false, this.fromWorkship = false, this.reloadContent, this.firstVerseNumber, this.lastVerseNumber});

  @override
  DocumentControlsOverlayState createState() => DocumentControlsOverlayState();
}

class DocumentControlsOverlayState extends State<DocumentControlsOverlay> {
  /// Ajoute une note au document affiché.
  Future<void> _addNote() async {
    Note note = await widget.notesController.addNote(
      title: _currentDocument!.getDisplayTitle(),
      document: _currentDocument,
    );
    final noteDataJson = jsonEncode(note.toMap());
    final isBible = _currentDocument?.isBibleChapter() ?? false;
    _controller.evaluateJavascript("addNoteToDocument($noteDataJson, $isBible);");
  }

  /// Ouvre ou ferme le volet d'étude de la page.
  void _toggleStudyPane() => _controller.evaluateJavascript('toggleStudyPane();');

  /// Menu « ⋯ » d'un document, dans l'ordre de JW Library. Un trait avant « Consultés récemment »,
  /// puis un autre avant les entrées propres à Everary ; l'étude et l'audio restent aussi dans la barre.
  List<IconTextButton> _jwOrder(List<IconTextButton> actions) {
    const order = [
      JwIcons.gem, JwIcons.headphones, JwIcons.language, JwIcons.bible, JwIcons.text_size, JwIcons.bookmark,
      JwIcons.note_plus, JwIcons.star, JwIcons.star_crossed, JwIcons.arrows_circular, JwIcons.trash,
      JwIcons.cloud_gear, JwIcons.share, JwIcons.square_arrow_up_right,
      JwIcons.arrow_circular_left_clock, JwIcons.gear,
    ];
    final publication = widget.publication;
    final document = _currentDocument;
    final bool downloaded = publication.isDownloadedNotifier.value && publication.keySymbol != 'jwdocs';

    final all = [
      IconTextButton(text: 'Contenus d’étude', icon: const Icon(JwIcons.gem), onPressed: (_) => _toggleStudyPane()),
      ...actions,
      if (document != null && document.isBibleChapter())
        IconTextButton(
          text: 'Traductions de la Bible',
          icon: const Icon(JwIcons.bible),
          onPressed: (_) async {
            final bible = await showLanguagePubDialog(context, null);
            if (bible != null) showPageBibleChapter(bible, document.bookNumber!, document.chapterNumberBible!);
          },
        ),
      if (downloaded && publication.hasUpdateNotifier.value)
        IconTextButton(
          text: 'Mettre à jour',
          icon: const Icon(JwIcons.arrows_circular),
          onPressed: (_) => publication.update(context),
        ),
      if (downloaded)
        IconTextButton(
          text: 'Supprimer le téléchargement',
          icon: const Icon(JwIcons.trash),
          onPressed: (_) async {
            widget.handleBackPress();
            await publication.remove();
          },
        ),
      if (publication.audiosNotifier.value.isNotEmpty)
        IconTextButton(
          text: 'Gérer les téléchargements',
          icon: const Icon(JwIcons.cloud_gear),
          onPressed: (_) => showDownloadMediasDialog(context, publication),
        ),
      if (IconTextButton.canOpenWindow) IconTextButton.newWindow(link: document?.share(hide: true)),
    ];

    int rank(IconTextButton a) {
      final r = order.indexOf(a.icon.icon!);
      return r < 0 ? order.length : r;
    }

    final ranked = [for (var i = 0; i < all.length; i++) (action: all[i], index: i)];
    ranked.sort((a, b) => rank(a.action) != rank(b.action) ? rank(a.action).compareTo(rank(b.action)) : a.index.compareTo(b.index));

    final firstRecent = ranked.indexWhere((e) => e.action.icon.icon == JwIcons.arrow_circular_left_clock);
    final firstExtra = ranked.indexWhere((e) => rank(e.action) == order.length);
    return [
      for (final (i, entry) in ranked.indexed)
        IconTextButton(
          dividerBefore: i == firstRecent || i == firstExtra,
          text: entry.action.icon.icon == JwIcons.note_plus && entry.action.text == i18n().action_add_a_note
              ? 'Nouvelle note'
              : entry.action.text == i18n().action_history ? 'Consultés récemment' : entry.action.text,
          icon: entry.action.icon,
          onPressed: entry.action.onPressed,
          isSwitch: entry.action.isSwitch,
          onSwitchChange: entry.action.onSwitchChange,
          alsoInMenu: entry.action.icon.icon == JwIcons.gem || entry.action.icon.icon == JwIcons.headphones,
          inMenu: switch (entry.action.icon.icon) {
            JwIcons.gem => studyButtonFloating.value,
            JwIcons.headphones => false,
            JwIcons.arrow_curved_left => !_canUndo,
            _ => true,
          },
        ),
    ];
  }

  /// Menu des alertes d'information : langue, historique, taille du texte.
  List<IconTextButton> _alertActions() {
    return [
      IconTextButton(
        text: i18n().action_languages,
        icon: const Icon(JwIcons.language),
        onPressed: (anchorContext) async {
          final language = await showLanguageDialog(context, firstSelectedLanguage: widget.publication.mepsLanguage.symbol);
          AppLogger.logger.i('Alertes : langue choisie = $language');
          if (language is! Map) return;
          // Le dialogue renvoie la langue par sa clé 'Symbol' (fromJson ne la lit pas)
          final symbol = language['Symbol']?.toString();
          final mepsLanguage = (symbol != null ? MepsLanguages.fromSymbol(symbol) : null)
              ?? MepsLanguages.fromJson(Map<String, dynamic>.from(language));
          if (mepsLanguage == null) {
            AppLogger.logger.w('Alertes : langue introuvable pour $language');
            return;
          }
          if (!mounted) return;
          try {
            // Même page : on remplace le contenu par les alertes de la nouvelle langue
            final page = await loadAlertsPage(mepsLanguage);
            if (!mounted) return;
            final publication = widget.publication;
            final dm = publication.documentsManager!;
            publication.mepsLanguage = mepsLanguage;
            dm.onlineSubtitles[page.path] = mepsLanguage.vernacularName ?? mepsLanguage.englishName ?? '';
            dm.cacheOnlinePageFuture(page.path, Future.value(page));
            // Recharge la webview (en jetant les données de 1re page périmées)
            await (widget.reloadContent?.call() ?? _controller.reload());
            if (mounted) setState(() {});
          } catch (e, stack) {
            AppLogger.logger.e('Alertes : changement de langue impossible', error: e, stackTrace: stack);
          }
        },
      ),
      IconTextButton(
        text: i18n().action_history,
        icon: const Icon(JwIcons.arrow_circular_left_clock),
        onPressed: (anchorContext) => HistoryDatabase().showHistoryDialog(context),
      ),
      IconTextButton(
        text: i18n().action_text_settings,
        icon: const Icon(JwIcons.text_size),
        onPressed: (anchorContext) => showFontSizeDialog(context, _controller),
      ),
    ];
  }

  /// Fichiers (PDF, JWPUB, Word, vidéo...) joints à un article de JW Documents.
  List<IconTextButton> _jwDownloadActions() {
    if (widget.publication.keySymbol != 'jwdocs') return const [];
    final joined = jwArticleFiles[_currentDocument?.mepsDocumentId];
    if (joined == null) return const [];
    return [
      // Un seul bouton : le fichier se choisit dans la fenêtre
      IconTextButton(
        text: i18n().action_download,
        icon: const Icon(JwIcons.cloud_arrow_down),
        onPressed: (anchorContext) async {
          var files = joined.files;
          // Article lu par l'API : les fichiers sont cherchés dans sa page au moment de télécharger
          if (files.isEmpty) files = (await loadJwDocs(context, joined.url)).data?.files ?? const [];
          if (!mounted) return;
          if (files.isEmpty) {
            showBottomMessage(i18n().message_no_content);
            return;
          }
          showJwDownloadDialog(context, files, title: joined.title, categoryId: joined.categoryId, attributeId: joined.attributeId);
        },
      ),
      IconTextButton(
        text: i18n().col_choose,
        icon: const Icon(JwIcons.note_plus),
        onPressed: (anchorContext) => addJwDocsToCollection(context, url: joined.url, title: joined.title),
      ),
    ];
  }

  late WebviewPlusController _controller;

  String _query = '';
  final ValueNotifier<int> matchIndexNotifier = ValueNotifier(-1);
  final ValueNotifier<int> totalMatchesNotifier = ValueNotifier(0);

  String _title = '';

  bool _isSearching = false;

  /* MODES */
  bool _isPronunciationGuide = false;

  /* SEARCH */
  //bool _isSearching = false;
  List<Map<String, dynamic>> suggestions = [];

  bool _controlsVisible = true;
  bool _controlsVisibleSave = true;

  Document? _currentDocument;

  bool _hasAudio = false;
  bool _hasSignVideo = false;
  List<Media> medias = [];

  // Bouton « Annuler » : reflète la pile d'annulation de DocumentView.js
  bool _canUndo = false;

  void setCanUndo(bool value) {
    if (_canUndo == value || !mounted) return;
    setState(() => _canUndo = value);
  }

  void initWebviewPlusController(WebviewPlusController controller) {
    _controller = controller;
  }

  /// Centralise la mise à jour de la barre de navigation globale de manière sécurisée
  void _updateGlobalNavBarVisibility() {
    // Le ?. s'assure que si MainPage est temporairement démontée, l'app ne crashe pas.
    GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(
      _controlsVisible,
      isWebview: true,
      keepSystemBars: WebViewSettingsService().keepSystemBars.value,
    );
  }

  @override
  void dispose() {
    // Les barres reviennent à leur place si la page quitte l'écran pendant un scroll
    // Le démontage (page fermée) arrive APRÈS la restauration de la page précédente : on ne remet pas « visible »
    // à l'aveugle, on s'aligne sur l'état réel des barres globales.
    final main = GlobalKeyService.mainPageKey.currentState;
    BarsScroll.instance.forceState(main?.controlsVisible.value ?? true);
    widget.publication.audiosNotifier.removeListener(_onAudiosLoaded);
    super.dispose();
  }

  void toggleControls(bool visible) {
    if (_controlsVisible == visible) return;
    setState(() {
      _controlsVisible = visible;
    });
    _updateGlobalNavBarVisibility();
  }

  void toggleOnScroll(bool visible) {
    if (_controlsVisible == visible) {
      // L'état de cette page est déjà le bon, mais les barres globales ont pu être changées par une autre page
      // (fenêtre / lien ouvert puis retour) : on les réaligne, sinon elles restaient masquées malgré le scroll.
      final main = GlobalKeyService.mainPageKey.currentState;
      if (main != null && main.controlsVisible.value != visible) _updateGlobalNavBarVisibility();
      return;
    }
    setState(() {
      _controlsVisible = visible;
      _controlsVisibleSave = visible;
    });
    _updateGlobalNavBarVisibility();
  }

  void setControlsBySave() {
    if (_controlsVisibleSave == _controlsVisible) return;
    setState(() {
      _controlsVisible = _controlsVisibleSave;
    });
    _updateGlobalNavBarVisibility();
  }

  void toggleMaximized(bool isMaximized) {
    final targetVisibility = isMaximized ? true : _controlsVisibleSave;
    if (_controlsVisible == targetVisibility) return;
    setState(() {
      _controlsVisible = targetVisibility;
    });
    _updateGlobalNavBarVisibility();
  }

  bool isCanPop() {
    if(_isSearching && MediaQuery.of(context).size.width < 600) {
      return true;
    }
    return false;
  }

  void changePageAt(int index) {
    setState(() {
      _controlsVisible = true;
      _controlsVisibleSave = true;
      _updateDocumentInfo();
    });
    _updateGlobalNavBarVisibility();
  }

  void changeTitle(List<int> versesNumber, {String? title}) {
    _title = title ?? widget.publication.documentsManager!.getCurrentDocument().getDisplayTitle();

    if (versesNumber.isNotEmpty) {
      final formatted = _formatVerses(versesNumber);
      _title += ":$formatted";
    }

    setState(() {});
  }

  String _formatVerses(List<int> verses) {
    if (verses.isEmpty) return "";

    // On trie et on enlève les doublons
    final sorted = verses.toSet().toList()..sort();

    // Fonction locale pour formater un nombre
    String fmt(int n) => formatNumber(n, localeCode: widget.publication.mepsLanguage.primaryIetfCode);

    // Si un seul verset
    if (sorted.length == 1) return fmt(sorted.first);

    // Vérifier si tous les versets sont consécutifs
    bool allConsecutive = true;
    for (int i = 0; i < sorted.length - 1; i++) {
      if (sorted[i + 1] != sorted[i] + 1) {
        allConsecutive = false;
        break;
      }
    }

    // Si consécutifs
    if (allConsecutive) {
      if (sorted.length == 2) {
        // Cas: 12, 13
        return "${fmt(sorted[0])}, ${fmt(sorted[1])}";
      } else {
        // Cas: 12-15
        return "${fmt(sorted.first)}-${fmt(sorted.last)}";
      }
    }

    // Cas où les versets ne sont pas tous consécutifs
    return sorted.map(fmt).join(", ");
  }

  void refreshWidget() {
    setState(() {});
  }

  /// true si le document courant est affiché en image (SVG)
  bool _isShowingImage() {
    final doc = _currentDocument;
    if (doc == null) return false;
    return widget.publication.showsImageFor(
      documentPresentation: doc.preferredPresentation,
      hasSvgs: doc.svgs.isNotEmpty,
    );
  }

  Future<void> switchImageMode() async {
    final String newMode = _isShowingImage() ? 'text' : 'image';

    // On mémorise le choix pour toute la publication (via son symbole)
    await widget.publication.setUserPresentation(newMode);

    if (mounted) setState(() {});
    _controller.evaluateJavascript("switchImageMode('$newMode')");
  }

  Future<void> switchPronunciationGuideMode() async {
    setState(() {
      if (_isPronunciationGuide) {
        _isPronunciationGuide = false;
      }
      else {
        _isPronunciationGuide = true;
      }
    });
    _controller.evaluateJavascript("switchPronunciationGuideMode($_isPronunciationGuide)");
  }

  @override
  void initState() {
    super.initState();
    widget.publication.audiosNotifier.addListener(_onAudiosLoaded);
    _updateDocumentInfo();

    _query = widget.wordsSelected.isNotEmpty ? widget.wordsSelected.join(' ') : '';
  }

  /// La liste des audios peut arriver après l'ouverture de la page : on ajoute alors le casque.
  void _onAudiosLoaded() => _updateDocumentInfo();

  // 2. Crée une fonction pour mettre à jour les infos du document
  // 1. Assurez-vous que la signature de la fonction est bien Future<void>
  Future<void> _updateDocumentInfo() async {
    final dm = widget.publication.documentsManager;

    if (dm != null && dm.selectedDocumentId != -1 && dm.selectedDocumentId < dm.documents.length) {
      _currentDocument = dm.getCurrentDocument();
      // Titre du document actuel (en ligne : mis à jour avec le titre reçu de la page) ;
      // le titre initial (de l'extrait) ne sert que tant que le document n'en a pas.
      final docTitle = _currentDocument!.getDisplayTitle();
      _title = docTitle.isNotEmpty
          ? docTitle
          : (widget.initialTitle ?? '');

      // Ajouter le numéro de verset initial si fourni (Bible ouverte à un verset précis)
      if (widget.firstVerseNumber != null) {
        final int first = widget.firstVerseNumber!;
        final int last = widget.lastVerseNumber ?? first;
        // Générer la liste complète des versets pour que _formatVerses détecte la plage
        final verses = List.generate(last - first + 1, (i) => first + i);
        final formatted = _formatVerses(verses);
        _title += ":$formatted";
      }
    }

    // Initialisation de la liste des médias (doit être de type List<Media>)
    List<Media> results = [];

    if (_currentDocument != null) {
      final langSym = _currentDocument!.publication.mepsLanguage.symbol;
      final track = _currentDocument!.chapterNumber;
      final keySymbol = widget.publication.keySymbol;

      if (keySymbol.contains('sjj')) {
        // Pour sjj, on cherche l'audio ET la vidéo pour chaque symbole possible
        for (final sym in ['sjjm', 'sjjc', 'pksjj']) {
          // 1. Chercher l'audio
          final audioMedia = await MediatorDatabase().getMediaItem(
            keySymbol: sym,
            track: track,
            mepsLanguage: langSym,
            isVideo: false, // Force la recherche d'un audio
          );
          if (audioMedia != null) results.add(audioMedia);

          // 2. Chercher la vidéo
          final videoMedia = await MediatorDatabase().getMediaItem(
            keySymbol: sym,
            track: track,
            mepsLanguage: langSym,
            isVideo: true, // Force la recherche d'une vidéo
          );
          if (videoMedia != null) results.add(videoMedia);
        }
      } 
      else if (keySymbol.contains('sn')) {
        // Chercher l'audio pour 'snv'
        final audioMedia = await MediatorDatabase().getMediaItem(
          keySymbol: 'snv',
          track: track,
          mepsLanguage: langSym,
          isVideo: false,
        );
        if (audioMedia != null) results.add(audioMedia);

        // Chercher la vidéo pour 'snv'
        final videoMedia = await MediatorDatabase().getMediaItem(
          keySymbol: 'snv',
          track: track,
          mepsLanguage: langSym,
          isVideo: true,
        );
        if (videoMedia != null) results.add(videoMedia);
      }

      // Langue des signes : le document a-t-il une vidéo avec marqueurs ?
      try {
        _hasSignVideo = (await SignLanguageRepository.findForDocument(widget.publication, _currentDocument!)) != null;
      } catch (_) {
        _hasSignVideo = false;
      }

      // Mise à jour de la variable d'état
      medias = results;

      // On vérifie la présence d'audio ou de médias
      _hasAudio = widget.followAudio != null || widget.publication.audiosNotifier.value.any((audio) => 
        audio.documentId == _currentDocument!.mepsDocumentId || 
        (audio.bookNumber == _currentDocument!.bookNumber && audio.track == _currentDocument!.chapterNumberBible)
      ) || medias.isNotEmpty;
      
      if (mounted) setState(() {});
    }
  }

  /// Sélecteur du titre : saute à la semaine / au chapitre choisi (et au verset pour la Bible).
  Future<void> _openDocumentNavigator() async {
    final res = await showDocumentNavigatorDialog(context, widget.publication, fromWorkship: widget.fromWorkship);
    if (res == null || !mounted) return;
    final dm = widget.publication.documentsManager;
    if (dm == null) return;
    if (res.documentIndex != dm.selectedDocumentId) {
      await widget.jumpToPage(res.documentIndex, startBlockId: res.verse, endBlockId: res.verse);
    } else if (res.verse != null) {
      widget.jumpToBlockId(res.verse!, res.verse!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dm = widget.publication.documentsManager;
    final bool isShowingText = !_isShowingImage();

    final topPadding = AppDimensions.getTopPadding();

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: BarsScrollTranslate(
           fromTop: true,
           child: Visibility(
            maintainState: true,
            visible: _controlsVisible,
              child: Container(
                padding: EdgeInsets.only(top: topPadding),
                color: Theme.of(context).appBarTheme.backgroundColor,
                child: AppSearchBar(
                  title: _title,
                  // Chevron vers le bas à côté du titre : sélecteur de semaine (réunions) ou de chapitre / verset (Bible)
                  onTitleTap: (!widget.isAlert && documentNavigatorAvailable(widget.publication)) ? _openDocumentNavigator : null,
                  // Alertes d'information : pas de recherche (loupe masquée)
                  enableSearch: !widget.isAlert,
                  // En ligne : sous-titre du document (ex. « Réveillez-vous ! 2004 | 22 avril »), sinon titre court
                  subTitle: (dm?.online == true && _currentDocument != null ? dm!.onlineSubtitleFor(_currentDocument!) : null) ?? [widget.publication.getShortTitle(), widget.publication.mepsLanguage.vernacularName ?? ''].where((t) => t.isNotEmpty).join(' · '),
                  //handleBackPress: widget.handleBackPress,
                  query: _query,
                  onSearchTextChanged: (text) {
                    widget.publication.wordsSuggestionsController?.fetchSuggestions(text);
                    _query = text;
                  },
                  onMagnifyingGlassTap: () {
                    final text = _query.isNotEmpty ? _query : widget.wordsSelected.join(' ');
                    showPage(PublicationSearchPage(publication: widget.publication, query: text));
                  },
                  onSubmit: (text) async {
                     totalMatchesNotifier.value = await _controller.evaluateJavascript(selectWordsScript([text], jump: true));
                
                    if(totalMatchesNotifier.value > 0) {
                      matchIndexNotifier.value = 1;
                    }
                    else {
                      matchIndexNotifier.value = 0;
                    }
                  },
                  onReset: () async {
                    totalMatchesNotifier.value = await _controller.evaluateJavascript("selectWords([], true);");
                
                    if(totalMatchesNotifier.value > 0) {
                      matchIndexNotifier.value = 1;
                    }
                    else {
                      matchIndexNotifier.value = 0;
                    }
                  },
                  onSuggestionTap: (item) async {
                    String query = item.item!.query;
                    _query = query;
                
                    totalMatchesNotifier.value = await _controller.evaluateJavascript(selectWordsScript([query], jump: true));
                
                    if(totalMatchesNotifier.value > 0) {
                      matchIndexNotifier.value = 1;
                    }
                    else {
                      matchIndexNotifier.value = 0;
                    }
                  },
                  suggestionsNotifier: widget.publication.wordsSuggestionsController?.suggestionsNotifier ?? ValueNotifier([]),
                  setIsSearching: (value) => setState(() => _isSearching = value),
                  openOnCreate: _query.isNotEmpty,
                  autofocus: _query.isEmpty,
                  useNavigationArrows: true,
                  onNavigationArrowsNext: () async {
                    matchIndexNotifier.value = await _controller.evaluateJavascript("nextWord();");
                  },
                  onNavigationArrowsPrevious: () async {
                    matchIndexNotifier.value = await _controller.evaluateJavascript("previousWord();");
                  },
                  totalMatches: totalMatchesNotifier,
                  currentMatchIndex: matchIndexNotifier,
                  additionalActions: widget.isAlert ? _alertActions() : _jwOrder([
                    ..._jwDownloadActions(),
                    if (_hasSignVideo)
                      IconTextButton(
                        text: i18n().action_view_source,
                        icon: Icon(JwIcons.video),
                        onPressed: (anchorContext) async {
                          if (_currentDocument == null) return;
                          await widget.publication.setUserVideoPresentation('video');
                          // Remplacement : on retire la page texte avant d'ouvrir la vidéo
                          if (mounted) Navigator.of(context).pop();
                          showPageSignLanguage(
                            widget.publication,
                            _currentDocument!.mepsDocumentId,
                            bookNumber: _currentDocument!.isBibleChapter() ? _currentDocument!.bookNumber : null,
                            chapterNumber: _currentDocument!.isBibleChapter() ? _currentDocument!.chapterNumberBible : null,
                          );
                        },
                      ),
                    if (_hasAudio) 
                    IconTextButton(
                        text: 'Écouter l’audio',
                        icon: Icon(JwIcons.headphones),
                        onPressed: (anchorContext) {
                          // Paroles : on joue exactement l'audio choisi (le même que dans la liste des audios)
                          final follow = widget.followAudio;
                          if (follow != null) {
                            MediaPlayer().playAudio(follow);
                            return;
                          }
                          if (_currentDocument == null) return;
                
                          if (_currentDocument!.publication.keySymbol.contains('sjj') || _currentDocument!.publication.keySymbol.contains('sn')) {
                            showMediaDialog(context, medias);
                          }
                    
                          int? index;
                          if (_currentDocument!.isBibleChapter()) {
                            index = widget.publication.audiosNotifier.value.indexWhere(
                                  (audio) =>
                              audio.bookNumber == _currentDocument!.bookNumber &&
                                  audio.track == _currentDocument!.chapterNumberBible,
                            );
                          } 
                          else {
                            index = widget.publication.audiosNotifier.value.indexWhere(
                                  (audio) =>
                              audio.documentId == _currentDocument!.mepsDocumentId,
                            );
                          }
                    
                          if (index != -1) {
                            showAudioPopupMenu(anchorContext, widget.publication, widget.publication.documentsManager!.getCurrentDocument(), index);
                          }
                        },
                      ),
                
                    // FAVORIS
                    IconTextButton(
                      text: i18n().action_bookmarks,
                      icon: Icon(JwIcons.bookmark),
                      onPressed: (anchorContext) async {
                        final bm = await showBookmarkDialog(
                          context,
                          widget.publication,
                          webViewController: _controller,
                          mepsDocumentId: _currentDocument!.mepsDocumentId,
                          bookNumber: _currentDocument!.bookNumber,
                          chapterNumber: _currentDocument!.chapterNumberBible,
                          title: _currentDocument!.getDisplayTitle(),
                          snippet: '',
                          blockType: 0,
                          blockIdentifier: null,
                        );
                    
                        if (bm != null) {
                          // Cas Bible (book + chapter)
                          if (bm.location.bookNumber != null &&
                              bm.location.chapterNumber != null) {
                            final page = dm!.documents.indexWhere(
                                  (doc) =>
                              doc.bookNumber == bm.location.bookNumber &&
                                  doc.chapterNumberBible == bm.location.chapterNumber,
                            );
                    
                            if (page != dm.selectedDocumentId) {
                              if(bm.blockIdentifier != null) {
                                await widget.jumpToPage(page, startBlockId: bm.blockIdentifier, endBlockId: bm.blockIdentifier);
                              }
                              else {
                                await widget.jumpToPage(page);
                              }
                            }
                            else if (bm.blockIdentifier != null) {
                              widget.jumpToBlockId(bm.blockIdentifier!, bm.blockIdentifier!);
                            }
                          }
                          // Cas publications classiques
                          else if (bm.location.mepsDocumentId != _currentDocument!.mepsDocumentId) {
                            final page = dm!.documents.indexWhere((doc) => doc.mepsDocumentId == bm.location.mepsDocumentId);
                    
                            if (page != dm.selectedDocumentId) {
                              if(bm.blockIdentifier != null) {
                                await widget.jumpToPage(page, startBlockId: bm.blockIdentifier, endBlockId: bm.blockIdentifier);
                              }
                              else {
                                await widget.jumpToPage(page);
                              }
                            } 
                            else if (bm.blockIdentifier != null) {
                              widget.jumpToBlockId(bm.blockIdentifier!, bm.blockIdentifier!);
                            }
                          }
                        }
                      },
                    ),
                    
                    // LANGUES
                    IconTextButton(
                      text: i18n().action_languages,
                      icon: Icon(JwIcons.language),
                      onPressed: (anchorContext) async {
                        final jwArticle = widget.publication.keySymbol == 'jwdocs' ? jwArticleFiles[_currentDocument?.mepsDocumentId] : null;
                        if (jwArticle != null) {
                          await showJwDocsLanguages(context, url: jwArticle.url, title: jwArticle.title, menuTitle: jwArticle.menuTitle, categoryId: jwArticle.categoryId, attributeId: jwArticle.attributeId);
                          return;
                        }
                        bool isBibleChapter = _currentDocument?.isBibleChapter() ?? false;
                        if(isBibleChapter) {
                          showLanguagePubDialog(context, null, bookNumber: _currentDocument!.bookNumber).then((languagePub) {
                            if (languagePub != null) {
                              showPageBibleChapter(languagePub, _currentDocument!.bookNumber!, _currentDocument!.chapterNumberBible!);
                            }
                          });
                        }
                        else {
                          // Article JW.ORG : si le catalogue ne propose aucune langue, on utilise la
                          // liste « LIRE EN » de la page (autres langues de l'article)
                          List<WolOtherLanguage> articleLanguages = const [];
                          final onlineDm = widget.publication.documentsManager;
                          if (onlineDm?.online == true) {
                            try {
                              articleLanguages = (await onlineDm!.loadOnlinePage(onlineDm.selectedDocumentId)).otherLanguages;
                            } catch (_) {}
                          }
                          if (!context.mounted) return;
                          final articleTitle = _currentDocument!.getDisplayTitle();
                          showLanguagePubDialog(
                            context,
                            widget.publication,
                            mepsDocumentId: _currentDocument!.mepsDocumentId,
                            articleLanguages: articleLanguages,
                            onArticleLanguageSelected: (language) => showPageArticle(
                              articleTitle,
                              language.url,
                              language: MepsLanguages.fromSymbol(language.symbol),
                            ),
                          ).then((languagePub) {
                            if (languagePub != null) {
                              showPageDocument(languagePub, _currentDocument!.mepsDocumentId);
                            }
                          });
                        }
                      },
                    ),
                    
                    
                    // NOTE
                    IconTextButton(
                      text: i18n().action_add_a_note,
                      icon: const Icon(JwIcons.note_plus),
                      onPressed: (anchorContext) => _addNote(),
                    ),
                    
                    
                    // ANNULER (toujours présent : grisé quand il n'y a rien à annuler)
                    IconTextButton(
                      text: i18n().action_cancel,
                      icon: Icon(JwIcons.arrow_curved_left, color: _canUndo ? null : Theme.of(context).disabledColor),
                      onPressed: (anchorContext) async {
                        await _controller.evaluateJavascript('undoLastAction();');
                        // renvoie l'état réel de la pile (au cas où le dernier message aurait été perdu)
                        _controller.evaluateJavascript('notifyUndoState();');
                      },
                    ),

                    // MÉDIAS
                    // En ligne : images de la page, dans l'ordre du document
                    if (_currentDocument != null && dm?.online == true && _currentDocument!.multimedias.isNotEmpty)
                      IconTextButton(
                        text: i18n().navigation_meetings_show_media,
                        icon: const Icon(JwIcons.video_music),
                        onPressed: (anchorContext) {
                          showPage(DocumentMediasView(document: _currentDocument!));
                        },
                      ),
                    if (_currentDocument != null && dm?.online != true && _currentDocument!.hasMediaLinks)
                      IconTextButton(
                        text: i18n().navigation_meetings_show_media,
                        icon: const Icon(JwIcons.video_music),
                        onPressed: (anchorContext) {
                          showPage(DocumentMediasView(document: _currentDocument!));
                        },
                      ),
                    
                    // HISTORIQUE
                    IconTextButton(
                      text: i18n().action_history,
                      icon: const Icon(JwIcons.arrow_circular_left_clock),
                      onPressed: (anchorContext) {
                        HistoryDatabase().showHistoryDialog(context);
                      },
                    ),
                    
                    // PARTAGER
                    IconTextButton(
                      text: i18n().action_share,
                      icon: const Icon(JwIcons.share),
                      onPressed: (anchorContext) {
                        showShareDialog(
                          context,
                          title: _currentDocument!.getDisplayTitle(),
                          subtitle: widget.publication.getTitle(),
                          imageUrl: widget.publication.imageSqr ?? '',
                          icon: JwIcons.document_text,
                          link: _currentDocument!.share(hide: true),
                        );
                      },
                    ),
                    
                    // FAVORIS (le document / chapitre est rangé dans Location + TagMap, comme les publications)
                    if (_currentDocument != null)
                      IconTextButton(
                        text: UserdataDatabase().isDocumentFavorite(_currentDocument!)
                            ? i18n().action_favorites_remove
                            : i18n().action_favorites_add,
                        icon: Icon(UserdataDatabase().isDocumentFavorite(_currentDocument!) ? JwIcons.star_crossed : JwIcons.star),
                        onPressed: (anchorContext) async {
                          final doc = _currentDocument!;
                          try {
                            if (UserdataDatabase().isDocumentFavorite(doc)) {
                              await UserdataDatabase().removeAFavorite(doc);
                            }
                            else {
                              await UserdataDatabase().addInFavorite(doc);
                            }
                          }
                          catch (e) {
                            AppLogger.logger.e('Favori document', error: e);
                          }
                          if (mounted) setState(() {});
                        },
                      ),

                    // AJOUTER À L'ÉCRAN D'ACCUEIL (widget qui ouvre ce document)
                    if (_currentDocument != null && HomeWidgetService().canPin)
                      IconTextButton(
                        text: i18n().widget_add_to_home,
                        icon: const Icon(JwIcons.article),
                        onPressed: (anchorContext) =>
                            HomeWidgetPin.pinDocument(context, widget.publication, _currentDocument!),
                      ),

                    // MODE IMAGE / TEXTE
                    if (_currentDocument != null && _currentDocument!.svgs.isNotEmpty)
                      IconTextButton(
                        // Si on affiche l'image, le bouton doit proposer de passer au texte
                        text: isShowingText
                            ? i18n().action_view_mode_image
                            : i18n().action_view_mode_text,
                        icon: Icon(isShowingText
                            ? JwIcons.image
                            : JwIcons.outline
                        ),
                        onPressed: (anchorContext) => switchImageMode(),
                      ),
                    
                    // GUIDES DE PRONONCIATION
                    if (_currentDocument != null && _currentDocument!.hasPronunciationGuide)
                      IconTextButton(
                        text: (widget.publication.mepsLanguage.primaryIetfCode ?? '') == 'ja'
                            ? i18n().action_display_furigana
                            : (widget.publication.mepsLanguage.primaryIetfCode ?? '').contains('cmn')
                            ? i18n().action_display_pinyin
                            : i18n().action_display_yale,
                        icon: Icon(JwIcons.vernacular_text),
                        isSwitch: (widget.publication.mepsLanguage.primaryIetfCode ?? '') == 'ja'
                            ? WebViewSettingsService().isFuriganaActive
                            : (widget.publication.mepsLanguage.primaryIetfCode ?? '').contains('cmn')
                            ? WebViewSettingsService().isPinyinActive
                            : WebViewSettingsService().isYaleActive,
                        onSwitchChange: (value) async {
                          final lang = widget.publication.mepsLanguage.primaryIetfCode ?? '';
                    
                          if (lang == 'ja') {
                            await AppSharedPreferences().setFuriganaActive(value);
                            WebViewSettingsService()
                                .updatePronunciationGuide(value, 'furigana');
                          } else if (lang.contains('cmn')) {
                            await AppSharedPreferences().setPinyinActive(value);
                            WebViewSettingsService()
                                .updatePronunciationGuide(value, 'pinyin');
                          } else {
                            await AppSharedPreferences().setYaleActive(value);
                            WebViewSettingsService()
                                .updatePronunciationGuide(value, 'yale');
                          }
                    
                          setState(() {});
                        },
                      ),
                    
                    // LECTURE VOCALE
                    if (ReadAloud.supported && !_hasAudio)
                      IconTextButton(
                        text: i18n().tts_title,
                        icon: const Icon(JwIcons.speaker),
                        onPressed: (anchorContext) => ReadAloud.start(context, _controller, widget.publication.mepsLanguage.primaryIetfCode ?? '',
                              title: widget.publication.getTitle(), artwork: widget.publication.imageSqr),
                      ),

                    // PARAMÈTRES TEXTE
                    IconTextButton(
                      text: 'Apparence',
                      icon: const Icon(JwIcons.text_size),
                      onPressed: (anchorContext) => showFontSizeDialog(context, _controller),
                    ),
                    
                    // AFFICHAGE : plusieurs réglages rangés dans un sous-menu
                    IconTextButton(
                      text: i18n().action_settings,
                      icon: const Icon(JwIcons.gear),
                      onPressed: (anchorContext) => showSubActionsDialog(
                        context,
                        i18n().action_settings,
                        [
                          // MODE PLEIN ÉCRAN
                          if (isMobile())
                            IconTextButton(
                              text: i18n().action_full_screen,
                              icon: const Icon(JwIcons.square_stack),
                              isSwitch: WebViewSettingsService().isFullScreenMode,
                              onSwitchChange: (value) async {
                                await AppSharedPreferences().setFullscreenMode(value);
                                WebViewSettingsService().updateFullscreen(value);
                              },
                            ),
                          // BARRES SYSTÈME CONSERVÉES AU SCROLL
                          if (isMobile())
                            IconTextButton(
                              text: i18n().action_keep_system_bars,
                              icon: const Icon(JwIcons.square_stack),
                              isSwitch: WebViewSettingsService().keepSystemBars.value,
                              onSwitchChange: (value) async {
                                await AppSharedPreferences().setKeepSystemBars(value);
                                WebViewSettingsService().keepSystemBars.value = value;
                                _updateGlobalNavBarVisibility();
                              },
                            ),
                          // BOUTON D'ÉTUDE FLOTTANT
                          IconTextButton(
                            text: 'Bouton d’étude flottant',
                            icon: const Icon(JwIcons.gem),
                            isSwitch: studyButtonFloating.value,
                            onSwitchChange: (value) async {
                              await setStudyButtonFloating(value);
                              _controller.evaluateJavascript('setStudyButtonFloating($value);');
                              if (mounted) setState(() {});
                            },
                          ),
                          // MODE LECTURE
                          IconTextButton(
                            text: i18n().action_reading_mode,
                            icon: const Icon(JwIcons.scroll),
                            isSwitch: WebViewSettingsService().isReadingMode,
                            onSwitchChange: (value) async {
                              await AppSharedPreferences().setReadingMode(value);
                              WebViewSettingsService().updateReadingMode(value);
                            },
                          ),
                          // MASQUER LES SURLIGNAGES
                          IconTextButton(
                            text: i18n().action_hide_highlights,
                            icon: const Icon(JwIcons.highlighter),
                            isSwitch: WebViewSettingsService().hideHighlights,
                            onSwitchChange: (value) async {
                              await AppSharedPreferences().setHideHighlights(value);
                              WebViewSettingsService().updateHideHighlights(value);
                            },
                          ),
                          // BLOQUER LE DÉFILEMENT HORIZONTAL
                          if (isMobile())
                            IconTextButton(
                              text: i18n().action_blocking_horizontally_mode,
                              icon: const Icon(JwIcons.clip_chevrons_outward_line),
                              isSwitch: WebViewSettingsService().isBlockingHorizontallyMode,
                              onSwitchChange: (value) async {
                                await AppSharedPreferences().setBlockingHorizontallyMode(value);
                                WebViewSettingsService().updatePreparingMode(value);
                              },
                            ),
                        ],
                      ),
                    ),

                    IconTextButton(
                      text: i18n().action_chronometer,
                      icon: const Icon(JwIcons.stopwatch),
                      onPressed: (anchorContext) async {
                        ChronometerService().isFloating.value = true;
                      },
                    ),
                
                    // TRANSLATION 
                    if (widget.publication.documentsManager?.online != true && _currentDocument?.mepsDocumentId != null && _currentDocument!.mepsLanguage != EverarySettings().libraryLanguage.value)
                      IconTextButton(
                        text: 'Traduire automatiquement',
                        icon: const Icon(JwIcons.printed_text),
                        onPressed: (anchorContext) async {
                          final doc = _currentDocument!;
                          final content = doc.isBibleChapter()
                              ? doc.chapterContent!
                              : doc.content!;
                          final decodedText = decodeBlobContent(content, widget.publication.hash!);
                
                          String translatedHtml = await translateHtml(
                            decodedText,
                            widget.publication.mepsLanguage.primaryIetfCode ?? '',
                            EverarySettings().libraryLanguage.value.primaryIetfCode ?? '',
                          );
                
                          final className = getArticleClass(widget.publication, doc, language: EverarySettings().libraryLanguage.value);
                          
                          final escapedHtml = jsonEncode(translatedHtml);
                          final escapedClassName = jsonEncode(className);
                          
                          _controller.evaluateJavascript("translateText($escapedHtml, $escapedClassName);");
                        },
                      ),
                    
                    // DEBUG HTML
                    if (kDebugMode && _currentDocument != null && widget.publication.documentsManager?.online != true)
                      IconTextButton(
                        text: "Voir le html",
                        icon: const Icon(JwIcons.square_stack),
                        onPressed: (anchorContext) async {
                          final doc = _currentDocument!;
                          final content = doc.isBibleChapter()
                              ? doc.chapterContent!
                              : doc.content!;
                          await showHtmlDialog(
                            context,
                            decodeBlobContent(content, widget.publication.hash!),
                          );
                        },
                      ),
                    if (kDebugMode && _currentDocument != null && widget.publication.documentsManager?.online != true) ...[
                      IconTextButton(
                        text: "Ouvrir la base de données dans SQLite",
                        icon: const Icon(JwIcons.gear), // Changé pour une icône plus explicite
                        onPressed: (anchorContext) async {
                          final path = widget.publication.databasePath;
                          if (path != null) {
                            final uri = Uri.file(path);
                            await launchUrl(uri);
                          }
                        },
                      ),
                      IconTextButton(
                        text: "Ouvrir la publication dans un Explorer",
                        icon: const Icon(JwIcons.toolbox), // Changé pour une icône de dossier
                        onPressed: (anchorContext) async {
                          final path = widget.publication.path;
                          if (path != null) {
                            // Pour ouvrir le dossier contenant le fichier
                            final uri = Uri.file(path);
                            await launchUrl(uri);
                          }
                        },
                      ),
                      IconTextButton(
                        text: "Copier le MepsDocumentId",
                        icon: const Icon(JwIcons.document_stack), // Changé pour une icône de dossier
                        onPressed: (anchorContext) async {
                          Clipboard.setData(ClipboardData(text: _currentDocument!.mepsDocumentId.toString()));
                        },
                      ),
                    ]
                    
                  ]),
                  searchInMenu: true,
                ),
              ),
          ),
          )
        ),
        PositionedDirectional(
          top: topPadding + AppDimensions.getAppBarHeight(),
          start: 0,
          end: 0,
          child: Visibility(
            visible: _controlsVisible,
            child: ValueListenableBuilder<List<Audio>>(
              valueListenable: widget.publication.audiosNotifier,
              builder: (context, audios, _) {
                final audio = audios.firstWhereOrNull((a) => a.documentId == _currentDocument!.mepsDocumentId);
                if (audio == null) return const SizedBox.shrink();
          
                return ValueListenableBuilder<bool>(
                  valueListenable: audio.isDownloadingNotifier,
                  builder: (context, isDownloading, _) {
                    if (!isDownloading) return const SizedBox.shrink();
                    
                    return ValueListenableBuilder<double>(
                      valueListenable: audio.progressNotifier,
                      builder: (context, progress, _) => LinearProgressIndicator(
                        value: progress,
                        minHeight: 2,
                        backgroundColor: Colors.transparent,
                        color: Theme.of(context).primaryColor,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        )
      ],
    );
  }
}