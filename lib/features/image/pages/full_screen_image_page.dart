import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/study/collections_page.dart';
import 'dart:convert';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'dart:io';

import 'package:collection/collection.dart';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/features/image/widgets/caption_document_view.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/zoomable_image.dart';

class FullScreenImagePage extends StatefulWidget {
  final Publication? publication;
  final List<Multimedia> multimedias;
  final Multimedia multimedia;

  const FullScreenImagePage({
    super.key,
    required this.publication,
    required this.multimedias,
    required this.multimedia,
  });

  @override
  State<FullScreenImagePage> createState() => _FullScreenImagePageState();
}

/// Largeur minimale (en paysage) à partir de laquelle la sidebar de la légende s'ouvre d'office, sans appuyer sur le gem.
const double _kCaptionAutoOpenMinWidth = 900;

/// Largeur à partir de laquelle la légende passe en sidebar à droite même en « portrait » (split-screen, tablette, pliant...).
const double _kCaptionSidebarMinWidth = 600;

/// Plus petit côté minimal pour ouvrir la sidebar d'office : écarte les téléphones en paysage (~360-430), garde tablettes / split-screen.
const double _kCaptionAutoOpenMinShortSide = 500;

/// Bible : hauteur du titre de chapitre posé au-dessus des miniatures, et espace entre deux chapitres.
const double _kThumbHeaderHeight = 22;
const double _kThumbGroupGap = 14;

/// En dessous de cette largeur (petit écran), les titres de chapitre sont abrégés (« Mt 1 » au lieu de « Matthieu 1 »).
const double _kShortChapterTitleMaxWidth = 600;

class _FullScreenImagePageState extends State<FullScreenImagePage> {
  late int _currentIndex;
  late List<Multimedia> _multimedias;

  final ValueNotifier<bool> _controlsVisible = ValueNotifier(true);
  final ValueNotifier<bool> _descriptionVisible = ValueNotifier(false);
  // Légende (CaptionContent) ouverte dans un webview : sidebar en paysage, à la place de l'image en portrait
  // Choix de l'utilisateur : null = automatique (ouverte d'office si la place le permet), sinon ouverte / fermée
  final ValueNotifier<bool?> _captionVisible = ValueNotifier(null);
  // CaptionContent décodé par index (null = pas de légende)
  final Map<int, String?> _captionHtmls = {};
  // Légende complète (CaptionContent + versets concernés), calculée une seule fois par image
  final Map<int, Future<String>> _captionFullHtmls = {};
  // Bible : miniatures groupées par chapitre, avec le titre du chapitre au-dessus de chaque groupe
  // Bible : (livre, chapitre) de chaque miniature, même ordre que _multimedias ; vide = pas de groupes
  List<({int book, int chapter})?> _chapters = [];
  final Map<int, String> _chapterTitles = {};
  late PageController _pageController;
  // Mobile : un contrôleur PhotoView par image, pour remettre l'état de zoom à zéro après un double tap de dézoom
  final Map<int, PhotoViewController> _photoControllers = {};
  final ScrollController _scrollController = ScrollController();

  // Média du mediator par index (évite de refaire la requête à chaque rebuild : galerie, miniatures, appbar)
  final Map<int, Future<Media?>> _videoFutures = {};

  Future<Media?> _getVideo(int index) => _videoFutures.putIfAbsent(index, () {
    final m = _multimedias[index];
    return MediatorDatabase().getMediaItem(
      keySymbol: m.keySymbol,
      track: m.track,
      documentId: m.mepsDocumentId,
      issueTagNumber: m.issueTagNumber,
      mepsLanguage: m.mepsLanguage?.languageId,
      isVideo: true,
    );
  });

  @override
  void initState() {
    super.initState();

    _multimedias = widget.multimedias.length == 1
        ? widget.multimedias
        : widget.multimedias.where((m) {
            return !widget.multimedias.any(
              (img) =>
                  img.linkMultimediaId == m.id && img.mimeType == 'video/mp4',
            );
          }).toList();

    // Par référence d'abord : une même image peut apparaître dans plusieurs chapitres (versets de chapitres différents)
    final int byReference = _multimedias.indexOf(widget.multimedia);
    _currentIndex = _multimedias.length == 1
        ? 0
        : (byReference >= 0
              ? byReference
              : _multimedias.indexWhere(
                  (img) => img.id == widget.multimedia.id,
                ));

    _pageController = PageController(initialPage: _currentIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(
        _controlsVisible.value,
      );
    });

    // Beaucoup d'images : la bande du bas doit s'ouvrir sur la miniature de l'image choisie
    _recenterThumbnails();

    // Bible : tri et titres par chapitre (requête sur VerseMultimediaMap, comme la galerie de la Bible)
    _loadChapters();

