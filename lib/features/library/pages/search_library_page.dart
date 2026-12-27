import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:string_similarity/string_similarity.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/debouncer.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/features/library/widgets/rectangle_topic_item.dart';
import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class SearchLibraryPage extends StatefulWidget {
  const SearchLibraryPage({super.key});

  @override
  State<StatefulWidget> createState() => SearchLibraryPageState();
}

class SearchLibraryPageState extends State<SearchLibraryPage> {
  String _currentText = '';
  final _debouncer = Debouncer(milliseconds: 500);

  List<dynamic> _results = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }

  Future<void> _fetchItems(String query) async {
    final trimmedQuery = query.trim();

    // CONDITION STRICTE : Si vide, on ne cherche rien
    if (trimmedQuery.length < 2) {
      if (mounted) {
        setState(() {
          _results = [];
          _isLoading = false;
        });
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      List<dynamic> topicResults = [];
      List<dynamic> pubResults = [];
      List<dynamic> mediaResults = [];

      String normalizedQuery = normalize(trimmedQuery).toLowerCase();
      MepsLanguage mepsLanguage = EverarySettings().libraryLanguage.value;

      /// RECHERCHE DES TOPICS
      final pubsWithTopics = PublicationRepository().getAllDownloadedPublications().where((pub) => (pub.hasTopics || pub.hasHeading) && pub.mepsLanguage.symbol == mepsLanguage.symbol).toList();

      for (final pub in pubsWithTopics) {
        Database? db = await pub.getDatabase();
        if(db == null) return;

        if (pub.hasHeading) {
          final sqlColumn = buildAccentInsensitiveQuery('Child.Title');
          final headings = await db.rawQuery('''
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
          ''', ['%$normalizedQuery%']);

          for (var row in headings) {
            topicResults.add({
              'Type': 'heading',
              'MepsDocumentId': row['MepsDocumentId'],
              'BeginParagraphOrdinal': row['BeginParagraphOrdinal'],
              'EndParagraphOrdinal': row['EndParagraphOrdinal'],
              'ContentEndParagraphOrdinal': row['ContentEndParagraphOrdinal'],
              'MepsLanguageId': mepsLanguage.languageId,
              'ParentTitle': row['ParentTitle'],
              'Title': row['DisplayTitle'] as String,
              'Publication': pub,
            });
          }
        }
        else if(pub.hasTopics) {
          final sqlColumn = buildAccentInsensitiveQuery('Topic.Topic');
          final topics = await db.rawQuery('''
            SELECT Topic.DisplayTopic, Document.MepsDocumentId
            FROM Topic
            LEFT JOIN TopicDocument ON Topic.TopicId = TopicDocument.TopicId
            LEFT JOIN Document ON TopicDocument.DocumentId = Document.DocumentId
            WHERE $sqlColumn LIKE ?
          ''', ['%$normalizedQuery%']);

          for (var row in topics) {
            topicResults.add({
              'Type': 'topic',
              'MepsDocumentId': row['MepsDocumentId'],
              'MepsLanguageId': mepsLanguage.languageId,
              'Title': row['DisplayTopic'] as String,
              'Publication': pub,
            });
          }
        }

        await pub.closeDatabase(db);
      }

      /// RECHERCHE DANS LES PUBLICATIONS
      pubResults = await CatalogDatabase().fetchPubs(trimmedQuery, mepsLanguage);
      final pubs = PublicationRepository().getAllDownloadedPublications().where((pub) =>
      pub.mepsLanguage.symbol == mepsLanguage.symbol &&
          (pub.title.toLowerCase().contains(normalizedQuery)
              || pub.category.getName().toLowerCase().contains(normalizedQuery)
              || pub.keySymbol.toLowerCase().contains(normalizedQuery)
              || pub.symbol.toLowerCase().contains(normalizedQuery)
              || pub.year.toString().contains(normalizedQuery))).toList();

      for(var pub in pubs) {
        if(!pubResults.contains(pub)) {
          pubResults.add(pub);
        }
      }

      /// RECHERCHE DES MEDIAS
      // Recherche initiale par titre ou symbole de publication
      final List<Media> initialMedias = await MediatorDatabase().searchMediaItems(
        trimmedQuery,
        mepsLanguage.symbol,
      );

      // Remplissage des résultats finaux
      mediaResults.addAll(initialMedias);

      // Recherche des catégories correspondant au texte
      final List<Map<String, dynamic>> categories = await MediatorDatabase().searchCategories(
        trimmedQuery,
        mepsLanguage.symbol,
      );

      for (final category in categories) {
        // On récupère les clés de médias associées à cette catégorie
        // Note: Adapte 'mediaKeys' selon le nom de la colonne/champ dans ton modèle SQL
        final List<String> mediaIds = category['mediaIds'] ?? [];

        final List<Media> medias = await MediatorDatabase().getMediaItemsByIds(mediaIds);
        mediaResults.addAll(medias);
      }

      // Tri par similarité textuelle
      _sortBySimilarity(topicResults, trimmedQuery);
      _sortBySimilarity(mediaResults, trimmedQuery);

      if (mounted && _currentText.isNotEmpty) {
        setState(() {
          _results = [...topicResults, ...pubResults, ...mediaResults];
          _isLoading = false;
        });
      }
    }
    catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _sortBySimilarity(List<dynamic> list, String query) {
    list.sort((a, b) {
      double scoreA = StringSimilarity.compareTwoStrings(query, _getTitleOf(a));
      double scoreB = StringSimilarity.compareTwoStrings(query, _getTitleOf(b));
      return scoreB.compareTo(scoreA);
    });
  }

  String _getTitleOf(dynamic item) {
    if (item is Map) return item['Title'] ?? '';
    if (item is Publication) return item.title;
    if (item is Media) return item.title;
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();
    final double itemSpacing = AppDimensions.itemSpacing();

    return AppPage(
     appBar: AppSearchBar(
      onSearchTextChanged: (text) {
        // 1. On met à jour le texte immédiatement pour l'UI
        setState(() {
          _currentText = text;
        });
        
        // 2. On attend 500ms d'inactivité avant de lancer la recherche SQL
        _debouncer.run(() {
          _fetchItems(text);
        });
      },
      onSubmit: (text) {
        _debouncer.dispose(); // Annule le timer en cours si on valide manuellement
        _fetchItems(text);
      },
      onReset: () {
        _debouncer.dispose();
        _fetchItems('');
      },
      setCurrentText: (text) => _currentText = text,
      openOnCreate: true,
    ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: kMaxMenuItemWidth,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: contentpadding),
            child: Column(
              children: [
                Expanded(
                  child: _currentText.isEmpty
                      ? const SizedBox.shrink()
                      : LayoutBuilder(
                    builder: (context, constraints) {
                      // 1. CAS : CHARGEMENT (Centré)
                      if (_isLoading) {
                        return getLoadingWidget(Theme.of(context).primaryColor);
                      }
            
                      // 2. CAS : AUCUN RÉSULTAT (Centré)
                      if (_results.isEmpty) {
                        return emptyStateWidget(i18n().search_results_none, JwIcons.publication_video_music);
                      }
          
                      return ListView.separated(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.s8),
                        itemCount: _results.length,
                        separatorBuilder: (context, index) => SizedBox(height: itemSpacing),
                        itemBuilder: (context, index) {
                          var item = _results[index];
                          if (item is Media) {
                            return RectangleMediaItemItem(media: item, searchWidget: true, height: kItemTopicsHeight, query: _currentText);
                          } 
                          else if (item is Publication) {
                            return RectanglePublicationItem(publication: item, searchWidget: true, height: kItemTopicsHeight);
                          } 
                          else if (item is Map && (item['Type'] == 'topic' || item['Type'] == 'heading')) {
                            return RectangleTopicItem(topic: item, publication: item['Publication'], query: _currentText);
                          }
                          return const SizedBox.shrink();
                        },
                      );
                    },
                  ),
                ),
                if (_currentText.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 8, top: 8),
                    child: TextButton(
                      onPressed: () => showPage(SearchPage(query: _currentText)),
                      child: Text(
                        i18n().search_global,
                        style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
