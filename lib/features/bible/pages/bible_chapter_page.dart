import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/features/widgets/services/home_widget_pin.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:everary/shared/widgets/image_menu_region.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/content_highlight_bridge.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/bible/bible_book.dart';
import 'package:everary/data/models/bible/bible_chapter.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/bookmark.dart';
import 'package:everary/features/bible/controllers/bible_chapter_controller.dart';
import 'package:everary/features/bible/pages/bible_book_medias_page.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/publication/controllers/words_suggestions_controller.dart';
import 'package:everary/features/publication/pages/publication_search_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';

import 'package:everary/shared/dialogs/qr_code_dialog.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/searchfield/searchfield_widget.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class BibleChapterPage extends StatefulWidget {
  final Publication bible;
  final int book;
  final String bookName;

  const BibleChapterPage({super.key, required this.bible, required this.book, this.bookName = ''});

  @override
  _BibleChapterPageState createState() => _BibleChapterPageState();
}

class _BibleChapterPageState extends State<BibleChapterPage> {
  late final BibleChapterController _controller;
  late final PageController _pageController;

  bool _isSearching = false;

  // Bouton médias : seulement si le livre a de l'audio ou de la vidéo
  bool _showMediaButton = false;

  @override
  void initState() {
    super.initState();
    _controller = BibleChapterController(bible: widget.bible, initialBookId: widget.book);

    _controller.onStateChanged = () {
      if (mounted) {
        setState(() {});
      }
    };

    _controller.initialize().then((_) {
      if (mounted) _updateMediaAvailability();
    });
    _pageController = PageController(initialPage: 0);
  }

  void _onBookPageChanged(int index) {
    _controller.onPageChanged(index);
    _updateMediaAvailability();
  }

  /// Audios et vidéos du livre affiché uniquement (pas de toute la Bible).
  Future<void> _updateMediaAvailability() async {
    final int? book = _controller.currentBook?.bookNumber;
    if (book == null) return;

    try {
      final bible = widget.bible;
      final videos = await bible.getPubVideos(bookNumber: book);
      final bool connected = await hasInternetConnection();
      if (connected) await bible.fetchMedias();

      final audios = bible.audiosNotifier.value.where((a) => a.bookNumber == book).toList();
      final bool hasMedia = videos.isNotEmpty || audios.isNotEmpty;
      final bool anyDownloaded = videos.any((v) => v.isDownloadedNotifier.value) ||
          audios.any((a) => a.isDownloadedNotifier.value);
      final bool show = hasMedia && (connected || anyDownloaded);

      if (mounted && book == _controller.currentBook?.bookNumber && show != _showMediaButton) {
        setState(() => _showMediaButton = show);
      }
    } catch (e) {
      debugPrint('BibleChapterPage._updateMediaAvailability: $e');
    }
  }

  void _updatePageController() {
    if (_controller.booksData.isNotEmpty && _pageController.hasClients) {
      final currentPage = _pageController.page?.round() ?? 0;
      if (currentPage != _controller.currentIndex) {
        _pageController.jumpToPage(_controller.currentIndex);
      }
    }
  }

