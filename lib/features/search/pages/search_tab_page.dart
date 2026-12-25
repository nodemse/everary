import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/features/search/pages/search_results_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Onglet « Recherche » (désactivé par défaut) : champ, résultats par catégorie et recherches récentes.
class SearchTabPage extends StatefulWidget {
  const SearchTabPage({super.key});

  @override
  State<SearchTabPage> createState() => _SearchTabPageState();
}

class _SearchTabPageState extends State<SearchTabPage> {
  final TextEditingController _field = TextEditingController();
  SearchPageController? _model;
  String _query = '';
  List<String> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final history = await HistoryDatabase().searchHistory('', limit: 20);
      if (mounted) setState(() => _history = history);
    } catch (_) {}
  }

  Future<void> _search(String text) async {
    final query = text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    _field.text = query;
    setState(() {
      _query = query;
      _model = SearchPageController(query: query);
    });
    await HistoryDatabase().addSearch(query);
    await _loadHistory();
  }

  void _clear() {
    _field.clear();
    setState(() {
      _query = '';
      _model = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double padding = AppDimensions.getContentPadding();
    final model = _model;
    final tabs = <(String, String)>[
      (i18n().label_research_all, 'all'),
      (i18n().label_research_bible, 'bible'),
      (i18n().navigation_publications, 'publications'),
      (i18n().pub_type_videos, 'videos'),
      (i18n().pub_type_audio_programs, 'audio'),
    ];

    return EveraryPage(
      title: i18n().action_search,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(padding, AppSpacing.s12, padding, AppSpacing.s8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _field,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _search,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: i18n().search_bar_search,
                      border: const OutlineInputBorder(),
                      suffixIcon: _query.isEmpty ? null : IconButton(icon: const Icon(JwIcons.x, size: 18), onPressed: _clear),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                IconButton.filled(icon: const Icon(JwIcons.magnifying_glass), onPressed: () => _search(_field.text)),
              ],
            ),
          ),
          Expanded(
            child: model == null
                ? ListView(
                    padding: EdgeInsets.symmetric(horizontal: padding),
                    children: [
                      for (final query in _history)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(JwIcons.arrow_circular_left_clock, size: 20),
                          title: Text(query),
                          onTap: () => _search(query),
                        ),
                    ],
                  )
                : DefaultTabController(
                    key: ValueKey(_query),
                    length: tabs.length,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TabBar(
                                isScrollable: true,
                                tabAlignment: TabAlignment.start,
                                tabs: [for (final tab in tabs) Tab(text: tab.$1)],
                              ),
                            ),
                            // Versets, images, notes, dictionnaire... : la recherche complète
                            IconButton(icon: const Icon(JwIcons.three_dots_horizontal), onPressed: () => showPage(SearchPage(query: _query))),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [for (final tab in tabs) SearchResultsPage(model: model, path: tab.$2)],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
