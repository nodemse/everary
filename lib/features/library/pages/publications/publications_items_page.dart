import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/features/jwhub/jwhub_publication.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_docs_page.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/library/controllers/publications_items_controller.dart';
import 'package:everary/features/library/widgets/rectangle_pdf_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class PublicationsItemsPage extends StatefulWidget {
  final PublicationCategory category;
  final MepsLanguage mepsLanguage;
  final int? year;

  const PublicationsItemsPage({super.key, required this.category, required this.mepsLanguage, this.year});

  @override
  State<PublicationsItemsPage> createState() => _PublicationsItemsPageState();
}

class _PublicationsItemsPageState extends State<PublicationsItemsPage> {
  late final PublicationsItemsController _model;
  final _pageTitle = ValueNotifier<String>('');
  Timer? _searchDebounce;
  final _query = ValueNotifier<String>('');

  /// Catégorie identique de JW Documents, si le compte est connecté.
  late final JwDocsCategory? _docs = JwHubService.instance.isConnected
      ? kJwDocsCategories.where((c) => c.categoryId == widget.category.id).firstOrNull
      : null;

  @override
  void initState() {
    super.initState();
    _model = PublicationsItemsController(
      category: widget.category,
      year: widget.year,
      mepsLanguage: widget.mepsLanguage,
    );
    _loadTitle();
    _model.loadItems();
    PdfPublicationsDatabase().revision.addListener(_onPdfsChanged);
  }

  void _onPdfsChanged() => _model.loadItems();

