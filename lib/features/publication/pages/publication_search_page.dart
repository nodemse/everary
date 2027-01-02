import 'package:everary/app/services/system/new_window.dart';
import 'package:everary/core/utils/search_utils.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:html/parser.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/publication/controllers/publication_search_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/core/uri/jworg_uri.dart';

class PublicationSearchPage extends StatefulWidget {
  final String query;
  final Publication publication;

  const PublicationSearchPage({super.key, required this.query, required this.publication});

  @override
  _PublicationSearchPageState createState() => _PublicationSearchPageState();
}

class _PublicationSearchPageState extends State<PublicationSearchPage> with SingleTickerProviderStateMixin {
  late PublicationSearchController _model;
  String _query = "";
  bool _isExactMatch = false;
  int _searchScope = 0;
  int _sortMode = 1;

  final Map<int, bool> _expandedDocuments = {};

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _query = widget.query;
    _model = PublicationSearchController(widget.publication);
    searchQuery(_query, newSearch: true);
  }

  Future<void> searchQuery(String query, {bool newSearch = false, bool isExactMatch = false, int searchScope = 0, int sortMode = 1}) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _query = query;
      _isExactMatch = isExactMatch;
      _searchScope = searchScope;
      _sortMode = sortMode;
    });

    try {
      if (widget.publication.isBible()) {
        await Future.wait([
          _model.searchBibleVerses(query, _isExactMatch, newSearch: newSearch),
          _model.searchDocuments(query, _searchScope, newSearch: newSearch),
        ]);
        _model.sortVerses(_sortMode);
      } else {
        await _model.searchDocuments(query, _searchScope, newSearch: newSearch);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _expandedDocuments.clear();
        });
      }
    }
  }

  // --- UI BUILDERS (VERSES & DOCUMENTS) ---

  Widget _buildResultsList({required bool showVerses}) {
    if (_isLoading) {
      return Center(child: getLoadingWidget(Theme.of(context).primaryColor));
    }

    final results = showVerses ? _model.verses : _model.documents;
    final totalOccurrences = showVerses ? _model.nbWordResultsInVerses : _model.nbWordResultsInDocuments;
    
    final double contentPadding = AppDimensions.getContentPadding();

    return LayoutBuilder(
      builder: (context, constraints) {
        // Logique de grille pour les versets après 600px
        final bool isGridMode = constraints.maxWidth >= kLargeScreenWidth;
        final int crossAxisCount = (constraints.maxWidth / 325).floor().clamp(1, 6);

        final List<List<dynamic>> rows = [];
        for (var i = 0; i < results.length; i += crossAxisCount) {
          rows.add(results.sublist(i, (i + crossAxisCount > results.length) ? results.length : i + crossAxisCount));
        }

        return CustomScrollView(
          slivers: [
            // Header (remplace index 0)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: contentPadding),
              sliver: SliverToBoxAdapter(
                child: _buildHeader(totalOccurrences, showVerses),
              ),
            ),

            // État vide
            if (results.isEmpty)
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: contentPadding),
                sliver: SliverToBoxAdapter(child: _buildEmptyState()),
              ),

            // Liste ou Grille des résultats
            if (results.isNotEmpty)
              SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: contentPadding),
              sliver: isGridMode
                  ? SliverMasonryGrid.count(
                    crossAxisCount: crossAxisCount, // Votre logique actuelle
                    mainAxisSpacing: 4.0,
                    crossAxisSpacing: 4.0,
                    childCount: results.length,
                    itemBuilder: (context, index) {
                      final item = results[index];
                      // Ici, chaque carte prendra la hauteur nécessaire à son contenu, 
                      // sans que vous ayez besoin de forcer une hauteur égale manuellement.
                      return showVerses ? _buildVerseItem(item) : _buildDocumentItem(item, openDocumentDialog: true);
                    },
                  )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                        child: showVerses ? _buildVerseItem(results[index]) : _buildDocumentItem(results[index]),
                      );
                    },
                    childCount: results.length,
                  ),
                ),
              ),

            // Espacement final
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s10)),
          ],
        );
      },
    );
  }

  Widget _buildHeader(int totalResults, bool isVerseTab) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  totalResults == 0
                      ? i18n().search_results_none
                      : totalResults == 1
                          ? i18n().search_results_occurence
                          : i18n().search_results_occurences(formatNumber(totalResults)),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              if(!isVerseTab)
                AppDropdownMenu<int>(
                  initialSelection: _searchScope,
                  enableSearch: false,
                  selectOnly: true,
                  dropdownMenuEntries: [
                    DropdownMenuEntry(value: 0, label: i18n().search_scope_article),
                    DropdownMenuEntry(value: 1, label: i18n().search_scope_paragraph),
                    DropdownMenuEntry(value: 2, label: i18n().search_scope_sentence),
                  ],
                  onSelected: (int? newValue) {
                    if (newValue != null) {
                      searchQuery(_query, newSearch: false, searchScope: newValue, sortMode: _sortMode);
                    }
                  },
                ),
              if(isVerseTab)
                Row(
                  children: [
                    Checkbox(
                      value: _isExactMatch,
                      onChanged: (bool? value) {
                        searchQuery(_query, newSearch: false, isExactMatch: value ?? false, sortMode: _sortMode);
                      },
                    ),
                    Text(i18n().search_match_exact_phrase),
                  ],
                ),
            ],
          ),

          if(isVerseTab)
            Align(
              alignment: Alignment.centerRight,
              child: AppDropdownMenu<int>(
                initialSelection: _sortMode,
                enableSearch: false,
                selectOnly: true,
                dropdownMenuEntries: [
                  DropdownMenuEntry(value: 0, label: i18n().search_results_per_chronological),
                  DropdownMenuEntry(value: 1, label: i18n().search_results_per_top_verses),
                  DropdownMenuEntry(value: 2, label: i18n().search_results_per_occurences),
                ],
                onSelected: (int? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _sortMode = newValue;
                      _model.sortVerses(_sortMode);
                    });
                  }
                },
              )
            )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Center(
        child: Column(
          children: [
            Icon(JwIcons.magnifying_glass, size: 60, color: Theme.of(context).hintColor),
            const SizedBox(height: AppSpacing.s20),
            Text(
              i18n().message_no_topics_found,
              style: TextStyle(fontSize: 18, color: Theme.of(context).hintColor),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // --- LOGIQUE D'AFFICHAGE DES ITEMS ---

  Widget _buildDocumentItem(Map<String, dynamic> doc, {bool openDocumentDialog = false}) {
    final docId = doc['mepsDocumentId'] as int;
    final bool isExpanded = _expandedDocuments[docId] ?? false;
    final List<dynamic> paragraphs = (doc['paragraphs'] as List?) ?? [];
    final int occurrences = doc['occurrences'] ?? 0;

    final document = widget.publication.documentsManager?.getDocumentFromMepsDocumentId(docId);
    final content = document?.content;
    if(content == null) return const SizedBox.shrink();
    final decodedContent = decodeBlobParagraph(content, widget.publication.hash!);

    final Color highlightColor = Theme.of(context).brightness == Brightness.dark ? AppColors.yellow86761E : AppColors.yellowFFF9BB;
    final Color textColor = Theme.of(context).brightness == Brightness.dark ? Colors.white : AppColors.grey292929;
    final Color linkColor = Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final Color subtitleColor = Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey111111;

    const TextStyle baseTextStyle = TextStyle(fontSize: 16.5, fontFamily: 'NotoSans', height: 1.3);
    const TextStyle boldTextStyle = TextStyle(fontSize: 16.5, fontFamily: 'NotoSans', fontWeight: FontWeight.bold, height: 1.3);

    return Card(
      color: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      margin: const EdgeInsets.symmetric(vertical: 0),
      elevation: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 8, 4, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        doc['title'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: linkColor),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    if (occurrences > 0)
                      Text(
                        occurrences == 1 ? i18n().search_results_occurence : i18n().search_results_occurences(formatNumber(occurrences)),
                        style: TextStyle(fontSize: 13, color: subtitleColor),
                      ),
                    _buildPopupMenu(doc['title'], docId),
                  ],
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (paragraphs.isEmpty) return const SizedBox.shrink();

                    List<InlineSpan> spans = [];
                    if (isExpanded) {
                      for (int i = 0; i < paragraphs.length; i++) {
                        spans.add(_buildParagraphSpan(context, paragraphs[i], docId, decodedContent, textColor, highlightColor, baseTextStyle, boldTextStyle, false));
                        if (i < paragraphs.length - 1) spans.add(const TextSpan(text: '\n\n'));
                      }
                    } 
                    else {
                      spans.add(_buildParagraphSpan(context, paragraphs[0], docId, decodedContent, textColor, highlightColor, baseTextStyle, boldTextStyle, false));
                    }

                    final fullTextSpan = TextSpan(children: spans);
                    final tp = TextPainter(
                      text: fullTextSpan,
                      maxLines: 3, // Plus petit par défaut (3 lignes au lieu de 5)
                      textDirection: TextDirection.ltr,
                    )..layout(maxWidth: constraints.maxWidth);

                    final bool isParagraphTooLong = tp.didExceedMaxLines;
                    final bool hasMoreParagraphs = paragraphs.length > 1;
                    final bool showButton = isParagraphTooLong || hasMoreParagraphs;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                          child: Text.rich(
                            fullTextSpan,
                            maxLines: isExpanded ? null : 3,
                            overflow: isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                          ),
                        ),
                        if (showButton)
                          GestureDetector(
                            onTap: () {
                              if (openDocumentDialog) {
                                _showDocumentDialog(doc, decodedContent, textColor, highlightColor, baseTextStyle, boldTextStyle);
                              }
                              else {
                                setState(() => _expandedDocuments[docId] = !isExpanded);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                              child: Text(
                                isExpanded ? i18n().search_show_less.toUpperCase() : i18n().search_show_more.toUpperCase(),
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: linkColor),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _buildParagraphSpan(BuildContext context, Map<String, dynamic> p, int docId, List<int> decodedContent, Color textColor, Color highlightColor, TextStyle base, TextStyle bold, bool closeDialog) {
    final recognizer = TapGestureRecognizer()
      ..onTap = () {
        if (closeDialog) Navigator.pop(context);

        showPageDocument(
          widget.publication,
          docId,
          startParagraphId: p['paragraphId'],
          endParagraphId: p['paragraphId'],
          wordsSelected: _model.wordsSelectedDocument,
        );
      };

    final begin = p['begin'] as int;
    final end = p['end'] as int;
    var paraHtml = utf8.decode(decodedContent.sublist(begin, end));
    final paragraphId = p['paragraphId'] as int?;
    if (paragraphId != null) {
      paraHtml = paragraphBlocks(utf8.decode(decodedContent, allowMalformed: true), paragraphId, paraHtml);
    }

    return TextSpan(
      children: _buildHighlightedTextSpans(
        parse(paraHtml).body?.text ?? '',
        (p['words'] as List?) ?? [],
        textColor,
        highlightColor,
        base,
        bold,
        recognizer,
      ),
    );
  }

  Widget _buildVerseItem(Map<String, dynamic> verse) {
    final verseId = verse['verseId'];
    final int occurrences = verse['occurrences'] ?? 0;

    final Color highlightColor = Theme.of(context).brightness == Brightness.dark ? AppColors.yellow86761E : AppColors.yellowFFF9BB;
    final Color textColor = Theme.of(context).brightness == Brightness.dark ? Colors.white : AppColors.grey292929;
    final Color linkColor = Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final Color subtitleColor = Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey111111;

    const TextStyle baseTextStyle = TextStyle(fontSize: 16.5, fontFamily: 'NotoSans', height: 1.3);
    const TextStyle boldTextStyle = TextStyle(fontSize: 16.5, fontFamily: 'NotoSans', fontWeight: FontWeight.bold, height: 1.3);

    String verseRef = BibleCluesInfo().getVerses(
      verse['bookNumber'], verse['chapterNumber'], verse['verseNumber'],
      verse['bookNumber'], verse['chapterNumber'], verse['verseNumber'],
    );

    return GestureDetector(
      onTap: () {
        showPageBibleChapter(
          widget.publication,
          verse['bookNumber'],
          verse['chapterNumber'],
          firstVerse: verse['verseNumber'],
          lastVerse: verse['verseNumber'],
          wordsSelected: _model.wordsSelectedVerse,
        );
      },
      child: Card(
        color: Theme.of(context).cardColor,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        margin: const EdgeInsets.symmetric(vertical: 0),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 8, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      verseRef,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: linkColor),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  if (occurrences > 0)
                    Text(
                       occurrences == 1 ? i18n().search_results_occurence : i18n().search_results_occurences(formatNumber(occurrences)),
                      style: TextStyle(fontSize: 13, color: subtitleColor),
                    ),
                  _buildPopupMenu(verseRef, verseId),
                ],
              ),
              RichText(
                text: TextSpan(
                  children: _buildHighlightedTextSpans(
                    verse['verse'] ?? '',
                    List<Map<String, dynamic>>.from(verse['words'] ?? []),
                    textColor, highlightColor, baseTextStyle, boldTextStyle, null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _buildHighlightedTextSpans(
    String text, 
    List<dynamic> words, 
    Color textColor, 
    Color highlightColor, 
    TextStyle baseStyle, 
    TextStyle boldStyle, 
    GestureRecognizer? recognizer
  ) {
    // 1. On trim le texte original
    final String trimmedText = text.trim();
    if (trimmedText.isEmpty) return [];

    // 2. On calcule l'offset (combien de caractères ont été supprimés au début)
    // Cela permet de décaler les index startHighlight/endHighlight pour qu'ils correspondent au nouveau texte
    final int leadingSpaces = text.length - text.trimLeft().length;

    List<InlineSpan> spans = [];
    int currentIndex = 0;
    
    List<Map<String, dynamic>> highlightedWords = List<Map<String, dynamic>>.from(words);
    highlightedWords.sort((a, b) => (a['startHighlight'] as int).compareTo(b['startHighlight'] as int));

    for (final word in highlightedWords) {
      // 3. Ajustement des index par rapport au trim
      final int start = (word['startHighlight'] as int) - leadingSpaces;
      final int end = (word['endHighlight'] as int) - leadingSpaces;

      // Sécurité : on ignore ce qui sort des nouvelles bornes du texte trimmé
      if (start < currentIndex || end > trimmedText.length || start >= end || start < 0) continue;

      if (start > currentIndex) {
        spans.add(TextSpan(
          text: trimmedText.substring(currentIndex, start), 
          style: baseStyle.copyWith(color: textColor), 
          recognizer: recognizer
        ));
      }

      spans.add(TextSpan(
        text: trimmedText.substring(start, end), 
        style: boldStyle.copyWith(color: textColor, backgroundColor: highlightColor), 
        recognizer: recognizer
      ));
      currentIndex = end;
    }

    if (currentIndex < trimmedText.length) {
      spans.add(TextSpan(
        text: trimmedText.substring(currentIndex), 
        style: baseStyle.copyWith(color: textColor), 
        recognizer: recognizer
      ));
    }

    return spans;
  }

  void _showDocumentDialog(Map<String, dynamic> doc, List<int> decodedContent, Color textColor, Color highlightColor, TextStyle baseTextStyle, TextStyle boldTextStyle) {
    showAppDialog(
      context: context,
      useHorizontalPadding: true,
      titleText: doc['title'],
      content: Builder(
        builder: (dialogContext) {
          
          // 2. On crée les spans ici, avec dialogContext
          final List<TextSpan> contentSpans = [];
          final List paragraphs = doc['paragraphs'] as List;

          for (int i = 0; i < paragraphs.length; i++) {
            contentSpans.add(_buildParagraphSpan(
              dialogContext, // <-- On utilise le context du Builder ici
              paragraphs[i], 
              doc['mepsDocumentId'], 
              decodedContent, 
              textColor, 
              highlightColor, 
              baseTextStyle, 
              boldTextStyle, 
              true
            ));
            
            if (i < paragraphs.length - 1) {
              contentSpans.add(const TextSpan(text: '\n\n')); 
            }
          }

          // 3. On retourne le contenu (ConstrainedBox + SingleChildScrollView)
          return SingleChildScrollView(
            child: RichText(
              text: TextSpan(children: contentSpans),
            ),
          );
        },
      ),
      buttonAxisAlignment: MainAxisAlignment.end,
      buttons: [
        AppDialogButton(label: i18n().action_close_upper),
      ],
    );
  }
  
  Widget _buildPopupMenu(String title, int docId) {
    return ItemMenuButton(compact: true, itemBuilder: (context) {
        List<PopupMenuEntry> menuItems = [];
        menuItems.add(AppPopupMenuItem(child: Row(children: [const Icon(JwIcons.bookmark), const SizedBox(width: AppSpacing.s8), Text(i18n().action_bookmarks)]), onTap: () => showBookmarkDialog(context, widget.publication, mepsDocumentId: docId, title: title, snippet: '', blockType: 0, blockIdentifier: null)));
        menuItems.add(AppPopupMenuItem(child: Row(children: [const Icon(JwIcons.share), const SizedBox(width: AppSpacing.s8), Text(i18n().action_share)]), onTap: () {
          final String uri = widget.publication.documentsManager == null
                ? JwOrgUri.document(wtlocale: widget.publication.mepsLanguage.symbol, docid: docId, par: null).toString()
                : widget.publication.documentsManager!.getDocumentFromMepsDocumentId(docId).share(hide: true);
            
            final imagePath = widget.publication.documentsManager!.getDocumentFromMepsDocumentId(docId).getImagePath();

            showShareDialog(
              context,
              title: title,
              subtitle: widget.publication.getTitle(),
              imageUrl: imagePath ?? widget.publication.imageSqr ?? '',
              icon: JwIcons.document_text,
              link: uri,
            );
        }));
        if (NewWindow.available) {
          menuItems.add(getLinkNewWindowItem(JwOrgUri.document(wtlocale: widget.publication.mepsLanguage.symbol, docid: docId, par: null).toString()));
        }
        return menuItems;
      },);
  }

  @override
  Widget build(BuildContext context) {
    bool isBible = widget.publication.isBible();
    Widget body;
    if (isBible) {
      body = DefaultTabController(
        length: 2,
        child: Column(
          children: [
            TabBar(
              tabAlignment: TabAlignment.start, 
              isScrollable: true,
              tabs: [Tab(text: i18n().label_research_verses), Tab(text: i18n().search_results_articles.toUpperCase())],
            ),
            Expanded(
              child: TabBarView(
                children: [_buildResultsList(showVerses: true), _buildResultsList(showVerses: false)],
              ),
            ),
          ],
        ),
      );
    } 
    else {
      body = _buildResultsList(showVerses: false);
    }

    return AppPage(
      appBar: AppSearchBar(
        title: _query,
        subTitle: widget.publication.getShortTitle(),
        query: _query,
        onSearchTextChanged: (text) => widget.publication.wordsSuggestionsController?.fetchSuggestions(text),
        onSubmit: (query) async {
          await searchQuery(query, newSearch: true, searchScope: _searchScope, sortMode: _sortMode);
        },
        onReset: () => {},
        onSuggestionTap: (item) async {
          await searchQuery(item.item!.query, newSearch: true, searchScope: _searchScope, sortMode: _sortMode);
        },
        suggestionsNotifier: _model.publication.wordsSuggestionsController?.suggestionsNotifier ?? ValueNotifier([]),
        additionalActions: [
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (BuildContext context) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
        autofocus: false,
        clearTextButton: false,
        searchWhenEmpty: false,
      ),
      body: body,
    );
  }
}
