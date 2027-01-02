import 'package:everary/i18n/i18n.dart';
import 'package:everary/app/shell/back_interceptors.dart';
import 'package:everary/shared/widgets/searchfield/searchfield_list_item.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/search_focus_service.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/features/search/models/suggestion.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/searchfield/searchfield_all_widget.dart';
import 'package:everary/shared/widgets/searchfield/searchfield_widget.dart';

class AppSearchBar extends StatefulWidget implements PreferredSizeWidget {
  final String? title;
  final String? subTitle;
  final Widget? subTitleWidget;
  /// Appui sur le titre (chevron vers le bas) : sélecteur de semaine / chapitre.
  final VoidCallback? onTitleTap;
  final Function()? handleBackPress;
  final bool? canPop;
  final Color? iconsColor;
  final Color? backgroundColor;
  final Color? foregroundTint;
  final bool isAppSearch;
  final String? query;
  final List<IconTextButton>? additionalActions;
  final Function(String)? onSearchTextChanged;
  final Function(String)? onSubmit;
  final VoidCallback? onReset;
  final VoidCallback? onMagnifyingGlassTap;
  final Function(SearchFieldListItem<SuggestionItem>)? onSuggestionTap;
  final ValueNotifier<List<SuggestionItem>>? suggestionsNotifier;
  final Function(bool)? setIsSearching;
  final Function(String)? setCurrentText;
  final bool autofocus;
  final bool clearTextButton;
  final bool searchWhenEmpty;
  final bool searchInMenu;
  final bool enableSearch;

  final bool useNavigationArrows;
  final VoidCallback? onNavigationArrowsNext;
  final VoidCallback? onNavigationArrowsPrevious;
  final ValueNotifier<int>? totalMatches;
  final ValueNotifier<int>? currentMatchIndex;

  final bool openOnCreate;
  final bool closeOnSearch;

  final bool center;

  /// Ctrl + F donne le focus à cette barre de recherche (uniquement la barre de l'accueil).
  final bool listenToSearchShortcut;

  /// false (défaut) : même sur grand écran, la barre de recherche reste repliée sous la loupe
  /// et ne s'ouvre qu'au clic. true : ancien comportement (champ toujours affiché sur grand écran).
  final bool expandOnLargeScreen;

  const AppSearchBar({
    super.key,
    this.title,
    this.subTitle,
    this.subTitleWidget,
    this.onTitleTap,
    this.handleBackPress,
    this.canPop,
    this.iconsColor,
    this.backgroundColor,
    this.foregroundTint,
    this.isAppSearch = false,
    this.query,
    this.onSearchTextChanged,
    this.onSubmit,
    this.onReset,
    this.onMagnifyingGlassTap,
    this.onSuggestionTap,
    this.suggestionsNotifier,
    this.setIsSearching,
    this.setCurrentText,
    this.additionalActions,
    this.autofocus = true,
    this.clearTextButton = true,
    this.searchWhenEmpty = true,
    this.searchInMenu = false,
    this.enableSearch = true,
    this.useNavigationArrows = false,
    this.onNavigationArrowsNext,
    this.onNavigationArrowsPrevious,
    this.totalMatches,
    this.currentMatchIndex,
    this.openOnCreate = false,
    this.center = false,
    this.closeOnSearch = false,
    this.listenToSearchShortcut = false,
    this.expandOnLargeScreen = false,
  });

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();

  @override
  Size get preferredSize =>
      Size.fromHeight(isDesktop() ? kNavigationBarWidth : kToolbarHeight);
}

