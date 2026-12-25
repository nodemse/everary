import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/library/controllers/download_page_controller.dart';
import 'package:everary/features/library/controllers/pending_updates_page_controller.dart';
import 'package:everary/features/library/pages/audios/audios_categories_widget.dart';
import 'package:everary/features/library/pages/downloads/download_items_widget.dart';
import 'package:everary/features/library/pages/pending_updates/pending_updates_widget.dart';
import 'package:everary/features/library/pages/publications/publications_categories_widget.dart';
import 'package:everary/features/library/pages/search_library_page.dart';
import 'package:everary/features/library/pages/videos/videos_categories_widget.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/keyed_lazy_indexed_stack.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  LibraryPageState createState() => LibraryPageState();
}

/// Identifiant stable d'un onglet : permet de retrouver l'onglet courant et de
/// conserver l'état de chaque vue quand des onglets apparaissent / disparaissent.
enum _LibraryTab { publications, videos, audios, downloads, pendingUpdates }

class LibraryPageState extends State<LibraryPage> with TickerProviderStateMixin {
  TabController? _tabController;
  late final DownloadPageController _downloadController;
  late final PendingUpdatesPageController _pendingUpdatesController;

  List<_LibraryTab> _tabs = const [];

  /// Vues mises en cache par onglet : les instances restent identiques entre
  /// deux builds, donc Flutter ne reconstruit PAS leur contenu quand on change d'onglet.
  final Map<_LibraryTab, Widget> _viewCache = {};
  int _lastIndex = 0;

  @override
  void initState() {
    super.initState();
    _downloadController = DownloadPageController();
    _pendingUpdatesController = PendingUpdatesPageController();

    _tabs = _computeTabs();
    _tabController = _createTabController(_tabs.length);

    final data = AppDataService();
    PageLayout.library.changes.addListener(_onModelChange);
    data.publicationsCategories.addListener(_onModelChange);
    data.videoCategories.addListener(_onModelChange);
    data.audioCategories.addListener(_onModelChange);
    data.mediaCategoriesLoaded.addListener(_onModelChange);

    // Les catégories vidéo/audio ne sont chargées que maintenant, au moment où
    // on en a besoin : les tabs s'affichent avec un getLoadingWidget() en attendant.
    WidgetsBinding.instance.addPostFrameCallback((_) => data.ensureMediaCategoriesLoaded());
  }

  void refreshDownloadTab() => _downloadController.refreshData();

  void refreshPendingUpdateTab() => _pendingUpdatesController.refreshData();

  /// Onglets affichés. Vidéos / audios : visibles tant que le chargement n'est
  /// pas terminé (spinner), puis retirés s'il n'y a rien à afficher.
  List<_LibraryTab> _computeTabs() {
    final data = AppDataService();
    final bool mediaLoaded = data.mediaCategoriesLoaded.value;

    final available = [
      if (data.publicationsCategories.value.isNotEmpty) _LibraryTab.publications,
      if (!mediaLoaded || data.videoCategories.value != null) _LibraryTab.videos,
      if (!mediaLoaded || data.audioCategories.value != null) _LibraryTab.audios,
      _LibraryTab.downloads,
      _LibraryTab.pendingUpdates,
    ];
    // Ordre et visibilité choisis par l'utilisateur (au moins un onglet reste affiché)
    final layout = PageLayout.library.load();
    final chosen = [
      for (final id in layout.order)
        if (!layout.hidden.contains(id))
          for (final tab in available)
            if (tab.name == id) tab,
    ];
    return chosen.isEmpty ? available : chosen;
  }

  TabController _createTabController(int length, {int initialIndex = 0}) {
    final controller = TabController(
      length: length,
      vsync: this,
      initialIndex: initialIndex.clamp(0, length - 1),
    );
    _lastIndex = controller.index;

    controller.addListener(() {
      if (controller.indexIsChanging) return;
      if (controller.index != _lastIndex) {
        _lastIndex = controller.index;
        // Ne reconstruit que l'AppBar / TabBar : les vues sont en cache.
        if (mounted) setState(() {});
      }
    });
    return controller;
  }

