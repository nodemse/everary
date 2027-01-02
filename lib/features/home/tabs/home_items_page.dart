import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

enum _Kind { publication, video, audio }

/// Page générique des écrans Favoris / Nouveautés / Panoplie / Souvent consulté.
///
/// Rangement façon « Téléchargements » mais sans catégories :
/// publications en haut, puis vidéos, puis audios.
/// Fournit recherche (AppSearchBar), tri, historique et langue (optionnelle).
class HomeItemsPage extends StatefulWidget {
  final String title;
  final Widget? subTitleWidget;
  final List<Object> items;
  final Widget Function(BuildContext context, Object item) itemBuilder;
  final String emptyMessage;
  final bool isRtl;

  /// Si non nul, un bouton « langue » est ajouté dans la barre.
  final void Function(BuildContext context)? onLanguagePressed;

  const HomeItemsPage({
    super.key,
    required this.title,
    required this.items,
    required this.itemBuilder,
    required this.emptyMessage,
    this.subTitleWidget,
    this.isRtl = false,
    this.onLanguagePressed,
  });

  @override
  State<HomeItemsPage> createState() => _HomeItemsPageState();
}

class _HomeItemsPageState extends State<HomeItemsPage> {
  /// Les appels à HistoryDatabase (ATTACH de la base meps) ne doivent JAMAIS
  /// se chevaucher, sinon : « database meps is already in use ».
  static Future<void> _historyLock = Future.value();

  static Future<T> _serial<T>(Future<T> Function() job) {
    final completer = Completer<T>();
    _historyLock = _historyLock.whenComplete(() async {
      try {
        completer.complete(await job());
      } catch (e, s) {
        completer.completeError(e, s);
      }
    });
    return completer.future;
  }

  String _query = '';
  String? _sort; // null = ordre d'origine
  int _loadId = 0;

  // Cache de l'ordre « utilisé » : calculé une seule fois par tri / par liste,
  // la recherche ne relance donc pas la base de données à chaque lettre.
  List<Object>? _usageOrder;
  String? _usageSort;
  Future<List<Object>>? _usageFuture;
  int _usageToken = 0;

