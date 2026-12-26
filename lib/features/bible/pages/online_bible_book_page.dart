import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/utils/debug_utils.dart';
import 'package:everary/app/startup/copy_assets.dart';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/shared/widgets/image_menu_region.dart';
import 'package:everary/core/ui/smooth_wheel_scroll.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/userdata/bookmark.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/webview/content_highlight_bridge.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/features/bible/pages/online_bible_book_medias_page.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/main.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Livre de la Bible lu en ligne : équivalent de BibleChapterPage pour une Bible non téléchargée.
/// Même mise en page : image du livre, grille des chapitres, introduction, galerie multimédia,
/// et « Vue d'ensemble » affichée à côté (grand écran) ou via le bouton « Aperçu » (petit écran).
class OnlineBibleBookPage extends StatefulWidget {
  final Publication bible;
  final int book;
  final String bookName;

  const OnlineBibleBookPage({super.key, required this.bible, required this.book, this.bookName = ''});

  @override
  State<OnlineBibleBookPage> createState() => _OnlineBibleBookPageState();
}

class _OnlineBibleBookPageState extends State<OnlineBibleBookPage> {
  bool _isLoading = true;
  WolBibleBookInfo? _info;
  List<int> _chapters = [];
  String _title = '';

  // Vue d'ensemble (HTML) : chargée à part, affichée à côté ou en plein contenu (petit écran)
  String? _overviewHtml;
  bool _isOverview = false;

  WolClient get _wol => WolClient(widget.bible.mepsLanguage);

  // Bouton médias : seulement si le livre a de l'audio ou de la vidéo (comme la version locale)
  bool _showMediaButton = false;

  @override
  void initState() {
    super.initState();
    _title = widget.bookName;
    enterOnlineSession(); // livre en ligne déjà accepté (mode hors ligne)
    _load();
    _updateMediaAvailability();
  }

  /// Audios et vidéos du livre affiché uniquement (même règle que BibleChapterPage).
  Future<void> _updateMediaAvailability() async {
    try {
      final bible = widget.bible;
      final videos = await bible.getPubVideos(bookNumber: widget.book);
      final bool connected = await hasInternetConnection();
      if (connected) await bible.fetchMedias();

      final audios = bible.audiosNotifier.value.where((a) => a.bookNumber == widget.book).toList();
      final bool hasMedia = videos.isNotEmpty || audios.isNotEmpty;
      final bool anyDownloaded = videos.any((v) => v.isDownloadedNotifier.value) ||
          audios.any((a) => a.isDownloadedNotifier.value);
      final bool show = hasMedia && (connected || anyDownloaded);
      if (mounted && show != _showMediaButton) setState(() => _showMediaButton = show);
    } catch (e) {
      debugPrint('OnlineBibleBookPage._updateMediaAvailability: $e');
    }
  }

  /// Signets de la Bible, comme dans la version locale. Le gestionnaire de documents doit être
  /// celui de la lecture EN LIGNE (sinon showBookmarkDialog en créerait un hors ligne).
  Future<void> _openBookmarks() async {
    final bible = widget.bible;
    if (bible.documentsManager?.online != true) {
      bible.documentsManager = DocumentsManager(publication: bible, online: true);
    }
    final dm = bible.documentsManager!;
    if (!dm.initialized) await dm.initializeOnline(const [], const {});
    if (!mounted) return;

    final Bookmark? bookmark = await showBookmarkDialog(context, bible);
    if (bookmark == null) return;
    if (bookmark.location.bookNumber != null && bookmark.location.chapterNumber != null) {
      showPageBibleChapter(bible, bookmark.location.bookNumber!, bookmark.location.chapterNumber!,
          firstVerse: bookmark.blockIdentifier, lastVerse: bookmark.blockIdentifier);
    } else if (bookmark.location.mepsDocumentId != null) {
      showPageDocument(bible, bookmark.location.mepsDocumentId!,
          startParagraphId: bookmark.blockIdentifier, endParagraphId: bookmark.blockIdentifier);
    }
  }

