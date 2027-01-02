import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/shared/widgets/searchfield/remove_search.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/features/search/pages/search_results_page.dart';
import 'package:everary/features/search/tabs/dictionary_search_tab.dart';
import 'package:everary/features/search/tabs/images_search_tab.dart';
import 'package:everary/features/search/tabs/input_fields_search_tab.dart';
import 'package:everary/features/search/tabs/notes_search_tab.dart';
import 'package:everary/features/search/tabs/verses_search_tab.dart';
import 'package:everary/features/search/tabs/wikipedia_search_tab.dart';
import 'package:everary/features/search/tabs/wol_search_tab.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/lazy_indexed_stack.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
// TODO : si kSearchResultsScreenWidth n'est pas dans app_dimens.dart, ajoute ici son import

enum SearchTabType {
  all,
  wol,
  publications,
  videos,
  audio,
  bible,
  verses,
  images,
  notes,
  inputFields,
  dictionary,
  wikipedia,
}

class TabItem {
  final SearchTabType type;
  final String label;
  final WidgetBuilder builder;

  TabItem({
    required this.type,
    required this.label,
    required this.builder,
  });
}

class SearchPage extends StatefulWidget {
  final String query;
  final SearchTabType initialTab;

  /// Onglet « Recherche » de la barre du bas : la même page, qui commence par les recherches
  /// récentes et cherche sur place.
  final bool isTab;

  const SearchPage({
    super.key,
    required this.query,
    this.initialTab = SearchTabType.all,
    this.isTab = false,
  });

  @override
  _SearchPageState createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with TickerProviderStateMixin {
  late SearchPageController _searchPageController;
  TabController? _tabController;
  List<TabItem> _visibleTabs = [];
  bool _isLoading = true;

  late String _query = widget.query.trim();
  List<String> _history = [];

  /// Numéro de la dernière recherche lancée : une réponse plus ancienne est ignorée.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    if (widget.isTab) _loadHistory();
    _search(_query, widget.initialTab);
  }

