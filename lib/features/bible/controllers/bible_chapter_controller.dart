import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/models/bible/bible_book.dart';
import 'package:everary/data/models/bible/bible_chapter.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/shared/actions/page_navigation.dart';

class BibleChapterController {
  final Publication bible;
  final int initialBookId;

  bool _isInitialLoading = true;
  List<BibleBook> _books = [];
  int _currentIndex = 0;

  bool get isInitialLoading => _isInitialLoading;
  List<BibleBook> get booksData => _books;
  int get currentIndex => _currentIndex;
  BibleBook? get currentBook => (_books.isNotEmpty) ? _books[_currentIndex] : null;

  VoidCallback? onStateChanged;

  // Un verrou simple pour empêcher les opérations ATTACH/DETACH simultanées
  bool _isAttachingOrDetaching = false;

  BibleChapterController({required this.bible, required this.initialBookId});

  void _notifyListeners() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onStateChanged?.call();
    });
  }

  Future<void> initialize() async {
    try {
      await _fetchBooks();
      if (_books.isNotEmpty) {
        await _loadBookData(_currentIndex);
      }
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'initialisation: $e');
    } 
    finally {
      _isInitialLoading = false;
      _notifyListeners();
    }
  }

  // --- RESTE DE TON CODE _fetchBooks() INCHANGÉ ---
  Future<void> _fetchBooks() async {
    try {
      if (bible.documentsManager == null) {
        bible.documentsManager = DocumentsManager(publication: bible);
        await bible.documentsManager!.initializeDatabaseAndData();
      }

      final database = bible.documentsManager!.database;

      final resultsStructure = await Future.wait([
        checkIfTableExists(database, 'Multimedia'),
        checkIfTableExists(database, 'DocumentMultimedia'),
        getColumnsForTable(database, 'BibleBook'),
      ]);

      final bool multimediaExists = resultsStructure[0] as bool;
      final bool docMultimediaExists = resultsStructure[1] as bool;
      final List<String> columns = resultsStructure[2] as List<String>;

      final bool hasOutline = columns.contains('OutlineDocumentId');
      final bool hasOverview = columns.contains('OverviewDocumentId');
      final bool hasCommentary = columns.contains('HasCommentary');
    
      String selectFields = '''
        BibleBook.*, 
        d1.Title AS IntroTitle, 
        d1.MepsDocumentId AS IntroMepsDocumentId, 
        dTitle.Title AS BookName
      ''';

      if (hasCommentary) {
        selectFields += ''', 
          (SELECT d.MepsDocumentId 
           FROM Document d
           WHERE d.ChapterNumber = BibleBook.BibleBookId 
             AND d.Class = 118 
             AND BibleBook.HasCommentary = 1
           LIMIT 1) AS FirstCommentaryMepsDocumentId
        ''';
      } else {
        selectFields += ', NULL AS FirstCommentaryMepsDocumentId';
      }

      String joins = '''
        LEFT JOIN Document d1 ON BibleBook.IntroDocumentId = d1.DocumentId
        LEFT JOIN Document dTitle ON BibleBook.BookDocumentId = dTitle.DocumentId
      ''';

      if (hasOutline) {
        selectFields += ', d2.Content AS OutlineContent, d2.MepsDocumentId AS OutlineMepsDocumentId';
        joins += ' LEFT JOIN Document d2 ON BibleBook.OutlineDocumentId = d2.DocumentId';
      } else {
        selectFields += ', NULL AS OutlineContent, NULL AS OutlineMepsDocumentId';
      }

      if (hasOverview) {
        selectFields += ', d3.Content AS OverviewContent, d3.MepsDocumentId AS OverviewMepsDocumentId';
        joins += ' LEFT JOIN Document d3 ON BibleBook.OverviewDocumentId = d3.DocumentId';
      } else {
        selectFields += ', NULL AS OverviewContent, NULL AS OverviewMepsDocumentId';
      }

      String multimediaSubquery = 'NULL AS FilePath';
      if (multimediaExists && docMultimediaExists) {
        multimediaSubquery = '''
        (SELECT M.FilePath 
        FROM DocumentMultimedia DM
        JOIN Multimedia M ON DM.MultimediaId = M.MultimediaId 
        WHERE DM.DocumentId = BibleBook.IntroDocumentId 
        AND M.CategoryType = 13
        LIMIT 1) AS FilePath''';
      }

      final String finalQuery = 'SELECT $selectFields, $multimediaSubquery FROM BibleBook $joins';
      final List<Map<String, dynamic>> results = await database.rawQuery(finalQuery);

      _books = results.map((map) {
        final book = BibleBook.fromMap(map);
        final dynamic overviewBlob = map['OverviewContent'] ?? map['OutlineContent'];
        final dynamic profileBlob = map['Profile'];
        
        book.overviewHtml = _decodeHtml(overviewBlob);
        book.profileHtml = _decodeHtml(profileBlob);
        // Même choix que overviewHtml (Overview avant Outline)
        book.overviewMepsDocumentId = map['OverviewContent'] != null
            ? map['OverviewMepsDocumentId'] as int?
            : map['OutlineMepsDocumentId'] as int?;
        
        return book;
      }).toList();

      _currentIndex = _books.indexWhere((book) => book.bookNumber == initialBookId);
      if (_currentIndex == -1) _currentIndex = 0;

    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des livres: $e');
      rethrow;
    }
  }

  Future<void> _loadBookData(int bookIndex) async {
    if (bookIndex < 0 || bookIndex >= _books.length) return;

    BibleBook bookData = _books[bookIndex];
    if (!bookData.isLoading && bookData.chapters.isNotEmpty) return;

    bookData.isLoading = true;
    _notifyListeners(); // On notifie pour afficher le loader sur le livre

    Database database = bible.documentsManager!.database;

    try {
      // Attente si un autre processus est déjà en train d'attacher/détacher
      while (_isAttachingOrDetaching) {
        await Future.delayed(const Duration(milliseconds: 50));
      }

      _isAttachingOrDetaching = true;
      
      // Vérification réelle auprès de SQLite
      final bool alreadyAttached = await isDatabaseAttached(database, 'meps');
      if (!alreadyAttached) {
        final mepsFilePath = getMepsUnitDatabasePath();
        await attachDatabases(database, {'meps': mepsFilePath});
      }
      
      _isAttachingOrDetaching = false;

      // Exécution de la requête
      List<Map<String, dynamic>> chaptersResults = await database.rawQuery('''
        SELECT 
          br.ChapterNumber,
          CASE WHEN bc.ChapterNumber IS NOT NULL THEN 1 ELSE 0 END AS IsExist
        FROM meps.BibleRange br
        INNER JOIN meps.BibleInfo bi ON bi.BibleInfoId = br.BibleInfoId
        LEFT JOIN BibleChapter bc ON bc.ChapterNumber = br.ChapterNumber AND bc.BookNumber = br.BookNumber
        INNER JOIN BibleBook bb ON bb.BibleBookId = br.BookNumber
        INNER JOIN Publication p ON p.PublicationId = bb.PublicationId
        WHERE br.BookNumber = ? 
          AND bi.Name = p.BibleVersionForCitations 
          AND br.ChapterNumber IS NOT NULL
        ORDER BY br.ChapterNumber ASC
      ''', [bookData.bookNumber]);

      bookData.chapters = chaptersResults.map((map) => BibleChapter.fromMap(map)).toList(); 
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des données du livre: $e');
      bookData.chapters = [];
    } 
    finally {
      bookData.isLoading = false;
      _isAttachingOrDetaching = false; // Sécurité

      // Optionnel : On ne détache que si aucun autre livre n'est en cours de chargement
      bool otherLoading = _books.any((b) => b.isLoading);
      if (!otherLoading) {
        try {
          final bool attached = await isDatabaseAttached(database, 'meps');
          if (attached) {
            await detachDatabases(database, ['meps']);
          }
        } catch (e) {
          debugPrint('Erreur lors du detach: $e');
        }
      }
      
      _notifyListeners();
    }
  }

  String? _decodeHtml(dynamic blob) {
    if (blob == null) return null;
    return decodeBlobContent(blob as Uint8List, bible.hash!);
  }

  void onPageChanged(int index) {
    _currentIndex = index;
    _loadBookData(index);
    _notifyListeners();
  }

  void toggleOverview() {
    currentBook?.isOverview = !(currentBook?.isOverview ?? false);
    _notifyListeners();
  }

  String getShareUri() {
    return JwOrgUri.bibleBook(
      wtlocale: bible.mepsLanguage.symbol,
      pub: bible.keySymbol,
      book: currentBook?.bookNumber ?? 0
    ).toString();
  }

  void onTapChapter(BibleChapter chapter) {
    showPageBibleChapter(bible, currentBook!.bookNumber, chapter.number);
  }

  void dispose() => onStateChanged = null;
}
