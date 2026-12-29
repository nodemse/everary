import 'package:sqflite/sqflite.dart';

import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/dictionary_api.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/api/wikipedia_api.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/input_field.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';

class SearchPageState {
  List<Map<String, dynamic>> results;
  Map<String, dynamic>?      pagination;
  List<Map<String, dynamic>> sorts;
  String?                    currentSort;
  int                        offset;

  static const int limit = 12;

  SearchPageState()
      : results     = [],
        pagination  = null,
        sorts       = [],
        currentSort = null,
        offset      = 0;

  void clear() {
    results     = [];
    pagination  = null;
    sorts       = [];
    offset      = 0;
    // currentSort intentionnellement conservé lors d'un clear de page
  }

  // ── Helpers de pagination ───────────────────────────────────────────────

  String get paginationLabel =>
      pagination?['label'] as String? ?? '';

  List<Map<String, dynamic>> get _paginationLinks =>
      ((pagination?['links'] as List?) ?? [])
          .cast<Map<String, dynamic>>();

  bool get hasNextPage =>
      _paginationLinks.any((l) => l['type'] == 'next');

  bool get hasPrevPage =>
      _paginationLinks.any((l) => l['type'] == 'prev');

  int? get nextOffset => offsetFromLink(
      _paginationLinks.firstWhere(
        (l) => l['type'] == 'next',
        orElse: () => {},
      )['link'] as String? ?? '');

  int? get prevOffset => offsetFromLink(
      _paginationLinks.firstWhere(
        (l) => l['type'] == 'prev',
        orElse: () => {},
      )['link'] as String? ?? '');

  /// Liens de type first / page / last (pour les boutons numérotés)
  List<Map<String, dynamic>> get pageLinks =>
      _paginationLinks
          .where((l) =>
              l['type'] == 'first' ||
              l['type'] == 'page'  ||
              l['type'] == 'last')
          .toList();

  /// Extrait l'offset depuis un lien relatif comme
  /// "/results/F/all?sort=rel&offset=12&limit=12&q=..."
  static int? offsetFromLink(String link) {
    if (link.isEmpty) return null;
    try {
      // Uri.parse ne supporte pas les chemins relatifs seuls
      final uri = Uri.parse('${JwApi.mediaHost}$link');
      return int.tryParse(uri.queryParameters['offset'] ?? '');
    } catch (_) {
      return null;
    }
  }

  /// Extrait le paramètre ?sort= depuis un lien de tri
  static String? sortParamFromLink(String link) {
    if (link.isEmpty) return null;
    try {
      final uri = Uri.parse('${JwApi.mediaHost}$link');
      return uri.queryParameters['sort'];
    } catch (_) {
      return null;
    }
  }
}

class SearchPageController {
  String query;

  SearchPageController({required this.query});

  // ── Catégories non-paginées ─────────────────────────────────────────────
  List<WikipediaArticle>     wikipediaArticles = [];
  List<DictionaryEntry>      dictionaryEntries = [];
  List<Map<String, dynamic>> wolSearch         = [];
  List<Map<String, dynamic>> verses            = [];
  List<Map<String, dynamic>> images            = [];
  List<Note>                 notes             = [];
  List<InputField>           inputFields       = [];

  // ── Catégories paginées ─────────────────────────────────────────────────
  final SearchPageState allSearchState    = SearchPageState();
  final SearchPageState publicationsState = SearchPageState();
  final SearchPageState videosState       = SearchPageState();
  final SearchPageState audiosState       = SearchPageState();
  final SearchPageState bibleState        = SearchPageState();

  // Accès direct aux listes (compatibilité)
  List<Map<String, dynamic>> get allSearch    => allSearchState.results;
  List<Map<String, dynamic>> get publications => publicationsState.results;
  List<Map<String, dynamic>> get videos       => videosState.results;
  List<Map<String, dynamic>> get audios       => audiosState.results;
  List<Map<String, dynamic>> get bible        => bibleState.results;

  void clear() {
    wikipediaArticles = [];
    dictionaryEntries = [];
    wolSearch         = [];
    verses            = [];
    images            = [];
    notes             = [];
    inputFields       = [];
    allSearchState.clear();
    publicationsState.clear();
    videosState.clear();
    audiosState.clear();
    bibleState.clear();
  }