  @override
  void dispose() {
    PdfPublicationsDatabase().revision.removeListener(_onPdfsChanged);
    _searchDebounce?.cancel();
    _pageTitle.dispose();
    _query.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _loadTitle() async {
    final MepsLanguage language = _model.mepsLanguage ?? widget.mepsLanguage;

    if (widget.year != null) {
      _pageTitle.value = formatYear(widget.year!, localeCode: language.getSafeLocale());
    } else {
      final title = await widget.category.getNameAsync(language.getSafeLocale());
      if (mounted) _pageTitle.value = title;
    }
  }

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 150), () {
      _model.filterPublications(text);
      _query.value = text;
    });
  }

  void _onSearchSubmit(String text) {
    _searchDebounce?.cancel();
    _model.filterPublications(text);
    _query.value = text;
  }

  Future<void> _downloadAll(Iterable<Publication> publications) async {
    // Vérification globale de la connexion : un seul dialog pour tout le lot
    if (!await hasInternetConnection(context: context, type: 'download')) return;
    if (!mounted) return;

    for (final publication in publications) {
      if (!publication.isDownloadedNotifier.value) {
        publication.download(context, skipConnectionCheck: true);
      }
    }
  }

  /// Libellé du lien de tri affiché en tête de liste.
  late String _sortLabel = widget.year != null ? 'Année' : 'Titre';

  void _showSortMenu(BuildContext anchorContext) {
    final bool hasYear = widget.year != null;

    final List<PopupMenuEntry<String>> menuItems = [
      if (!hasYear) ...[
        AppPopupMenuItem(value: 'title_asc', child: menuRow(JwIcons.text_capital_a, Text(i18n().label_sort_title_asc))),
        AppPopupMenuItem(value: 'title_desc', child: menuRow(JwIcons.text_capital_a, Text(i18n().label_sort_title_desc))),
        const PopupMenuDivider(),
      ],
      AppPopupMenuItem(value: 'year_desc', child: menuRow(JwIcons.calendar, Text(i18n().label_sort_year_desc))),
      AppPopupMenuItem(value: 'year_asc', child: menuRow(JwIcons.calendar, Text(i18n().label_sort_year_asc))),
      if (!hasYear) ...[
        const PopupMenuDivider(),
        AppPopupMenuItem(value: 'symbol_asc', child: menuRow(JwIcons.tag, Text(i18n().label_sort_symbol_asc))),
        AppPopupMenuItem(value: 'symbol_desc', child: menuRow(JwIcons.tag, Text(i18n().label_sort_symbol_desc))),
      ],
    ];

    final RenderBox button = anchorContext.findRenderObject() as RenderBox;
    final RenderBox overlay = Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;

    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<String>(context: context, elevation: 8.0, items: menuItems, position: position).then((value) {
      if (value == null || !mounted) return;
      _model.sortPublications(value);
      setState(() => _sortLabel = value.startsWith('title') ? 'Titre' : value.startsWith('year') ? 'Année' : 'Symbole');
    });
  }

  PageLayout _organizeLayout() => _sectionLayout(_model, widget.category.id, {
    ..._model.filteredPublications.keys,
    ..._model.filteredPdfs.keys,
  });

  @override
  Widget build(BuildContext context) {
    // L'app bar ne dépend que du titre ; le corps écoute lui-même le modèle.
    return ValueListenableBuilder<String>(
      valueListenable: _pageTitle,
      builder: (context, title, _) {
        return AppPage(
          appBar: AppSearchBar(
            title: title,
            subTitle: _model.mepsLanguage?.vernacularName ?? widget.mepsLanguage.vernacularName,
            onSearchTextChanged: _onSearchChanged,
            onSubmit: _onSearchSubmit,
            onReset: () => _onSearchSubmit(''),
            setIsSearching: _model.setIsSearching,
            additionalActions: [
              IconTextButton(
                icon: const Icon(JwIcons.language),
                text: i18n().action_languages,
                onPressed: (anchorContext) {
                  showLanguageDialog(
                    context,
                    firstSelectedLanguage: _model.currentMepsLanguage?.symbol ?? widget.mepsLanguage.symbol,
                    type: 'publication',
                  ).then((language) async {
                    if (language != null) {
                      await _model.loadItems(mepsLanguageMap: language);
                      _loadTitle();
                    }
                  });
                },
              ),
              IconTextButton(
                icon: const Icon(JwIcons.list_numbered),
                text: i18n().section_organize,
                inMenu: true,
                onPressed: (anchorContext) => showPage(CustomizeLayoutPage(_organizeLayout())),
              ),
              IconTextButton(
                icon: const Icon(JwIcons.arrow_circular_left_clock),
                text: i18n().action_history,
                inMenu: true,
                onPressed: (anchorContext) => HistoryDatabase().showHistoryDialog(context),
              ),
              IconTextButton(
                icon: const Icon(JwIcons.cloud_arrow_down),
                text: i18n().action_download_all,
                inMenu: true,
                onPressed: (anchorContext) =>
                    _downloadAll(_model.filteredPublications.values.expand((list) => list)),
              ),
              IconTextButton(
                icon: const Icon(JwIcons.publications_pile),
                text: i18n().action_import_publication,
                inMenu: true,
                // Contexte de la PAGE (pas celui du bouton) : si l'action est dans le menu « … »,
                // ce menu est fermé au retour du sélecteur de fichiers et son contexte n'existe plus.
                onPressed: (anchorContext) => importPublicationFiles(
                  context,
                  category: widget.category,
                  year: widget.year,
                  onImported: () => _model.loadItems(),
                ),
              ),
            ],
          ),
          body: CenteredMaxWidth(
            child: _docs == null
                ? _body(null, null)
                : JwDocsLoader(url: _docs.url, builder: (context, data, status) => _body(data, status)),
          ),
        );
      },
    );
  }

  Widget _body(JwDocsData? online, Widget? onlineStatus) => ValueListenableBuilder<String>(
        valueListenable: _query,
        builder: (context, query, _) => _PublicationsItemsBody(
          itemsController: _model,
          fallbackLanguage: widget.mepsLanguage,
          icon: widget.category.icon,
          categoryId: widget.category.id,
          onDownloadAll: _downloadAll,
          online: online,
          onlineStatus: onlineStatus,
          query: query,
          sortLabel: _sortLabel,
          onSort: _showSortMenu,
        ),
      );
}

/// Place par défaut d'une rubrique : la principale, les invitations, les anciennes, puis le reste.
int _sectionRank(PublicationAttribute attribute) => switch (attribute.id) {
  0 => 0,
  58 => 1,
  32 => 2,
  _ => 3 + attribute.id,
};

PageLayout _sectionLayout(PublicationsItemsController controller, int categoryId, Iterable<PublicationAttribute> present) {
  final sorted = present.toList()..sort((a, b) => _sectionRank(a).compareTo(_sectionRank(b)));
  return PageLayout.publications(categoryId, controller.category.getName(), {
    for (final a in sorted) '${a.id}': a.id == 0 ? i18n().section_main : controller.attributeName(a),
  });
}

// --- CORPS ---

class _PublicationsItemsBody extends StatelessWidget {
  final PublicationsItemsController itemsController;
  final MepsLanguage fallbackLanguage;
  final IconData? icon;
  final int categoryId;
  final Future<void> Function(Iterable<Publication>) onDownloadAll;
  final JwDocsData? online;
  final Widget? onlineStatus;
  final String query;
  final String sortLabel;
  final void Function(BuildContext) onSort;