  List<(String, List<Object>)> _sections = const [];

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  @override
  void didUpdateWidget(covariant HomeItemsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.items, widget.items)) {
      _invalidateUsageCache();
      _recompute();
    }
  }

  void _invalidateUsageCache() {
    _usageToken++;
    _usageOrder = null;
    _usageFuture = null;
    _usageSort = null;
  }

  // ── Accès génériques aux champs (Publication / Media / Map de favori) ─────

  _Kind _kindOf(Object o) {
    if (o is Audio) return _Kind.audio;
    if (o is Media) return _Kind.video;
    return _Kind.publication;
  }

  String _titleOf(Object o) {
    if (o is Publication) return o.title;
    if (o is Media) return o.title;
    if (o is Map) return '${o['KeySymbol'] ?? ''}';
    return '';
  }

  String _symbolOf(Object o) {
    if (o is Publication) return o.keySymbol;
    if (o is Media) return o.keySymbol ?? '';
    if (o is Map) return '${o['KeySymbol'] ?? ''}';
    return '';
  }

  int _yearOf(Object o) {
    if (o is Publication) return o.year;
    if (o is Media) return o.firstPublished?.year ?? 0;
    return 0;
  }

  bool get _isUsageSort => _sort == 'frequently_used' || _sort == 'rarely_used';

  // ── Tri par utilisation (historique) ──────────────────────────────────────

  Future<List<Object>> _usageSorted(String sort) {
    if (_usageSort == sort) {
      if (_usageOrder != null) return Future.value(_usageOrder!);
      if (_usageFuture != null) return _usageFuture!;
    }

    _usageSort = sort;
    final int token = ++_usageToken;

    final future = () async {
      // searchUsedItems ne sait traiter que Publication et Media (cast interne) :
      // tout le reste (favoris sous forme de Map) est placé à la fin.
      final sortable = widget.items.where((o) => o is Publication || o is Media).toList();
      final rest = widget.items.where((o) => o is! Publication && o is! Media).toList();

      List<Object> sorted;
      try {
        final result = await _serial(() => HistoryDatabase().searchUsedItems(sortable, sort));
        sorted = List<Object>.from(result);
        // On n'écarte jamais un élément que l'historique ne connaît pas.
        sorted.addAll(sortable.where((e) => !sorted.contains(e)));
      } catch (e) {
        debugPrint('Tri par utilisation impossible : $e');
        sorted = sortable;
      }

      final ordered = [...sorted, ...rest];
      if (token == _usageToken) {
        _usageOrder = ordered;
        _usageFuture = null;
      }
      return ordered;
    }();

    _usageFuture = future;
    return future;
  }

  // ── Tri synchrone ─────────────────────────────────────────────────────────

  List<Object> _sortList(List<Object> list) {
    final sort = _sort;
    if (sort == null || _isUsageSort || list.length < 2) return list;

    final sorted = [...list];
    sorted.sort((a, b) {
      switch (sort) {
        case 'title_asc':
          return normalize(_titleOf(a)).compareTo(normalize(_titleOf(b)));
        case 'title_desc':
          return normalize(_titleOf(b)).compareTo(normalize(_titleOf(a)));
        case 'year_asc':
          return _yearOf(a).compareTo(_yearOf(b));
        case 'year_desc':
          return _yearOf(b).compareTo(_yearOf(a));
        case 'symbol_asc':
          return _symbolOf(a).toLowerCase().compareTo(_symbolOf(b).toLowerCase());
        case 'symbol_desc':
          return _symbolOf(b).toLowerCase().compareTo(_symbolOf(a).toLowerCase());
        default:
          return 0;
      }
    });
    return sorted;
  }

  // ── Filtrage + groupement ─────────────────────────────────────────────────

  Future<void> _recompute() async {
    final int id = ++_loadId;
    final String q = normalize(_query.trim());

    final List<Object> base = _isUsageSort ? await _usageSorted(_sort!) : widget.items;
    if (!mounted || id != _loadId) return;

    final filtered = base.where((o) {
      if (q.isEmpty) return true;
      return normalize(_titleOf(o)).contains(q) || normalize(_symbolOf(o)).contains(q);
    }).toList();

    final pubs = _sortList(filtered.where((o) => _kindOf(o) == _Kind.publication).toList());
    final videos = _sortList(filtered.where((o) => _kindOf(o) == _Kind.video).toList());
    final audios = _sortList(filtered.where((o) => _kindOf(o) == _Kind.audio).toList());

    setState(() {
      _sections = [
        if (pubs.isNotEmpty) (i18n().navigation_publications, pubs),
        if (videos.isNotEmpty) (i18n().label_videos, videos),
        if (audios.isNotEmpty) (i18n().pub_type_audio_programs, audios),
      ];
    });
  }

  void _onQueryChanged(String text) {
    _query = text;
    _recompute();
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
    ];

    showMenu(
      context: context,
      elevation: 8.0,
      items: menuItems,
      initialValue: _sort,
      position: RelativeRect.fromDirectional(
        textDirection: Directionality.of(context),
        start: MediaQuery.sizeOf(context).width - 210,
        top: 40,
        end: 10,
        bottom: 0,
      ),
    ).then((value) {
      if (value != null && value != _sort) {
        _sort = value as String;
        _recompute();
      }
    });
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  List<Widget> _buildSection(String title, List<Object> items, double contentPadding, double itemSpacing,
      int crossAxisCount, double itemHeight) {
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(left: contentPadding, right: contentPadding, top: AppSpacing.s20, bottom: AppSpacing.s5),
          child: Text(
            title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: contentPadding, vertical: itemSpacing),
        sliver: SliverGrid.builder(
          itemCount: items.length,
          addAutomaticKeepAlives: false,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: itemSpacing,
            crossAxisSpacing: itemSpacing,
            mainAxisExtent: itemHeight,
          ),
          itemBuilder: (context, index) => widget.itemBuilder(context, items[index]),
        ),
      ),
    ];
  }

  Widget _buildBody(BuildContext context) {
    if (widget.items.isEmpty) {
      return emptyStateWidget(widget.emptyMessage, JwIcons.publication_video_music);
    }

    if (_sections.isEmpty) {
      return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
    }

    return Directionality(
      textDirection: widget.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double contentPadding = AppDimensions.getContentPadding();
          final double itemSpacing = AppDimensions.itemSpacing();
          final double itemHeight = AppDimensions.itemHeight();

          const int rawCount = 1; // une colonne, comme JW Library
          final int crossAxisCount = rawCount > 0 ? rawCount : 1;

          return CustomScrollView(
            slivers: [
              for (final (title, list) in _sections)
                ..._buildSection(title, list, contentPadding, itemSpacing, crossAxisCount, itemHeight),
              SliverToBoxAdapter(child: SizedBox(height: contentPadding)),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: AppSearchBar(
        title: widget.title,
        subTitleWidget: widget.subTitleWidget,
        onSearchTextChanged: _onQueryChanged,
        onSubmit: _onQueryChanged,
        onReset: () => _onQueryChanged(''),
        additionalActions: [
          if (widget.onLanguagePressed != null)
            IconTextButton(
              icon: const Icon(JwIcons.language),
              text: i18n().action_languages,
              onPressed: (context) => widget.onLanguagePressed!(context),
            ),
          IconTextButton(
            icon: const Icon(JwIcons.arrows_up_down),
            text: i18n().action_sort_by,
            onPressed: _showSortMenu,
          ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: i18n().action_history,
            onPressed: (context) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: CenteredMaxWidth(child: _buildBody(context)),
    );
  }
}
