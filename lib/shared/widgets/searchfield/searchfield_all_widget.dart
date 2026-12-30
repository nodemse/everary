import 'package:everary/data/databases/history_database.dart';
import 'package:everary/shared/widgets/searchfield/remove_search.dart';
import 'package:everary/features/search/local_search.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/shared/widgets/searchfield/decoration.dart';
import 'package:everary/shared/widgets/searchfield/searchfield.dart';
import 'package:everary/shared/widgets/searchfield/searchfield_list_item.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:string_similarity/string_similarity.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/search_focus_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/search/models/suggestion.dart';
import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/searchfield/searchfield_widget.dart';

class SearchFieldAll extends StatefulWidget {
  final void Function()? onClose;
  final bool? autofocus;
  final String? initialText;
  final bool center;

  /// Écoute Ctrl + F (SearchFocusService) : à activer uniquement sur la barre de l'accueil.
  final bool focusOnShortcut;

  const SearchFieldAll({
    super.key,
    this.onClose,
    this.autofocus,
    this.initialText,
    this.center = false,
    this.focusOnShortcut = false,
  });

  @override
  State<SearchFieldAll> createState() => _SearchFieldAllState();
}

class _SearchFieldAllState extends State<SearchFieldAll> {
  late TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();
  bool _hovered = false;
  bool _focused = false;

  Color? _desktopFill(BuildContext context) {
    if (!isDesktop()) return null;
    final c = FluentColors.of(context);
    return _focused
        ? c.focusFill
        : (_hovered ? c.controlFillHover : c.controlFill);
  }

