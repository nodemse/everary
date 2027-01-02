import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/shared/widgets/app_tab_bar.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/features/jwhub/jwhub_publication.dart';
import 'package:everary/features/jwhub/jwhub_reader.dart';
import 'dart:ui' show ImageFilter;
import 'dart:io';
import 'dart:math';

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/features/widgets/services/home_widget_pin.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/shared/widgets/document_tile.dart';
import 'package:path/path.dart' as p;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/bookmark.dart';
import 'package:everary/features/bible/pages/bible_chapter_page.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/features/bible/pages/online_bible_book_page.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/publication/controllers/publication_menu_controller.dart';
import 'package:everary/features/publication/controllers/words_suggestions_controller.dart';
import 'package:everary/features/publication/models/bible_color_group.dart';
import 'package:everary/features/publication/models/menu_list_item.dart';
import 'package:everary/features/publication/models/tab_items.dart' show TabWithItems;
import 'package:everary/features/publication/pages/publication_search_page.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:collection/collection.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/publication_dialogs.dart';
import 'package:everary/shared/widgets/image_menu_region.dart';
import 'package:everary/shared/widgets/right_click_region.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/text_html_widget.dart';

/// En dessous : abréviations officielles sur des cases carrées, comme JW Library.
const double breakpointMedium = 560.0;
const double breakpointLarge = 700.0;
const double breakpointBig = 1100.0;
const double maxWidth = 200.0;

class PublicationMenuPage extends StatefulWidget {
  final Publication publication;
  final bool showAppBar;
  final bool canPop;

  /// true : publication non téléchargée, lue en ligne (WOL). Même page, même affichage.
  final bool online;

  /// true : menu affiché seul (sans barre d'app), par ex. dans le dialog du sélecteur de document.
  final bool embedded;

  /// Appelé à la place de l'ouverture d'une nouvelle page quand un document est choisi (mode [embedded]).
  final void Function(int mepsDocumentId)? onDocumentSelected;

  const PublicationMenuPage({
    super.key,
    required this.publication,
    this.showAppBar = true,
    this.canPop = true,
    this.online = false,
    this.embedded = false,
    this.onDocumentSelected,
    this.documentIcon,
    this.onlineLoader,
  });

  /// Menu en ligne venant d'ailleurs que WOL (JW Documents) : sans médias.
  final Future<OnlineMenuData> Function()? onlineLoader;


  /// Vignette des documents sans image (logo d'assemblée...). Par défaut : l'icône de document.
  final IconData? documentIcon;

  @override
  PublicationMenuPageState createState() => PublicationMenuPageState();
}