  Future<void> _loadHistory() async {
    try {
      final history = await HistoryDatabase().searchHistory('', limit: 20);
      if (mounted) setState(() => _history = history);
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabController?.removeListener(_handleTabSelection);
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _search(String query, SearchTabType wantedTab) async {
    final int generation = ++_generation;
    final SearchPageController model = SearchPageController(query: query);
    bool hasConnection = await hasInternetConnection();
    final bool isVerseMatch = model.isVerseMatch(query);

    // Ordre et noms de JW Library, puis les onglets propres à Everary
    List<TabItem> tabs = [
      // Un verset cherché : ses notes d'étude, le guide de recherche et les citations d'abord
      if (isVerseMatch)
        TabItem(
          type: SearchTabType.verses,
          label: i18n().label_research_verses,
          builder: (ctx) => VersesSearchTab(model: model),
        ),
      if (hasConnection) ...[
        TabItem(
          type: SearchTabType.all,
          label: i18n().label_research_all,
          builder: (ctx) => SearchResultsPage(model: model, path: 'all'),
        ),
        TabItem(
          type: SearchTabType.bible,
          label: i18n().label_research_bible,
          builder: (ctx) => SearchResultsPage(model: model, path: 'bible'),
        ),
        TabItem(
          type: SearchTabType.publications,
          label: i18n().navigation_publications_uppercase,
          builder: (ctx) => SearchResultsPage(model: model, path: 'publications'),
        ),
        TabItem(
          type: SearchTabType.videos,
          label: i18n().pub_type_videos_uppercase,
          builder: (ctx) => SearchResultsPage(model: model, path: 'videos'),
        ),
        TabItem(
          type: SearchTabType.audio,
          label: 'Enregistrements audio',
          builder: (ctx) => SearchResultsPage(model: model, path: 'audio'),
        ),
      ],
      TabItem(
        type: SearchTabType.notes,
        label: 'Étude individuelle',
        builder: (ctx) => NotesSearchTab(model: model),
      ),
      TabItem(
        type: SearchTabType.inputFields,
        label: i18n().label_research_inputs_fields,
        builder: (ctx) => InputFieldsSearchTab(model: model),
      ),
      if (hasConnection)
        TabItem(
          type: SearchTabType.wol,
          label: i18n().label_research_wol,
          builder: (ctx) => WolSearchTab(model: model),
        ),
      TabItem(
        type: SearchTabType.images,
        label: i18n().label_research_images,
        builder: (ctx) => ImagesSearchTab(model: model),
      ),
      if (hasConnection)
        TabItem(
          type: SearchTabType.dictionary,
          label: i18n().label_research_dictionary,
          builder: (ctx) => DictionarySearchTab(model: model),
        ),
      if (hasConnection)
        TabItem(
          type: SearchTabType.wikipedia,
          label: i18n().label_research_wikipedia,
          builder: (ctx) => WikipediaSearchTab(model: model),
        ),
    ];

    if (mounted && generation == _generation) {
      // Recherche de l'index réel de l'onglet demandé dans la liste dynamique
      final SearchTabType target = isVerseMatch && wantedTab == SearchTabType.all ? SearchTabType.verses : wantedTab;
      int targetIndex = tabs.indexWhere((t) => t.type == target);

      // Fallback vers 0 si l'onglet demandé n'est pas disponible (ex: hors ligne)
      if (targetIndex == -1) {
        targetIndex = 0;
      }

      final TabController? previous = _tabController;
      setState(() {
        _query = query;
        _searchPageController = model;
        _visibleTabs = tabs;
        _tabController = TabController(
          length: _visibleTabs.length,
          vsync: this,
          initialIndex: targetIndex,
        );

        _tabController!.addListener(_handleTabSelection);
        _isLoading = false;
      });
      previous?.removeListener(_handleTabSelection);
      WidgetsBinding.instance.addPostFrameCallback((_) => previous?.dispose());
    }
  }

  void _handleTabSelection() {
    // indexIsChanging permet d'éviter de reconstruire inutilement pendant l'animation
    if (!_tabController!.indexIsChanging) {
      setState(() {});
    }
  }

  // Nouvelle recherche depuis le champ de la page : on rouvre la page sur le même onglet
  void _onNewSearch(String text) async {
    final SearchTabType currentTab = _tabController == null ? widget.initialTab : _visibleTabs[_tabController!.index].type;
    if (!widget.isTab) {
      showPage(SearchPage(query: text, initialTab: currentTab));
      return;
    }
    FocusScope.of(context).unfocus();
    _search(text, currentTab);
    await HistoryDatabase().addSearch(text);
    await _loadHistory();
  }

  // Onglet : effacer le champ revient aux recherches récentes
  void _onCleared() {
    if (!widget.isTab) return;
    setState(() => _query = '');
    _search('', _visibleTabs[_tabController!.index].type);
  }

  /// « PUBLICATIONS » → « Publications », comme JW Library (les sigles courts restent tels quels).
  static String _sentenceCase(String label) =>
      label.length <= 3 ? label : label != label.toUpperCase() ? label : label[0] + label.substring(1).toLowerCase();

  // Centre le contenu et limite sa largeur, comme les articles des résultats
  Widget _constrained(Widget child) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kSearchResultsScreenWidth),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return AppPage(
        body: Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
      );
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color linkColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final double contentPadding = AppDimensions.getContentPadding();

    // App bar standard (retour + titre) ; la barre de recherche est dans le corps de la page.
    return AppPage(
      appBar: MainAppBar(
        title: i18n().action_search,
        subTitle: EverarySettings().libraryLanguage.value.vernacular,
        canPop: widget.isTab ? null : true,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.language),
            onPressed: (buildContext) async {
              final language = await showLanguageDialog(context);
              if (language != null) {
                await AppSharedPreferences().setLibraryLanguage(language);
                AppDataService().changeLibraryLanguageAndRefresh();
                // Les résultats affichés sont refaits dans la nouvelle langue
                if (mounted && _query.isNotEmpty) {
                  _search(_query, _visibleTabs[_tabController!.index].type);
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Barre de recherche (champ + bouton bleu) ──
          _constrained(
            Padding(
              padding: EdgeInsets.fromLTRB(contentPadding, AppSpacing.s8, contentPadding, AppSpacing.s12),
              child: _ResultsSearchBar(
                key: ValueKey(_query),
                initialQuery: _query,
                onSubmit: _onNewSearch,
                onClear: _onCleared,
              ),
            ),
          ),

          // ── Onglets : mêmes bornes (largeur max + padding) que la barre de recherche ──
          Material(
            color: EveraryThemes.pageBackground(context, isDark ? AppColors.grey121212 : AppColors.white),
            child: _constrained(
              Padding(
                padding: EdgeInsets.symmetric(horizontal: contentPadding),
                child: TabBar(
                  controller: _tabController,
                  tabAlignment: TabAlignment.start,
                  isScrollable: true,
                  // Pas de marge autour : le souligné commence au bord gauche du champ
                  padding: EdgeInsets.zero,
                  labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                  labelColor: linkColor,
                  indicatorColor: linkColor,
                  // Recherche : onglet actif en bleu (texte normal), les autres noir/blanc
                  labelStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 16, fontWeight: FontWeight.w400),
                  unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
                  unselectedLabelColor: isDark ? AppColors.white : AppColors.black,
                  tabs: _visibleTabs.map((tab) => Tab(text: _sentenceCase(tab.label))).toList(),
                  dividerHeight: 1,
                  dividerColor: isDark ? AppColors.grey5B5B5B : AppColors.greyC0C0C0,
                ),
              ),
            ),
          ),
          // Rien de cherché (onglet du bas) : les recherches récentes
          if (widget.isTab && _query.isEmpty)
            Expanded(
              child: _constrained(
                ListView(
                  padding: EdgeInsets.symmetric(horizontal: contentPadding),
                  children: [
                    for (final query in _history)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(JwIcons.arrow_circular_left_clock, size: 20),
                        title: Text(query),
                        onTap: () => _onNewSearch(query),
                        onLongPress: () => confirmRemoveSearch(context, query, _loadHistory),
                      ),
                  ],
                ),
              ),
            )
          else
          Expanded(
            child: LazyIndexedStack(
              // Nouvelle recherche : les résultats sont reconstruits
              key: ValueKey(_tabController),
              index: _tabController!.index,
              builders: _visibleTabs.map((tab) => tab.builder).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Barre de recherche de la page de résultats (uniquement ici).
// Champ avec bordure + croix (JwIcons.x) + bouton carré bleu avec loupe.
// Le champ de recherche des autres pages (SearchFieldAll) n'est pas touché.
// ─────────────────────────────────────────────────────────────────────────────
class _ResultsSearchBar extends StatefulWidget {
  final String initialQuery;
  final void Function(String text) onSubmit;
  final VoidCallback onClear;

  const _ResultsSearchBar({
    super.key,
    required this.initialQuery,
    required this.onSubmit,
    required this.onClear,
  });

  @override
  State<_ResultsSearchBar> createState() => _ResultsSearchBarState();
}

class _ResultsSearchBarState extends State<_ResultsSearchBar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color borderColor = isDark ? AppColors.grey5B5B5B : AppColors.greyC0C0C0;
    final Color fillColor = isDark ? AppColors.grey121212 : AppColors.white;
    const double height = 40;
    final Radius radius = Radius.circular(AppRadius.r4);

    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: fillColor,
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.horizontal(left: radius),
              ),
              alignment: Alignment.center,
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  hintText: i18n().action_search,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) {
                      if (value.text.isEmpty) return const SizedBox.shrink();
                      return IconButton(
                        iconSize: 18,
                        icon: Icon(JwIcons.x, color: borderColor),
                        onPressed: () {
                          _controller.clear();
                          widget.onClear();
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: AppColors.linkBlueLight,
            borderRadius: BorderRadius.horizontal(right: radius),
            child: InkWell(
              borderRadius: BorderRadius.horizontal(right: radius),
              onTap: _submit,
              child: const SizedBox(
                width: height,
                height: height,
                child: Icon(JwIcons.magnifying_glass, color: AppColors.white, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }
}