  Future<void> _load() async {
    final wol = _wol;
    try {
      final path = wol.bookNavPath(widget.bible.keySymbol, widget.book);
      final html = await wol.fetchArticleHtml(path);
      final info = WolClient.parseBibleBookInfo(html);

      final chapters = <int>[];
      for (final l in info.chapters) {
        final ref = WolClient.parseRef(l.path);
        if (ref.isBibleChapter) chapters.add(ref.chapterNumber!);
      }

      _info = info;
      _chapters = chapters;
      if (info.title.isNotEmpty) _title = info.title;
    } catch (_) {
      // Repli : les chapitres sont connus d'avance
    }

    if (_chapters.isEmpty && widget.book >= 1 && widget.book <= kBibleChapterCounts.length) {
      _chapters = List.generate(kBibleChapterCounts[widget.book - 1], (i) => i + 1);
    }

    if (mounted) setState(() => _isLoading = false);
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    final overview = _info?.overview;
    if (overview == null) return;
    try {
      final response = await _wol.fetchResponse(overview.path);
      if (response.pages.isEmpty) return;
      final page = response.pages.first;
      if (mounted) setState(() => _overviewHtml = page.innerHtml);
    } catch (_) {}
  }

  bool _useWideLayout(BuildContext context) {
    if (AppDimensions.isLargeScreen()) return true;
    final mq = MediaQuery.of(context);
    return mq.orientation == Orientation.landscape && mq.size.width >= 600;
  }

  // ─── Liens du contenu (vue d'ensemble) ─────────────────────────────────────

  void _onContentLink(String url) {
    String path = url;
    for (final prefix in [wolLinkPrefix, wolVerseLinkPrefix]) {
      if (url.startsWith('$prefix/wol/')) {
        path = url.substring(prefix.length);
        break;
      }
    }
    final ref = WolClient.parseRef(path);
    if (ref.isBibleChapter) {
      showPageBibleChapter(widget.bible, ref.bookNumber!, ref.chapterNumber!);
    } else if (ref.mepsDocumentId != null) {
      showPageDocument(widget.bible, ref.mepsDocumentId!, path: WolClient.stripFragment(path));
    }
  }

  // ─── Éléments d'interface ──────────────────────────────────────────────────