    _updateSecondaryWindow();
  }

  @override
  void dispose() {
    _descriptionVisible.dispose();
    _captionVisible.dispose();
    _controlsVisible.dispose();
    _pageController.dispose();
    for (final c in _photoControllers.values) {
      c.dispose();
    }
    _scrollController.dispose();

    // Remettre l'horloge sur l'écran arrière en quittant
    if (isMobile() && RearDisplayService.instance.isAvailable) {
      RearDisplayService.instance.showClock();
    }

    super.dispose();
  }

  bool _isWebUrl(String path) {
    return path.startsWith('http://') || path.startsWith('https://');
  }

  void _updateSecondaryWindow() {
    final path = _multimedias[_currentIndex].filePath;
    final fullPath = _isWebUrl(path)
        ? path
        : p.join(widget.publication?.path ?? '', path);

    // Écran secondaire (desktop)
    SecondaryDisplayService.setMedia(
      path: fullPath,
      type: 'image',
    );

    // Écran arrière (Xiaomi 18 Pro)
    if (isMobile() && RearDisplayService.instance.isAvailable) {
      RearDisplayService.instance.showImage(fullPath);
    }
  }

  // ───────────── Miniatures groupées par chapitre (Bible) ─────────────

  /// Hauteur du note widget posé au-dessus de la barre de navigation. Sans ça il recouvre la bande de
  /// miniatures et les boutons. Le lecteur audio n'est pas affiché sur cette page : pas de marge pour lui.
  double get _shellWidgetsHeight {
    final mainPage = GlobalKeyService.mainPageKey.currentState;
    if (mainPage == null) return 0;
    return mainPage.noteWidgetVisible.value ? kNoteHeight : 0.0;
  }

  double get _thumbsHeight =>
      80.0 + (_hasChapterGroups ? _kThumbHeaderHeight : 0.0);

  bool get _hasChapterGroups => _chapters.isNotEmpty;

  /// Première miniature d'un chapitre : elle porte le titre du chapitre
  bool _isGroupStart(int index) {
    if (!_hasChapterGroups ||
        index >= _chapters.length ||
        _chapters[index] == null) {
      return false;
    }
    return index == 0 || _chapters[index - 1] != _chapters[index];
  }

  /// Espace ajouté avant la miniature [index] (séparation entre deux chapitres)
  double _thumbGap(int index) =>
      (index > 0 && _isGroupStart(index)) ? _kThumbGroupGap : 0.0;

  /// Titre du chapitre : « Matthieu 1 », ou « Mt 1 » (abréviation du livre) si [short] (petit écran)
  String _chapterTitle(int index, {required bool short}) {
    final chapter = _chapters[index]!;
    final int cacheKey =
        (chapter.book * 1000 + chapter.chapter) * 2 + (short ? 1 : 0);
    return _chapterTitles.putIfAbsent(cacheKey, () {
      final names = BibleCluesInfo().bibleBookNames;
      final bool knownBook = chapter.book >= 1 && chapter.book <= names.length;

      if (short && knownBook) {
        final String number = formatNumber(
          chapter.chapter,
          localeCode: widget.publication?.mepsLanguage.primaryIetfCode,
        );
        return '${names[chapter.book - 1].officialBookAbbreviation} $number';
      }

      final doc = widget.publication?.documentsManager?.documents
          .firstWhereOrNull(
            (d) =>
                d.bookNumber == chapter.book &&
                d.chapterNumberBible == chapter.chapter,
          );
      if (doc != null) return doc.getDisplayTitle();

      if (knownBook) {
        return '${names[chapter.book - 1].standardBookName} ${chapter.chapter}';
      }
      return '${chapter.chapter}';
    });
  }

  /// Bible : retrouve le chapitre de chaque image (VerseMultimediaMap + BibleChapter, comme la galerie de la Bible),
  /// puis trie les miniatures par chapitre. Les autres publications ne changent pas.
  Future<void> _loadChapters() async {
    final publication = widget.publication;
    if (publication == null || !publication.isBible()) return;

    final List<int> ids = _multimedias
        .map((m) => m.id)
        .whereType<int>()
        .toSet()
        .toList();
    if (ids.isEmpty) return;

    List<Map<String, dynamic>> rows = [];
    final db = await publication.getDatabase();
    if(db == null) return;

    try {
      rows = await db.rawQuery('''
        SELECT VMM.MultimediaId AS MultimediaId, BC.BookNumber AS BookNumber, BC.ChapterNumber AS ChapterNumber
        FROM VerseMultimediaMap VMM
        JOIN BibleChapter BC ON VMM.BibleVerseId BETWEEN BC.FirstVerseId AND BC.LastVerseId
        WHERE VMM.MultimediaId IN (${ids.join(',')})
        GROUP BY VMM.MultimediaId, BC.BookNumber, BC.ChapterNumber
        ORDER BY BC.BookNumber ASC, BC.ChapterNumber ASC
      ''');
    } catch (e) {
      debugPrint('Chapitres des images indisponibles : $e');
    } finally {
      await publication.closeDatabase(db);
    }
    if (rows.isEmpty || !mounted) return;

    // Chapitres de chaque image, et livre de la galerie = celui qui contient le plus d'images
    final Map<int, List<({int book, int chapter})>> byMedia = {};
    final Map<int, Set<int>> mediasByBook = {};
    for (final row in rows) {
      final int id = row['MultimediaId'] as int;
      final int book = row['BookNumber'] as int;
      final int chapter = row['ChapterNumber'] as int;
      byMedia.putIfAbsent(id, () => []).add((book: book, chapter: chapter));
      mediasByBook.putIfAbsent(book, () => {}).add(id);
    }
    int contextBook = mediasByBook.keys.first;
    for (final entry in mediasByBook.entries) {
      final int best = mediasByBook[contextBook]!.length;
      if (entry.value.length > best ||
          (entry.value.length == best && entry.key < contextBook)) {
        contextBook = entry.key;
      }
    }

    // Une même image peut être dans plusieurs chapitres du livre : la n-ième occurrence prend le n-ième chapitre
    final Map<int, int> occurrence = {};
    final List<({int book, int chapter})?> chapters = [];
    for (final m in _multimedias) {
      final int? id = m.id;
      final list = id == null
          ? null
          : byMedia[id]?.where((c) => c.book == contextBook).toList();
      if (id == null || list == null || list.isEmpty) {
        chapters.add(null);
        continue;
      }
      final int n = occurrence.update(id, (v) => v + 1, ifAbsent: () => 0);
      chapters.add(list[n < list.length ? n : list.length - 1]);
    }
    if (chapters.every((c) => c == null)) return;

    // Tri par chapitre (stable, images sans chapitre à la fin)
    final List<int> order = List.generate(_multimedias.length, (i) => i);
    order.sort((a, b) {
      final ca = chapters[a];
      final cb = chapters[b];
      if (ca == null && cb == null) return a.compareTo(b);
      if (ca == null) return 1;
      if (cb == null) return -1;
      final int byBook = ca.book.compareTo(cb.book);
      if (byBook != 0) return byBook;
      final int byChapter = ca.chapter.compareTo(cb.chapter);
      return byChapter != 0 ? byChapter : a.compareTo(b);
    });

    final Multimedia current = _multimedias[_currentIndex];
    final List<Multimedia> sorted = [for (final i in order) _multimedias[i]];
    final List<({int book, int chapter})?> sortedChapters = [
      for (final i in order) chapters[i],
    ];
    final bool reordered = order.indexed.any((e) => e.$1 != e.$2);
    final int newIndex = sorted.indexOf(current);

    setState(() {
      if (reordered) {
        _multimedias = sorted;
        _currentIndex = newIndex < 0 ? 0 : newIndex;
        // Ces caches sont indexés par position
        _videoFutures.clear();
        _captionHtmls.clear();
        _captionFullHtmls.clear();
      }
      _chapters = sortedChapters;
    });

    if (reordered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(_currentIndex);
        }
      });
    }
    _recenterThumbnails();
  }

  /// Centre la miniature de l'image courante dans la bande du bas.
  /// [animate] = false à l'ouverture / quand la bande réapparaît (saut direct, sans défilement visible).
  void _scrollToCurrentIndex({bool animate = true}) {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    // Miniature non sélectionnée : 70 + marges (2 × 5) = 80 ; la sélectionnée : 80 + 10 = 90 ; + écarts entre chapitres
    double start = 0;
    for (int i = 0; i < _currentIndex; i++) {
      start += _thumbGap(i) + 80.0;
    }
    start += _thumbGap(_currentIndex);
    const double selectedExtent = 90.0;
    final double target =
        start + (selectedExtent / 2) - (position.viewportDimension / 2);
    final double offset = target.clamp(0.0, position.maxScrollExtent);
    if (animate) {
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    } else {
      _scrollController.jumpTo(offset);
    }
  }

  /// Recentre sans animation une fois la bande construite.
  void _recenterThumbnails() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToCurrentIndex(animate: false);
      // 2e passage : maxScrollExtent n'est qu'estimé tant que les miniatures lointaines ne sont pas construites
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToCurrentIndex(animate: false);
      });
    });
  }

  // ───────────── Légende (CaptionContent) ─────────────

  String? _getCaptionHtml(int index) {
    if (_captionHtmls.containsKey(index)) return _captionHtmls[index];

    String? html;
    // La légende (bouton gem + webview) ne concerne que les publications de la Bible, quand CaptionContent n'est pas null
    final bool isBible = widget.publication?.isBible() ?? false;
    final blob = isBible ? _multimedias[index].captionContent : null;
    final hash = widget.publication?.hash;
    if (blob != null && hash != null) {
      try {
        html = decodeBlobContent(blob, hash);
        if (html.trim().isEmpty) html = null;
      } catch (e) {
        debugPrint('Erreur décodage CaptionContent : $e');
      }
    }
    return _captionHtmls[index] = html;
  }

  bool _hasCaption(int index) => _getCaptionHtml(index) != null;

  /// Assez de place pour afficher la sidebar de la légende directement sur le côté (paysage + largeur suffisante)
  bool _hasRoomForCaptionSidebar(BuildContext context) {
    final mq = MediaQuery.of(context);
    return _captionIsSidebar(context) &&
        (mq.size.width >= _kCaptionAutoOpenMinWidth ||
            mq.size.shortestSide >= _kCaptionAutoOpenMinShortSide);
  }

  /// Légende ouverte : choix de l'utilisateur, sinon ouverte d'office s'il y a la place
  bool _isCaptionOpen(BuildContext context) {
    if (!_hasCaption(_currentIndex)) return false;
    return _captionVisible.value ?? _hasRoomForCaptionSidebar(context);
  }

  /// Sidebar (paysage) ou remplacement de l'image (portrait)
  bool _captionIsSidebar(BuildContext context) {
    final mq = MediaQuery.of(context);
    return mq.orientation == Orientation.landscape ||
        mq.size.width >= _kCaptionSidebarMinWidth;
  }

  bool _captionReplacesImage(BuildContext context) =>
      _isCaptionOpen(context) && !_captionIsSidebar(context);

  /// Largeur prise par la sidebar de légende (0 si fermée ou en portrait)
  double _captionSidebarWidth(BuildContext context) {
    if (!_isCaptionOpen(context) || !_captionIsSidebar(context)) return 0;
    return (MediaQuery.of(context).size.width * 0.4).clamp(320.0, 560.0);
  }

  void _toggleCaption(BuildContext context) {
    _descriptionVisible.value = false;
    _captionVisible.value = !_isCaptionOpen(context);
  }

  /// CaptionContent + « Verset(s) concerné(s) » (VerseMultimediaMap), calculé une seule fois par image
  Future<String> _getCaptionFullHtml(int index) =>
      _captionFullHtmls.putIfAbsent(index, () => _buildCaptionHtml(index));

  Future<String> _buildCaptionHtml(int index) async {
    final String base = _getCaptionHtml(index) ?? '';
    try {
      return base + await _buildRelatedScripturesHtml(_multimedias[index]);
    } catch (e) {
      debugPrint('Erreur versets concernés : $e');
      return base;
    }
  }

  /// Versets liés à l'image (table VerseMultimediaMap de la Bible), sous forme de liens jwpub://b/...
  Future<String> _buildRelatedScripturesHtml(Multimedia multimedia) async {
    final publication = widget.publication;
    final int? multimediaId = multimedia.id;
    if (publication == null || multimediaId == null) return '';

    List<Map<String, dynamic>> rows = [];
    final db = await publication.getDatabase();
    if(db == null) return '';

    try {
      rows = await db.rawQuery(
        'SELECT DISTINCT BibleVerseId FROM VerseMultimediaMap WHERE MultimediaId = ? ORDER BY BibleVerseId',
        [multimediaId],
      );
    } catch (e) {
      debugPrint('VerseMultimediaMap indisponible : $e');
    } finally {
      await publication.closeDatabase(db);
    }
    if (rows.isEmpty) return '';

    // Versets consécutifs regroupés en plages (ex. Mt 24:1-3)
    final List<List<int>> ranges = [];
    for (final row in rows) {
      final int id = row['BibleVerseId'] as int;
      if (ranges.isNotEmpty && id == ranges.last[1] + 1) {
        ranges.last[1] = id;
      } else {
        ranges.add([id, id]);
      }
    }

    final clues = BibleCluesInfo();
    final List<String> links = [];
    for (final range in ranges) {
      final start = await clues.getVerseCoordinates(range[0]);
      final end = range[0] == range[1]
          ? start
          : await clues.getVerseCoordinates(range[1]);
      if (start == null || end == null) continue;

      final String text = clues.getVerses(
        start.book,
        start.chapter,
        start.verse,
        end.book,
        end.chapter,
        end.verse,
        type: 'standardBookAbbreviation',
      );
      final String href =
          'jwpub://b/NWTR/${start.book}:${start.chapter}:${start.verse}-${end.book}:${end.chapter}:${end.verse}';
      links.add(
        '<a href="$href" class="b">${const HtmlEscape().convert(text)}</a>',
      );
    }
    if (links.isEmpty) return '';

    final String separator = '${clues.nonConsecutiveRangeSeparator} ';
    return '<p><strong>${const HtmlEscape().convert(i18n().label_related_scriptures)}</strong></p><p>${links.join(separator)}</p>';
  }

  void _onTapImage() {
    _controlsVisible.value = !_controlsVisible.value;
    GlobalKeyService.mainPageKey.currentState?.toggleNavBarVisibility(
      _controlsVisible.value,
    );
    // La bande est reconstruite quand elle réapparaît : elle repartirait de 0
    if (_controlsVisible.value) _recenterThumbnails();
  }

  void _previousPage() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _nextPage() {
    if (_currentIndex < _multimedias.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    TextDirection textDirection =
        widget.publication?.mepsLanguage.isRtl ?? false
        ? TextDirection.rtl
        : TextDirection.ltr;
    final bool isLargeScreenDesktop =
        AppDimensions.isLargeScreen() && isDesktop();
    // Sur PC : zoom molette + déplacement souris, reproduits sur l'écran secondaire.
    final bool useCustomZoom = isDesktop();

    return AppPage(
      isWebview: true,
      reserveSystemBars: false,
      backgroundColor: AppColors.black,
      // Se reconstruit quand le note widget / le lecteur audio apparaissent ou disparaissent
      body: ListenableBuilder(
        listenable: Listenable.merge([
          GlobalKeyService.mainPageKey.currentState!.noteWidgetVisible,
          GlobalKeyService.mainPageKey.currentState!.audioWidgetVisible,
        ]),
        builder: (context, _) => Stack(
          children: [
            ListenableBuilder(
              listenable: _captionVisible,
              builder: (context, child) {
                final double sidebarWidth = _captionSidebarWidth(context);
                final bool isRtl = textDirection == TextDirection.rtl;
                return Padding(
                  padding: EdgeInsets.only(
                    left: isRtl ? sidebarWidth : 0,
                    right: isRtl ? 0 : sidebarWidth,
                  ),
                  child: child,
                );
              },
              child: PhotoViewGallery.builder(
                // De retour à l'échelle initiale, l'état interne est recalé exactement (sinon une erreur d'arrondi
                // faisait croire à PhotoView que l'image était encore zoomée : plus de balayage entre les images).
                scaleStateChangedCallback: (state) {
                  if (state != PhotoViewScaleState.initial) return;
                  final int index = _currentIndex;
                  Future.delayed(const Duration(milliseconds: 350), () {
                    final c = _photoControllers[index];
                    if (mounted && c != null && _currentIndex == index) c.reset();
                  });
                },
                reverse: widget.publication?.mepsLanguage.isRtl ?? false,
                pageController: _pageController,
                // Desktop : pas de swipe entre les images (gêne le zoom / déplacement), les flèches suffisent
                scrollPhysics: isDesktop()
                    ? const NeverScrollableScrollPhysics()
                    : const ClampingScrollPhysics(),
                itemCount: _multimedias.length,
                wantKeepAlive: true,
                backgroundDecoration: const BoxDecoration(
                  color: AppColors.black,
                ),
                builder: (context, index) {
                  Multimedia multimedia = _multimedias[index];
                  bool isVideo = multimedia.mimeType == 'video/mp4';

                  if (isVideo) {
                    return PhotoViewGalleryPageOptions.customChild(
                      disableGestures: true,
                      child: FutureBuilder<Media?>(
                        future: _getVideo(index),
                        builder: (context, snapshot) {
                          final video = snapshot.data;
                          final String videoPath = p.join(
                            widget.publication?.path ?? '',
                            multimedia.linkFilePath ?? '',
                          );

                          return GestureDetector(
                            onTap: () async {
                              if (video != null) {
                                video.showPlayer(context);
                              } else {
                                Video? fetchedVideo =
                                    await JwApi.fetchVideoFromMultimedia(
                                      m: multimedia,
                                    );
                                if (fetchedVideo != null) {
                                  fetchedVideo.showPlayer(context);
                                } else {
                                  showImportMedia(
                                    context,
                                    keySymbol: multimedia.keySymbol,
                                    documentId: multimedia.mepsDocumentId,
                                    issueTagNumber: multimedia.issueTagNumber,
                                    mepsLanguageId:
                                        multimedia.mepsLanguage?.languageId ??
                                        widget
                                            .publication
                                            ?.mepsLanguage
                                            .languageId,
                                  );
                                }
                              }
                            },
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: double.infinity,
                                  child:
                                      video != null &&
                                          multimedia.linkFilePath == null
                                      ? ImageCachedWidget(
                                          imageUrl:
                                              video
                                                  .images
                                                  ?.wideFullSizeImageUrl ??
                                              video.images?.wideImageUrl ??
                                              video.images?.squareImageUrl,
                                          icon: JwIcons.video,
                                          fit: BoxFit.contain,
                                          animation: false,
                                        )
                                      : multimedia.linkFilePath != null
                                      ? Image.file(
                                          File(videoPath),
                                          fit: BoxFit.contain,
                                        )
                                      : Container(),
                                ),
                                const Icon(
                                  JwIcons.play_circle,
                                  size: 80,
                                  color: AppColors.greyC0C0C0,
                                  shadows: [
                                    Shadow(
                                      blurRadius: 10.0,
                                      color: AppColors.grey5B5B5B,
                                      offset: Offset(0, 0),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      onTapDown: (context, details, controller) =>
                          _onTapImage(),
                    );
                  }

                  final String path = multimedia.filePath;
                  final ImageProvider imageProvider = _isWebUrl(path)
                      ? NetworkImage(path)
                      : FileImage(
                          File(p.join(widget.publication?.path ?? '', path)),
                        ) as ImageProvider;

                  if (useCustomZoom) {
                    return PhotoViewGalleryPageOptions.customChild(
                      heroAttributes: PhotoViewHeroAttributes(
                        tag: multimedia.id ?? 0,
                      ),
                      // Les gestes sont gérés par ZoomableImage (molette, glisser)
                      disableGestures: true,
                      child: ZoomableImage(
                        provider: imageProvider,
                        state: SecondaryDisplayService.imageViewNotifier,
                        active: index == _currentIndex,
                        onTap: _onTapImage,
                        loading: getLoadingWidget(AppColors.white),
                      ),
                    );
                  }

                  final photoController = _photoControllers.putIfAbsent(
                    index,
                    () => PhotoViewController(),
                  );
                  return PhotoViewGalleryPageOptions(
                    imageProvider: imageProvider,
                    controller: photoController,
                    // Double tap : image entière <-> zoom x2 seulement. Le cycle par défaut passait par « taille
                    // réelle » (zoom énorme sur une image haute définition) : clignotement et saccades au retour.
                    scaleStateCycle: (state) => state == PhotoViewScaleState.initial
                        ? PhotoViewScaleState.covering
                        : PhotoViewScaleState.initial,
                    heroAttributes: PhotoViewHeroAttributes(
                      tag: multimedia.id ?? 0,
                    ),
                    // Mobile : jamais plus petit que l'écran (le 0.9 faisait « flotter » l'image et
                    // la faisait rebondir à chaque pincement), zoom max raisonnable, rendu lissé.
                    initialScale: PhotoViewComputedScale.contained,
                    minScale: PhotoViewComputedScale.contained,
                    maxScale: PhotoViewComputedScale.covered * 3,
                    filterQuality: FilterQuality.low,
                    onTapDown: (context, details, controller) => _onTapImage(),
                  );
                },
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                    _descriptionVisible.value = false;
                  });
                  _scrollToCurrentIndex();
                  _updateSecondaryWindow();
                },
                loadingBuilder: (context, event) =>
                    getLoadingWidget(AppColors.white),
              ),
            ),

            if (isDesktop())
              ListenableBuilder(
                listenable: Listenable.merge([
                  _controlsVisible,
                  _captionVisible,
                ]),
                builder: (context, child) {
                  if (!_controlsVisible.value ||
                      _multimedias.length <= 1 ||
                      _captionReplacesImage(context)) {
                    return const SizedBox();
                  }
                  final double sidebarWidth = _captionSidebarWidth(context);
                  final bool isRtl = textDirection == TextDirection.rtl;
                  return Padding(
                    padding: EdgeInsets.only(
                      left: isRtl ? sidebarWidth : 0,
                      right: isRtl ? 0 : sidebarWidth,
                    ),
                    child: Stack(
                      children: [
                        if (_currentIndex > 0)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _buildNavArrow(
                              JwIcons.chevron_left,
                              _previousPage,
                            ),
                          ),
                        if (_currentIndex < _multimedias.length - 1)
                          Align(
                            alignment: Alignment.centerRight,
                            child: _buildNavArrow(
                              JwIcons.chevron_right,
                              _nextPage,
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),

            ValueListenableBuilder<bool>(
              valueListenable: _controlsVisible,
              builder: (context, controlsVisible, child) {
                return controlsVisible
                    ? _buildAppBarGradient()
                    : const SizedBox();
              },
            ),

            ValueListenableBuilder<bool>(
              valueListenable: _controlsVisible,
              builder: (context, controlsVisible, child) {
                return controlsVisible
                    ? _buildBottomGradient(isLargeScreenDesktop)
                    : const SizedBox();
              },
            ),

            _buildCaptionPanel(textDirection, isLargeScreenDesktop),

            ListenableBuilder(
              listenable: Listenable.merge([_controlsVisible, _captionVisible]),
              builder: (context, child) {
                return _controlsVisible.value
                    ? _buildAppBar()
                    : const SizedBox();
              },
            ),

            ValueListenableBuilder<bool>(
              valueListenable: _controlsVisible,
              builder: (context, controlsVisible, child) {
                return controlsVisible
                    ? _buildThumbnailList(textDirection, isLargeScreenDesktop)
                    : const SizedBox();
              },
            ),

            ListenableBuilder(
              listenable: _captionVisible,
              builder: (context, child) => _buildFloatingDescriptionButton(
                textDirection,
                isLargeScreenDesktop,
              ),
            ),
            ListenableBuilder(
              listenable: _captionVisible,
              builder: (context, child) => _buildFloatingCaptionButton(
                textDirection,
                isLargeScreenDesktop,
              ),
            ),
            _buildDescription(textDirection, isLargeScreenDesktop),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailList(
    TextDirection textDirection,
    bool isLargeScreenDesktop,
  ) {
    final double systemBottomPadding = AppDimensions.getBottomPadding();
    final double bottomPadding =
        (isLargeScreenDesktop
            ? 0
            : kBottomNavigationBarHeight + systemBottomPadding + 5) +
        _shellWidgetsHeight;
    return Directionality(
      textDirection: textDirection,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: SizedBox(
            height: _thumbsHeight,
            child: DesktopScrollArrows(
              controller: _scrollController,
              builder: (context, controller) => ListView.builder(
                controller: controller,
                scrollDirection: Axis.horizontal,
                itemCount: _multimedias.length,
                itemBuilder: (context, index) {
                  final multimedia = _multimedias[index];
                  bool isVideo = multimedia.mimeType == 'video/mp4';
                  final isSelected = index == _currentIndex;

                  final Widget thumbnail = GestureDetector(
                    onTap: () => _pageController.jumpToPage(index),
                    child: Container(
                      width: isSelected ? 80 : 70,
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s5,
                      ),
                      child: Align(
                        alignment: Alignment.center,
                        child: Container(
                          width: isSelected ? 80 : 70,
                          height: isSelected ? 80 : 70,
                          decoration: BoxDecoration(
                            border: isSelected
                                ? Border.all(color: AppColors.white, width: 2)
                                : null,
                          ),
                          child: isVideo
                              ? FutureBuilder<Media?>(
                                  future: _getVideo(index),
                                  builder: (context, snapshot) {
                                    final media = snapshot.data;
                                    return _buildThumbnailStack(
                                      multimedia,
                                      isVideo,
                                      media,
                                    );
                                  },
                                )
                              : _buildThumbnailStack(multimedia, isVideo, null),
                        ),
                      ),
                    ),
                  );

                  if (!_hasChapterGroups) return thumbnail;

                  // Bible : titre du chapitre au-dessus de sa première miniature, espace entre deux chapitres
                  return Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: _thumbGap(index),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: _kThumbHeaderHeight,
                          width: (isSelected ? 80.0 : 70.0) + AppSpacing.s5 * 2,
                          child: _isGroupStart(index)
                              ? OverflowBox(
                                  alignment: AlignmentDirectional.centerStart,
                                  minWidth: 0,
                                  maxWidth: 280,
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: AppSpacing.s5,
                                    ),
                                    child: Text(
                                      _chapterTitle(
                                        index,
                                        short:
                                            MediaQuery.of(context).size.width <
                                            _kShortChapterTitleMaxWidth,
                                      ),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: const TextStyle(
                                        color: AppColors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        shadows: [
                                          Shadow(
                                            blurRadius: 4,
                                            color: Colors.black,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        SizedBox(height: 80, child: thumbnail),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnailStack(
    Multimedia media,
    bool isVideo,
    Media? mediaItem,
  ) {
    final String? videoPath = media.linkFilePath != null
        ? p.join(widget.publication?.path ?? '', media.linkFilePath!)
        : null;
    final String path = media.filePath;
    final bool isWebUrl = _isWebUrl(path);

    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          child:
              mediaItem != null &&
                  media.linkFilePath == null &&
                  mediaItem.images != null
              ? ImageCachedWidget(
                  imageUrl:
                      mediaItem.images?.squareFullSizeImageUrl ??
                      mediaItem.images?.squareImageUrl ??
                      mediaItem.images?.wideFullSizeImageUrl ??
                      mediaItem.images?.wideImageUrl,
                  icon: JwIcons.video,
                  fit: BoxFit.cover,
                  width: 80,
                  height: 80,
                )
              : isVideo
              ? (videoPath != null
                    ? Image.file(
                        File(videoPath),
                        fit: BoxFit.cover,
                        width: 80,
                        height: 80,
                      )
                    : Container(
                        height: 80,
                        width: 80,
                        color: AppColors.grey0F0F0F,
                      ))
              : isWebUrl
              ? ImageCachedWidget(
                  imageUrl: path,
                  fit: BoxFit.cover,
                  width: 80,
                  height: 80,
                  animation: false,
                )
              : (path.isNotEmpty
                    ? Image.file(
                        File(p.join(widget.publication?.path ?? '', path)),
                        fit: BoxFit.cover,
                        width: 80,
                        height: 80,
                      )
                    : Container(
                        height: 80,
                        width: 80,
                        color: AppColors.grey0F0F0F,
                      )),
        ),
        if (isVideo)
          const Icon(JwIcons.play_circle, color: AppColors.white, size: 30),
      ],
    );
  }

  Widget _buildNavArrow(IconData icon, VoidCallback onPressed) {
    return Container(
      width: 40,
      height: 35,
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.3),
        shape: BoxShape.rectangle,
      ),
      child: IconButton(
        icon: Icon(icon, color: AppColors.white, size: 15),
        onPressed: onPressed,
      ),
    );
  }

  /// Popup des actions vidéo (note, langues, téléchargement, sous-titres…), ancré sous le bouton de l'appbar.
  Future<void> _showVideoActionsMenu(BuildContext buttonContext) async {
    // La position doit être calculée AVANT les await (le context du bouton peut disparaître ensuite)
    final RenderBox button = buttonContext.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Overlay.of(buttonContext).context.findRenderObject() as RenderBox;
    final Offset topLeft = button.localToGlobal(Offset.zero, ancestor: overlay);
    final Offset bottomRight = button.localToGlobal(
      button.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );
    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(topLeft, bottomRight),
      Offset.zero & overlay.size,
    );
    final Offset tapPosition = button.localToGlobal(
      button.size.bottomLeft(Offset.zero),
    );

    final multimedia = _multimedias[_currentIndex];
    final Media? media = await _getVideo(_currentIndex);
    final Video? video = media is Video
        ? media
        : await JwApi.fetchVideoFromMultimedia(m: multimedia);
    if (video == null || !mounted) return;

    // Mêmes éléments que dans le lecteur audio plein écran, + les actions propres aux vidéos
    final List<PopupMenuEntry<dynamic>> items = [];

    items.addAll([
      getMediaShareItem(context, video),
      if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, video),
      getMediaAddPlaylistItem(context, video),
      getVideoLanguagesItem(context, video),
      getMediaFavoriteItem(video),
      getMediaCollectionItem(video),
      getVideoAddNoteItem(context, video),
    ]);
    if (!video.isDownloadingNotifier.value) {
      items.add(getVideoDownloadItem(context, video, tapPosition: tapPosition));
    }
    items.addAll([
      getShowSubtitlesItem(context, video),
      getCopySubtitlesItem(context, video),
    ]);

    await showMenu(
      useRootNavigator: true,
      context: context,
      position: position,
      items: items,
    );
  }

  /// Image : légende. Vidéo : titre de la vidéo + nom de la catégorie en sous-titre.
  Widget _buildAppBarTitle() {
    const titleStyle = TextStyle(color: AppColors.white, fontSize: 18);
    final multimedia = _multimedias[_currentIndex];

    if (multimedia.mimeType != 'video/mp4') {
      // Image avec légende (Bible) : le Label est toujours le titre (légende affichée ou non) ; sinon la légende de l'image
      if (_hasCaption(_currentIndex) && multimedia.label.isNotEmpty) {
        return Text(
          multimedia.label,
          style: titleStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
      return Text(multimedia.caption, style: titleStyle);
    }

    return FutureBuilder<Media?>(
      future: _getVideo(_currentIndex),
      builder: (context, snapshot) {
        final video = snapshot.data;
        final String videoTitle = video?.title ?? '';
        final String title = videoTitle.isNotEmpty
            ? videoTitle
            : multimedia.caption;
        final String category = video?.primaryCategoryName ?? '';

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: titleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (category.isNotEmpty)
              Text(
                category,
                style: const TextStyle(
                  color: AppColors.greyC0C0C0,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        );
      },
    );
  }

  Widget _buildAppBar() => Positioned(
    top: AppDimensions.getTopPadding(),
    left: 0,
    right: 0,
    child: MainAppBar(
      backgroundColor: Colors.transparent,
      iconsColor: AppColors.white,
      titleWidget: _buildAppBarTitle(),
      actions: [
        if (_multimedias[_currentIndex].mimeType == 'video/mp4')
          IconTextButton(
            icon: const Icon(JwIcons.three_dots_horizontal),
            text: 'Actions', // TODO i18n
            onPressed: (context) => _showVideoActionsMenu(context),
          ),
        // Pour une vidéo, « ajouter à la playlist » est dans le menu ⋯ (avec le vrai fichier vidéo)
        if (_multimedias[_currentIndex].mimeType != 'video/mp4')
          IconTextButton(
            icon: const Icon(JwIcons.list_plus),
            text: i18n().action_add_to_playlist,
            onPressed: (context) {
              final path = _multimedias[_currentIndex].filePath;
              final fullFilePath = _isWebUrl(path)
                  ? path
                  : p.join(widget.publication?.path ?? '', path);
              showAddItemToPlaylistDialog(context, fullFilePath);
            },
          ),
        if (_multimedias[_currentIndex].mimeType != 'video/mp4')
          IconTextButton(
            icon: const Icon(JwIcons.folder),
            text: i18n().va_collect,
            onPressed: (context) {
              final multimedia = _multimedias[_currentIndex];
              final path = multimedia.filePath;
              final title = multimedia.label.isNotEmpty ? multimedia.label : multimedia.caption;
              collectEntry(() async => _isWebUrl(path)
                  ? {'kind': 'link', 'title': title, 'url': path}
                  : {'kind': 'image', 'title': title, 'path': p.join(widget.publication?.path ?? '', path)});
            },
          ),
      ],
    ),
  );

  Widget _buildAppBarGradient() => Positioned(
    top: 0,
    left: 0,
    right: 0,
    height: 120,
    child: IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.black.withValues(alpha: 0.7),
              Colors.transparent,
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildBottomGradient(bool isLargeScreenDesktop) {
    final double height =
        (isLargeScreenDesktop ? 100 : 120) +
        (_hasChapterGroups ? _kThumbHeaderHeight : 0.0) +
        _shellWidgetsHeight;
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      height: height,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                AppColors.black.withValues(alpha: 0.7),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingDescriptionButton(
    TextDirection textDirection,
    bool isLargeScreenDesktop,
  ) {
    // Un seul bouton flottant à la fois : si l'image a une légende, c'est le gem
    if (_multimedias[_currentIndex].label.isEmpty || _hasCaption(_currentIndex)) {
      return const SizedBox();
    }
    final double bottomPadding =
        (isLargeScreenDesktop
            ? 0
            : kBottomNavigationBarHeight +
                  10 +
                  AppDimensions.getBottomPadding()) +
        _shellWidgetsHeight;
    final double bottom = bottomPadding + _thumbsHeight + 10;
    return ValueListenableBuilder<bool>(
      valueListenable: _controlsVisible,
      builder: (context, controlsVisible, child) {
        if (!controlsVisible) return const SizedBox();
        return Positioned.directional(
          textDirection: textDirection,
          bottom: bottom,
          end: 16.0 + _captionSidebarWidth(context),
          child: ValueListenableBuilder<bool>(
            valueListenable: _descriptionVisible,
            builder: (context, visible, _) {
              return FloatingActionButton(
                heroTag: null,
                onPressed: () => _descriptionVisible.value = !visible,
                backgroundColor: jwAccentFill(context),
                foregroundColor: AppColors.grey333333,
                child: Icon(visible ? JwIcons.image : JwIcons.image_box_text),
              );
            },
          ),
        );
      },
    );
  }

  /// Bouton gem : visible seulement si l'image a un CaptionContent (non null) ; placé au-dessus de la bande des miniatures
  /// (et au-dessus du bouton de description s'il y en a un).
  Widget _buildFloatingCaptionButton(
    TextDirection textDirection,
    bool isLargeScreenDesktop,
  ) {
    if (!_hasCaption(_currentIndex)) return const SizedBox();
    final double bottomPadding =
        (isLargeScreenDesktop
            ? 0
            : kBottomNavigationBarHeight +
                  10 +
                  AppDimensions.getBottomPadding()) +
        _shellWidgetsHeight;
    // Un seul bouton flottant à la fois : le gem remplace celui de la description
    final double bottom = bottomPadding + _thumbsHeight + 10;
    return ValueListenableBuilder<bool>(
      valueListenable: _controlsVisible,
      builder: (context, controlsVisible, child) {
        if (!controlsVisible) return const SizedBox();
        final bool replacesImage = _captionReplacesImage(context);
        return Positioned.directional(
          textDirection: textDirection,
          bottom: bottom,
          // Portrait : le webview a son propre bouton flottant à droite -> celui-ci passe de l'autre côté
          start: replacesImage ? 16.0 : null,
          end: replacesImage ? null : 16.0 + _captionSidebarWidth(context),
          child: ValueListenableBuilder<bool?>(
            valueListenable: _captionVisible,
            builder: (context, _, __) {
              return FloatingActionButton(
                heroTag: null,
                onPressed: () => _toggleCaption(context),
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: AppColors.grey333333,
                // Légende à la place de l'image (portrait) : on propose de revenir à l'image ; sinon le gem ouvre / ferme la sidebar
                child: Icon(
                  _captionReplacesImage(context) ? JwIcons.image : JwIcons.gem,
                ),
              );
            },
          ),
        );
      },
    );
  }

  /// Légende dans DocumentView.js : à droite (à gauche en RTL) en paysage, à la place de l'image en portrait.
  /// Mobile : le webview prend toute la hauteur et reçoit appbar / barre de navigation / miniatures en marges (JS),
  /// comme sur la page de document. Desktop : les marges sont appliquées côté Flutter.
  Widget _buildCaptionPanel(
    TextDirection textDirection,
    bool isLargeScreenDesktop,
  ) {
    return ListenableBuilder(
      // _controlsVisible : quand on masque les barres, les marges du webview retombent et il reprend toute la hauteur
      listenable: Listenable.merge([_captionVisible, _controlsVisible]),
      builder: (context, child) {
        final publication = widget.publication;
        if (publication == null || !_isCaptionOpen(context)) {
          return const SizedBox();
        }
        final bool sidebar = _captionIsSidebar(context);
        final double sidebarWidth = _captionSidebarWidth(context);
        final multimedia = _multimedias[_currentIndex];

        // Le webview prend TOUTE la hauteur, il reste toujours sous les barres : seules ses marges internes changent.
        // Barres visibles : app bar + (navigation + miniatures) en marges. Barres masquées : zone système seulement.
        final bool controlsVisible = _controlsVisible.value;
        final double topInset =
            AppDimensions.getTopPadding() +
            (controlsVisible ? kToolbarHeight : 0.0);
        // Miniatures (+ titres de chapitre) : posées à (navigation + zone système + 5) du bas (0 sur grand écran desktop)
        final double bottomInset =
            AppDimensions.getBottomPadding() +
            _shellWidgetsHeight +
            (controlsVisible
                ? (isLargeScreenDesktop
                      ? _thumbsHeight
                      : kBottomNavigationBarHeight + _thumbsHeight + 5)
                : 0.0);

        return Positioned.directional(
          textDirection: textDirection,
          top: 0,
          bottom: 0,
          start: sidebar ? null : 0,
          end: 0,
          width: sidebar ? sidebarWidth : null,
          // DocumentView.js passe en mise en page « large » (sidebar Notes + bouton flottant) dès 600 px de large :
          // la légende n'a ni notes ni contenu d'étude, on garde donc le webview sous ce seuil (colonne centrée).
          child: ColoredBox(
            color: kCaptionBackground,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double width = constraints.maxWidth < 599.0
                    ? constraints.maxWidth
                    : 599.0;
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: width,
                    height: constraints.maxHeight,
                    child: FutureBuilder<String>(
                      // Une clé par image : sans elle le FutureBuilder garde l'ancien HTML le temps du chargement
                      key: ValueKey('caption_future_$_currentIndex'),
                      future: _getCaptionFullHtml(_currentIndex),
                      builder: (context, snapshot) {
                        final String? html = snapshot.data;
                        // Pas de loader ici : CaptionDocumentView a le sien (un seul, qui reste jusqu'à ce que la page soit prête).
                        // Deux loaders successifs = l'animation repartait de zéro au moment du changement.
                        if (html == null) return const SizedBox.expand();
                        return CaptionDocumentView(
                          // Nouvelle instance à chaque image : le webview recharge son contenu
                          key: ValueKey('caption_$_currentIndex'),
                          publication: publication,
                          html: html,
                          title: multimedia.label.isNotEmpty
                              ? multimedia.label
                              : multimedia.caption,
                          topInset: topInset,
                          bottomInset: bottomInset,
                          // Tap dans le vide de la légende : affiche / masque les barres, comme un tap sur l'image
                          onToggleControls: _onTapImage,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildDescription(
    TextDirection textDirection,
    bool isLargeScreenDesktop,
  ) {
    final double bottomPadding =
        (isLargeScreenDesktop ? 0 : kBottomNavigationBarHeight + 10) +
        _shellWidgetsHeight;
    final double bottom = bottomPadding + _thumbsHeight + 80;
    return ValueListenableBuilder<bool>(
      valueListenable: _controlsVisible,
      builder: (context, controlsVisible, child) {
        return ValueListenableBuilder<bool>(
          valueListenable: _descriptionVisible,
          builder: (context, descriptionVisible, _) {
            if (!descriptionVisible || !controlsVisible) {
              return const SizedBox();
            }
            return Positioned.directional(
              textDirection: textDirection,
              bottom: bottom,
              start: 0,
              end: _captionSidebarWidth(context),
              child: AnimatedOpacity(
                opacity: descriptionVisible ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s16,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.s8),
                    decoration: BoxDecoration(
                      color: AppColors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(AppRadius.r4),
                    ),
                    child: Text(
                      _multimedias[_currentIndex].label,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 16.0,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