  List<SuggestionItem> _suggestions = [];
  int _latestRequestId = 0;
  final LocalSearch _local = LocalSearch();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    // Recherches récentes proposées dès l'ouverture du champ
    if (_controller.text.isEmpty) {
      _local.recent().then((items) {
        if (mounted && _controller.text.isEmpty) setState(() => _suggestions = items);
      });
    }
    if (widget.focusOnShortcut) {
      SearchFocusService.requests.addListener(_onFocusRequest);
    }
    _focusNode.addListener(() {
      if (mounted && _focused != _focusNode.hasFocus) {
        setState(() => _focused = _focusNode.hasFocus);
      }
    });
  }

  // Ctrl + F : redonne le focus au champ et sélectionne tout le texte.
  void _onFocusRequest() {
    if (!mounted) return;
    _focusNode.requestFocus();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
  }

  @override
  void dispose() {
    SearchFocusService.requests.removeListener(_onFocusRequest);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  // Largeur du menu de suggestions sur desktop
  static const double _kPopupWidth = 500;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return MouseRegion(
      onEnter: (_) {
        if (isDesktop()) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (isDesktop()) setState(() => _hovered = false);
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (node, event) {
          // Échap dans la recherche : on la ferme (desktop)
          if (isDesktop() &&
              event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.escape) {
            widget.onClose?.call();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Le menu (500 px) est aligné sur le bord gauche du champ quand celui-ci est assez large.
            // Si le champ est plus étroit (ex. 300 px), on le décale vers la gauche pour que
            // son bord droit reste aligné avec celui du champ (avant : -200 en dur, ce qui le
            // faisait sortir de la fenêtre quand le champ occupe toute la barre).
            final double fieldWidth = constraints.maxWidth;
            double dx = 0;
            if (isDesktop() &&
                fieldWidth.isFinite &&
                fieldWidth < _kPopupWidth) {
              dx = widget.center ? -100 : fieldWidth - _kPopupWidth;
            }

            final Widget field = SearchField<SuggestionItem>(
              controller: _controller,
              focusNode: _focusNode,
              animationDuration: const Duration(milliseconds: 200),
              itemHeight: isDesktop() ? 44 : 50,
              autofocus: widget.autofocus ?? true,
              offset: isDesktop() ? Offset(dx, 36) : const Offset(0, kSearchFieldHeight),
              maxSuggestionsInViewPort: 8,
              suggestionState: Suggestion.expand,
              searchInputDecoration: buildSearchInputDecoration(
                context,
                null,
                null,
                true,
                false,
                null,
                null,
                onResetText,
                onSubmitText,
                null,
                desktopFill: _desktopFill(context),
              ),
              suggestionsDecoration: SuggestionDecoration(
                color: isDesktop()
                    ? FluentColors.of(context).flyout
                    : (isDark ? AppColors.grey1F1F1F : AppColors.white),
                borderRadius: BorderRadius.circular(
                  isDesktop() ? FluentRadius.overlay : AppRadius.r8,
                ),
                border: isDesktop()
                    ? Border.all(color: FluentColors.of(context).stroke)
                    : Border.all(style: BorderStyle.none),
                width: isDesktop() ? _kPopupWidth : null,
                // Couleur de la suggestion sélectionnée avec les flèches haut / bas.
                // Sans ça, le package prend Theme.highlightColor, qui est transparent dans le thème Fluent.
                selectionColor: isDesktop()
                    ? FluentColors.of(context).controlFillHover
                    : (isDark ? Colors.white12 : Colors.black12),
              ),
              suggestions: _suggestions.map(_buildSuggestionItem).toList(),
              // La navigation clavier (flèches haut / bas, Entrée) est gérée par le package
              // à partir de la liste renvoyée ici.
              onSearchTextChanged: (text) async {
                final results = await _fetchSuggestions(text);
                // Le widget peut avoir été démonté pendant la requête (ex. navigation
                // vers SearchPage) : on ne construit plus d'items avec le context.
                if (!mounted) return const [];
                return results.map(_buildSuggestionItem).toList();
              },
              onSuggestionTap: _handleTap,
              onSubmit: (text) {
                HistoryDatabase().addSearch(text);
                widget.onClose?.call();
                showPage(SearchPage(query: text));
              },
              onTapOutside: (_) => widget.onClose?.call(),
            );
            // Mobile : hauteur fixe (centrée dans l'app bar par AppSearchBar)
            return isDesktop() ? field : SizedBox(height: kSearchFieldHeight, child: field);
          },
        ),
      ),
    );
  }

  void onResetText() {
    _controller.clear();
    widget.onClose?.call();
  }

  void onSubmitText() {
    HistoryDatabase().addSearch(_controller.text);
    widget.onClose?.call();
    showPage(SearchPage(query: _controller.text));
  }

  /// Item de suggestion au style Fluent (desktop).
  SearchFieldListItem<SuggestionItem> _buildDesktopSuggestionItem(
    SuggestionItem item,
  ) {
    final c = FluentColors.of(context);
    final bool hasSubtitle = item.subtitle?.isNotEmpty ?? false;
    return SearchFieldListItem<SuggestionItem>(
      item.title,
      item: item,
      child: FluentHoverBox(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(FluentRadius.control),
              child: item.image?.isNotEmpty ?? false
                  ? ImageCachedWidget(
                      imageUrl: item.image!,
                      width: 32,
                      height: 32,
                    )
                  : SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(
                        item.icon ?? (item.type == 'bible' ? JwIcons.bible : JwIcons.magnifying_glass),
                        size: 16,
                        color: c.textSecondary,
                      ),
                    ),
            ),
            const SizedBox(width: AppSpacing.s10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(fontSize: 14, color: c.text),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hasSubtitle)
                    Text(
                      item.subtitle!,
                      style: TextStyle(fontSize: 12, color: c.textSecondary),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (item.type == 'video' || item.type == 'audio') ...[
              const SizedBox(width: AppSpacing.s10),
              Icon(
                item.type == 'audio' ? JwIcons.music : JwIcons.video,
                size: 14,
                color: c.textSecondary,
              ),
            ],
            if (item.label != null) ...[
              const SizedBox(width: AppSpacing.s10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: c.controlFill,
                  borderRadius: BorderRadius.circular(FluentRadius.control),
                  border: Border.all(color: c.stroke),
                ),
                child: Text(
                  item.label!,
                  style: TextStyle(fontSize: 11, color: c.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  SearchFieldListItem<SuggestionItem> _buildSuggestionItem(
    SuggestionItem item,
  ) {
    final row = isDesktop() ? _buildDesktopSuggestionItem(item) : _buildMobileSuggestionItem(item);
    if (item.type != 'history') return row;
    void remove() => confirmRemoveSearch(context, item.title, () {
          if (mounted) setState(() => _suggestions = _suggestions.where((s) => s.title != item.title).toList());
        });
    return SearchFieldListItem<SuggestionItem>(
      row.searchKey,
      item: item,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onLongPress: remove, onSecondaryTap: remove, child: row.child),
    );
  }

  SearchFieldListItem<SuggestionItem> _buildMobileSuggestionItem(
    SuggestionItem item,
  ) {
    return SearchFieldListItem<SuggestionItem>(
      item.title,
      item: item,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        child: Row(
          children: [
            Row(
              children: [
                item.image?.isNotEmpty ?? false
                    ? ImageCachedWidget(
                        imageUrl: item.image!,
                        width: 40,
                        height: 40,
                      )
                    : SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          item.icon ?? (item.type == 'bible' ? JwIcons.bible : JwIcons.magnifying_glass),
                          color: Colors.grey,
                        ),
                      ),
                const SizedBox(width: AppSpacing.s10),
              ],
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: item.subtitle?.isNotEmpty ?? false ? 16 : 20,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.subtitle?.isNotEmpty ?? false)
                    Text(
                      item.subtitle!,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (item.type == 'video' || item.type == 'audio')
              const SizedBox(width: AppSpacing.s10),
            if (item.type == 'video' || item.type == 'audio')
              Icon(item.type == 'audio' ? JwIcons.music : JwIcons.video),

            if (item.type == 'wolTopic') const SizedBox(width: AppSpacing.s10),
            if (item.label != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s6,
                  vertical: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey
                      : AppColors.greyC0C0C0,
                ),
                child: Text(
                  item.label!,
                  style: const TextStyle(color: AppColors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Propositions du site, sans retarder les résultats de l'appareil (abandonnées après 2 secondes).
  Future<List<SuggestionItem>> _onlineSuggestions(String query, MepsLanguage language) async {
    try {
      final response = await JwApi.httpGetUri(JwApi.wolSuggestionsUri(language: language, query: query))
          .timeout(const Duration(seconds: 2));
      if (response.statusCode != 200) return [];
      return [
        for (final item in (response.data['items'] as List).take(2))
          if (item['type'] != 2)
            SuggestionItem(
              type: item['type'] == 1
                  ? 'bible'
                  : item['type'] == 3
                  ? 'wolTopic'
                  : 'word',
              query: item['query'],
              title: item['caption'],
              label: item['label'],
            ),
      ];
    } catch (e) {
      AppLogger.logger.w('Suggestions en ligne : $e');
      return [];
    }
  }

  Future<List<SuggestionItem>> _fetchSuggestions(String query) async {
    final trimmedQuery = query.trim();
    final requestId = ++_latestRequestId;

    final List<SuggestionItem> newSuggestions = await _local.search(query);
    if (trimmedQuery.isEmpty) {
      if (mounted && requestId == _latestRequestId) setState(() => _suggestions = newSuggestions);
      return newSuggestions;
    }

    String normalizedQuery = normalize(query).toLowerCase();
    MepsLanguage mepsLanguage = EverarySettings().libraryLanguage.value;
    final online = _onlineSuggestions(query, mepsLanguage);

    // 🔎 Recherches dans les publications téléchargées avec sujets
    final pubsWithTopics = PublicationRepository()
        .getAllDownloadedPublications()
        .where(
          (pub) =>
              (pub.hasTopics || pub.hasHeading) &&
              pub.mepsLanguage.symbol == mepsLanguage.symbol,
        )
        .toList();

    for (final pub in pubsWithTopics) {
      // Base de la publication : celle du documentsManager (rouverte si fermée), sinon une connexion
      // PRIVÉE (singleInstance: false) fermée à la fin. Avec la connexion partagée par défaut, la
      // recherche d'une frappe qui la fermait coupait celle de la frappe suivante encore en cours
      // (« This database has already been closed »).
      final manager = pub.documentsManager;
      Database? privateDb;
      try {
        final Database db;
        if (manager != null) {
          if (!manager.database.isOpen) {
            manager.database = await openReadOnlyDatabase(pub.databasePath!);
          }
          db = manager.database;
        } else {
          db = privateDb = await openReadOnlyDatabase(pub.databasePath!, singleInstance: false);
        }
  
        if (pub.hasHeading) {
          final sqlColumn = buildAccentInsensitiveQuery('Child.Title');
          final headings = await db.rawQuery(
            '''
              SELECT 
                Child.DisplayTitle, 
                Parent.DisplayTitle AS ParentTitle,
                Child.BeginParagraphOrdinal, 
                Child.EndParagraphOrdinal, 
                Child.ContentEndParagraphOrdinal, 
                Document.MepsDocumentId
              FROM Heading AS Child
              INNER JOIN Document ON Child.DocumentId = Document.DocumentId
              LEFT JOIN Heading AS Parent ON Child.ParentHeadingId = Parent.HeadingId
              WHERE $sqlColumn LIKE ?
            ''',
            ['%$normalizedQuery%'],
          );
  
          if (headings.isNotEmpty && requestId == _latestRequestId) {
            final headingsList = List<Map<String, dynamic>>.from(headings);
  
            headingsList.sort((a, b) {
              final s1 = normalize(a['DisplayTitle'] as String);
              final s2 = normalize(b['DisplayTitle'] as String);
              final scoreA = StringSimilarity.compareTwoStrings(
                normalizedQuery,
                s1,
              );
              final scoreB = StringSimilarity.compareTwoStrings(
                normalizedQuery,
                s2,
              );
              return scoreB.compareTo(scoreA);
            });
  
            newSuggestions.add(
              SuggestionItem(
                type: 'heading',
                query: headingsList.first['MepsDocumentId'],
                startParagraphId: headingsList.first['BeginParagraphOrdinal'],
                endParagraphId: headingsList.first['EndParagraphOrdinal'],
                title: headingsList.first['DisplayTitle'] as String,
                image: pub.imageSqr,
                subtitle: headingsList.first['ParentTitle'] != null
                    ? '${pub.getShortTitle()} • ${headingsList.first['ParentTitle']}'
                    : pub.getShortTitle(),
                label: i18n().search_suggestions_topics,
              ),
            );
          }
        } else if (pub.hasTopics) {
          final sqlColumn = buildAccentInsensitiveQuery('Topic.Topic');
          final topics = await db.rawQuery(
            '''
            SELECT Topic.DisplayTopic, Document.MepsDocumentId
            FROM Topic
            LEFT JOIN TopicDocument ON Topic.TopicId = TopicDocument.TopicId
            LEFT JOIN Document ON TopicDocument.DocumentId = Document.DocumentId
            WHERE $sqlColumn LIKE ?
          ''',
            ['%$normalizedQuery%'],
          ); // recherche insensible à la casse
  
          if (topics.isNotEmpty && requestId == _latestRequestId) {
            final topicsList = List<Map<String, dynamic>>.from(topics);
  
            topicsList.sort((a, b) {
              final s1 = normalize(a['DisplayTopic'] as String);
              final s2 = normalize(b['DisplayTopic'] as String);
              final scoreA = StringSimilarity.compareTwoStrings(
                normalizedQuery,
                s1,
              );
              final scoreB = StringSimilarity.compareTwoStrings(
                normalizedQuery,
                s2,
              );
              return scoreB.compareTo(scoreA);
            });
  
            newSuggestions.add(
              SuggestionItem(
                type: 'topic',
                query: topicsList.first['MepsDocumentId'],
                title: topicsList.first['DisplayTopic'] as String,
                image: pub.imageSqr,
                subtitle: pub.getShortTitle(),
                label: i18n().search_suggestions_topics,
              ),
            );
          }
        }
  
      } on DatabaseException catch (e) {
        // Base fermée par une autre page pendant la requête : on ignore cette publication pour cette frappe.
        AppLogger.logger.w('Suggestions ignorées pour ${pub.keySymbol} : $e');
      } finally {
        await privateDb?.close();
      }
    }

    // 📘 Recherche dans le catalogue principal
    final pubResults = await CatalogDatabase().fetchPubs(
      trimmedQuery,
      mepsLanguage,
      limit: 6,
    );
    final pubs = PublicationRepository()
        .getAllDownloadedPublications()
        .where(
          (pub) =>
              pub.mepsLanguage.symbol == mepsLanguage.symbol &&
              (pub.title.toLowerCase().contains(normalizedQuery) ||
                  pub.category.getName().toLowerCase().contains(
                    normalizedQuery,
                  ) ||
                  pub.keySymbol.toLowerCase().contains(normalizedQuery) ||
                  pub.symbol.toLowerCase().contains(normalizedQuery) ||
                  pub.year.toString().contains(normalizedQuery)),
        )
        .toList()
        .take(6);

    for (var pub in pubs) {
      if (!pubResults.contains(pub)) {
        pubResults.add(pub);
      }
    }

    for (var pub in pubResults) {
      newSuggestions.add(
        SuggestionItem(
          type: 'publication',
          query: pub.keySymbol,
          title: pub.getShortTitle(),
          image: pub.networkImageSqr ?? pub.imageSqr,
          subtitle: pub.category.getName(),
        ),
      );
    }

    // 🎵 Recherche dans les médias SQL
    final List<Media> mediaList = await MediatorDatabase()
        .searchMediaWithCategory(trimmedQuery, mepsLanguage.symbol);

    if (requestId == _latestRequestId) {
      for (final media in mediaList) {
        if (media is Audio) {
          newSuggestions.add(
            SuggestionItem(
              type: 'audio',
              query: media,
              title: media.title,
              image:
                  media.images?.squareImageUrl ??
                  media.images?.squareFullSizeImageUrl,
              subtitle: media.getCategoryName(),
            ),
          );
        } else {
          newSuggestions.add(
            SuggestionItem(
              type: 'video',
              query: media,
              title: media.title,
              image:
                  media.images?.squareImageUrl ??
                  media.images?.squareFullSizeImageUrl,
              subtitle: media.getCategoryName(),
            ),
          );
        }
      }
    }

    newSuggestions.addAll(await online);

    if (mounted && requestId == _latestRequestId) {
      setState(() => _suggestions = newSuggestions);
      return newSuggestions;
    }

    // Requête dépassée par une plus récente : on garde ce qui est affiché
    return _suggestions;
  }

  void _handleTap(SearchFieldListItem<SuggestionItem> item) async {
    widget.onClose?.call();

    SuggestionItem? selected = item.item;
    if (selected == null) return;
    await HistoryDatabase().addSearch(selected.title);
    BuildContext context = GlobalKeyService.mainPageKey.currentState!
        .getCurrentState()
        .context;

    if (selected.type == 'bible') {
      MepsLanguage mepsLanguage = EverarySettings().libraryLanguage.value;
      Uri bibleLink = JwApi.wolBibleUri(
        language: mepsLanguage,
        query: selected.query,
      );

      final response = await JwApi.httpGetUri(bibleLink);

      if (response.statusCode == 200) {
        // 1. On récupère la liste 'items'
        final items = response.data['items'] as List;
        if (items.isNotEmpty) {
          final firstItem = items.first;

          // 2. 'results' est une liste de listes.
          // Ton JSON montre : "results": [ [ { ... } ] ]
          final resultsOuter = firstItem['results'] as List;

          if (resultsOuter.isNotEmpty) {
            final resultsInner = resultsOuter.first as List;

            if (resultsInner.isNotEmpty) {
              // 3. C'est ici que se trouve ton objet final
              final data = resultsInner.first;

              final book = data['book'];
              final firstChapter = data['first_chapter'];
              final firstVerse = data['first_verse'];
              //final lastChapter = data['last_chapter'];
              final lastVerse = data['last_verse'];

              Publication? currentBible = PublicationRepository()
                  .getLookUpBible();
              if (currentBible != null) {
                showChapterView(
                  context,
                  currentBible.keySymbol,
                  currentBible.mepsLanguage.languageId,
                  book,
                  firstChapter,
                  firstVerseNumber: firstVerse,
                  lastVerseNumber: lastVerse,
                );
              }
            }
          }
        }
      }
    }

    switch (selected.type) {
      case 'verse':
        await (selected.query as BibleRef).open();
      case 'feature':
        showPage((selected.query as Widget Function())());
      case 'history':
        showPage(SearchPage(query: selected.query as String));
      case 'topic':
        await showDocumentPage(
          context,
          selected.query,
          EverarySettings().libraryLanguage.value.languageId,
        );
        break;
      case 'heading':
        await showDocumentPage(
          context,
          selected.query,
          EverarySettings().libraryLanguage.value.languageId,
          startParagraphId: selected.startParagraphId,
          endParagraphId: selected.endParagraphId,
        );
        break;
      case 'bible':
        break;
      case 'publication':
        final publication = await CatalogDatabase().searchPub(
          selected.query,
          0,
          EverarySettings().libraryLanguage.value.languageId,
        );
        if (publication != null) {
          publication.showMenu(context);
        } else {
          showErrorDialog(
            context,
            i18n().message_file_missing_pub_title,
            "Aucune publications ${selected.query} n'a pu être trouvée.",
          );
        }
        break;
      case 'audio' || 'video' || 'media':
        selected.query.showPlayer(context);
        break;
      default:
        showPage(SearchPage(query: selected.query));
    }
  }
}
