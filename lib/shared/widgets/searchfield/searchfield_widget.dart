import 'dart:async';

import 'package:everary/shared/widgets/searchfield/decoration.dart';
import 'package:everary/shared/widgets/searchfield/input_decoration.dart';
import 'package:everary/shared/widgets/searchfield/searchfield.dart';
import 'package:everary/shared/widgets/searchfield/searchfield_list_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/shared/widgets/searchfield/remove_search.dart';
import 'package:everary/features/search/models/suggestion.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';

class SearchFieldWidget extends StatefulWidget {
  final TextEditingController? controller;
  final String query;
  final void Function(String) onSearchTextChanged;
  final Function(SearchFieldListItem<SuggestionItem>) onSuggestionTap;
  final Function(String) onSubmit;
  final Function(PointerDownEvent) onTapOutside;
  /// Suggestions propres à la page ; sans elles, seul l'historique de recherche est proposé.
  final ValueNotifier<List<SuggestionItem>>? suggestionsNotifier;
  final VoidCallback? onMagnifyingGlassTap;
  final bool autofocus;
  final bool clearTextButton;

  final bool useNavigationArrows;
  final VoidCallback? onNavigationArrowsNext;
  final VoidCallback? onNavigationArrowsPrevious;
  final ValueNotifier<int>? totalMatches;
  final ValueNotifier<int>? currentMatchIndex;

  const SearchFieldWidget({
    super.key,
    this.controller,
    required this.query,
    required this.onSearchTextChanged,
    required this.onSuggestionTap,
    required this.onSubmit,
    required this.onTapOutside,
    this.suggestionsNotifier,
    this.onMagnifyingGlassTap,
    this.autofocus = true,
    this.clearTextButton = true,
    this.useNavigationArrows = false,
    this.onNavigationArrowsNext,
    this.onNavigationArrowsPrevious,
    this.totalMatches,
    this.currentMatchIndex,
  });

  @override
  _SearchFieldWidgetState createState() => _SearchFieldWidgetState();
}