class _AppSearchBarState extends State<AppSearchBar> {
  /// Largeur du champ de recherche ouvert sur desktop (= largeur du menu de suggestions)
  static const double _kSearchFieldWidth = 500;

  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.query ?? '';
    _isSearching = widget.openOnCreate;
    if (widget.listenToSearchShortcut) {
      SearchFocusService.requests.addListener(_onSearchShortcut);
    }
  }

  /// Champ de recherche déployé en permanence ? (seulement si demandé ET grand écran)
  bool get _isExpanded =>
      widget.expandOnLargeScreen && AppDimensions.isLargeScreen();

  // Ctrl + F : si la barre est repliée sous la loupe, on l'ouvre : elle prend
  // alors le focus via son autofocus. Si elle est déjà déployée, SearchFieldAll
  // prend le focus lui-même.
  void _onSearchShortcut() {
    if (!mounted) return;
    if (!_isExpanded && !_isSearching) _openSearch();
  }

  @override
  void dispose() {
    BackInterceptors.remove(_onSystemBack);
    SearchFocusService.requests.removeListener(_onSearchShortcut);
    _searchController.dispose();
    super.dispose();
  }

  /// Bouton retour Android : ferme la recherche ouverte (seulement si cette page est au premier plan).
  /// Les pages qui s'ouvrent directement en recherche (openOnCreate) gardent leur retour normal.
  bool _onSystemBack() {
    if (!mounted || !_isSearching || _isExpanded) return false;
    if (widget.openOnCreate) return false;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    if (!TickerMode.getNotifier(context).value) return false; // onglet ou page masqué
    _closeSearch();
    return true;
  }

  void _closeSearch() {
    BackInterceptors.remove(_onSystemBack);
    setState(() {
      _isSearching = false;
      widget.setIsSearching?.call(false);
      widget.onReset?.call();
      widget.setCurrentText?.call('');
    });
  }

  void _openSearch() {
    BackInterceptors.add(_onSystemBack);
    setState(() {
      _isSearching = true;
      widget.setIsSearching?.call(true);
      widget.onReset?.call();
      widget.setCurrentText?.call('');
    });
  }

  /// Force un fond de champ adapté au thème (au lieu du blanc par défaut)
  /// pour tous les TextField/InputDecoration situés sous ce widget.
  /// Si SearchFieldWidget / SearchFieldAll codent une couleur en dur
  /// (ex. Colors.white), il faut aussi la corriger dans ces fichiers.
  Widget _withSearchTheme(Widget child) {
    // Desktop : le champ est entièrement Fluent (fond, bordure, focus), on ne le recolore pas.
    if (isDesktop()) {
      return DefaultTextStyle.merge(
        style: TextStyle(color: FluentColors.of(context).text),
        child: child,
      );
    }
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color fill = isDark
        ? const Color(0xFF292929)
        : const Color(0xFFE6E6E6);
    final Color textColor = isDark ? Colors.white : Colors.black87;

    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          filled: true,
          fillColor: fill,
          hintStyle: TextStyle(color: theme.hintColor),
        ),
        textSelectionTheme: theme.textSelectionTheme.copyWith(
          cursorColor: textColor,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: textColor),
        child: child,
      ),
    );
  }

  Widget _buildSearchField(bool isWide, {double? width}) {
    // Mobile : le conteneur a la hauteur EXACTE de l'app bar et le champ une hauteur fixe, centré verticalement
    // (avant, le champ restait calé en haut de la barre alors que la flèche retour était centrée).
    return Container(
      width: width,
      height: isDesktop() ? null : kToolbarHeight,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(vertical: isDesktop() ? AppSpacing.s8 : 0),
      margin: const EdgeInsetsDirectional.only(end: 8),
      child: _withSearchTheme(
        widget.isAppSearch
            ? SearchFieldAll(
                autofocus: isWide && !widget.openOnCreate
                    ? false
                    : widget.autofocus,
                initialText: widget.query,
                center: widget.center,
                onClose: _closeSearch,
                focusOnShortcut: widget.listenToSearchShortcut,
              )
            : SearchFieldWidget(
                controller: _searchController,
                query: '',
                onSearchTextChanged: (text) {
                  if (isWide) {
                    setState(() {
                      _isSearching = text.isNotEmpty;
                      widget.setIsSearching?.call(text.isNotEmpty);
                    });
                  }
                  widget.onSearchTextChanged?.call(text);
                  widget.setCurrentText?.call(text);
                },
                onSuggestionTap: (item) {
                  widget.onSuggestionTap?.call(item);

                  final suggestionItem = item.item as SuggestionItem;
                  final text = suggestionItem.title;

                  if (text.isEmpty) return;

                  // on met le texte qu'on vient de sélectionner
                  _searchController.text = text;
                  widget.setCurrentText?.call(text);

                  if (widget.closeOnSearch && !isWide) {
                    _closeSearch();
                  }
                },
                onSubmit: (item) {
                  if (!widget.searchWhenEmpty && item.toString().isEmpty) {
                    return;
                  }
                  final text = item.toString();
                  if (isWide) {
                    setState(() {
                      _isSearching = text.isNotEmpty;
                      widget.setIsSearching?.call(text.isNotEmpty);
                    });
                  }
                  widget.onSubmit?.call(item.toString());
                  widget.setCurrentText?.call(text);

                  if (widget.closeOnSearch && !isWide) {
                    _closeSearch();
                  }
                },
                onTapOutside: (event) => {},
                onMagnifyingGlassTap: widget.onMagnifyingGlassTap,
                suggestionsNotifier: widget.suggestionsNotifier,
                autofocus: isWide && !widget.openOnCreate
                    ? false
                    : widget.autofocus,
                clearTextButton: widget.clearTextButton,
                useNavigationArrows: widget.useNavigationArrows,
                onNavigationArrowsNext: widget.onNavigationArrowsNext,
                onNavigationArrowsPrevious: widget.onNavigationArrowsPrevious,
                totalMatches: widget.totalMatches,
                currentMatchIndex: widget.currentMatchIndex,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isWide = _isExpanded;

    // MODE MOBILE EN RECHERCHE
    if (!isWide && _isSearching && widget.enableSearch) {
      return MainAppBar(
        // Desktop : le champ reste à droite, à largeur fixe (au lieu de prendre toute la barre)
        titleWidget: isDesktop()
            ? LayoutBuilder(
                builder: (context, constraints) => Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _buildSearchField(
                    isWide,
                    width: constraints.maxWidth.isFinite
                        ? constraints.maxWidth.clamp(0.0, _kSearchFieldWidth)
                        : _kSearchFieldWidth,
                  ),
                ),
              )
            : _buildSearchField(isWide),
        canPop: widget.canPop,
        iconsColor: widget.iconsColor,
        backgroundColor: widget.backgroundColor,
        handleBackPress: () {
          if (widget.openOnCreate &&
              (widget.autofocus || (widget.canPop ?? false))) {
            widget.handleBackPress ??
                GlobalKeyService.mainPageKey.currentState?.handleBack(
                  context,
                );
            return true;
          }
          _closeSearch();
          return false;
        },
      );
    }

    // MODE NORMAL (Desktop avec barre intégrée OU Mobile avec icône)
    return MainAppBar(
      title: widget.title,
      subTitle: widget.subTitle,
      subTitleWidget: widget.subTitleWidget,
      onTitleTap: widget.onTitleTap,
      canPop: widget.canPop,
      handleBackPress: widget.handleBackPress,
      iconsColor: widget.iconsColor,
      backgroundColor: widget.backgroundColor,
      foregroundTint: widget.foregroundTint,
      // Sur Desktop, on injecte le widget de recherche à droite
      desktopSearchWidget: isWide && widget.enableSearch
          ? _buildSearchField(isWide, width: 300)
          : null,
      actions: [
        // Sur Mobile uniquement, on affiche la loupe pour activer le mode recherche
        if (!isWide && widget.enableSearch && !widget.searchInMenu)
          IconTextButton(
            icon: Icon(JwIcons.magnifying_glass),
            text: i18n().action_search,
            onPressed: (context) => _openSearch(),
          ),
        ...?widget.additionalActions,
      ],
    );
  }
}