  const _PublicationsItemsBody({
    required this.itemsController,
    required this.fallbackLanguage,
    required this.icon,
    required this.categoryId,
    required this.onDownloadAll,
    required this.sortLabel,
    required this.onSort,
    this.online,
    this.onlineStatus,
    this.query = '',
  });

  @override
  Widget build(BuildContext context) {
    final bool isRtl = itemsController.mepsLanguage?.isRtl ?? fallbackLanguage.isRtl;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: ListenableBuilder(
        // Le contrôleur se re-notifie lui-même quand une publication est téléchargée / supprimée
        listenable: Listenable.merge([itemsController, _sectionLayout(itemsController, categoryId, const []).changes]),
        builder: (context, _) {
          if (itemsController.isLoading) {
            return getLoadingWidget(Theme.of(context).primaryColor);
          }

          // Masque les éléments ni téléchargés ni catalogués
          final Map<PublicationAttribute, List<Publication>> displayMap = {};
          itemsController.filteredPublications.forEach((attribute, list) {
            final visible = list.where(itemsController.isVisible).toList(growable: false);
            if (visible.isNotEmpty) displayMap[attribute] = visible;
          });
          final Map<PublicationAttribute, List<PdfPublication>> pdfMap = itemsController.filteredPdfs;

          // Entrées JW Documents : rangées avec la section de même titre, et masquées
          // quand la publication (même code) est déjà téléchargée
          final owned = <String>{
            for (final list in itemsController.filteredPublications.values)
              for (final pub in list)
                if (pub.isDownloadedNotifier.value) pub.keySymbol.toLowerCase(),
            for (final list in pdfMap.values)
              for (final pdf in list) pdf.keySymbol.toLowerCase(),
          };
          String normalize(String value) => value.trim().toLowerCase().replaceAll('’', "'");
          final search = query.trim().toLowerCase();
          final Map<String, ({String title, List<JwDocsItem> items})> jwSections = {};
          for (final section in online?.sections ?? const <JwDocsSection>[]) {
            for (final item in section.items) {
              if (owned.contains(item.code.toLowerCase())) continue;
              if (search.isNotEmpty && !'${item.title} ${item.code}'.toLowerCase().contains(search)) continue;
              jwSections.putIfAbsent(normalize(section.title), () => (title: section.title, items: [])).items.add(item);
            }
          }

          // Une publication en ligne non téléchargée laisse sa place à l'entrée JW de même code
          final jwCodes = {for (final section in jwSections.values) for (final item in section.items) item.code.toLowerCase()};
          for (final attribute in displayMap.keys.toList()) {
            displayMap[attribute] = [
              for (final pub in displayMap[attribute]!)
                if (pub.isDownloadedNotifier.value || !jwCodes.contains(pub.keySymbol.toLowerCase())) pub,
            ];
            if (displayMap[attribute]!.isEmpty) displayMap.remove(attribute);
          }

          // Ordre de JW Library par défaut, puis celui choisi par l'utilisateur
          final byId = {for (final a in {...displayMap.keys, ...pdfMap.keys}) a.id: a};
          final layoutState = _sectionLayout(itemsController, categoryId, byId.values).load();
          final List<PublicationAttribute> sections = [
            for (final id in layoutState.order)
              if (!layoutState.hidden.contains(id) || itemsController.isSearching) byId[int.parse(id)]!,
          ];

          if (sections.isEmpty && onlineStatus == null) {
            return emptyStateWidget(
              itemsController.isSearching ? i18n().search_results_none : i18n().message_no_items_publications,
              icon ?? JwIcons.publications_pile,
            );
          }

          // Rien encore à montrer pendant la lecture de JW Documents : chargement au centre de l'écran
          if (sections.isEmpty && jwSections.isEmpty && online == null) return Center(child: onlineStatus);

          return LayoutBuilder(
            builder: (context, constraints) {
              final double contentPadding = AppDimensions.getContentPadding();
              final double itemSpacing = AppDimensions.itemSpacing();
              final double itemHeight = AppDimensions.itemHeight();

              const int rawCount = 1; // une colonne, comme JW Library
              final int crossAxisCount = rawCount > 0 ? rawCount : 1;

              // Hauteur fixe : layout de la grille nettement moins coûteux qu'un aspect ratio
              final delegate = SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: itemSpacing,
                crossAxisSpacing: itemSpacing,
                mainAxisExtent: itemHeight,
              );

              final List<Widget> slivers = [];

              for (final attribute in sections) {
                final List<Publication> publicationList = displayMap[attribute] ?? const [];
                final List<PdfPublication> pdfList = pdfMap[attribute] ?? const [];

                final jwSection = jwSections.remove(attribute.id == 0 ? '' : normalize(itemsController.attributeName(attribute)));
                final List<JwDocsItem> jwItems = jwSection?.items ?? const [];

                if (attribute.id != 0) {
                  slivers.add(
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: contentPadding),
                        child: _SectionHeader(
                          title: itemsController.attributeName(attribute),
                          publications: publicationList,
                          onDownloadAll: onDownloadAll,
                        ),
                      ),
                    ),
                  );
                }

                slivers.add(
                  SliverPadding(
                    padding: EdgeInsets.only(
                      top: attribute.id == 0 ? contentPadding : 0,
                      bottom: contentPadding,
                      left: contentPadding,
                      right: contentPadding,
                    ),
                    sliver: SliverGrid.builder(
                      itemCount: publicationList.length + pdfList.length + jwItems.length,
                      gridDelegate: delegate,
                      addAutomaticKeepAlives: false,
                      itemBuilder: (context, index) {
                        if (index >= publicationList.length + pdfList.length) {
                          final item = jwItems[index - publicationList.length - pdfList.length];
                          return RectanglePublicationItem(key: ValueKey(item.url), publication: JwDocsPublication.of(url: item.url, title: item.title, code: item.code, categoryId: categoryId, section: jwSection!.title));
                        }
                        if (index >= publicationList.length) {
                          final pdf = pdfList[index - publicationList.length];
                          return RectanglePdfItem(key: ValueKey('pdf|${pdf.id}'), pdf: pdf);
                        }
                        final pub = publicationList[index];
                        return RectanglePublicationItem(
                          key: ValueKey('${pub.keySymbol}|${pub.issueTagNumber}|${pub.mepsLanguage.languageId}'),
                          publication: pub,
                        );
                      },
                    ),
                  ),
                );
              }

              // Sections JW sans équivalent parmi les publications
              slivers.addAll(jwDocsSlivers(
                context,
                [for (final section in jwSections.values) JwDocsSection(section.title, section.items)],
                icon ?? JwIcons.publications_pile,
                categoryId,
              ));
              if (onlineStatus != null && online == null) slivers.add(SliverToBoxAdapter(child: onlineStatus));

              slivers.insert(
                0,
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(contentPadding, 10, contentPadding, 0),
                    child: _SortLink(label: sortLabel, onTap: onSort),
                  ),
                ),
              );

              return CustomScrollView(slivers: slivers);
            },
          );
        },
      ),
    );
  }
}