class _SearchFieldWidgetState extends State<SearchFieldWidget> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _hovered = false;
  bool _focused = false;
  int _selected = -1; // suggestion surlignée avec les flèches du clavier (-1 = aucune)
  List<SuggestionItem> _current = [];
  List<String> _history = const [];
  late final ValueNotifier<List<SuggestionItem>> _suggestions = widget.suggestionsNotifier ?? ValueNotifier(const []);

  /// Desktop (Fluent) : fond du champ selon l'état repos / survol / focus.
  Color? _desktopFill(BuildContext context) {
    if (!isDesktop()) return null;
    final c = FluentColors.of(context);
    return _focused ? c.focusFill : (_hovered ? c.controlFillHover : c.controlFill);
  }

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController(text: widget.query);
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (mounted && _focused != _focusNode.hasFocus) setState(() => _focused = _focusNode.hasFocus);
    });
    // Appelé AVANT le package : les flèches passent d'une suggestion à l'autre au lieu de seulement faire défiler
    _focusNode.onKeyEvent = _onKey;

    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
        }
      });
    }
    if(widget.query.isNotEmpty) {
      widget.onSearchTextChanged(widget.query);
    }
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final history = await HistoryDatabase().searchHistory('', limit: 30);
      if (mounted) setState(() => _history = history);
    } catch (_) {
      // Base d'historique pas encore ouverte : pas de propositions
    }
  }

  /// Champ vide : les recherches précédentes. Sinon les suggestions de la page, à défaut l'historique.
  List<SuggestionItem> _withHistory(List<SuggestionItem> suggestions) {
    final text = _controller.text.trim().toLowerCase();
    if (text.isNotEmpty && suggestions.isNotEmpty) return suggestions;
    return [
      for (final query in _history.where((q) => q.toLowerCase().contains(text) && q.toLowerCase() != text).take(8))
        SuggestionItem(type: 'history', query: query, title: query, icon: JwIcons.arrow_circular_left_clock),
    ];
  }

  void _remember(String text) {
    final query = text.trim();
    if (query.length < 2) return;
    HistoryDatabase().addSearch(query).then((_) => _loadHistory()).catchError((_) {});
  }

  void _select(SearchFieldListItem<SuggestionItem> item) {
    final suggestion = item.item!;
    if (suggestion.type != 'history') {
      _remember(suggestion.title);
      widget.onSuggestionTap(item);
      return;
    }
    _controller.text = suggestion.title;
    widget.onSearchTextChanged(suggestion.title);
    _submit(suggestion.title);
  }

  void _submit(String text) {
    _remember(text);
    widget.onSubmit(text);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final n = _current.length;
    if (n == 0) return KeyEventResult.ignored;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() => _selected = (_selected + 1) % n);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() => _selected = _selected <= 0 ? n - 1 : _selected - 1);
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) && _selected >= 0 && _selected < n) {
      final item = _current[_selected];
      _select(SearchFieldListItem<SuggestionItem>(item.title, value: item.title, item: item));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _focusNode.dispose();
    if(widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  static SuggestionDecoration buildSuggestionsDecoration(BuildContext context) {
    if (isDesktop()) {
      final c = FluentColors.of(context);
      return SuggestionDecoration(
        color: c.flyout,
        borderRadius: BorderRadius.circular(FluentRadius.overlay),
        border: Border.all(color: c.stroke),
      );
    }
    return SuggestionDecoration(
      color: Theme.of(context).brightness == Brightness.dark ? AppColors.grey121212 : AppColors.white,
    );
  }

  // -------------------------------------------------------------------
  // Construction d'un élément de suggestion (CORRIGÉ : gestion de l'icône)
  // -------------------------------------------------------------------
  Widget _buildSuggestionItem(BuildContext context, SuggestionItem suggestionItem) {
    final row = _suggestionRow(context, suggestionItem);
    if (suggestionItem.type != 'history') return row;
    void remove() => confirmRemoveSearch(this.context, suggestionItem.title, _loadHistory);
    return GestureDetector(behavior: HitTestBehavior.opaque, onLongPress: remove, onSecondaryTap: remove, child: row);
  }

  Widget _suggestionRow(BuildContext context, SuggestionItem suggestionItem) {
    // Utilisation directe des propriétés de SuggestionItem (caption et subtitle)
    final bool hasSubtitle = suggestionItem.subtitle?.isNotEmpty == true;

    final IconData icon = suggestionItem.icon ?? JwIcons.magnifying_glass; // Icône de recherche par défaut

    if (isDesktop()) {
      final c = FluentColors.of(context);
      return FluentHoverBox(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Icon(icon, size: 14, color: c.textSecondary),
            const SizedBox(width: AppSpacing.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(suggestionItem.title, style: TextStyle(fontSize: 14, color: c.text), overflow: TextOverflow.ellipsis),
                  if (hasSubtitle)
                    Text(suggestionItem.subtitle!, style: TextStyle(fontSize: 12, color: c.textSecondary), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Icon(
              icon,
              color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.grey5B5B5B
          ),
          const SizedBox(width: AppSpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Titre (caption)
                Text(
                  suggestionItem.title,
                  style: TextStyle(
                      fontSize: hasSubtitle ? 15 : 16,
                      color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                // Sous-titre (subtitle)
                if (hasSubtitle)
                  Text(
                    suggestionItem.subtitle!,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void onResetText() {
    _controller.clear();
    widget.onSubmit.call('');
  }

  void onSubmitText() {
    _submit(_controller.text);
    // on enlève le focus
    FocusScope.of(context).unfocus();
  }

 @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<SuggestionItem>>(
      valueListenable: _suggestions,
      builder: (context, pageSuggestions, child) {
        final suggestions = _withHistory(pageSuggestions);
        _current = suggestions;
        if (_selected >= suggestions.length) _selected = -1;

        final List<SearchFieldListItem<SuggestionItem>> searchFieldListItems = [
          for (int i = 0; i < suggestions.length; i++)
            SearchFieldListItem<SuggestionItem>(
              suggestions[i].title,
              value: suggestions[i].title,
              item: suggestions[i],
              child: i == _selected
                  ? ColoredBox(
                      color: isDesktop()
                          ? FluentColors.of(context).controlFillHover
                          : (Theme.of(context).brightness == Brightness.dark ? Colors.white12 : Colors.black12),
                      child: _buildSuggestionItem(context, suggestions[i]),
                    )
                  : _buildSuggestionItem(context, suggestions[i]),
            ),
        ];

        // Utilisation de LayoutBuilder pour détecter la largeur parente
        return LayoutBuilder(
          builder: (context, constraints) {
            // Logique de largeur dynamique
            // Si largeur < 600 -> double.infinity (toute la largeur)
            // Si largeur >= 600 -> 250
            final double customWidth = constraints.maxWidth < 600 
                ? double.infinity 
                : 300;

            return MouseRegion(
              onEnter: (_) { if (isDesktop()) setState(() => _hovered = true); },
              onExit: (_) { if (isDesktop()) setState(() => _hovered = false); },
              child: SizedBox(
              width: customWidth,
              height: isDesktop() ? null : kSearchFieldHeight,
              child: SearchField<SuggestionItem>(
                controller: _controller,
                focusNode: _focusNode,
                animationDuration: const Duration(milliseconds: 200),
                itemHeight: isDesktop() ? 40 : 50,
                autofocus: widget.autofocus,
                offset: isDesktop() ? const Offset(0, 36) : const Offset(0, kSearchFieldHeight),
                maxSuggestionsInViewPort: 8,
                searchInputDecoration: buildSearchInputDecoration(context, widget.totalMatches, widget.currentMatchIndex, widget.clearTextButton, widget.useNavigationArrows, widget.onNavigationArrowsNext, widget.onNavigationArrowsPrevious, onResetText, onSubmitText, widget.onMagnifyingGlassTap, desktopFill: _desktopFill(context)),
                suggestionsDecoration: buildSuggestionsDecoration(context),
                suggestions: searchFieldListItems,
                // Les suggestions arrivent de façon asynchrone via le notifier : on attend la liste À JOUR,
                // car le package s'en sert pour la navigation au clavier (flèches haut / bas).
                onSearchTextChanged: (text) async {
                  _selected = -1;
                  final completer = Completer<List<SuggestionItem>>();
                  void listener() {
                    if (!completer.isCompleted) completer.complete(_suggestions.value);
                  }

                  _suggestions.addListener(listener);
                  widget.onSearchTextChanged(text);

                  final fresh = text.isEmpty || widget.suggestionsNotifier == null
                      ? _suggestions.value
                      : await completer.future.timeout(
                          const Duration(seconds: 3),
                          onTimeout: () => _suggestions.value,
                        );
                  _suggestions.removeListener(listener);

                  return _withHistory(fresh).map((suggestionItem) => SearchFieldListItem<SuggestionItem>(
                    suggestionItem.title,
                    value: suggestionItem.title,
                    item: suggestionItem,
                    child: _buildSuggestionItem(context, suggestionItem),
                  )).toList();
                },
                onTapOutside: (x) {
                  // La recherche filtre pendant la frappe : toucher un résultat vaut validation
                  if (_focusNode.hasFocus && _controller.text.trim().length >= 3) _remember(_controller.text);
                  widget.onTapOutside.call(x);
                },
                onSuggestionTap: _select,
                onSubmit: _submit
              ),
              ),
            );
          },
        );
      },
    );
  }
}

SearchInputDecoration buildSearchInputDecoration(BuildContext context, ValueNotifier<int>? totalMatches, ValueNotifier<int>? currentMatchIndex, bool clearTextButton, bool useNavigationArrows, VoidCallback? onNavigationArrowsNext, VoidCallback? onNavigationArrowsPrevious, VoidCallback onResetText, VoidCallback onSubmitText, VoidCallback? onMagnifyingGlassTap, {Color? desktopFill}) {
  final desktop = isDesktop();
  return desktop ? _buildFluentSearchDecoration(context, totalMatches, currentMatchIndex, clearTextButton, useNavigationArrows, onNavigationArrowsNext, onNavigationArrowsPrevious, onResetText, onSubmitText, onMagnifyingGlassTap, desktopFill: desktopFill) : SearchInputDecoration(
    // Même apparence que le champ des dialogs (ex. Historique) : coins arrondis, 16 px, loupe à droite
    hint: Text(i18n().action_search, style: TextStyle(fontSize: 16, color: JwDesignColors.forBrightness(Theme.of(context).brightness).textSubdued)),
    // height: 1.25 → ligne de 20 px, pour que la hauteur du champ soit prévisible (voir contentPadding)
    searchStyle: TextStyle(fontSize: 16, height: 1.25, color: JwDesignColors.forBrightness(Theme.of(context).brightness).text),
    fillColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF121212) : Colors.white,
    filled: true,
    isDense: true,
    visualDensity: VisualDensity.compact,
    // Le package SearchField ignore constraints.minHeight : la hauteur vient du texte (20 px) + ce padding.
    // 16 + 20 + 16 = kSearchFieldHeight (52), le champ remplit donc toute sa case et reste centré dans la barre.
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: (kSearchFieldHeight - 20) / 2),
    border: _dialogLikeBorder(context),
    enabledBorder: _dialogLikeBorder(context),
    // Pas de contour de couleur primaire au focus : même bordure qu'au repos
    focusedBorder: _dialogLikeBorder(context),
    // Hauteur explicite (identique à celle des champs de recherche des dialogs), quelle que soit la police
    constraints: const BoxConstraints(minHeight: kSearchFieldHeight),
    suffixIconConstraints: const BoxConstraints(minHeight: 0, minWidth: 0),
    cursorColor: jwAccentFill(context),
    suffixIcon: useNavigationArrows ? 
      Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
            MultiValueListenableBuilder(
            listenables: [totalMatches ?? ValueNotifier(0), currentMatchIndex ?? ValueNotifier(-1)],
            builder: (context) {
              final int totalMatchesInt = totalMatches?.value ?? 0;
              final int currentMatchIndexInt = currentMatchIndex?.value ?? 0;

              if (currentMatchIndexInt == -1) return const SizedBox.shrink();

              return Text('$currentMatchIndexInt/$totalMatchesInt', style: TextStyle(fontSize: 13, color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black));
            },
          ),
          const SizedBox(width: AppSpacing.s5),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            icon: Icon(
              JwIcons.chevron_up, 
              size: 13,
              color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black,
            ),
            onPressed: onNavigationArrowsPrevious ?? onNavigationArrowsNext!,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            icon: Icon(
              JwIcons.chevron_down,
              size: 13,
              color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black,
            ),
            onPressed: onNavigationArrowsNext ?? onNavigationArrowsPrevious!,
          ),
          if(onMagnifyingGlassTap != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              padding: EdgeInsets.zero,
              icon: Icon(
                JwIcons.magnifying_glass, 
                size: 13,
                color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black,
              ),
              onPressed: onMagnifyingGlassTap,
            ),
        ]
      )
    : Padding(
        padding: const EdgeInsets.only(right: 12, left: 4),
        child: Icon(JwIcons.magnifying_glass, size: 24, color: JwDesignColors.forBrightness(Theme.of(context).brightness).text),
      )
  );
}

/// Hauteur minimale commune à tous les champs de recherche (barre de l'app et dialogs).
const double kSearchFieldHeight = 52;

OutlineInputBorder _dialogLikeBorder(BuildContext context) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  final JwDesignColors c = JwDesignColors.forBrightness(Theme.of(context).brightness);
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(JwDesignRadius.control),
    borderSide: isDark ? BorderSide.none : BorderSide(color: c.border),
  );
}


/// Champ de recherche desktop au style Fluent (AutoSuggestBox Windows 11).
SearchInputDecoration _buildFluentSearchDecoration(BuildContext context, ValueNotifier<int>? totalMatches, ValueNotifier<int>? currentMatchIndex, bool clearTextButton, bool useNavigationArrows, VoidCallback? onNavigationArrowsNext, VoidCallback? onNavigationArrowsPrevious, VoidCallback onResetText, VoidCallback onSubmitText, VoidCallback? onMagnifyingGlassTap, {Color? desktopFill}) {
  final c = FluentColors.of(context);
  final accent = Theme.of(context).primaryColor;

  Widget glyph(IconData icon, VoidCallback? onPressed) => IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 28, height: 28),
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 12, color: c.textSecondary),
        onPressed: onPressed,
      );

  FluentInputBorder border(Color bottom, double w) => FluentInputBorder(
        borderSide: BorderSide(color: c.stroke),
        bottomColor: bottom,
        bottomWidth: w,
      );

  return SearchInputDecoration(
    hint: Text(i18n().search_hint, style: TextStyle(color: c.textSecondary, fontSize: 14)),
    searchStyle: TextStyle(color: c.text, fontSize: 14),
    hintStyle: TextStyle(color: c.textSecondary, fontSize: 14),
    fillColor: desktopFill ?? c.controlFill,
    filled: true,
    isDense: true,
    contentPadding: const EdgeInsets.only(left: 12, right: 0, top: 7, bottom: 7),
    border: border(c.strokeStrong, 1),
    enabledBorder: border(c.strokeStrong, 1),
    focusedBorder: border(accent, 2),
    visualDensity: VisualDensity.compact,
    cursorColor: accent,
    suffixIconConstraints: const BoxConstraints(minHeight: 30, maxHeight: 30),
    suffixIcon: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (useNavigationArrows) ...[
          MultiValueListenableBuilder(
            listenables: [totalMatches ?? ValueNotifier(0), currentMatchIndex ?? ValueNotifier(-1)],
            builder: (context) {
              final int total = totalMatches?.value ?? 0;
              final int current = currentMatchIndex?.value ?? 0;
              if (current == -1) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text('$current/$total', style: TextStyle(fontSize: 12, color: c.textSecondary)),
              );
            },
          ),
          glyph(JwIcons.chevron_up, onNavigationArrowsPrevious ?? onNavigationArrowsNext),
          glyph(JwIcons.chevron_down, onNavigationArrowsNext ?? onNavigationArrowsPrevious),
        ],
        if (clearTextButton) glyph(JwIcons.x, onResetText),
        glyph(JwIcons.magnifying_glass, onMagnifyingGlassTap ?? onSubmitText),
        const SizedBox(width: 2),
      ],
    ),
  );
}