  SearchPageState stateFor(String path) {
    switch (path) {
      case 'all':          return allSearchState;
      case 'publications': return publicationsState;
      case 'videos':       return videosState;
      case 'audio':        return audiosState;
      case 'bible':        return bibleState;
      default:             throw ArgumentError('Unknown path: $path');
    }
  }

  /// Charge une page pour un chemin donné.
  /// [sort]   — si fourni et différent de l'actuel, repart de l'offset 0.
  /// [offset] — offset explicite (pagination page suivante / précédente).
  Future<SearchPageState> fetchPage(
    String path, {
    String? sort,
    int?    offset,
  }) async {
    final state = stateFor(path);

    // Changement de tri → remise à zéro
    if (sort != null && sort != state.currentSort) {
      state.clear();
      state.currentSort = sort;
    }

    final effectiveOffset = offset ?? state.offset;
    final effectiveSort   = state.currentSort;

    // Hors ligne : résultats vides (pas de dialogue : la recherche se relance à chaque saisie)
    if (!await hasInternetConnection()) return state;

    final response = await JwApi.jwOrgSearch(
      query:      query,
      path:       path,
      langSymbol: EverarySettings().libraryLanguage.value.symbol,
      sort:       effectiveSort,
      offset:     effectiveOffset,
      limit:      SearchPageState.limit,
    );

    state.results    = (response['results']    as List?)?.cast<Map<String, dynamic>>() ?? [];
    state.pagination = response['pagination']  as Map<String, dynamic>?;
    state.sorts      = (response['sorts']      as List?)?.cast<Map<String, dynamic>>() ?? [];
    state.offset     = effectiveOffset;

    return state;
  }

  // Raccourcis pour l'appel initial
  Future<SearchPageState> fetchAllSearch()    => fetchPage('all');
  Future<SearchPageState> fetchPublications() => fetchPage('publications');
  Future<SearchPageState> fetchVideos()       => fetchPage('videos');
  Future<SearchPageState> fetchAudios()       => fetchPage('audio');
  Future<SearchPageState> fetchBible()        => fetchPage('bible');

  Future<List<Map<String, dynamic>>> _fetchWolData() async {
    // 2. Appel de la méthode centralisée
    final results = await JwApi.searchWol(
      query: query
    );

    // 3. Mise à jour de l'UI (si nécessaire)
    if (results.isNotEmpty) {
      return results;
    }

    return results;
  }

  Future<List<WikipediaArticle>> fetchWikipedia() async {
    if (wikipediaArticles.isNotEmpty) return wikipediaArticles;
    return await WikipediaApi.getWikipediaSummary(query);
  }

  Future<List<DictionaryEntry>> fetchDictionary() async {
    if (dictionaryEntries.isNotEmpty) return dictionaryEntries;
    dictionaryEntries = await DictionaryApi.getDefinition(query);
    return dictionaryEntries;
  }

  Future<List<Map<String, dynamic>>> fetchWolSearch() async {
    if (wolSearch.isNotEmpty) return wolSearch;
    return await _fetchWolData();
  }

  Future<List<Map<String, dynamic>>?> fetchVerses() async {
    if (verses.isNotEmpty) return verses;

    int? verseId = await getVerse(query);
    if (verseId == null) return null;

    List<Future<List<Map<String, dynamic>>>> futures = [];

    for (Publication publication in PublicationRepository().getPublicationsFromLanguage(EverarySettings().libraryLanguage.value)) {
      futures.add(_fetchVerseFromPublication(publication, verseId));
    }

    // Exécute toutes les recherches en parallèle
    final results = await Future.wait(futures);

    // Aplatit la liste et retire les résultats vides
    // Un paragraphe qui cite deux fois le verset n'apparaît qu'une fois
    final seen = <String>{};
    final allVerses = results
        .expand((e) => e)
        .where((row) => seen.add('${(row['publication'] as Publication).databasePath}:${row['DocumentId']}:${row['ParagraphOrdinal']}'))
        .toList();

    verses = allVerses;
    return allVerses;
  }

  Future<List<Map<String, dynamic>>> _fetchVerseFromPublication(Publication publication, int verseId) async {

    DocumentsManager? documentsManager = publication.documentsManager;
    if (documentsManager == null && publication.databasePath == null) return [];
    Database db = documentsManager != null ? documentsManager.database : await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);