/// « ↑↓ Titre » en tête de liste, comme JW Library.
class _SortLink extends StatelessWidget {
  final String label;
  final void Function(BuildContext) onTap;

  const _SortLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color link = Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Builder(
        builder: (anchor) => InkWell(
          onTap: () => onTap(anchor),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(JwIcons.arrows_up_down, size: 16, color: link),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(fontSize: 14, color: link)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// En-tête de section : seul le bouton de téléchargement se reconstruit
/// quand l'état de téléchargement d'une publication de la section change.
class _SectionHeader extends StatelessWidget {
  final String title;
  final List<Publication> publications;
  final Future<void> Function(Iterable<Publication>) onDownloadAll;

  const _SectionHeader({
    required this.title,
    required this.publications,
    required this.onDownloadAll,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    // Nouveau design : titre de section aligné sur les autres pages (20), filet de séparation au-dessus,
    // bouton « tout télécharger » aux couleurs du thème.
    
    final Color accent = Theme.of(context).primaryColor;

    return Container(
      margin: EdgeInsets.only(top: AppSpacing.s20, bottom: AppSpacing.s8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.white : AppColors.black,
              ),
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge(publications.map((p) => p.isDownloadedNotifier).toList(growable: false)),
            builder: (context, _) {
              if (!publications.any((p) => !p.isDownloadedNotifier.value)) {
                return const SizedBox.shrink();
              }
              return IconButton(
                icon: Icon(JwIcons.cloud_arrow_down, color: accent),
                visualDensity: VisualDensity.compact,
                tooltip: i18n().action_download_all,
                onPressed: () => onDownloadAll(publications),
              );
            },
          ),
        ],
      ),
    );
  }
}