  Widget _buildHeader() {
    final info = _info;
    final imageUrl = info?.imageUrl;
    if (imageUrl == null) return const SizedBox.shrink();

    final Size screenSize = MediaQuery.of(context).size;
    final bool isLargeScreen = AppDimensions.isLargeScreen();
    final double contentPadding = AppDimensions.getContentPadding();
    final bool phoneLandscape = !isLargeScreen && screenSize.width > screenSize.height;
    final double largest = math.max(screenSize.width, screenSize.height);
    final double height = phoneLandscape ? (screenSize.height * 0.32).clamp(90.0, 150.0) : (largest * 0.20).clamp(150.0, 400.0);

    return Stack(
      children: [
        ImageMenuRegion(
          source: imageUrl,
          child: GestureDetector(
          onTap: () {
            final m = Multimedia(id: 1, mimeType: 'image/jpeg', filePath: imageUrl, label: _title);
            showPage(FullScreenImagePage(publication: widget.bible, multimedias: [m], multimedia: m));
          },
          child: Image.network(
            imageUrl,
            width: double.infinity,
            height: height,
            alignment: Alignment.topCenter,
            fit: BoxFit.cover,
            // Hauteur réservée pendant le chargement : pas de saut de mise en page
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) => wasSynchronouslyLoaded
                ? child
                : SizedBox(height: height, child: AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 150), child: child)),
            errorBuilder: (context, error, stackTrace) => SizedBox(height: height),
          ),
        ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, AppColors.black.withValues(alpha: 0.6)],
                  stops: const [0.6, 1.0],
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          bottom: contentPadding - (isLargeScreen ? 10 : 5),
          start: contentPadding,
          end: contentPadding,
          child: Text(
            _title,
            style: TextStyle(
              fontSize: isLargeScreen ? 34.0 : 22.0,
              color: AppColors.white,
              shadows: const [Shadow(offset: Offset(0, 1), blurRadius: 3.0, color: AppColors.black)],
            ),
            textAlign: TextAlign.start,
          ),
        ),
      ],
    );
  }

  Widget _buildChapters(double itemSize) {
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
            itemCount: _chapters.length,
            itemBuilder: (context, index) {
              final int chapter = _chapters[index];
              return SizedBox(
                width: itemSize,
                height: itemSize,
                child: Material(
                  color: AppColors.grey757575,
                  child: InkWell(
                    onTap: () => showPageBibleChapter(widget.bible, widget.book, chapter),
                    child: Center(
                      child: Text(
                        formatNumber(chapter, localeCode: widget.bible.mepsLanguage.primaryIetfCode),
                        style: const TextStyle(color: AppColors.white, fontSize: 18),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMepsButton({required String label, required IconData icon, required VoidCallback onPressed, required double height}) {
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
            child: Text(label, style: const TextStyle(fontSize: 18.0, color: AppColors.white), overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _buildLinks(double itemSize) {
    final info = _info;
    if (info == null) return const SizedBox.shrink();

    final intro = info.intro;
    final gallery = info.gallery;

    return Column(
      children: [
        if (intro != null)
          _buildMepsButton(
            label: intro.label,
            icon: JwIcons.information_circle,
            height: itemSize,
            onPressed: () => showPageDocument(widget.bible, -1, path: intro.path),
          ),
        if (gallery != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s8),
            child: _buildMepsButton(
              label: gallery.label,
              icon: JwIcons.image_stack,
              height: itemSize,
              onPressed: () => showPage(OnlineBibleBookMediasPage(bible: widget.bible, book: widget.book, bookName: _title, galleryPath: gallery.path)),
            ),
          ),
      ],
    );
  }

  Widget _buildOverviewView() {
    final html = _overviewHtml;
    if (html == null || html.isEmpty) {
      return (_info?.overview != null) ? getLoadingWidget(Theme.of(context).primaryColor) : Center(child: Text(i18n().message_no_content));
    }
    return _HtmlContentView(
      key: ValueKey(html.hashCode),
      html: html,
      isRtl: widget.bible.mepsLanguage.isRtl,
      onLink: _onContentLink,
      // L'aperçu est un document WOL (/wol/d/.../<MepsDocumentId>) : ses surlignages sont enregistrés sur ce document
      highlightPublication: widget.bible,
      highlightDocumentId: _info?.overview == null ? null : WolClient.parseRef(_info!.overview!.path).mepsDocumentId,
    );
  }

  Widget _buildTopSpace(bool hasImage) {
    if (hasImage) return _buildHeader();
    return SizedBox(height: AppDimensions.getTopPadding() + kToolbarHeight);
  }

  Widget _buildWide(double itemSize, bool hasImage) {
    final double contentPadding = AppDimensions.getContentPadding();
    return Column(
      children: [
        _buildTopSpace(hasImage),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(start: contentPadding, top: contentPadding, bottom: contentPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildChapters(itemSize),
                        const SizedBox(height: AppSpacing.s24),
                        _buildLinks(itemSize),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s24),
              Expanded(child: _buildOverviewView()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNarrow(double itemSize, bool hasImage) {
    final double contentPadding = AppDimensions.getContentPadding();

    if (_isOverview) {
      return Column(
        children: [
          _buildTopSpace(hasImage),
          Expanded(child: _buildOverviewView()),
        ],
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildTopSpace(hasImage)),
        SliverPadding(
          padding: EdgeInsets.all(contentPadding),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildChapters(itemSize),
                const SizedBox(height: AppSpacing.s24),
                _buildLinks(itemSize),
                SizedBox(height: contentPadding),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = widget.bible.mepsLanguage.isRtl;
    final bool wide = _useWideLayout(context);
    final double itemSize = wide ? 52.0 : 60.0;
    final bool hasImage = _info?.imageUrl != null;
    final bool hasOverview = _info?.overview != null;

    return AppPage(
      extendBodyBehindAppBar: true,
      forceColoredAppBarBackground: !hasImage,
      appBar: MainAppBar(
        backgroundColor: hasImage ? Colors.transparent : null,
        iconsColor: hasImage ? AppColors.white : null,
        title: !hasImage ? _title : '',
        subTitle: !hasImage ? widget.bible.shortTitle : null,
        actions: [
          if (!wide && hasOverview)
            IconTextButton(
              text: 'Aperçu',
              icon: Icon(_isOverview ? JwIcons.grid_squares : JwIcons.outline),
              onPressed: (anchorContext) => setState(() => _isOverview = !_isOverview),
            ),
          IconTextButton(
            text: i18n().action_bookmarks,
            icon: const Icon(JwIcons.bookmark),
            onPressed: (anchorContext) => _openBookmarks(),
          ),
          if (_showMediaButton)
            IconTextButton(
              text: i18n().action_download_media,
              icon: const Icon(JwIcons.cloud_arrow_down),
              onPressed: (anchorContext) async {
                if (!await hasInternetConnection(context: context, type: 'download') || !context.mounted) return;
                showDownloadMediasDialog(context, widget.bible, bookNumber: widget.book);
              },
            ),
          IconTextButton(
            text: i18n().action_history,
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (anchorContext) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: _isLoading
            ? getLoadingWidget(Theme.of(context).primaryColor)
            : (wide ? _buildWide(itemSize, hasImage) : _buildNarrow(itemSize, hasImage)),
      ),
    );
  }
}

/// Affiche un HTML WOL dans un WebView (même fichier de contenu que BibleChapterPage).
class _HtmlContentView extends StatefulWidget {
  final String html;
  final bool isRtl;
  final void Function(String url) onLink;
  final Publication? highlightPublication;
  final int? highlightDocumentId;

  const _HtmlContentView({super.key, required this.html, required this.isRtl, required this.onLink, this.highlightPublication, this.highlightDocumentId});

  @override
  State<_HtmlContentView> createState() => _HtmlContentViewState();
}

class _HtmlContentViewState extends State<_HtmlContentView> {
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(true);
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
    leaveOnlineSession();
    WebViewSettingsService.themeChanges.removeListener(_applyTheme);
    _highlight?.dispose();
    _isLoading.dispose();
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
    return Stack(
      children: [
        NoSmoothWheel(child: WebviewWidget(
          webViewEnvironment: webViewEnvironment,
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
              handlerName: 'onClick',
              callback: (args) async => widget.onLink(args[0] as String),
            );
          },
          onNavigationRequest: (controller, uri) async => true,
          onDOMContentLoaded: (controller, url) async {
            final String encodedHtml = jsonEncode(widget.html);
            final double fontSize = WebViewSettingsService().fontSize;
            final String themeClass = WebViewSettingsService().theme;
            final String hexBgColor = '#${Theme.of(context).scaffoldBackgroundColor.toARGB32().toRadixString(16).substring(2)}';

            controller.evaluateJavascript(EveraryThemes.webScript(Theme.of(context).brightness == Brightness.dark));
            controller.evaluateJavascript("""
              var isRtl = ${widget.isRtl};
              document.body.classList.add(isRtl ? 'dir-rtl' : 'dir-ltr');
              document.documentElement.setAttribute('dir', isRtl ? 'rtl' : 'ltr');
              document.body.style.fontSize = '${fontSize}px';
              // Fond de la page (côtés de l'article) = fond de l'article, qui suit le Scaffold
              document.documentElement.style.backgroundColor = '$hexBgColor';
              document.body.style.backgroundColor = '$hexBgColor';

              var container = document.getElementById('content-container');
              if (container) {
                container.style.height = '100vh';
                container.style.overflowX = 'hidden';
                container.style.overflowY = 'auto';
                container.style.boxSizing = 'border-box';
                container.style.direction = isRtl ? 'rtl' : 'ltr';

                container.innerHTML = '<article id="article" class="jwac $themeClass ' + (isRtl ? 'dir-rtl' : 'dir-ltr') + '">' + $encodedHtml + '</article>';

                var article = document.getElementById('article');
                article.style.paddingTop = '20px';
                article.style.paddingBottom = '20px';
                article.style.minHeight = '100vh';
                article.style.backgroundColor = '$hexBgColor';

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

            if (mounted) _isLoading.value = false;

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