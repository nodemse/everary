// search_results_page.dart
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/features/search/tabs/all_search_tab.dart';
import 'package:everary/features/search/tabs/audios_search_tab.dart';
import 'package:everary/features/search/tabs/bible_search_tab.dart';
import 'package:everary/features/search/tabs/publications_search_tab.dart';
import 'package:everary/features/search/tabs/videos_search_tab.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class SearchResultsPage extends StatefulWidget {
  final SearchPageController model;
  final String      path;

  const SearchResultsPage({
    super.key,
    required this.model,
    required this.path,
  });

  @override
  State<SearchResultsPage> createState() => _SearchResultsPageState();
}

class _SearchResultsPageState extends State<SearchResultsPage>
    with AutomaticKeepAliveClientMixin {
  late Future<SearchPageState> _future;

  // Libellé du bouton de tri (« Trier · Pertinence »)
  // TODO : remplace par ta clé i18n si tu en as une
  static const String _sortLabel = 'Trier';

  // Garde l'onglet vivant en mémoire quand on switche
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load({String? sort, int? offset}) => setState(() {
        _future = widget.model.fetchPage(
          widget.path,
          sort: sort,
          offset: offset,
        );
      });

  // ── Sélectionne le widget de contenu selon le path ──────────────────────

  Widget _buildContent(SearchPageState state) {
    switch (widget.path) {
      case 'all':
        return AllSearchTab(model: widget.model, state: state);
      case 'publications':
        return PublicationsSearchTab(model: widget.model, state: state);
      case 'videos':
        return VideosSearchTab(model: widget.model, state: state);
      case 'audio':
        return AudiosSearchTab(model: widget.model, state: state);
      case 'bible':
        return BibleSearchTab(model: widget.model, state: state);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<SearchPageState>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return getLoadingWidget(Theme.of(context).primaryColor);
        }
        if (snapshot.hasError ||
            !snapshot.hasData ||
            snapshot.data!.results.isEmpty) {
          return emptyStateWidget(
              i18n().search_results_none, JwIcons.magnifying_glass);
        }

        final state = snapshot.data!;

        return SingleChildScrollView(
          child: Column(
            children: [
              if (state.sorts.isNotEmpty) _buildSortBar(state, isDark),
              _buildContent(state),
              if (state.pagination != null) _buildPaginationBar(state, isDark),
            ],
          ),
        );
      },
    );
  }

  // Centre le contenu et limite sa largeur, comme la barre de recherche et les articles
  Widget _constrained(Widget child) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kSearchResultsScreenWidth),
        child: child,
      ),
    );
  }

  // ── Barre de tri (style mobile : icône + « Trier · Pertinence » + menu) ───

  Widget _buildSortBar(SearchPageState state, bool isDark) {
    final double contentPadding = AppDimensions.getContentPadding();
    final Color linkColor =
        isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    bool isSelectedSort(dynamic s) {
      final sortParam =
          SearchPageState.sortParamFromLink(s['link'] as String? ?? '');
      return (state.currentSort == null && s['selected'] == true) ||
          sortParam == state.currentSort;
    }

    int selectedIndex = state.sorts.indexWhere(isSelectedSort);
    if (selectedIndex == -1) selectedIndex = 0;
    final String selectedLabel =
        state.sorts[selectedIndex]['label'] as String? ?? '';

    return _constrained(Padding(
      padding: EdgeInsets.fromLTRB(
          contentPadding, AppSpacing.s8, contentPadding, 0),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: PopupMenuButton<int>(
          tooltip: '',
          position: PopupMenuPosition.under,
          // On passe par l'index car PopupMenuButton n'appelle pas onSelected
          // quand la valeur est null (cas possible pour « Pertinence »).
          onSelected: (i) {
            final sortParam = SearchPageState.sortParamFromLink(
                state.sorts[i]['link'] as String? ?? '');
            _load(sort: sortParam, offset: 0);
          },
          itemBuilder: (_) => [
            for (int i = 0; i < state.sorts.length; i++)
              CheckedPopupMenuItem<int>(
                value: i,
                checked: i == selectedIndex,
                child: Text(state.sorts[i]['label'] as String? ?? ''),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(JwIcons.arrows_up_down, size: 22, color: linkColor),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  '$_sortLabel · $selectedLabel',
                  style: TextStyle(fontSize: 16, color: linkColor),
                ),
              ],
            ),
          ),
        ),
      ),
    ));
  }

  // ── Barre de pagination ───────────────────────────────────────────────────

  Widget _buildPaginationBar(SearchPageState state, bool isDark) {
    final muted = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final double contentPadding = AppDimensions.getContentPadding();

    return _constrained(Padding(
      padding: EdgeInsets.fromLTRB(contentPadding, 4, contentPadding, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              state.paginationLabel,
              style: TextStyle(color: muted, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                iconSize: 20,
                icon: const Icon(Icons.chevron_left),
                color: state.hasPrevPage ? null : muted,
                onPressed: state.hasPrevPage
                    ? () => _load(offset: state.prevOffset)
                    : null,
              ),
              ...state.pageLinks.map((link) {
                final isSelected = link['selected'] == true;
                final pageOffset = SearchPageState.offsetFromLink(
                    link['link'] as String? ?? '');
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
                  child: InkWell(
                    onTap: pageOffset != null
                        ? () => _load(offset: pageOffset)
                        : null,
                    borderRadius: BorderRadius.circular(AppRadius.r4),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isSelected ? Theme.of(context).primaryColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadius.r4),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        link['label'] as String? ?? '',
                        style: TextStyle(
                          fontSize: 13,
                          color: isSelected ? AppColors.white : muted,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }),
              IconButton(
                iconSize: 20,
                icon: const Icon(Icons.chevron_right),
                color: state.hasNextPage ? null : muted,
                onPressed: state.hasNextPage
                    ? () => _load(offset: state.nextOffset)
                    : null,
              ),
            ],
          ),
        ],
      ),
    ));
  }
}