    Future<bool> tableExists(String name) async {
      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [name],
      );
      return result.isNotEmpty;
    }

    // Vérifie la table BibleCitation
    final bibleCitationTable = await tableExists("BibleCitation");
    if (!bibleCitationTable) {
      if (documentsManager == null) await db.close();
      return [];
    }

    final hasDocumentMultimedia = await tableExists("DocumentMultimedia");
    final hasMultimedia = await tableExists("Multimedia");

    List<Map<String, dynamic>> results = [];

    try {
      if (hasDocumentMultimedia && hasMultimedia) {
        results = await db.rawQuery('''
        SELECT 
          bc.*,
          d.Title AS DocumentTitle,
          d.Content,
          d.MepsDocumentId,
          dp.BeginPosition,
          dp.EndPosition,
          m.FilePath
        FROM BibleCitation bc
        LEFT JOIN Document d ON bc.DocumentId = d.DocumentId
        LEFT JOIN DocumentParagraph dp ON dp.DocumentId = bc.DocumentId 
          AND dp.ParagraphIndex = bc.ParagraphOrdinal
        LEFT JOIN (
          SELECT dm.DocumentId, m.FilePath
          FROM DocumentMultimedia dm
          JOIN Multimedia m ON m.MultimediaId = dm.MultimediaId
          WHERE m.CategoryType = 9
          GROUP BY dm.DocumentId
        ) m ON m.DocumentId = bc.DocumentId
        WHERE ? BETWEEN bc.FirstBibleVerseId AND bc.LastBibleVerseId
          AND bc.LastBibleVerseId - bc.FirstBibleVerseId <= 40
      ''', [verseId]);
      } else {
        results = await db.rawQuery('''
        SELECT 
          bc.*,
          d.Title AS DocumentTitle,
          d.Content,
          d.MepsDocumentId,
          dp.BeginPosition,
          dp.EndPosition
        FROM BibleCitation bc
        LEFT JOIN Document d ON bc.DocumentId = d.DocumentId
        LEFT JOIN DocumentParagraph dp ON dp.DocumentId = bc.DocumentId 
          AND dp.ParagraphIndex = bc.ParagraphOrdinal
        WHERE ? BETWEEN bc.FirstBibleVerseId AND bc.LastBibleVerseId
          AND bc.LastBibleVerseId - bc.FirstBibleVerseId <= 40
      ''', [verseId]);
      }

      if (documentsManager == null) await db.close();
    } catch (e) {
      // Log si besoin
    }

    // 🔥 Ajoute l'objet Publication dans chaque map
    return results.map((row) {
      return {
        ...row,
        "publication": publication,
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> fetchImages() async {
    if (images.isNotEmpty) return images;

    final List<Future<List<Map<String, dynamic>>>> futures = [];

    for (Publication pub in PublicationRepository().getPublicationsFromLanguage(EverarySettings().libraryLanguage.value)) {
      futures.add(_fetchImagesFromPublication(pub, query));
    }

    final results = await Future.wait(futures);

    final allImages = results.expand((r) => r).toList();
    images = allImages;

    return allImages;
  }

  Future<List<Map<String, dynamic>>> _fetchImagesFromPublication(Publication pub, String query) async {
    Database? db = await pub.getDatabase();
    if(db == null) return [];

    Future<bool> tableExists(Database db, String name) async {
      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [name],
      );
      return result.isNotEmpty;
    }

    List<Map<String, dynamic>> results = [];

    try {
      final hasDocMultimedia = await tableExists(db, 'DocumentMultimedia');
      final hasMultimedia = await tableExists(db, 'Multimedia');

      if (hasDocMultimedia && hasMultimedia) {
        results = await db.rawQuery('''
        WITH RankedMultimedia AS (
          SELECT 
              d.Title AS DocumentTitle,
              d.Content,
              d.MepsDocumentId,
              p.Title AS PublicationTitle,
              p.UndatedSymbol AS KeySymbol,
              p.Year,
              p.MepsLanguageIndex,
              p.IssueTagNumber,
              dm.BeginParagraphOrdinal, 
              dm.EndParagraphOrdinal,
              m.FilePath, 
              m.Label, 
              m.Caption,
              -- On crée un index pour chaque FilePath
              ROW_NUMBER() OVER (PARTITION BY m.FilePath ORDER BY d.DocumentId) as rn
          FROM DocumentMultimedia dm
          JOIN Document d ON dm.DocumentId = d.DocumentId
          LEFT JOIN Publication p ON d.PublicationId = p.PublicationId
          JOIN Multimedia m ON dm.MultimediaId = m.MultimediaId
          WHERE (m.Label LIKE '%' || ? || '%' OR m.Caption LIKE '%' || ? || '%') 
            AND m.MimeType = 'image/jpeg'
      )
      -- On ne sélectionne que la première occurence pour chaque fichier
      SELECT * FROM RankedMultimedia 
      WHERE rn = 1;
      ''', [query, query]);
      }
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des images', error: e);
    }
    finally {
      await pub.closeDatabase(db);
    }

    return results;
  }

  bool isVerseMatch(String reference) {
    final regex = RegExp(r'^(.+)\s+(\d+):(\d+)', caseSensitive: false);
    return regex.hasMatch(reference.trim());
  }

  Future<int?> getVerse(String reference) async {
    final regex = RegExp(r'^(.+)\s+(\d+):(\d+)', caseSensitive: false);
    final match = regex.firstMatch(reference.trim());

    if (match == null) {
      return null;
    }

    String bookNameInput = match.group(1)!.trim().toLowerCase();
    int chapter1 = int.parse(match.group(2)!);
    int verse1 = int.parse(match.group(3)!);

    // Trouve le bookNumber correspondant au nom du livre
    List<BibleBookName> books = BibleCluesInfo().bibleBookNames;

    BibleBookName? matchedBook;

    for (final book in books) {
      if (book.standardBookName.toLowerCase() == bookNameInput ||
          book.standardBookAbbreviation.toLowerCase() == bookNameInput ||
          book.officialBookAbbreviation.toLowerCase() == bookNameInput ||
          book.standardSingularBookName.toLowerCase() == bookNameInput ||
          book.standardSingularBookAbbreviation.toLowerCase() == bookNameInput ||
          book.officialSingularBookAbbreviation.toLowerCase() == bookNameInput) {
        matchedBook = book;
        break; // Sort de la boucle dès qu'une correspondance est trouvée
      }
    }

    if (matchedBook == null) {
      return null; // Retourne null si le livre n'est pas trouvé
    }

    int book1 = matchedBook.bookNumber;

    int book2 = book1;
    int chapter2 = chapter1;
    int verse2 = verse1;

    String bibleInfoName = 'NWTR';

    final mepsFilePath = getMepsUnitDatabasePath();

    try {
      Database db = await openReadOnlyDatabase(mepsFilePath, singleInstance: false);
      List<Map<String, dynamic>> versesIds = await db.rawQuery("""
      SELECT
      (
        SELECT
          FirstBibleVerseId +
        CASE
            WHEN EXISTS (
                SELECT 1 FROM BibleSuperscriptionLocation
                WHERE BookNumber = ? AND ChapterNumber = ?
            ) THEN
                CASE
                    WHEN ? = 0 OR ? = 1 THEN 0
                    ELSE (? - FirstOrdinal) + 1
                END
            ELSE (? - FirstOrdinal)
        END
        FROM BibleRange
        INNER JOIN BibleInfo ON BibleRange.BibleInfoId = BibleInfo.BibleInfoId
        WHERE BibleInfo.Name = ? AND BookNumber = ? AND ChapterNumber = ?
      ) AS FirstVerseId,
      
      (
        SELECT 
          FirstBibleVerseId + (? - FirstOrdinal) + 
          CASE 
            WHEN EXISTS (
              SELECT 1 FROM BibleSuperscriptionLocation
              WHERE BookNumber = ? AND ChapterNumber = ?
            ) AND ? > 0 THEN 1 ELSE 0
          END
        FROM BibleRange
        INNER JOIN BibleInfo ON BibleRange.BibleInfoId = BibleInfo.BibleInfoId
        WHERE BibleInfo.Name = ? AND BookNumber = ? AND ChapterNumber = ?
      ) AS LastVerseId;
      """, [book1, chapter1, verse1, verse1, verse1, verse1, bibleInfoName, book1, chapter1, verse2, book2, chapter2, verse2, bibleInfoName, book2, chapter2]);

      db.close();

      if (versesIds.isEmpty) {
        return null;
      }

      return versesIds.first['FirstVerseId'] as int;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des versets', error: e);
    }

    return -1;
  }

  Future<List<InputField>> fetchInputFields() async {
    if (inputFields.isNotEmpty) return inputFields;
    return await UserdataDatabase().getInputFields(query);
  }
}