class PublicationMenuPageState extends State<PublicationMenuPage>
    with TickerProviderStateMixin {
  late PublicationMenuController _model;
  bool _isLoading = true;
  TabController? _tabController;
  final ScrollController _mainScrollController = ScrollController();
  // Notifier ciblé : seul l'onglet actif est construit, sans rebuild global de la page
  final ValueNotifier<int> _tabIndexNotifier = ValueNotifier<int>(0);
  // Sert à retrouver la position de la barre d'onglets dans le scroll
  final GlobalKey _tabBarKey = GlobalKey();

  bool _isConnected = false;

  // Publication absente de WOL et de jw.org : on propose de l'importer
  bool _notOnline = false;

  // true tant que la publication est lue en ligne ; passe à false dès qu'elle est téléchargée
  late bool _online = widget.online;
  bool _offlineSessionHeld = false;

  // Vidéos de la publication : le bouton médias n'apparaît que s'il y a de l'audio ou de la vidéo
  List<Video> _pubVideos = [];

  // Vidéos en langue des signes (documents à marqueurs) : elles remplacent l'audio dans le dialogue médias
  List<Video> _signVideos = [];

  // Index des audios (par document et par piste) : évite de parcourir toute la liste
  // pour chaque élément affiché
  List<Audio>? _audioIndexSource;
  int _audioIndexLength = -1;
  Map<Object?, Audio> _audioByDocumentId = const {};
  Set<Object?> _audioTracks = const {};

  @override
  void initState() {
    super.initState();
    _model = PublicationMenuController(widget.publication, online: _online, onlineLoader: widget.onlineLoader);
    if (_online) {
      _offlineSessionHeld = true;
      enterOnlineSession(); // menu en ligne déjà accepté (mode hors ligne)
      widget.publication.isDownloadedNotifier.addListener(_onDownloadedChanged);
    }
    init();
  }

  /// Publication ouverte en ligne puis téléchargée : le menu est reconstruit depuis les données locales.
  Future<void> _onDownloadedChanged() async {
    if (!_online || !widget.publication.isDownloadedNotifier.value || !mounted) {
      return;
    }
    widget.publication.isDownloadedNotifier.removeListener(
      _onDownloadedChanged,
    );

    _tabController?.removeListener(_onTabControllerChanged);
    _tabController?.dispose();
    _tabController = null;

    setState(() {
      _online = false;
      if (_offlineSessionHeld) {
        _offlineSessionHeld = false;
        leaveOnlineSession();
      }
      _isLoading = true;
      _flatItemsCache.clear();
      _model = PublicationMenuController(widget.publication, online: false);
    });
    await init();
  }

  Future<void> _retry() async {
    setState(() {
      _isLoading = true;
      _flatItemsCache.clear();
      _model = PublicationMenuController(widget.publication, online: _online);
    });
    await init();
  }

  Future<void> init() async {
    // Laisse le premier frame (le spinner) se dessiner AVANT de démarrer le travail lourd :
    // sinon le spinner démarre déjà figé
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;

    // Le test de connexion ne bloque plus l'affichage du menu
    _checkConnection();

    _notOnline = false;
    try {
      await _model.init(autoStartBackgroundLoad: false);
    } catch (e) {
      _notOnline = e is WolNotFoundException;
      debugPrint('PublicationMenuPage.init: $e');
    }

    if (!mounted) {
      _model.startBackgroundLoad();
      return;
    }

    _setupTabController();

    setState(() {
      _isLoading = false;
      _flatItemsCache.clear();
    });

    // Tout ce qui n'est pas indispensable au premier affichage démarre après le premier frame
    final publication = widget.publication;
    // Le chargement des chapitres de la Bible (gros volume à décoder) attend que l'affichage
    // du menu soit terminé : il ne vient plus saccader l'animation ni le premier scroll.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      _model.startBackgroundLoad();
      if (_online && mounted) _loadRemainingTabs();
      if (mounted && widget.showAppBar && !widget.embedded && widget.onlineLoader == null) {
        _model.initAudio().then((_) {
          if (mounted) setState(() {});
        });
      }
      // La recherche s'appuie sur la base de la publication : indisponible en ligne
      if (!_online) {
        publication.wordsSuggestionsController ??= WordsSuggestionsController(
          publication,
        );
      }
      if (widget.showAppBar && !widget.embedded && !_online) {
        publication.getPubVideos().then((videos) {
          if (mounted) setState(() => _pubVideos = videos);
        });
        SignLanguageRepository.getSignLanguageVideos(publication)
            .then((videos) {
              if (mounted) setState(() => _signVideos = videos);
            })
            .catchError((_) {});
      }
    });
  }

  /// Bouton médias : seulement s'il y a des audios ou des vidéos, et soit une connexion,
  /// soit au moins un média déjà téléchargé (pour pouvoir le supprimer).
  bool _hasMedias() {
    final audios = widget.publication.audiosNotifier.value;
    if (audios.isEmpty && _pubVideos.isEmpty && _signVideos.isEmpty) {
      return false;
    }
    final bool anyDownloaded =
        audios.any((a) => a.isDownloadedNotifier.value) ||
        _pubVideos.any((v) => v.isDownloadedNotifier.value) ||
        _signVideos.any((v) => v.isDownloadedNotifier.value);
    return _isConnected || anyDownloaded;
  }

  Future<void> _checkConnection() async {
    try {
      final bool connected = await hasInternetConnection();
      if (mounted && connected != _isConnected) {
        setState(() => _isConnected = connected);
      }
    } catch (_) {}
  }

  void _setupTabController() {
    final int tabCount = _model.tabsWithItems.length;
    if (tabCount <= 1) return;

    final int initialIndex = _model.initialTabIndex.clamp(0, tabCount - 1);
    _tabIndexNotifier.value = initialIndex;

    _tabController = TabController(
      length: tabCount,
      vsync: this,
      initialIndex: initialIndex,
    );
    _tabController!.addListener(_onTabControllerChanged);
  }

  // Le contenu change dès que l'index change (pas à la fin de l'animation de la barre)
  void _onTabControllerChanged() {
    final controller = _tabController;
    if (controller == null) return;

    final int index = controller.index;
    if (index == _tabIndexNotifier.value) return;

    _tabIndexNotifier.value = index;
    _scrollToTabContentTop();
    _ensureTabLoaded(index);
  }

  /// Menu en ligne : charge l'onglet [index] s'il n'est pas encore chargé, puis l'affiche.
  Future<void> _ensureTabLoaded(int index) async {
    if (_model.isTabLoaded(index)) return;
    final model = _model;
    final bool loaded = await model.loadTab(index);
    if (!loaded || !mounted || !identical(model, _model)) return;
    setState(() => _flatItemsCache.remove(index));
  }

  /// Menu en ligne : après le premier affichage, les autres onglets se chargent un par un en
  /// arrière-plan (un onglet ouvert entre-temps est chargé tout de suite par [_ensureTabLoaded]).
  Future<void> _loadRemainingTabs() async {
    final model = _model;
    for (int i = 0; i < model.tabsWithItems.length; i++) {
      if (!mounted || !identical(model, _model)) return;
      await _ensureTabLoaded(i);
    }
  }

  // Quand on change d'onglet en étant plus bas que la barre d'onglets,
  // le nouvel onglet démarre en haut de son contenu
  void _scrollToTabContentTop() {
    if (!_mainScrollController.hasClients) return;

    final RenderObject? renderObject = _tabBarKey.currentContext
        ?.findRenderObject();
    if (renderObject == null || !renderObject.attached) return;

    final RenderAbstractViewport? viewport = RenderAbstractViewport.maybeOf(
      renderObject,
    );
    if (viewport == null) return;

    final double barOffset = max(
      0.0,
      viewport.getOffsetToReveal(renderObject, 0.0).offset,
    );
    if (_mainScrollController.offset > barOffset) {
      _mainScrollController.jumpTo(barOffset);
    }
  }

  // Swipe horizontal pour changer d'onglet (remplace le TabBarView)
  void _onHorizontalSwipe(DragEndDetails details, bool isRtl) {
    final controller = _tabController;
    if (controller == null || controller.indexIsChanging) return;

    final double velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 350) return;

    final bool goNext = isRtl ? velocity > 0 : velocity < 0;
    final int target = controller.index + (goNext ? 1 : -1);
    if (target < 0 || target >= controller.length) return;

    controller.animateTo(target);
  }

  @override
  void dispose() {
    if (_offlineSessionHeld) {
      _offlineSessionHeld = false;
      leaveOnlineSession();
    }
    widget.publication.isDownloadedNotifier.removeListener(
      _onDownloadedChanged,
    );
    _tabController?.removeListener(_onTabControllerChanged);
    _tabController?.dispose();
    _mainScrollController.dispose();
    _tabIndexNotifier.dispose();
    super.dispose();
  }

  Future<void> goToTheBooksTab() async {
    final controller = _tabController;
    if (controller == null || _model.tabsWithItems.length <= 1) return;

    controller.animateTo(_model.initialTabIndex);
    if (_mainScrollController.hasClients) {
      _mainScrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> refreshBibleColors() async {
    setState(() {});
  }

  // Cache des flatItems par onglet pour éviter de recalculer à chaque rebuild
  final Map<int, List<ListItem>> _flatItemsCache = {};

  // --- FONCTION UTILITAIRE POUR LA FLUIDITÉ ---
  List<ListItem> _flattenItems(List<ListItem> items) {
    final List<ListItem> flatList = [];
    for (var item in items) {
      if (item.isTitle) {
        flatList.add(item);
        flatList.addAll(item.subItems);
      } else {
        flatList.add(item);
      }
    }
    return flatList;
  }

  List<ListItem> _getFlatItems(int tabIndex, TabWithItems tab) {
    return _flatItemsCache.putIfAbsent(
      tabIndex,
      () => _flattenItems(tab.items),
    );
  }

  void _syncAudioIndex(List<Audio> audios) {
    if (identical(audios, _audioIndexSource) &&
        audios.length == _audioIndexLength) {
      return;
    }

    final byDocumentId = <Object?, Audio>{};
    final tracks = <Object?>{};
    for (final audio in audios) {
      byDocumentId.putIfAbsent(audio.documentId, () => audio);
      tracks.add(audio.track);
    }

    _audioIndexSource = audios;
    _audioIndexLength = audios.length;
    _audioByDocumentId = byDocumentId;
    _audioTracks = tracks;
  }

  Audio? _audioFor(List<Audio> audios, int mepsDocumentId) {
    _syncAudioIndex(audios);
    return _audioByDocumentId[mepsDocumentId];
  }

  Widget _buildMenu() {
    // LOADING
    if (_isLoading) {
      return RepaintBoundary(
        child: getLoadingWidget(Theme.of(context).primaryColor),
      );
    }

    // EMPTY
    if (_model.tabsWithItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Text(
                _notOnline ? i18n().message_publication_import_needed : i18n().message_no_content,
                textAlign: TextAlign.center,
              ),
            ),
            // Aperçu en ligne resté vide (coupure réseau) : on peut relancer sans quitter la page
            if (!widget.publication.isDownloadedNotifier.value) ...[
              const SizedBox(height: AppSpacing.s16),
              if (_notOnline)
                OutlinedButton(
                  onPressed: () => importPublicationFiles(context, onImported: () async {
                    if (mounted) Navigator.of(context).pop();
                  }),
                  child: Text(i18n().action_import_publication),
                )
              else
                OutlinedButton(onPressed: _retry, child: Text(i18n().action_retry)),
            ],
          ],
        ),
      );
    }

    final bool isBible = widget.publication.isBible() || !widget.canPop;
    final bool showHeader = !isBible && !widget.embedded;
    final bool hasMultipleTabs = _tabController != null;
    final bool isRtl = widget.publication.mepsLanguage.isRtl;
    final double screenWidth = MediaQuery.of(context).size.width;
    final double contentpadding = AppDimensions.getContentPadding();

    // UN SEUL scroll pour tout le menu : en-tête, barre d'onglets et contenu de l'onglet actif.
    // - le scroll s'arrête toujours au dernier élément de l'onglet (plus de corps de hauteur fixe,
    //   donc plus de vide sous un onglet court)
    // - les listes restent paresseuses (SliverList), y compris sans onglets
    // - seul l'onglet actif est construit
    Widget buildScrollView(double side) {
      Widget column(Widget sliver) => SliverPadding(padding: EdgeInsets.symmetric(horizontal: side), sliver: sliver);

      return CustomScrollView(
      controller: _mainScrollController,
      slivers: [
        if (showHeader)
          SliverToBoxAdapter(
            child: _buildHeaderContent(screenWidth, contentpadding),
          ),

        // TAB BAR SEULEMENT SI PLUSIEURS TABS
        if (hasMultipleTabs)
          column(SliverToBoxAdapter(
            child: KeyedSubtree(
              key: _tabBarKey,
              child: _buildTabBar(isBible, contentpadding),
            ),
          )),

        // Même respiration sous les onglets que dans la bibliothèque
        if (hasMultipleTabs && !isBible) SliverToBoxAdapter(child: SizedBox(height: contentpadding)),

        // CONTENU DE L'ONGLET ACTIF
        if (hasMultipleTabs)
          column(ValueListenableBuilder<int>(
            valueListenable: _tabIndexNotifier,
            builder: (context, index, _) => KeyedSubtree(
              key: ValueKey<int>(index),
              child: _buildTabSliver(context, index, contentpadding, isBible),
            ),
          ))
        else
          column(_buildTabSliver(context, 0, contentpadding, isBible)),

        // Espace final : le scroll s'arrête juste après le dernier élément
        SliverToBoxAdapter(child: SizedBox(height: contentpadding)),
      ],
      );
    }

    Widget scrollView = LayoutBuilder(
      builder: (context, constraints) => buildScrollView(constraints.maxWidth > kMaxMenuItemWidth ? (constraints.maxWidth - kMaxMenuItemWidth) / 2 : 0),
    );

    // Swipe entre onglets sur mobile (c'était le rôle du TabBarView)
    if (hasMultipleTabs && isMobile()) {
      scrollView = GestureDetector(
        onHorizontalDragEnd: (details) => _onHorizontalSwipe(details, isRtl),
        child: scrollView,
      );
    }

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: scrollView,
    );
  }

  /// Contenu d'un onglet sous forme de sliver (un seul scroll pour toute la page).
  Widget _buildTabSliver(
    BuildContext context,
    int index,
    double contentpadding,
    bool isBible,
  ) {
    // Menu en ligne : onglet pas encore chargé → indicateur (le chargement est déjà lancé).
    if (!_model.isTabLoaded(index)) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
        ),
      );
    }

    final TabWithItems tab = _model.tabsWithItems[index];
    final bool isNumberType = tab.tab['DataType'] == 'number';
    final bool isBibleBooks = tab.items.any((item) => item.isBibleBooks);

    // NUMBER TYPE
    if (isNumberType) {
      return SliverToBoxAdapter(
        child: _buildPaddingContent(
          _buildNumberList(tab.items),
          contentpadding,
        ),
      );
    }

    // BIBLE BOOKS
    if (isBibleBooks) {
      return SliverToBoxAdapter(child: _buildBooksTab(context, tab));
    }

    // STANDARD LIST (paresseuse, avec ou sans onglets)
    final List<ListItem> flatItems = _getFlatItems(index, tab);

    return SliverPadding(
      padding: EdgeInsetsDirectional.fromSTEB(
        contentpadding,
        isBible ? contentpadding : 0,
        contentpadding,
        0,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) {
            final item = flatItems[i];
            if (item.isTitle) {
              return _buildOnlyTitleSection(context, item);
            }
            return _buildNameItem(context, item);
          },
          childCount: flatItems.length,
          addAutomaticKeepAlives: false,
        ),
      ),
    );
  }

  Widget _buildPaddingContent(Widget child, double contentpadding) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: contentpadding),
      child: child,
    );
  }

  /// Couverture carrée en ligne (affichée dans les listes, donc souvent déjà en cache)
  String? get _squareCoverUrl {
    final pub = widget.publication;
    for (final url in [pub.networkImageSqr, pub.imageSqr]) {
      if (url != null && url.startsWith('http')) return url;
    }
    return null;
  }

  Widget _buildHeaderContent(double screenWidth, double contentpadding) {
    bool isLargeScreen = AppDimensions.isLargeScreen();

    final imageLsr = widget.publication.imageLsr;
    final imagePnr = widget.publication.imagePnr;

    final path = widget.publication.path;
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // Une publication non téléchargée utilise les couvertures du catalogue.
    if (!widget.publication.isDownloadedNotifier.value) {
      final String? pnrUrl =
          widget.publication.networkImagePnr ??
          (imagePnr?.startsWith('http') == true ? imagePnr : null);
      final String? lsrUrl =
          widget.publication.networkImageLsr ??
          (imageLsr?.startsWith('http') == true ? imageLsr : null);
      final String? netImage = isLargeScreen
          ? (pnrUrl ?? lsrUrl)
          : (lsrUrl ?? pnrUrl);
      final bool isPnrImage = netImage != null && netImage == pnrUrl;
      return _buildHeaderColumn(
        contentpadding,
        isDarkMode,
        imageAspectRatio: isPnrImage ? 1800 / 600 : 1200 / 600,
        onlineImage: netImage,
      );
    }

    final String? pnrImage = imagePnr ?? widget.publication.networkImagePnr;
    final String? lsrImage = imageLsr ?? widget.publication.networkImageLsr;
    final String? selectedImage = isLargeScreen
        ? (pnrImage ?? lsrImage)
        : (lsrImage ?? pnrImage);
    final bool isPnrImage = selectedImage != null && selectedImage == pnrImage;
    final double imageAspectRatio = isPnrImage ? 1800 / 600 : 1200 / 600;
    if (selectedImage != null && selectedImage.startsWith('http')) {
      return _buildHeaderColumn(
        contentpadding,
        isDarkMode,
        imageAspectRatio: imageAspectRatio,
        onlineImage: selectedImage,
      );
    }

    final bool hasImage =
        selectedImage != null && selectedImage.isNotEmpty && path != null;
    final imageName = selectedImage?.split(RegExp(r'[/\\]')).last;
    final String imagePath = hasImage ? p.join(path, imageName) : '';

    return _buildHeaderColumn(
      contentpadding,
      isDarkMode,
      imageAspectRatio: imageAspectRatio,
      hasImage: hasImage,
      imageName: imageName,
      imagePath: imagePath,
    );
  }

  /// Place [child] dans la colonne centrée de la page, aligné à gauche.
  Widget _inColumn(EdgeInsets padding, Widget child) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: kMaxMenuItemWidth),
      child: SizedBox(width: double.infinity, child: Padding(padding: padding, child: child)),
    ),
  );

  /// Bannière comme JW Library : toute la largeur, au format de l'image, sans dépasser 420 px de haut.
  Widget _banner(double aspectRatio, Widget child) => LayoutBuilder(
    builder: (context, constraints) => SizedBox(
      width: constraints.maxWidth,
      height: (constraints.maxWidth / aspectRatio).clamp(0, 420).toDouble(),
      child: child,
    ),
  );

  Widget _buildHeaderColumn(
    double contentpadding,
    bool isDarkMode, {
    required double imageAspectRatio,
    bool hasImage = false,
    String? imageName,
    String imagePath = '',
    String? onlineImage,
  }) {
    return Column(
      children: [
        if (onlineImage != null && onlineImage.startsWith('http'))
          ImageMenuRegion(
            source: onlineImage,
            // Texte alternatif de jw.org (lecteurs d'écran / info-bulle)
            child: Semantics(
              image: true,
              label: _model.headerImageAlt.isEmpty ? null : _model.headerImageAlt,
              child: GestureDetector(
            onTap: () => _openHeaderImage(onlineImage),
            child: _banner(
              imageAspectRatio,
              Stack(
                fit: StackFit.expand,
                children: [
                  // En attendant la grande image : la couverture carrée (déjà en cache depuis la liste), floutée
                  if (_squareCoverUrl != null)
                    ClipRect(
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: ImageCachedWidget(
                          imageUrl: _squareCoverUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          animation: false,
                        ),
                      ),
                    ),
                  // La grande image recouvre l'aperçu dès qu'elle est prête (rien de gris entre-temps)
                  ImageCachedWidget(
                    imageUrl: onlineImage,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    animation: _squareCoverUrl == null,
                  ),
                ],
              ),
            ),
          ),
            ),
          ),
        if (hasImage)
          RightClickRegion(
            // Desktop : clic droit = menu tout de suite (sans attendre l'appui long)
            onRightClick: (pos) =>
                showFloatingMenuAtPosition(context, imagePath, pos.dx, pos.dy),
            child: GestureDetector(
            onTap: () => _openHeaderImage(imageName!),
            onLongPressStart: (details) {
              // Les coordonnées du pointeur sont ici dans details.globalPosition
              final double clientX = details.globalPosition.dx;
              final double clientY = details.globalPosition.dy;

              // Nous appelons la fonction avec les coordonnées calculées
              // Faire vibrer le téléphone
              HapticFeedback.mediumImpact();

              showFloatingMenuAtPosition(context, imagePath, clientX, clientY);
            },
            child: _banner(
              imageAspectRatio,
              Image.file(
                File(imagePath),
                fit: BoxFit.cover,
                width: double.infinity,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded) return child;
                  return AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 50),
                    curve: Curves.easeOut,
                    child: child,
                  );
                },
              ),
            ),
          ),
          ),
        const SizedBox(height: AppSpacing.s15),
        _inColumn(
          EdgeInsets.symmetric(horizontal: contentpadding),
          Text(
            widget.publication.getCoverTitle(),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              height: 1.2,
              color: isDarkMode ? AppColors.white : AppColors.black,
            ),
            textAlign: TextAlign.start,
          ),
        ),
        if (widget.publication.description.isNotEmpty &&
            EverarySettings().showPublicationDescription)
          _inColumn(
            // Au-dessus, le même écart qu'entre le titre et la description ; dessous, c'est le bas de page
            EdgeInsets.fromLTRB(contentpadding, contentpadding, contentpadding, 0),
            TextHtmlWidget(
              text: widget.publication.description,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.white
                    : AppColors.black,
              ),
              textAlign: TextAlign.start,
              isSearch: false,
            ),
          ),
        // Les onglets ont déjà leur propre marge haute : on complète seulement
        SizedBox(height: _tabController != null ? AppSpacing.s8 : AppSpacing.s20),
      ],
    );
  }

  void _openHeaderImage(String path) {
    // Texte alternatif jw.org (articleTopRelatedImage) = libellé affiché en plein écran
    final multimedia = Multimedia(filePath: path, label: _model.headerImageAlt);
    showPage(
      FullScreenImagePage(
        publication: widget.publication,
        multimedias: [multimedia],
        multimedia: multimedia,
      ),
    );
  }

  Widget _buildOnlyTitleSection(BuildContext context, ListItem item) {
    return Center(
      child: Padding(
        padding: EdgeInsets.only(top: item.title.isEmpty ? 10 : 20),
        child: item.title.isNotEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.white
                          : AppColors.black,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  const Divider(
                    color: AppColors.greyC0C0C0,
                    height: 1,
                    thickness: 1,
                  ),
                  const SizedBox(height: AppSpacing.s10),
                ],
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  bool get _jwDocs => widget.publication is JwDocsPublication;

  Widget _buildNameItem(BuildContext context, ListItem item) {
    final String? path = widget.publication.path;
    final bool hasImage =
        item.showImage &&
        item.imageFilePath.isNotEmpty &&
        (path != null || _online);

    return DocumentTile(
      // JW Documents : favoris, marque-pages et partage sont ceux de l'article
      publication: _jwDocs ? jwDocsArticles(widget.publication.mepsLanguage) : widget.publication,
      mepsDocumentId: item.mepsDocumentId,
      title: item.displayTitle,
      subtitle: item.subTitle,
      description: item.description,
      imagePath: hasImage
          ? (_online ? item.imageFilePath : p.join(path!, item.imageFilePath))
          : null,
      showImage: item.showImage,
      fallbackIcon: widget.documentIcon,
      audioResolver: (audios) => _audioFor(audios, item.mepsDocumentId),
      onTap: widget.onDocumentSelected == null ? null : () => widget.onDocumentSelected!(item.mepsDocumentId),
      qrTitle: item.title,
      onPresentationChanged: () {
        if (mounted) setState(() {});
      },
    );
  }

  Widget _buildNumberList(List<ListItem> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double itemSpacing = AppDimensions.buttonItemSpacing();
        final isLargeScreen = AppDimensions.isLargeScreen();
        final double itemSize = isLargeScreen ? 56.0 : 60.0;

        // Calcul du nombre de colonnes max possible
        int crossAxisCount =
            ((constraints.maxWidth + itemSpacing) / (itemSize + itemSpacing))
                .floor();

        if (crossAxisCount < 1) crossAxisCount = 1;

        // Calcul de la largeur totale réelle de la grille (items + espacements)
        final double gridWidth =
            (crossAxisCount * itemSize) + ((crossAxisCount - 1) * itemSpacing);

        return Container(
          width: constraints.maxWidth,
          // Grille collée au début de la ligne (gauche en LTR, droite en RTL)
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: SizedBox(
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
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return SizedBox(
                  width: itemSize,
                  height: itemSize,
                  child: Material(
                    color: jwAccentFill(context),
                    child: InkWell(
                      onTap: () => widget.onDocumentSelected != null
                          ? widget.onDocumentSelected!(item.mepsDocumentId)
                          : showPageDocument(
                              widget.publication,
                              item.mepsDocumentId,
                            ),
                      child: Center(
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),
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

  Widget _buildTabBar(bool isBible, double contentpadding) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bar = AppTabBar(
      controller: _tabController,
      startPadding: contentpadding,
      labels: [for (final t in _model.tabsWithItems) (t.tab['Title'] ?? 'Tab') as String],
    );
    // En Bible, la barre reste en haut : elle porte le fond de page
    return isBible
        ? ColoredBox(color: Theme.of(context).scaffoldBackgroundColor, child: bar)
        : bar;
  }

  /// 'adaptive' (selon la largeur), 'full' ou 'short', comme JW Library.
  String get _bookNames => AppSharedPreferences().sharedPreferences.getString('bible_book_names') ?? 'adaptive';

  Future<void> _setBookNames(String mode) async {
    await AppSharedPreferences().sharedPreferences.setString('bible_book_names', mode);
    if (mounted) setState(() {});
  }

  String _getBookDisplayTitle(ListItem item, double screenWidth) {
    if (_bookNames == 'full' && item.largeTitle.isNotEmpty) return item.largeTitle;
    if (_bookNames == 'short') return item.title.isNotEmpty ? item.title : item.displayTitle;
    if (screenWidth >= breakpointLarge && item.largeTitle.isNotEmpty) {
      return item.largeTitle;
    }
    if (screenWidth >= breakpointMedium && item.mediumTitle.isNotEmpty) {
      return item.mediumTitle;
    }
    return item.title.isNotEmpty ? item.title : item.displayTitle;
  }

  Widget _buildBookItem(
    BuildContext context,
    ListItem item,
    double screenWidth,
  ) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final int bibleBookId = item.bibleBookNumber ?? 0;
    final int groupId = item.groupId ?? 0;
    final String displayTitle = screenWidth < breakpointMedium
        ? BibleCluesInfo().bibleBookNames.firstWhereOrNull((b) => b.bookNumber == bibleBookId)?.officialBookAbbreviation ?? _getBookDisplayTitle(item, screenWidth)
        : _getBookDisplayTitle(item, screenWidth);

    // Livre présent dans cette Bible ? (déterminé par le lien avec MEPS dans le modèle)
    final bool isBookExist = item.isBookExist;

    final bool isNarrow = screenWidth < breakpointMedium;
    final double fontSize = isNarrow ? 16 : 14;

    // Livre absent : fond et texte grisés, aucune icône, aucun clic (quelle que soit la largeur)
    if (!isBookExist) {
      final Color colorBackgroundBookNoExist = isDark
          ? AppColors.grey333333
          : AppColors.greyD8D8D8;
      final Color colorTextBookNoExist = isDark
          ? AppColors.grey5B5B5B
          : AppColors.greyC0C0C0;

      return Container(
        decoration: BoxDecoration(color: colorBackgroundBookNoExist),
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.only(start: 10.0, end: 10.0),
        child: Text(
          displayTitle,
          style: TextStyle(color: colorTextBookNoExist, fontSize: fontSize),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    void openBook() => _online
        ? showPage(
            OnlineBibleBookPage(
              bible: widget.publication,
              book: bibleBookId,
              bookName: item.largeTitle,
            ),
          )
        : showPage(
            BibleChapterPage(
              bible: widget.publication,
              book: bibleBookId,
              bookName: item.largeTitle,
            ),
          );

    if (isNarrow) {
      return GestureDetector(
        onTap: openBook,
        child: Container(
          decoration: BoxDecoration(
            color: BibleColorGroup.getGroupColorAt(groupId),
          ),
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10),
          child: Text(
            displayTitle,
            style: TextStyle(color: AppColors.white, fontSize: fontSize),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    _syncAudioIndex(widget.publication.audiosNotifier.value);
    final bool hasAudio = _audioTracks.contains(bibleBookId);
    final bool hasCommentary = item.hasCommentary ?? false;

    final double iconSize = screenWidth >= breakpointLarge ? 15 : 13;
    // Espace réservé à la FIN du titre (côté des icônes) : droite en LTR, gauche en RTL
    final double titleEndPadding =
        10.0 +
        (hasAudio ? iconSize + 4.0 : 0.0) +
        (hasCommentary ? iconSize + 4.0 : 0.0);
    final double commentaryEndPosition = hasAudio ? 4.0 + iconSize + 4.0 : 4.0;

    return GestureDetector(
      onTap: openBook,
      child: Container(
        decoration: BoxDecoration(
          color: BibleColorGroup.getGroupColorAt(groupId),
        ),
        child: Stack(
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: AppSpacing.s10,
                  end: titleEndPadding,
                ),
                child: Text(
                  displayTitle,
                  style: TextStyle(color: AppColors.white, fontSize: fontSize, height: 1.2),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (hasAudio)
              PositionedDirectional(
                end: 4.0,
                top: 4,
                child: Icon(
                  JwIcons.headphones__simple,
                  size: iconSize,
                  color: AppColors.white,
                ),
              ),
            if (hasCommentary)
              PositionedDirectional(
                end: commentaryEndPosition,
                top: 4,
                child: Icon(
                  JwIcons.gem__simple,
                  size: iconSize,
                  color: AppColors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBooksTab(BuildContext context, TabWithItems tabWithItems) {
    final List<ListItem> topLevelItems = tabWithItems.items;
    return LayoutBuilder(
      builder: (context, constraints) {
        final double screenWidth = constraints.maxWidth;
        final double contentpadding = AppDimensions.getContentPadding();
        final double bibleBookSpacing = AppDimensions.buttonItemSpacing();
        final double maxListWidth = min(
          maxWidth.toDouble(),
          (screenWidth / 2 / 3.75),
        );
        int crossAxisCount;
        double mainAxisExtent;

        if (screenWidth < breakpointMedium) {
          mainAxisExtent = 56.0;
          crossAxisCount = ((screenWidth - 56 + bibleBookSpacing) / (mainAxisExtent + bibleBookSpacing)).floor();
          // Cases carrées qui remplissent toute la largeur
          mainAxisExtent = (screenWidth - contentpadding * 2 - bibleBookSpacing * (crossAxisCount - 1)) / crossAxisCount;
        } else if (screenWidth < breakpointLarge) {
          crossAxisCount = (screenWidth / 100.0).floor();
          mainAxisExtent = 50.0;
        } else if (screenWidth <= kMaxMenuItemWidth) {
          // Colonne centrée du bureau : 5 tuiles par ligne, comme JW Library
          crossAxisCount = (screenWidth / 150.0).floor();
          mainAxisExtent = 56.0;
        } else {
          crossAxisCount = (screenWidth / 170.0).floor();
          mainAxisExtent = 50.0;
          crossAxisCount = crossAxisCount < 2 ? 2 : crossAxisCount;
        }
        crossAxisCount = crossAxisCount < 1 ? 1 : crossAxisCount;

        final List<Widget> listContents = topLevelItems.map((item) {
          if (item.isTitle) {
            return Padding(
              // start = côté de la barre latérale (gauche en LTR, droite en RTL)
              padding: EdgeInsetsDirectional.only(
                top: contentpadding,
                start: contentpadding,
                end: screenWidth >= breakpointBig ? 0 : contentpadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.white
                          : AppColors.black,
                      fontSize: 20.0,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s10),
                  if (item.isBibleBooks)
                    if (screenWidth < breakpointMedium)
                      SizedBox(
                        width:
                            (crossAxisCount * mainAxisExtent) +
                            ((crossAxisCount - 1) * bibleBookSpacing),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: bibleBookSpacing,
                                mainAxisSpacing: bibleBookSpacing,
                                mainAxisExtent: mainAxisExtent,
                              ),
                          itemCount: item.subItems.length,
                          itemBuilder: (context, index) => _buildBookItem(
                            context,
                            item.subItems[index],
                            screenWidth,
                          ),
                        ),
                      )
                    else if (screenWidth < breakpointBig)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: bibleBookSpacing,
                          mainAxisSpacing: bibleBookSpacing,
                          mainAxisExtent: mainAxisExtent,
                        ),
                        itemCount: item.subItems.length,
                        itemBuilder: (context, index) => _buildBookItem(
                          context,
                          item.subItems[index],
                          screenWidth,
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: tabWithItems.items.indexOf(item) == 0
                              ? ((maxListWidth * 4) + bibleBookSpacing * 3)
                              : ((maxListWidth * 3) + bibleBookSpacing * 2),
                        ),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount:
                                    tabWithItems.items.indexOf(item) == 0
                                    ? 4
                                    : 3,
                                crossAxisSpacing: bibleBookSpacing,
                                mainAxisSpacing: bibleBookSpacing,
                                mainAxisExtent: mainAxisExtent,
                              ),
                          itemCount: item.subItems.length,
                          itemBuilder: (context, index) => _buildBookItem(
                            context,
                            item.subItems[index],
                            screenWidth,
                          ),
                        ),
                      ),
                ],
              ),
            );
          }
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: contentpadding),
            child: _buildNameItem(context, item),
          );
        }).toList();

        if (screenWidth >= breakpointBig) {
          final int half = (listContents.length / 2).ceil();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: listContents.sublist(0, half),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: listContents.sublist(half),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: listContents,
        );
      },
    );
  }

  Widget _buildCircuitMenu() {
    // Récupération de la couleur de texte en fonction du thème
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.white : AppColors.black;

    final bool isRtl = widget.publication.mepsLanguage.isRtl;
    final TextDirection textDirection = isRtl
        ? TextDirection.rtl
        : TextDirection.ltr;

    return Directionality(
      textDirection: textDirection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Liste des éléments dans une colonne
          _isLoading
              ? getLoadingWidget(Theme.of(context).primaryColor)
              : _model.tabsWithItems.isEmpty
              ? const SizedBox.shrink()
              : Column(
                  children: _model.tabsWithItems.first.items.map<Widget>((
                    item,
                  ) {
                    if (item.isTitle) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s8,
                              vertical: AppSpacing.s20,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 19.0,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: AppSpacing.s2),
                                Divider(color: AppColors.greyC0C0C0, height: 1),
                                SizedBox(height: AppSpacing.s10),
                              ],
                            ),
                          ),
                          ...item.subItems.map<Widget>((subItem) {
                            return _buildNameItem(context, subItem);
                          }),
                        ],
                      );
                    } else {
                      return _buildNameItem(context, item);
                    }
                  }).toList(),
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildMenu();
    return !widget.showAppBar
        ? _buildCircuitMenu()
        : AppPage(
            appBar: AppSearchBar(
              enableSearch: !_online,
              closeOnSearch: true,
              searchInMenu: true,
              title: widget.publication.getShortTitle(),
              subTitle:
                  "${widget.publication.mepsLanguage.vernacularName} · ${widget.publication.displaySymbol}",
              onSearchTextChanged: (text) => widget
                  .publication
                  .wordsSuggestionsController
                  ?.fetchSuggestions(text),
              onSubmit: (text) {
                showPage(
                  PublicationSearchPage(
                    query: text,
                    publication: widget.publication,
                  ),
                );
              },
              onReset: () => widget.publication.wordsSuggestionsController
                  ?.fetchSuggestions(''),
              onSuggestionTap: (item) async {
                // item.item est de type SuggestionItem (avec .caption pour le texte du mot)
                final String query = item.item!.query;
                showPage(
                  PublicationSearchPage(
                    query: query,
                    publication: widget.publication,
                  ),
                );
              },
              suggestionsNotifier:
                  widget
                      .publication
                      .wordsSuggestionsController
                      ?.suggestionsNotifier ??
                  ValueNotifier([]),
              additionalActions: [
                IconTextButton(
                  alsoInMenu: true,
                  menuOrder: 5,
                  dividerBefore: true,
                  text: i18n().action_bookmarks,
                  icon: const Icon(JwIcons.bookmark),
                  onPressed: (anchorContext) async {
                    // JW Documents : les marque-pages sont ceux des articles
                    final Publication marked = _jwDocs ? jwDocsArticles(widget.publication.mepsLanguage) : widget.publication;
                    Bookmark? bookmark = await showBookmarkDialog(
                      context,
                      marked,
                    );
                    if (_jwDocs) {
                      final id = bookmark?.location.mepsDocumentId;
                      if (id != null) await reopenJwArticle(id, languageSymbol: marked.mepsLanguage.symbol);
                      return;
                    }
                    if (bookmark != null) {
                      // Utilisation de ?? 0 pour éviter le '!'
                      if (bookmark.location.bookNumber != null &&
                          bookmark.location.chapterNumber != null) {
                        showPageBibleChapter(
                          widget.publication,
                          bookmark.location.bookNumber ?? 0,
                          bookmark.location.chapterNumber ?? 0,
                          firstVerse: bookmark.blockIdentifier,
                          lastVerse: bookmark.blockIdentifier,
                        );
                      } else if (bookmark.location.mepsDocumentId != null) {
                        showPageDocument(
                          widget.publication,
                          bookmark.location.mepsDocumentId ?? 0,
                          startParagraphId: bookmark.blockIdentifier,
                          endParagraphId: bookmark.blockIdentifier,
                        );
                      }
                    }
                  },
                ),
                IconTextButton(
                  alsoInMenu: true,
                  menuOrder: 0,
                  text: i18n().action_languages,
                  icon: const Icon(JwIcons.language),
                  onPressed: (anchorContext) async {
                    if (!widget.canPop) {
                      showLanguagePubDialog(context, null).then((
                        languageBible,
                      ) async {
                        if (languageBible != null) {
                          String bibleKey = languageBible.getKey();
                          EverarySettings().lookupBible.value = bibleKey;
                          AppSharedPreferences().setLookUpBible(bibleKey);
                        }
                      });
                    } else {
                      await widget.publication.showLanguages(context);
                    }
                  },
                ),
                if (_jwDocs)
                  IconTextButton(
                    text: i18n().action_download,
                    icon: const Icon(JwIcons.cloud_arrow_down),
                    onPressed: (anchorContext) => widget.publication.download(context),
                  ),
                if (!widget.canPop && widget.publication.isBible())
                  IconTextButton(
                    inMenu: true,
                    menuOrder: 1,
                    text: 'Traductions de la Bible',
                    icon: const Icon(JwIcons.bible),
                    onPressed: (anchorContext) async {
                      final bible = await showLanguagePubDialog(context, null);
                      if (bible == null) return;
                      EverarySettings().lookupBible.value = bible.getKey();
                      AppSharedPreferences().setLookUpBible(bible.getKey());
                    },
                  ),
                if (widget.publication.isBible())
                  for (final (String mode, String label) in const [
                    ('adaptive', 'Noms des livres : adaptatifs'),
                    ('full', 'Noms des livres : complets'),
                    ('short', 'Noms des livres : abrégés'),
                  ])
                    IconTextButton(
                      inMenu: true,
                      menuOrder: 2,
                      dividerBefore: mode == 'adaptive',
                      text: label,
                      icon: Icon(_bookNames == mode ? JwIcons.check : null),
                      onPressed: (anchorContext) => _setBookNames(mode),
                    ),
                IconTextButton(
                  inMenu: true,
                  text: widget.publication.isFavoriteNotifier.value ? i18n().action_favorites_remove : i18n().action_favorites_add,
                  icon: Icon(widget.publication.isFavoriteNotifier.value ? JwIcons.star_crossed : JwIcons.star),
                  onPressed: (anchorContext) async {
                    final favorite = widget.publication.isFavoriteNotifier;
                    if (favorite.value) {
                      await UserdataDatabase().removeAFavorite(widget.publication);
                    } else {
                      await UserdataDatabase().addInFavorite(widget.publication);
                    }
                    favorite.value = !favorite.value;
                    if (mounted) setState(() {});
                  },
                ),
                if (widget.publication.hasUpdateNotifier.value)
                  IconTextButton(
                    inMenu: true,
                    text: 'Mettre à jour',
                    icon: const Icon(JwIcons.arrows_circular),
                    onPressed: (anchorContext) => widget.publication.update(context),
                  ),
                if (widget.publication.isDownloadedNotifier.value && !_jwDocs)
                  IconTextButton(
                    inMenu: true,
                    text: 'Supprimer le téléchargement',
                    icon: const Icon(JwIcons.trash),
                    onPressed: (anchorContext) async {
                      final navigator = Navigator.of(context);
                      await widget.publication.remove();
                      if (widget.canPop) navigator.maybePop();
                    },
                  ),
                if (_hasMedias())
                  IconTextButton(
                    inMenu: true,
                    text: 'Gérer les téléchargements',
                    icon: const Icon(JwIcons.cloud_arrow_down),
                    onPressed: (anchorContext) {
                      showDownloadMediasDialog(context, widget.publication);
                    },
                  ),
                IconTextButton(
                  inMenu: true,
                  text: i18n().action_share,
                  icon: const Icon(JwIcons.share),
                  onPressed: (anchorContext) =>
                      showPublicationShareDialog(context, widget.publication),
                ),
                if (IconTextButton.canOpenWindow) IconTextButton.newWindow(link: widget.publication.shareLink(hide: true)),
                IconTextButton(
                  inMenu: true,
                  dividerBefore: true,
                  text: 'Consultés récemment',
                  icon: const Icon(JwIcons.arrow_circular_left_clock),
                  onPressed: (anchorContext) {
                    HistoryDatabase().showHistoryDialog(context);
                  },
                ),
                if (HomeWidgetService().canPin)
                  IconTextButton(
                    inMenu: true,
                    text: i18n().widget_add_to_home,
                    icon: const Icon(JwIcons.article),
                    onPressed: (anchorContext) => HomeWidgetPin.pinPublication(context, widget.publication),
                  ),
              ],
            ),
            body: _buildMenu(),
          );
  }
}
