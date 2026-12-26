import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/bookmark.dart';
import 'package:everary/data/online/jworg_service.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/features/document/models/document.dart';

class OnlinePageLoadException implements Exception {
  final Object wolError;
  final Object jwOrgError;

  const OnlinePageLoadException(this.wolError, this.jwOrgError);

  @override
  String toString() =>
      'Échec du chargement WOL ($wolError) et JW.ORG ($jwOrgError)';
}

class DocumentsManager {
  Publication publication;
  int? initMepsDocumentId;
  int? initBookNumber;
  int? initChapterNumber;
  late Database database;
  int selectedDocumentId = -1;
  List<Document> documents = [];
  List<Bookmark> bookmarks = [];
  bool initialized = false;
  bool bibleDocumentsInitialized = false;

  /// true : la publication est lue en ligne (WOL, avec repli JW.ORG).
  final bool online;

  WolClient? _wol;
  WolClient get wol => _wol ??= WolClient(publication.mepsLanguage);
  JwOrgClient? _jwOrg;
  JwOrgClient get jwOrg =>
      _jwOrg ??= JwOrgClient(publication.mepsLanguage.symbol);

  // Pages en ligne déjà demandées (une seule requête par document)
  final Map<String, Future<WolPage>> _onlinePages = {};
  // true quand la liste des documents vient du menu (ordre de lecture complet)
  bool _onlineFromMenu = false;
  final Map<String, int> _indexByOnlinePath = {};

  /// Sous-titre de la barre du haut d'un document en ligne (chemin sans fragment -> texte), par exemple
  /// le titre de la publication d'un extrait (« Réveillez-vous ! 2004 | 22 avril »).
  /// Documents dont le titre vient de l'API du document (page chargée) : ce titre fait toujours foi, les titres
  /// du menu (« Édition d'étude »...) ne doivent plus jamais l'écraser.
  final Set<String> _apiTitledPaths = {};

  final Map<String, String> onlineSubtitles = {};

  // Futures partagées
  Future<void>? _initFuture;
  Future<void>? _bibleInitFuture;

  // Ouverture de la base partagée
  Future<void>? _openFuture;
  bool _databaseOpened = false;

  // Index O(1)
  final Map<int, int> _indexByMepsDocumentId = {};
  final Map<int, int> _indexByBookAndChapter = {};

  // Cache de l'existence de la table DocumentMultimedia
  bool? _hasMultimediaTables;

  DocumentsManager({
    required this.publication,
    this.initMepsDocumentId,
    this.initBookNumber,
    this.initChapterNumber,
    this.online = false,
  });