  void goToThePubsTab() {
    final index = _tabs.indexOf(_LibraryTab.publications);
    if (_tabController != null && index != -1) {
      _tabController!.animateTo(index);
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    final data = AppDataService();
    PageLayout.library.changes.removeListener(_onModelChange);
    data.publicationsCategories.removeListener(_onModelChange);
    data.videoCategories.removeListener(_onModelChange);
    data.audioCategories.removeListener(_onModelChange);
    data.mediaCategoriesLoaded.removeListener(_onModelChange);
    super.dispose();
  }

  void _onModelChange() {
    if (!mounted || _tabController == null) return;

    final newTabs = _computeTabs();
    if (listEquals(newTabs, _tabs)) return; // rien à reconstruire

    // On garde l'onglet courant (par identité, pas par position) si il existe encore.
    final oldController = _tabController!;
    final currentTab = _tabs[oldController.index.clamp(0, _tabs.length - 1)];
    final newIndex = newTabs.contains(currentTab) ? newTabs.indexOf(currentTab) : 0;

    _tabs = newTabs;
    _tabController = _createTabController(newTabs.length, initialIndex: newIndex);
    setState(() {});

    // L'ancien controller est libéré après le rebuild (le TabBar l'écoute encore pendant ce build).
    WidgetsBinding.instance.addPostFrameCallback((_) => oldController.dispose());
  }

  Widget _buildView(_LibraryTab tab) {
    return _viewCache.putIfAbsent(tab, () {
      final Widget view = switch (tab) {
        _LibraryTab.publications => const PublicationsCategoriesWidget(),
        _LibraryTab.videos => _MediaCategoryTab(
            notifier: AppDataService().videoCategories,
            builder: (category) => VideosCategoriesWidget(categories: category),
          ),
        _LibraryTab.audios => _MediaCategoryTab(
            notifier: AppDataService().audioCategories,
            builder: (category) => AudiosCategoriesWidget(categories: category),
          ),
        _LibraryTab.downloads => DownloadItemsWidget(model: _downloadController),
        _LibraryTab.pendingUpdates => PendingUpdatesWidget(model: _pendingUpdatesController),
      };
      return KeyedSubtree(key: ValueKey(tab), child: view);
    });
  }

  String _tabLabel(_LibraryTab tab) {
    return switch (tab) {
      _LibraryTab.publications => i18n().navigation_publications.toUpperCase(),
      _LibraryTab.videos => i18n().pub_type_videos_uppercase,
      _LibraryTab.audios => i18n().pub_type_audio_programs_uppercase,
      _LibraryTab.downloads => i18n().label_downloaded_uppercase,
      _LibraryTab.pendingUpdates => i18n().label_pending_updates_uppercase,
    };
  }

  void _onLanguagePressed(BuildContext context) async {
    final language = await showLanguageDialog(context);
    if (language != null) {
      await AppSharedPreferences().setLibraryLanguage(language);
      AppDataService().changeLibraryLanguageAndRefresh();
    }
  }

  void _showSortMenu(BuildContext context) {
    final List<PopupMenuEntry> menuItems = [
      AppPopupMenuItem(value: 'title_asc', child: menuRow(JwIcons.text_capital_a, Text(i18n().label_sort_title_asc))),
      AppPopupMenuItem(value: 'title_desc', child: menuRow(JwIcons.text_capital_a, Text(i18n().label_sort_title_desc))),
      const PopupMenuDivider(),
      AppPopupMenuItem(value: 'year_desc', child: menuRow(JwIcons.calendar, Text(i18n().label_sort_year_desc))),
      AppPopupMenuItem(value: 'year_asc', child: menuRow(JwIcons.calendar, Text(i18n().label_sort_year_asc))),
      const PopupMenuDivider(),
      AppPopupMenuItem(value: 'symbol_asc', child: menuRow(JwIcons.tag, Text(i18n().label_sort_symbol_asc))),
      AppPopupMenuItem(value: 'symbol_desc', child: menuRow(JwIcons.tag, Text(i18n().label_sort_symbol_desc))),
      const PopupMenuDivider(),
      AppPopupMenuItem(value: 'frequently_used', child: menuRow(JwIcons.star, Text(i18n().label_sort_frequently_used))),
      AppPopupMenuItem(value: 'rarely_used', child: menuRow(JwIcons.clock, Text(i18n().label_sort_rarely_used))),
      const PopupMenuDivider(),
      AppPopupMenuItem(value: 'largest_size', child: menuRow(JwIcons.document_stack, Text(i18n().label_sort_largest_size))),
    ];

    showMenu(
      context: context,
      elevation: 8.0,
      items: menuItems,
      initialValue: null,
      position: RelativeRect.fromDirectional(
        textDirection: Directionality.of(context),
        start: MediaQuery.sizeOf(context).width - 210,
        top: 40,
        end: 10,
        bottom: 0,
      ),
    ).then((value) {
      if (value != null) _downloadController.sortItems(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs;
    final controller = _tabController!;

    final int currentIndex = controller.index.clamp(0, tabs.length - 1);
    final _LibraryTab currentTab = tabs[currentIndex];
    final bool isDownloadTab = currentTab == _LibraryTab.downloads;
    final bool isPendingUpdatesTab = currentTab == _LibraryTab.pendingUpdates;

    final views = [for (final tab in tabs) _buildView(tab)];

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return AppPage(
      appBar: MainAppBar(
        canPop: false,
        title: i18n().navigation_library,
        subTitleWidget: ValueListenableBuilder(
          valueListenable: EverarySettings().libraryLanguage,
          builder: (context, value, child) {
            return Text(
              value.vernacularName ?? value.englishName ?? '',
              style: context.appStyles.appBarSubTitle,
            );
          },
        ),
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.magnifying_glass),
            onPressed: (buildContext) => showPage(SearchLibraryPage()),
          ),
          if (isDownloadTab)
            IconTextButton(
              icon: const Icon(JwIcons.arrows_up_down),
              onPressed: _showSortMenu,
            )
          else if (isPendingUpdatesTab)
            IconTextButton(
              icon: const Icon(JwIcons.cloud_arrow_down),
              onPressed: (context) async {
                final bool? hasUpdate = await _pendingUpdatesController.updateAll(context);
                if (hasUpdate != null) {
                  showBottomMessage(hasUpdate
                      ? i18n().message_catalog_success
                      : i18n().message_catalog_up_to_date);
                }
              },
            )
          else
            IconTextButton(
              icon: const Icon(JwIcons.language),
              onPressed: _onLanguagePressed,
            ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: HistoryDatabase().showHistoryDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          ColoredBox(
            color: EveraryThemes.pageBackground(context, isDark ? AppColors.grey121212 : AppColors.white),
            child: TabBar(
              controller: controller,
              isScrollable: true,
              tabs: [for (final tab in tabs) Tab(text: _tabLabel(tab))],
              dividerHeight: 1,
              dividerColor: EverarySettings().isNewDesign ? null : AppColors.grey5B5B5B,
            ),
          ),
          Expanded(
            child: isDesktop()
                ? KeyedLazyIndexedStack(index: currentIndex, children: views)
                : TabBarView(
                    controller: controller,
                    children: views,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Contenu d'un onglet vidéo / audio : getLoadingWidget() tant que la catégorie
/// n'est pas chargée, puis la vraie liste dès qu'elle arrive.
class _MediaCategoryTab extends StatelessWidget {
  final ValueListenable<MediaCategory?> notifier;
  final Widget Function(MediaCategory category) builder;

  const _MediaCategoryTab({required this.notifier, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MediaCategory?>(
      valueListenable: notifier,
      builder: (context, category, _) {
        if (category == null) return getLoadingWidget(Theme.of(context).primaryColor);

        // ObjectKey : si la catégorie est rechargée (changement de langue, mise
        // à jour), le widget est recréé et ne garde pas d'ancien état.
        return KeyedSubtree(key: ObjectKey(category), child: builder(category));
      },
    );
  }
}