  /// Bouton flottant de navigation entre les livres.
  /// [isStart] = true  → collé au début de la ligne (gauche en LTR, droite en RTL)
  /// [isStart] = false → collé à la fin de la ligne (droite en LTR, gauche en RTL)
  Widget buildNavigationButton({
    required BuildContext context,
    required bool isStart,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    const double width = 25;
    const double height = 50;

    // Coins arrondis du côté intérieur (opposé au bord de l'écran)
    final borderRadius = BorderRadiusDirectional.only(
      topEnd: isStart ? const Radius.circular(AppRadius.r4) : Radius.zero,
      bottomEnd: isStart ? const Radius.circular(AppRadius.r4) : Radius.zero,
      topStart: !isStart ? const Radius.circular(AppRadius.r4) : Radius.zero,
      bottomStart: !isStart ? const Radius.circular(AppRadius.r4) : Radius.zero,
    );

    // L'ombre doit aussi s'inverser en RTL
    final double shadowDx = (isStart ? 2.0 : -2.0) * (isRtl ? -1 : 1);

    return PositionedDirectional(
      start: isStart ? 0 : null,
      end: !isStart ? 0 : null,
      top: 0,
      bottom: 0,
      child: Center(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.15),
                blurRadius: 4,
                offset: Offset(shadowDx, 2),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              splashColor: Theme.of(context).splashColor,
              highlightColor: Theme.of(context).highlightColor,
              hoverColor: Theme.of(context).hoverColor,
              child: Ink(
                decoration: BoxDecoration(
                  // Couleur de fond avec opacité
                  color: Theme.of(context).cardColor.withValues(alpha: 0.8),
                  borderRadius: borderRadius,
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 18, // Taille de l'icône ajustable
                    color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Mise en page « large » (deux colonnes : chapitres + aperçu) : grand écran / desktop, OU téléphone en paysage.
  /// AppDimensions.isLargeScreen() ne regarde pas l'orientation : un téléphone tourné restait donc en vue portrait.
  bool _useWideLayout(BuildContext context) {
    if (AppDimensions.isLargeScreen()) return true;
    final mq = MediaQuery.of(context);
    return mq.orientation == Orientation.landscape && mq.size.width >= 600;
  }

  @override
  Widget build(BuildContext context) {
    final currentBook = _controller.currentBook;
    final textDirection = widget.bible.mepsLanguage.isRtl ? TextDirection.rtl : TextDirection.ltr;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updatePageController();
    });

    final bool hasCommentary = currentBook?.hasCommentary ?? false;
    final isLargeScreen = _useWideLayout(context);
    final double itemSize = isLargeScreen ? 52.0 : 60.0;

    Widget? bodyContent;
    if (currentBook != null) {
      if (isLargeScreen) {
        // Le Stack est maintenant global sur tout le contenu de l'écran large
        bodyContent = Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              physics: isDesktop() ? const NeverScrollableScrollPhysics() : null,
              itemCount: _controller.booksData.length,
              onPageChanged: _onBookPageChanged,
              itemBuilder: (context, index) {
                return _buildBookPageContent(_controller.booksData[index], itemSize, isLargeScreen: true);
              },
            ),

            // Flèche "précédent" : au début de la ligne (gauche en LTR, droite en RTL)
            if (_controller.currentIndex > 0 && isDesktop())
              buildNavigationButton(
                context: context,
                isStart: true,
                icon: JwIcons.chevron_left,
                onTap: () {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
              ),

            // Flèche "suivant" : à la fin de la ligne (droite en LTR, gauche en RTL)
            if (_controller.currentIndex < _controller.booksData.length - 1 && isDesktop())
              buildNavigationButton(
                context: context,
                isStart: false,
                icon: JwIcons.chevron_right,
                onTap: () {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
              ),
          ],
        );
      }
      else {
        // Version Mobile : Navigation par geste (Slide)
        bodyContent = _buildMobileLayout(itemSize);
      }
    }

    final Widget searchWidget = SearchFieldWidget(
            query: '',
            onSearchTextChanged: (text) {
              widget.bible.wordsSuggestionsController?.fetchSuggestions(text);
            },
            onSuggestionTap: (item) async {
              final String query = item.item!.query;
              showPage(PublicationSearchPage(query: query, publication: widget.bible));
              setState(() { _isSearching = false; });
            },
            onSubmit: (text) async {
              setState(() { _isSearching = false; });
              showPage(PublicationSearchPage(query: text, publication: widget.bible));
            },
            onTapOutside: (event) {
              setState(() { _isSearching = false; });
            },
            suggestionsNotifier: widget.bible.wordsSuggestionsController?.suggestionsNotifier ?? ValueNotifier([]),
          );

    return AppPage(
      extendBodyBehindAppBar: true,
      forceColoredAppBarBackground: !hasCommentary,
      appBar: _isSearching
          ? AppBar(
          backgroundColor: hasCommentary ? Colors.transparent : null,
          leading: IconButton(icon: Icon(JwIcons.chevron_left, color: hasCommentary ? AppColors.white : null), onPressed: () { setState(() { _isSearching = false; }); }),
          title: isDesktop() ? null : searchWidget,
          // Desktop : la barre de recherche est placée tout à droite de l'appbar
          actions: isDesktop() ? [Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: searchWidget)] : null,
      ) : MainAppBar(
        backgroundColor: hasCommentary ? Colors.transparent : null,
        iconsColor: hasCommentary ? AppColors.white : null,
        title: !hasCommentary ? (currentBook?.bookName ?? widget.bookName) : '',
        subTitle: !hasCommentary ? widget.bible.shortTitle : null,
        actions: [
          IconTextButton(
            text: i18n().action_search,
            icon: const Icon(JwIcons.magnifying_glass),
            onPressed: (anchorContext) {
              widget.bible.wordsSuggestionsController ??= WordsSuggestionsController(widget.bible);
              setState(() { _isSearching = true; });
            },
          ),
          if (!isLargeScreen)
            IconTextButton(
              text: 'Aperçu',
              icon: Icon(currentBook?.isOverview ?? false ? JwIcons.grid_squares : JwIcons.outline),
              onPressed: (anchorContext) {
                _controller.toggleOverview();
              },
            ),
          IconTextButton(
            text: i18n().action_bookmarks,
            icon: const Icon(JwIcons.bookmark),
            onPressed: (anchorContext) async {
              Bookmark? bookmark = await showBookmarkDialog(context, widget.bible);
              if (bookmark != null) {
                if (bookmark.location.bookNumber != null && bookmark.location.chapterNumber != null) {
                  showPageBibleChapter(widget.bible, bookmark.location.bookNumber!, bookmark.location.chapterNumber!,
                      firstVerse: bookmark.blockIdentifier, lastVerse: bookmark.blockIdentifier);
                } else if (bookmark.location.mepsDocumentId != null) {
                  showPageDocument(widget.bible, bookmark.location.mepsDocumentId!,
                      startParagraphId: bookmark.blockIdentifier, endParagraphId: bookmark.blockIdentifier);
                }
              }
            },
          ),
          if (_showMediaButton)
            IconTextButton(
              text: i18n().action_download_media,
              icon: const Icon(JwIcons.cloud_arrow_down),
              onPressed: (anchorContext) {
                showDownloadMediasDialog(context, widget.bible, bookNumber: currentBook?.bookNumber ?? widget.book);
              },
            ),
          IconTextButton(
            text: i18n().action_languages,
            icon: const Icon(JwIcons.language),
            onPressed: (anchorContext) {
              showLanguagePubDialog(context, null, bookNumber: currentBook?.bookNumber ?? widget.book).then((bibleLanguagePub) async {
                if (bibleLanguagePub != null) {
                  Navigator.of(context).pop();
                  showBibleBookView(context, bibleLanguagePub.keySymbol, bibleLanguagePub.mepsLanguage.languageId, currentBook?.bookNumber ?? widget.book);
                }
              });
            },
          ),
          IconTextButton(
            text: i18n().action_history,
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (anchorContext) {
              HistoryDatabase().showHistoryDialog(context);
            },
          ),
          IconTextButton(
            text: i18n().action_share,
            icon: const Icon(JwIcons.share),
            onPressed: (anchorContext) {
              showShareDialog(
                context,
                title: widget.bookName,
                subtitle: widget.bible.shortTitle,
                imageUrl: widget.bible.imageSqr ?? '',
                icon: widget.bible.category.icon,
                link: _controller.getShareUri(),
              );
            },
          ),
          if (HomeWidgetService().canPin)
            IconTextButton(
              text: i18n().widget_add_to_home,
              icon: const Icon(JwIcons.article),
              onPressed: (anchorContext) => HomeWidgetPin.pin(
                context,
                title: '${widget.bible.shortTitle} — ${widget.bookName}',
                link: _controller.getShareUri(),
                squareImage: widget.bible.imageSqr ?? widget.bible.networkImageSqr,
                wideImage: widget.bible.imageLsr ?? widget.bible.networkImageLsr ?? widget.bible.imagePnr ?? widget.bible.networkImagePnr,
              ),
            ),
        ],
      ),
      body: Directionality(
        textDirection: textDirection,
        child: bodyContent ?? getLoadingWidget(Theme.of(context).primaryColor)
      ),
    );
  }

  Widget _buildMobileLayout(double itemSize) {
    return PageView.builder(
      controller: _pageController,
      itemCount: _controller.booksData.length,
      onPageChanged: _onBookPageChanged,
      itemBuilder: (context, index) {
        return _buildBookPageContent(_controller.booksData[index], itemSize, isLargeScreen: false);
      },
    );
  }

  Widget _buildBookPageContent(BibleBook bookData, double itemSize, {bool isLargeScreen = false}) {
    if (bookData.isLoading) return getLoadingWidget(Theme.of(context).primaryColor);

    if (isLargeScreen) return _buildTwoColumnLayout(bookData, itemSize);

    // Hauteur de l'AppBar + StatusBar pour repousser le contenu si pas d'image
    final double topPadding = AppDimensions.getTopPadding() + kToolbarHeight;
    final double contentPadding = AppDimensions.getContentPadding();

    // Cas 1 : Mode Aperçu (Overview) sur Mobile
    if (bookData.isOverview) {
      return Column(
        children: [
          if (bookData.hasCommentary)
            _buildBookHeader(bookData, withTextOverlay: true)
          else
            SizedBox(height: topPadding), // Évite de passer sous l'AppBar
          Expanded(
            child: _buildHtmlView((bookData.overviewHtml?.isNotEmpty ?? false) ? bookData.overviewHtml! : bookData.profileHtml ?? '', bookData),
          ),
        ],
      );
    }

    // Cas 2 : Mode Grille des chapitres sur Mobile
    return CustomScrollView(
      slivers: [
        if (bookData.hasCommentary)
          SliverToBoxAdapter(
            child: _buildBookHeader(bookData, withTextOverlay: true),
          )
        else
          // Si pas d'image, on insère un espace de la taille de l'AppBar en haut du scroll
          SliverToBoxAdapter(
            child: SizedBox(height: topPadding),
          ),
        SliverPadding(
          padding: EdgeInsets.all(contentPadding),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildChapterGridContent(bookData, itemSize),
                const SizedBox(height: AppSpacing.s24),
                _buildBookLinks(bookData, context, itemSize),
                SizedBox(height: contentPadding),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTwoColumnLayout(BibleBook bookData, double itemSize) {
    final double contentPadding = AppDimensions.getContentPadding();
    // On récupère la hauteur de l'AppBar + du StatusBar
    final double topPadding = AppDimensions.getTopPadding() + kToolbarHeight;

    return Column(
      children: [
        // Si on a un header (image), on l'affiche normalement
        if (bookData.hasCommentary)
          _buildBookHeader(bookData, withTextOverlay: true)
        else
          // S'il n'y a pas d'image, on met un espace vide pour pas que le contenu passe sous l'AppBar
          SizedBox(height: topPadding),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: SingleChildScrollView(
                  child: Padding(
                    // "start" = gauche en LTR, droite en RTL (côté de la barre latérale)
                    padding: EdgeInsetsDirectional.only(start: contentPadding, top: contentPadding, bottom: contentPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildChapterGridContent(bookData, itemSize),
                        const SizedBox(height: AppSpacing.s24),
                        _buildBookLinks(bookData, context, itemSize),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s24),
              Expanded(
                flex: 1,
                child: _buildHtmlView((bookData.overviewHtml?.isNotEmpty ?? false) ? bookData.overviewHtml! : bookData.profileHtml ?? '', bookData),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBookHeader(BibleBook bookData, {bool withTextOverlay = false}) {
    final Size screenSize = MediaQuery.of(context).size;
    final bool isLargeScreen = AppDimensions.isLargeScreen();
    final double contentPadding = AppDimensions.getContentPadding();

    // Téléphone en paysage : la hauteur est réduite, l'image ne doit pas manger l'écran (sinon plus de place pour les colonnes)
    final bool phoneLandscape = !isLargeScreen && screenSize.width > screenSize.height;
    final double largestDimension = math.max(screenSize.width, screenSize.height);
    final double dynamicHeight = phoneLandscape
        ? (screenSize.height * 0.32).clamp(90.0, 150.0)
        : (largestDimension * 0.20).clamp(150.0, 400.0);

    final imagePath = bookData.imagePath != null ? p.join(widget.bible.path ?? '', bookData.imagePath) : '';

    return Stack(
      children: [
        if (bookData.imagePath != null)
          ImageMenuRegion(
            source: imagePath,
            child: GestureDetector(
              onTap: () {
                Multimedia m = Multimedia(filePath: bookData.imagePath!);
                showPage(FullScreenImagePage(publication: widget.bible, multimedias: [m], multimedia: m));
              },
              child: Image.file(
                File(imagePath),
                width: double.infinity,
                height: dynamicHeight,
                alignment: Alignment.topCenter,
                fit: BoxFit.cover,
                cacheWidth: 1220,
              ),
            ),
          ),
        if (withTextOverlay)
          Positioned.fill( // <-- Le Positioned est bien l'enfant direct du Stack
            child: IgnorePointer( // <-- L'IgnorePointer va ici, enveloppant le contenu
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      AppColors.black.withValues(alpha: 0.6),
                    ],
                    stops: const [0.6, 1.0],
                  ),
                ),
              ),
            ),
          ),
        if (withTextOverlay)
          PositionedDirectional(
            bottom: contentPadding - (isLargeScreen ? 10 : 5),
            start: contentPadding,
            end: contentPadding,
            child: Text(
              bookData.bookDisplayTitle ?? '',
              style: TextStyle(
                fontSize: isLargeScreen ? 34.0 : 22.0,
                color: AppColors.white,
                shadows: const [
                  Shadow(offset: Offset(0, 1), blurRadius: 3.0, color: AppColors.black),
                ],
              ),
              textAlign: TextAlign.start,
            ),
          ),
      ],
    );
  }

  Widget _buildBookLinks(BibleBook bookData, BuildContext context, double itemSize) {
    return FutureBuilder<String>(
      future: i18nLocale(widget.bible.mepsLanguage.getSafeLocale()).then((l) => l.label_media_gallery),
      builder: (context, snapshot) {
        final mediaLabel = snapshot.data ?? "...";

        return Column(
          children: [
            if (bookData.introTitle != null)
              _buildMepsButton(
                label: bookData.introTitle!,
                icon: JwIcons.information_circle,
                height: itemSize,
                onPressed: () => showPageDocument(widget.bible, bookData.introDocumentId!),
              ),
            if (bookData.profileHtml != null && bookData.profileHtml!.isNotEmpty && (bookData.overviewHtml?.isNotEmpty ?? false))
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s8),
                child: _buildMepsButton(
                  label: i18n().action_about,
                  icon: JwIcons.information_circle,
                  height: itemSize,
                  onPressed: () => _showProfileDialog(context, bookData),
                ),
              ),
            if (bookData.hasCommentary)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s8),
                child: _buildMepsButton(
                  label: mediaLabel,
                  icon: JwIcons.image_stack,
                  height: itemSize,
                  onPressed: () => showPage(BibleBookMediasView(bible: widget.bible, bibleBook: bookData)),
                ),
              ),
            if (bookData.hasCommentary && bookData.firstCommentaryDocumentId != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s8),
                child: _buildMepsButton(
                  label: i18n().label_icon_commentary,
                  icon: JwIcons.gem,
                  height: itemSize,
                  onPressed: () => showPageDocument(widget.bible, bookData.firstCommentaryDocumentId!),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMepsButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    required double height,
  }) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.grey757575,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        minimumSize: Size(double.infinity, height),
        fixedSize: Size(double.infinity, height),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onPressed,
      child: Row(
        children: [
          Icon(icon, color: AppColors.white, size: 24.0),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 18.0, color: AppColors.white),
              overflow: TextOverflow.ellipsis,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildChapterGridContent(BibleBook bookData, double itemSize) {
    if (bookData.chapters.isEmpty) {
      return Center(child: Text(i18n().bible_chapters_unavailable));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double itemSpacing = AppDimensions.buttonItemSpacing();
        int crossAxisCount = ((constraints.maxWidth + itemSpacing) / (itemSize + itemSpacing)).floor();
        crossAxisCount = crossAxisCount.clamp(6, 10);
        final double gridWidth = (crossAxisCount * itemSize) + ((crossAxisCount - 1) * itemSpacing);

        return SizedBox(
          width: gridWidth,
          child: GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: itemSpacing,
              mainAxisSpacing: itemSpacing,
              childAspectRatio: 1.0,
            ),
            itemCount: bookData.chapters.length,
            itemBuilder: (context, index) {
              final chapter = bookData.chapters[index];
              return SizedBox(
                width: itemSize,
                height: itemSize,
                child: _buildChapterContainer(bookData, chapter),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildChapterContainer(BibleBook bookData, BibleChapter chapter) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isChapterExist = chapter.isChapterExist;

    final Color colorBackgroundChapterNoExist = isDark ? AppColors.grey282828 : Colors.transparent;
    final Color colorTextChapterNoExist = isDark ? AppColors.grey626262 : AppColors.greyA7A7A7;

    return Material(
      color: isChapterExist ? AppColors.grey757575 : colorBackgroundChapterNoExist,
      child: InkWell(
        onTap: isChapterExist ? () => _controller.onTapChapter(chapter) : null,
        child: Center(
          child: Text(
            formatNumber(chapter.number, localeCode: widget.bible.mepsLanguage.primaryIetfCode),
            style: TextStyle(
              fontSize: 18,
              color: isChapterExist ? AppColors.white : colorTextChapterNoExist,
            ),
          ),
        ),
      ),
    );
  }

  void _showProfileDialog(BuildContext context, BibleBook bookData) {
    showAppDialog(
      context: context,
      content: _buildHtmlView(bookData.profileHtml ?? '', bookData, adaptHeight: true),
      buttons: [
        AppDialogButton(
          label: i18n().action_close_upper,
          closeDialog: true,
        ),
      ],
    );
  }

  Widget _buildHtmlView(String html, BibleBook bookData, {bool adaptHeight = false}) {
    if (html.isEmpty) return Center(child: Text(i18n().message_no_content));

    return _HtmlContentView(
      html: html,
      bookData: bookData,
      isRtl: widget.bible.mepsLanguage.isRtl,
      onJwPubLink: _handleJwPubLink,
      adaptHeight: adaptHeight,
      // Seul l'aperçu du livre est un vrai document (surlignable) ; le profil ne l'est pas
      highlightPublication: html == bookData.overviewHtml && bookData.overviewMepsDocumentId != null ? widget.bible : null,
      highlightDocumentId: bookData.overviewMepsDocumentId,
    );
  }

  void _handleJwPubLink(String url, BibleBook bookData) {
    try {
      final mainPart = url.replaceAll('jwpub://c/', '');
      final mainSegments = mainPart.split('/');
      if (mainSegments.length < 2) return;

      final rangeChapterAndVerse = mainSegments[1].split('-');
      final String firstVerseRange = rangeChapterAndVerse[0];
      final String lastVerseRange = rangeChapterAndVerse.length > 1 ? rangeChapterAndVerse[1] : firstVerseRange;

      final int firstChapter = int.parse(firstVerseRange.split(':')[0]);
      final int lastChapter = int.parse(lastVerseRange.split(':')[0]);
      final int firstVerse = int.parse(firstVerseRange.split(':')[1]);
      final int lastVerse = int.parse(lastVerseRange.split(':')[1]);

      showChapterView(
        context,
        widget.bible.keySymbol,
        widget.bible.mepsLanguage.languageId,
        bookData.bookNumber,
        firstChapter,
        lastChapterNumber: lastChapter,
        firstVerseNumber: firstVerse,
        lastVerseNumber: lastVerse
      );
    }
    catch (e) {
      print('Erreur parsing lien: $e');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _controller.dispose();
    super.dispose();
  }
}

class _HtmlContentView extends StatefulWidget {
  final String html;
  final BibleBook bookData;
  final bool isRtl;
  final void Function(String url, BibleBook bookData) onJwPubLink;
  final Publication? highlightPublication;
  final int? highlightDocumentId;
  /// Dialog : la hauteur suit celle du texte (au lieu de remplir toute la fenêtre), plafonnée à 70 % de l'écran.
  final bool adaptHeight;

  const _HtmlContentView({
    this.adaptHeight = false,
    required this.html,
    required this.bookData,
    required this.isRtl,
    required this.onJwPubLink,
    this.highlightPublication,
    this.highlightDocumentId,
  });

  @override
  State<_HtmlContentView> createState() => _HtmlContentViewState();
}

class _HtmlContentViewState extends State<_HtmlContentView> {
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
  /// Hauteur du texte (mode adaptHeight), mesurée par la page.
  final ValueNotifier<double> _contentHeight = ValueNotifier<double>(160);
  WebviewPlusController? _webController;
  ContentHighlightBridge? _highlight;

  @override
  void initState() {
    super.initState();
    final publication = widget.highlightPublication;
    final documentId = widget.highlightDocumentId;
    if (publication != null && documentId != null) {
      _highlight = ContentHighlightBridge(context: context, publication: publication, mepsDocumentId: documentId);
    }
    WebViewSettingsService.themeChanges.addListener(_applyTheme);
  }

  /// Thème du document modifié : l'article et le fond sont recolorés sans recharger la page.
  /// Appelé par la notification de thème ET par didChangeDependencies (le Theme Flutter change juste après).
  void _applyTheme() {
    final controller = _webController;
    if (controller == null || !mounted || _isLoading.value) return;
    final String themeClass = WebViewSettingsService().theme;
    final String hexBgColor = '#${Theme.of(context).scaffoldBackgroundColor.toARGB32().toRadixString(16).substring(2)}';
    controller.evaluateJavascript(EveraryThemes.webScript(Theme.of(context).brightness == Brightness.dark));
    controller.evaluateJavascript("""
      var a = document.getElementById('article');
      if (a) {
        a.classList.remove('cc-theme--dark', 'cc-theme--light');
        a.classList.add('$themeClass');
        a.style.backgroundColor = '$hexBgColor';
      }
      document.documentElement.style.backgroundColor = '$hexBgColor';
      document.body.style.backgroundColor = '$hexBgColor';
      if (window.ContentHighlight && ContentHighlight.refreshTheme) ContentHighlight.refreshTheme();
    """);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyTheme();
  }

  @override
  void dispose() {
    WebViewSettingsService.themeChanges.removeListener(_applyTheme);
    _highlight?.dispose();
    _isLoading.dispose();
    _contentHeight.dispose();
    super.dispose();
  }

  /// Debug (hot reload) : recopie les fichiers webapp depuis les assets puis recharge la WebView.
  @override
  void reassemble() {
    super.reassemble();
    if (kDebugMode) {
      CopyAssets.copyWebAppFolder().then((value) async {
        await _webController?.reload();
        printTime('Rechargement de la page terminée');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget stack = _buildStack(context);
    if (!widget.adaptHeight) return stack;
    final double maxHeight = MediaQuery.of(context).size.height * 0.7;
    return ValueListenableBuilder<double>(
      valueListenable: _contentHeight,
      builder: (context, h, _) => SizedBox(height: h.clamp(80.0, maxHeight), child: stack),
    );
  }

  Widget _buildStack(BuildContext context) {
    return Stack(
      children: [
        NoSmoothWheel(child: WebviewWidget(
          webViewEnvironment: webViewEnvironment,
          // Même couleur que le loader Flutter et que le fond de l'article
          // (Scaffold) : pas de flash entre l'ouverture et le texte.
          initialSettings: getWebViewSettings(backgroundColor: Theme.of(context).scaffoldBackgroundColor),
          // Même fond que l'article (Scaffold) : sinon les côtés de la page restent en #121212 au lieu d'une autre teinte
          initialCss: 'body, html { background-color: #${Theme.of(context).scaffoldBackgroundColor.toARGB32().toRadixString(16).substring(2)}; }',
          contextMenuItems: getContextMenu(),
          gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{}
            ..add(
              Factory<VerticalDragGestureRecognizer>(
                () => VerticalDragGestureRecognizer()..dragStartBehavior = DragStartBehavior.start,
              ),
            ),
          initialFile: WebViewSettingsService().getContentViewFilePath(),
          onWebViewCreated: (controller) async {
            _webController = controller;
            _highlight?.registerHandlers(controller);
            controller.addJavaScriptHandler(
              handlerName: 'onContentHeight',
              callback: (args) async {
                final double? h = args.isNotEmpty ? (args[0] as num?)?.toDouble() : null;
                if (h != null && h > 0 && mounted && (h - _contentHeight.value).abs() > 1) _contentHeight.value = h;
              },
            );
            controller.addJavaScriptHandler(
              handlerName: 'onClick',
              callback: (args) async {
                final String url = args[0] as String;
                widget.onJwPubLink(url, widget.bookData);
              },
            );
          },
          onNavigationRequest: (controller, uri) async {
            return true;
          },
          onDOMContentLoaded: (controller, url) async {
            String encodedHtml = jsonEncode(widget.html);
            double fontSize = WebViewSettingsService().fontSize;
            String themeClass = WebViewSettingsService().theme;
            String hexBgColor = '#${Theme.of(context).scaffoldBackgroundColor.toARGB32().toRadixString(16).substring(2)}';

            controller.evaluateJavascript(EveraryThemes.webScript(Theme.of(context).brightness == Brightness.dark));
            controller.evaluateJavascript("""
              // 1. Déclaration de la variable et ajout de la classe RTL/LTR
              var isRtl = ${widget.isRtl};
              document.body.classList.add(isRtl ? 'dir-rtl' : 'dir-ltr');

              document.documentElement.setAttribute('dir', isRtl ? 'rtl' : 'ltr');

              // Suite de votre code existant...
              document.body.style.fontSize = '${fontSize}px';
              // Fond de la page (côtés de l'article) = fond de l'article, qui suit le Scaffold
              document.documentElement.style.backgroundColor = '$hexBgColor';
              document.body.style.backgroundColor = '$hexBgColor';

              var container = document.getElementById('content-container');
              if (container) {
                // Le scroll est porté par ce conteneur. Styles en inline : ils s'appliquent
                // même si DocumentStyle.css est en cache ou pas à jour. direction: rtl
                // place la scrollbar à gauche.
                container.style.height = '100vh';
                container.style.overflowX = 'hidden';
                container.style.overflowY = 'auto';
                container.style.boxSizing = 'border-box';
                container.style.direction = isRtl ? 'rtl' : 'ltr';

                container.innerHTML = '<article id="article" class="jwac $themeClass ' + (isRtl ? 'dir-rtl' : 'dir-ltr') + '">' + $encodedHtml + '</article>';

                var article = document.getElementById('article');
                article.style.paddingTop = '20px';
                article.style.paddingBottom = '20px';
                article.style.minHeight = ${widget.adaptHeight ? "'0'" : "'100vh'"};
                article.style.backgroundColor = '$hexBgColor';

                // Dialog : on envoie la hauteur réelle du texte pour que la fenêtre s'y adapte
                if (${widget.adaptHeight}) {
                  var sendH = function () {
                    var a = document.getElementById('article');
                    if (a) window.webview_plus.callHandler('onContentHeight', Math.ceil(a.scrollHeight));
                  };
                  requestAnimationFrame(sendH);
                  setTimeout(sendH, 250);
                  setTimeout(sendH, 900);
                  window.addEventListener('load', sendH);
                }

                // Le scroll est géré par #content-container (voir DocumentStyle.css) :
                // on ne remet donc plus html/body en overflow auto.

                // Gestionnaire de clic unique
                if (window.jwPubClickHandler) {
                  document.removeEventListener('click', window.jwPubClickHandler);
                }

                window.jwPubClickHandler = function(event) {
                  var target = event.target.closest('a');
                  if (target && target.href && target.href.startsWith('jwpub://')) {
                    event.preventDefault();
                    window.webview_plus.callHandler('onClick', target.href);
                  }
                };

                document.addEventListener('click', window.jwPubClickHandler);
              }
            """);

            if (mounted) {
              _isLoading.value = false;
            }

            // Surlignage de l'aperçu : relit les surlignages enregistrés puis active la sélection
            await _highlight?.start(controller);
          },
        )),
        ValueListenableBuilder<bool>(
          valueListenable: _isLoading,
          builder: (context, isLoading, _) {
            if (!isLoading) return const SizedBox.shrink();
            return Positioned.fill(
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
              ),
            );
          },
        ),
      ],
    );
  }
}