  bool _safeIsBible() {
    try {
      return publication.isBible();
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Initialisation
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> initializeDatabaseAndData({bool fromMenu = false}) async {
    if (online) return;
    // Si la publication possède un chemin (téléchargée) mais que les documents n'ont pas encore été chargés,
    // on force le reset pour refaire une initialisation complète.
    if (publication.databasePath != null && documents.isEmpty) {
      initialized = false;
      bibleDocumentsInitialized = false;
      _databaseOpened = false;
      _openFuture = null;
      _initFuture = null;
    }

    // Si déjà initialisé, on sort
    if (initialized) {
      return;
    }

    return _initFuture ??= _initializeDatabaseAndData(fromMenu: fromMenu);
  }

  /// Ouvre la base de la publication (seulement si le chemin existe)
  Future<void> ensureDatabaseOpen() {
    if (online) return Future.value();
    if (_databaseOpened) return Future.value();
    return _openFuture ??= _openDatabase();
  }

  Future<void> _openDatabase() async {
    try {
      if (publication.databasePath == null) {
        throw StateError(
          'Le chemin de la base de données de la publication est introuvable.',
        );
      }
      database = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
      _databaseOpened = true;
    } finally {
      if (!_databaseOpened) {
        Future.microtask(() => _openFuture = null);
      }
    }
  }

  Future<void> _initializeDatabaseAndData({required bool fromMenu}) async {
    try {
      // 1. Chargement des signets en premier (indépendant de la base de la publication)
      await _loadBookmarks();

      // 2. Chargement des documents (uniquement si la publication possède un chemin de base valide)
      if (publication.databasePath != null) {
        try {
          await ensureDatabaseOpen();
          final bool loadDocuments = !_safeIsBible() || !fromMenu;
          if (loadDocuments) {
            await fetchDocuments();
          }
        } catch (e) {
          AppLogger.logger.w(
            'Impossible de charger les documents de la publication',
            error: e,
          );
        }
      }

      initialized = true;
    } catch (e) {
      AppLogger.logger.e(
        'Erreur lors de l\'initialisation de DocumentsManager',
        error: e,
      );
      _initFuture = null; // permet de réessayer
    }
  }

  Future<void> _loadBookmarks() async {
    try {
      bookmarks = await UserdataDatabase().getBookmarksFromPub(publication);
    } catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des signets', error: e);
    }
  }

  // Initialise les documents spécifiques à la Bible
  Future<void> initializeBibleDocuments() {
    if (online) return Future.value();
    if (bibleDocumentsInitialized && documents.isNotEmpty) {
      return Future.value();
    }
    return _bibleInitFuture ??= _initializeBibleDocuments();
  }

  Future<void> _initializeBibleDocuments() async {
    try {
      final pending = _initFuture;
      if (pending != null) await pending;

      if (publication.databasePath != null) {
        await ensureDatabaseOpen();
        if (documents.isEmpty) {
          await fetchDocuments();
        }
        bibleDocumentsInitialized = true;
      }
    } catch (e) {
      AppLogger.logger.e(
        'Erreur lors de l\'initialisation des documents de la Bible',
        error: e,
      );
      _bibleInitFuture = null;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Lecture en ligne (WOL)
  // ─────────────────────────────────────────────────────────────────────────

  static String _pathKey(String path) => path.startsWith('jworg://')
      ? path
      : WolClient.stripFragment(WolClient.cleanPath(path));

  Document _buildOnlineDocument(
    int index,
    String path,
    String title, {
    int? mepsDocumentId,
  }) {
    final ref = WolClient.parseRef(path);
    return Document.online(
      publication: publication,
      index: index,
      mepsDocumentId: ref.mepsDocumentId ?? mepsDocumentId ?? 0,
      onlinePath: _pathKey(path),
      title: title,
      bookNumber: ref.bookNumber,
      chapterNumber: ref.chapterNumber,
    );
  }

  void _buildOnlineIndexes() {
    _buildIndexes();
    _indexByOnlinePath.clear();
    for (int i = 0; i < documents.length; i++) {
      final p = documents[i].onlinePath;
      if (p != null) _indexByOnlinePath.putIfAbsent(p, () => i);
    }
  }

  /// Documents d'une publication ouverte depuis son menu en ligne (ordre de lecture complet).
  Future<void> initializeOnline(
    List<String> paths,
    Map<String, String> titles,
  ) async {
    if (!online) return;
    if (!initialized) await _loadBookmarks();
    if (paths.isEmpty) {
      _buildOnlineIndexes();
      initialized = true;
      return;
    }

    // Ouvrir le menu remplace la liste partielle créée par des ouvertures individuelles.
    final replaceSoloDocuments = !_onlineFromMenu || documents.isEmpty;
    if (replaceSoloDocuments) {
      // Même remplacement que le chargement en arrière-plan : les documents déjà ouverts sont RÉUTILISÉS
      // (mêmes objets, donc même identité pour les pages ouvertes), l'ordre du menu est gardé (aucun tri par
      // MepsDocumentId), le document affiché reste sélectionné et les lecteurs ouverts sont prévenus.
      replaceOnlineDocuments(paths, titles);
      if (!_onlineFromMenu) {
        // replaceOnlineDocuments n'a rien fait (liste identique) : on marque quand même le menu comme chargé
        _onlineFromMenu = true;
        _buildOnlineIndexes();
      }
    } else {
      _buildOnlineIndexes();
    }
    initialized = true;
  }

  /// Incrémenté quand la liste des documents en ligne est remplacée (ordre de lecture complet) :
  /// la page de lecture ouverte se recale sur le nouvel index du document affiché.
  final ValueNotifier<int> onlineListVersion = ValueNotifier(0);

  /// Remplace la liste des documents en ligne par l'ordre de lecture complet de la publication
  /// ([paths] : tous les documents connus du menu, tous onglets chargés confondus).
  /// Les documents déjà construits sont réutilisés (titres, sous-titres), le document affiché est
  /// conservé, et les documents ouverts hors du menu (ex. article jw.org) restent à la fin.
  void replaceOnlineDocuments(List<String> paths, Map<String, String> titles) {
    if (!online || paths.isEmpty || bibleDocumentsInitialized) return;

    final String? selectedPath = selectedDocumentId >= 0 && selectedDocumentId < documents.length
        ? documents[selectedDocumentId].onlinePath
        : null;
    final existing = {for (final d in documents) if (d.onlinePath != null) d.onlinePath!: d};

    final ordered = <Document>[];
    final seen = <String>{};
    for (final path in paths) {
      final key = _pathKey(path);
      if (!seen.add(key)) continue;
      final doc = existing[key] ?? _buildOnlineDocument(0, key, titles[key] ?? '');
      // Le titre du menu n'est qu'un provisoire pour un document sans titre : jamais un remplacement
      if (existing[key] != null && doc.title.isEmpty) _fillOnlineTitle(doc, titles[key] ?? '');
      ordered.add(doc);
    }
    // Pas de tri : on garde l'ordre du menu (table des matières)

    // Documents ouverts qui ne font pas partie du menu : gardés, après la publication
    for (final d in documents) {
      if (d.onlinePath == null || !seen.contains(d.onlinePath)) ordered.add(d);
    }

    // Rien n'a changé (même ordre) : pas de recalage inutile de la page
    final bool same = ordered.length == documents.length &&
        List.generate(ordered.length, (i) => identical(ordered[i], documents[i])).every((x) => x);
    if (same) return;

    for (int i = 0; i < ordered.length; i++) {
      ordered[i].documentId = i;
    }
    documents = ordered;
    _onlineFromMenu = true;
    _buildOnlineIndexes();
    if (selectedPath != null) {
      final idx = indexOfOnlinePath(selectedPath);
      if (idx != -1) selectedDocumentId = idx;
    }
    initialized = true;
    onlineListVersion.value++;
  }

  /// Bible en ligne : les 1189 chapitres dans l'ordre canonique (index stable pour le lecteur).
  Future<void> initializeOnlineBible(Map<int, String> bookNames) async {
    if (!online) return;
    if (!initialized) await _loadBookmarks();
    if (bibleDocumentsInitialized && documents.isNotEmpty) {
      initialized = true;
      return;
    }

    final built = <Document>[];
    for (int b = 1; b <= kBibleChapterCounts.length; b++) {
      for (int c = 1; c <= kBibleChapterCounts[b - 1]; c++) {
        final doc = _buildOnlineDocument(
          built.length,
          wol.chapterPath(publication.keySymbol, b, c),
          bookNames[b] ?? '',
        );
        built.add(doc);
      }
    }

    documents = publication.mepsLanguage.isRtl
        ? built.reversed.toList()
        : built;
    for (int i = 0; i < documents.length; i++) {
      documents[i].documentId = i;
    }
    _buildOnlineIndexes();
    bibleDocumentsInitialized = true;
    _onlineFromMenu = true;
    initialized = true;
  }

  /// Retourne l'index du document WOL [path] ; l'ajoute à la fin s'il n'existe pas (on ne réordonne jamais :
  /// les pages ouvertes se repèrent par leur position).
  int ensureOnlineDocument(
    String path, {
    String title = '',
    String? subtitle,
    int? mepsDocumentId,
  }) {
    final key = _pathKey(path);
    if (subtitle != null && subtitle.isNotEmpty) {
      onlineSubtitles[key] = subtitle;
    }

    final existing = _indexByOnlinePath[key];
    if (existing != null) {
      _fillOnlineTitle(documents[existing], title);
      return existing;
    }

    final ref = WolClient.parseRef(key);
    final requestedId = ref.mepsDocumentId ?? mepsDocumentId;
    final isJwOrgArticle = JwOrgClient.parseArticlePagePath(key) != null;
    if (requestedId != null && !isJwOrgArticle) {
      final byId = getIndexFromMepsDocumentId(requestedId);
      if (byId != -1) {
        _fillOnlineTitle(documents[byId], title);
        return byId;
      }
    }
    if (ref.isBibleChapter) {
      final byChapter = getIndexFromBookNumberAndChapterNumber(
        ref.bookNumber!,
        ref.chapterNumber!,
      );
      if (byChapter != -1) return byChapter;
    }

    documents.add(
      _buildOnlineDocument(
        documents.length,
        key,
        title,
        mepsDocumentId: requestedId,
      ),
    );
    // Pas de tri par MepsDocumentId : le document est ajouté à la fin, et l'ordre du menu (table des matières)
    // est appliqué par replaceOnlineDocuments dès que le menu est chargé.
    _buildOnlineIndexes();
    initialized = true;
    return indexOfOnlinePath(key);
  }

  /// Met à jour le titre d'un document en ligne (ex. ouvert depuis un extrait).
  /// Le titre de l'extrait est affiché immédiatement, puis remplacé par le vrai titre une fois la page chargée.
  void _fillOnlineTitle(Document doc, String title) {
    if (title.isEmpty || doc.isBibleChapter()) return;
    // Le titre de l'API du document (page déjà chargée) ne se remplace jamais
    if (_apiTitledPaths.contains(doc.onlinePath)) return;
    // Sinon titre provisoire (extrait, menu) : il sera remplacé par le vrai titre
    // une fois que loadOnlinePage aura chargé la page depuis WOL.
    doc.title = title;
    doc.displayTitle = title;
  }

  /// Sous-titre à afficher dans la barre du haut pour [doc] (null : aucun sous-titre particulier).
  String? onlineSubtitleFor(Document doc) =>
      onlineSubtitles[doc.onlinePath ?? ''];

  int indexOfOnlinePath(String path) =>
      _indexByOnlinePath[_pathKey(path)] ?? -1;

  void cacheOnlinePage(String path, WolPage page) {
    _onlinePages[_pathKey(path)] = Future<WolPage>.value(page);
  }

  /// Page en cours de téléchargement : la page de lecture s'ouvre tout de suite et attend ce
  /// futur au lieu de relancer le téléchargement. En cas d'échec, le prochain essai retélécharge.
  void cacheOnlinePageFuture(String path, Future<WolPage> page) {
    final key = _pathKey(path);
    _onlinePages[key] = page;
    page.then<void>((_) {}, onError: (Object _) {
      if (identical(_onlinePages[key], page)) _onlinePages.remove(key);
    });
  }

  /// Article JW.ORG ouvert avant d'en connaître l'identité : une fois la page reçue, le document
  /// prend son vrai numéro MEPS et son titre, et les signets de la vraie publication sont relus.
  Future<void> applyOnlineArticleIdentity(
    String path, {
    int? mepsDocumentId,
    String? title,
  }) async {
    final index = indexOfOnlinePath(path);
    if (index != -1) {
      final doc = documents[index];
      if (mepsDocumentId != null && mepsDocumentId > 0) {
        doc.mepsDocumentId = mepsDocumentId;
      }
      if (title != null && title.isNotEmpty) {
        doc.title = title;
        doc.displayTitle = title;
        if (doc.onlinePath != null) _apiTitledPaths.add(doc.onlinePath!);
      }
      _buildOnlineIndexes();
    }
    await _loadBookmarks();
  }

  /// Contenu en ligne du document [index], avec repli JW.ORG si WOL échoue.
  Future<WolPage> loadOnlinePage(int index) async {
    final doc = documents[index];
    final key = doc.onlinePath ?? '';
    final cached = _onlinePages[key];
    if (cached != null) return cached;

    final pending = _loadOnlinePage(doc, key);
    _onlinePages[key] = pending;
    try {
      return await pending;
    } catch (_) {
      _onlinePages.remove(key);
      rethrow;
    }
  }

  Future<WolPage> _loadOnlinePage(Document doc, String key) async {
    final jwOrgUrl = JwOrgClient.parseArticlePagePath(key);
    if (jwOrgUrl != null) {
      return jwOrg.loadArticleUrl(jwOrgUrl);
    }

    WolPage page;
    try {
      page = await wol.loadPage(key);
    } catch (wolError) {
      if (doc.isBibleChapter() || doc.mepsDocumentId <= 0) {
        rethrow;
      }
      try {
        page = await jwOrg.loadPage(doc.mepsDocumentId, path: key);
      } catch (jwOrgError) {
        throw OnlinePageLoadException(wolError, jwOrgError);
      }
    }

    if (!doc.isBibleChapter() && page.title.isNotEmpty) {
      doc.title = page.title;
      doc.displayTitle = page.title;
      _apiTitledPaths.add(key);
    }

    // Cantique (docClass-31) lu sur WOL : la partition (mode image) n'existe que sur jw.org
    // (#docSubImg). On la récupère là-bas ; un échec laisse simplement le texte.
    if (page.imageModeUrls.isEmpty &&
        doc.mepsDocumentId > 0 &&
        page.className.split(RegExp(r'\s+')).contains('docClass-31')) {
      try {
        final jwPage = await jwOrg.loadPage(doc.mepsDocumentId, path: key);
        if (jwPage.imageModeUrls.isNotEmpty) {
          page = page.withImageModeUrls(jwPage.imageModeUrls);
        }
      } catch (_) {}
    }
    return page;
  }

  Future<List<WolPage>> loadOnlineBibleVerses({
    required String bible,
    required String targetVerses,
  }) async {
    final index = selectedDocumentId;
    if (index < 0 || index >= documents.length) {
      throw StateError('Aucun document JW.ORG sélectionné');
    }

    final page = await loadOnlinePage(index);
    return jwOrg.loadBibleVersePages(
      bibleHtmlApis: page.bibleHtmlApis,
      bible: bible,
      targetVerses: targetVerses,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Chargement des documents
  // ─────────────────────────────────────────────────────────────────────────

  static const String _displayTitleJoin = '''
    LEFT JOIN (
      SELECT pvi.DefaultDocumentId AS TitleDocumentId,
             pvi.Title             AS DisplayTitle,
             MIN(pvi.rowid)
      FROM PublicationViewItem pvi
      JOIN PublicationViewSchema pvs
        ON pvi.SchemaType = pvs.SchemaType
      WHERE pvs.DataType = 'name'
        AND pvi.DefaultDocumentId IS NOT NULL
      GROUP BY pvi.DefaultDocumentId
    ) dt ON dt.TitleDocumentId = Document.DocumentId
  ''';

  Future<bool> _checkMultimediaTables() async {
    if (_hasMultimediaTables != null) return _hasMultimediaTables!;

    final tableCheck = await database.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='DocumentMultimedia'",
    );
    return _hasMultimediaTables = tableCheck.isNotEmpty;
  }

  Future<void> fetchDocuments() async {
    if (online) return;
    final bool isRtl = publication.mepsLanguage.isRtl;

    try {
      List<Map<String, Object?>> result;

      if (_safeIsBible()) {
        result = await database.rawQuery('''
          SELECT 
            Document.*,
            dt.DisplayTitle AS DisplayTitle,

            BibleChapter.BookNumber,
            BibleChapter.ChapterNumber,
            BibleChapter.Content AS ChapterContent,
            BibleChapter.PreContent,
            BibleChapter.PostContent,
            BibleChapter.FirstVerseId,
            BibleChapter.LastVerseId

          FROM Document
          $_displayTitleJoin
          LEFT JOIN BibleBook ON Document.Type = 2 AND BibleBook.BookDocumentId = Document.DocumentId
          LEFT JOIN BibleChapter ON BibleChapter.BookNumber = BibleBook.BibleBookId
        ''');
      } else if (await _checkMultimediaTables()) {
        result = await database.rawQuery('''
          SELECT 
            Document.*, 
            dt.DisplayTitle AS DisplayTitle,
            MAX(m.FilePath) AS FilePath
          FROM Document
          $_displayTitleJoin
          LEFT JOIN DocumentMultimedia dm 
            ON dm.DocumentId = Document.DocumentId 
            AND dm.BeginParagraphOrdinal IS NULL 
            AND dm.EndParagraphOrdinal IS NULL
          LEFT JOIN Multimedia m ON dm.MultimediaId = m.MultimediaId
          GROUP BY Document.DocumentId
        ''');
      } else {
        result = await database.rawQuery('''
          SELECT 
            Document.*, 
            dt.DisplayTitle AS DisplayTitle,
            NULL AS FilePath
          FROM Document
          $_displayTitleJoin
        ''');
      }

      final List<Document> built = List<Document>.generate(
        result.length,
        (i) => Document.fromMap(database, publication, result[i]),
      );

      documents = isRtl ? built.reversed.toList() : built;

      _buildIndexes();

      if (initMepsDocumentId != null) {
        if (initBookNumber != null && initChapterNumber != null) {
          selectedDocumentId = getIndexFromBookNumberAndChapterNumber(
            initBookNumber!,
            initChapterNumber!,
          );
        } else {
          selectedDocumentId = getIndexFromMepsDocumentId(initMepsDocumentId!);
        }
      }
    } catch (e) {
      AppLogger.logger.e(
        'Erreur lors de la récupération des documents',
        error: e,
      );
    }
  }

  void _buildIndexes() {
    _indexByMepsDocumentId.clear();
    _indexByBookAndChapter.clear();

    for (int i = 0; i < documents.length; i++) {
      final doc = documents[i];

      final int mepsId = doc.mepsDocumentId;
      _indexByMepsDocumentId.putIfAbsent(mepsId, () => i);

      final book = doc.bookNumber;
      final chapter = doc.chapterNumberBible;
      if (book != null && chapter != null) {
        _indexByBookAndChapter.putIfAbsent(
          _bookChapterKey(book, chapter),
          () => i,
        );
      }
    }
  }

  static int _bookChapterKey(int book, int chapter) => book * 100000 + chapter;

  // ─────────────────────────────────────────────────────────────────────────
  // Accès
  // ─────────────────────────────────────────────────────────────────────────

  Document getCurrentDocument() => documents[selectedDocumentId];

  Document getDocumentAt(int index) => documents[index];

  Document getDocumentFromMepsDocumentId(int mepsDocumentId) {
    final index = _indexByMepsDocumentId[mepsDocumentId];
    if (index == null) throw StateError('No element');
    return documents[index];
  }

  int getIndexFromMepsDocumentId(int mepsDocumentId) {
    return _indexByMepsDocumentId[mepsDocumentId] ?? -1;
  }

  int getIndexFromBookNumberAndChapterNumber(
    int bookNumber,
    int chapterNumber,
  ) {
    return _indexByBookAndChapter[_bookChapterKey(bookNumber, chapterNumber)] ??
        -1;
  }

  int getIndexFromBookMepsDocumentIdAndChapterNumber(
    int mepsDocumentId,
    int chapterNumber,
  ) {
    return documents.indexWhere(
      (element) =>
          element.mepsDocumentId == mepsDocumentId &&
          element.chapterNumberBible == chapterNumber,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Signets
  // ─────────────────────────────────────────────────────────────────────────

  void addBookmark(Bookmark bookmark) {
    bookmarks.add(bookmark);
  }

  void removeBookmark(Bookmark bookmark) {
    bookmarks.remove(bookmark);
  }

  void clearAllBookmarks() {
    bookmarks.clear();
  }

  Future<void> refreshAllBookmarks() async {
    bookmarks = await UserdataDatabase().getBookmarksFromPub(publication);
  }

  List<Bookmark> getBookmarksFromDocument({required Document document}) {
    final bool isBibleChapter = document.isBibleChapter();

    if (isBibleChapter) {
      return bookmarks
          .where(
            (bookmark) =>
                bookmark.location.bookNumber == document.bookNumber &&
                bookmark.location.chapterNumber == document.chapterNumberBible,
          )
          .toList();
    }
    return bookmarks
        .where(
          (bookmark) =>
              bookmark.location.mepsDocumentId == document.mepsDocumentId,
        )
        .toList();
  }
}
