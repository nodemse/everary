import 'package:sqflite/sqflite.dart';

import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/publication/models/menu_list_item.dart';
import 'package:everary/features/publication/models/tab_items.dart';

/// Menu déjà construit, gardé en mémoire pour qu'une réouverture soit instantanée.
class _MenuCacheEntry {
  final String version;
  final List<TabWithItems> tabs;
  final int initialTabIndex;

  const _MenuCacheEntry(this.version, this.tabs, this.initialTabIndex);
}

class PublicationMenuController {
  /// Nombre maximum de menus gardés en mémoire.
  static const int _maxCachedMenus = 24;

  /// Cache partagé : clé = publication + langue + numéro, version = base + hash + timestamp.
  /// Si la publication est mise à jour (hash / timestamp différents) l'entrée est ignorée.
  static final Map<String, _MenuCacheEntry> _menuCache = {};

  final Publication publication;
  final List<TabWithItems> tabsWithItems = [];
  int initialTabIndex = 0;

  List<Map<String, dynamic>> suggestions = [];

  bool _multimediaExists = false;
  bool _documentMultimediaExists = false;
  bool _hasMultimediaColumns = false;
  bool _hasCommentaryColumn = false;
  bool _hasContextTitleColumn = false;
  bool _hasFeatureTitleColumn = false;
  bool _hasDocumentMetadataTable = false;

  /// true : menu lu en ligne (WOL), converti dans les mêmes classes que le menu hors ligne.
  final bool online;

  /// Menu en ligne venant d'ailleurs que WOL (JW Documents).
  final Future<OnlineMenuData> Function()? onlineLoader;

  PublicationMenuController(this.publication, {this.online = false, this.onlineLoader});

  String get _cacheKey => publication.getUniqueKey();

  String get _cacheVersion => '${publication.databasePath}|${publication.hash}|${publication.timeStamp}';

  /// [autoStartBackgroundLoad] : si false, l'appelant déclenche lui-même
  /// [startBackgroundLoad] (par exemple après le premier affichage du menu).
  Future<void> init({bool autoStartBackgroundLoad = true}) async {
    if (online) return _initOnline();

    // Un gestionnaire créé pour la lecture en ligne ne doit pas servir à une publication téléchargée
    if (publication.documentsManager?.online == true) publication.documentsManager = null;

    final manager = publication.documentsManager ??= DocumentsManager(publication: publication);

    // Ouverture de la base + signets (+ documents hors Bible) : on le lance sans l'attendre
    // tout de suite, pour que les requêtes du menu démarrent dès que la base est ouverte.
    final Future<void> managerReady = manager.initializeDatabaseAndData(fromMenu: true);

    final cached = _menuCache[_cacheKey];
    if (cached != null && cached.version == _cacheVersion) {
      // Menu déjà construit : aucune requête à refaire
      tabsWithItems
        ..clear()
        ..addAll(cached.tabs);
      initialTabIndex = cached.initialTabIndex;
    } else {
      await manager.ensureDatabaseOpen();
      await _fetchItems(manager.database);
      _storeInCache();
    }

    // Même garantie qu'avant : à la fin de init(), le manager est prêt
    await managerReady;

    if (autoStartBackgroundLoad) startBackgroundLoad();
  }

  /// Menu en ligne : seuls certains onglets sont chargés (voir [OnlineMenuData.ensureTab]).
  OnlineMenuData? _onlineData;

  /// Texte alternatif de l'image d'en-tête (menu en ligne jw.org) ; vide sinon.
  String headerImageAlt = '';

  /// true si l'onglet [index] est prêt à être affiché (toujours vrai hors ligne).
  bool isTabLoaded(int index) => _onlineData?.isTabLoaded(index) ?? true;

  /// Menu en ligne : charge l'onglet [index] s'il ne l'est pas encore. Retourne true s'il vient
  /// d'être chargé (il faut alors reconstruire l'affichage).
  Future<bool> loadTab(int index) async {
    final data = _onlineData;
    if (data == null || !await data.ensureTab(index)) return false;
    tabsWithItems[index] = data.tabs[index];
    _addOnlineDocuments(data);
    return true;
  }

  /// Ajoute au lecteur les documents découverts dans un onglet chargé après coup.
  void _addOnlineDocuments(OnlineMenuData data) {
    final manager = publication.documentsManager;
    if (manager == null || !manager.online || data.bookNames.isNotEmpty) return;
    // Liste remplacée dans l'ordre de lecture (et non ajoutée à la fin)
    manager.replaceOnlineDocuments(data.docPaths, data.titles);
  }

  Future<void> _initOnline() async {
    final data = _onlineData = await (onlineLoader?.call() ?? WolClient(publication.mepsLanguage).loadOnlineMenu(publication));

    tabsWithItems
      ..clear()
      ..addAll(data.tabs);
    initialTabIndex = data.initialTabIndex;
    // Description du sommaire jw.org (adDesc), affichée sous le titre de la publication
    if (publication.description.isEmpty && data.description.isNotEmpty) {
      publication.description = data.description;
    }
    // Image d'en-tête : texte alternatif (accessibilité) et, à défaut de couverture, l'image jw.org
    headerImageAlt = data.imageAlt;
    if ((publication.networkImageLsr ?? '').isEmpty && data.imageUrl.startsWith('http')) {
      publication.networkImageLsr = data.imageUrl;
    }

    var manager = publication.documentsManager;
    if (manager == null || !manager.online) {
      manager = publication.documentsManager = DocumentsManager(publication: publication, online: true);
    }

    if (data.bookNames.isNotEmpty) {
      await manager.initializeOnlineBible(data.bookNames);
    } else {
      await manager.initializeOnline(data.docPaths, data.titles);
    }
  }

  /// Charge en arrière-plan ce dont le menu n'a pas besoin pour s'afficher
  /// (tous les chapitres de la Bible).
  void startBackgroundLoad() {
    if (!online && publication.isBible()) {
      publication.documentsManager?.initializeBibleDocuments();
    }
  }

  void _storeInCache() {
    _menuCache.remove(_cacheKey);
    _menuCache[_cacheKey] = _MenuCacheEntry(
      _cacheVersion,
      List<TabWithItems>.unmodifiable(tabsWithItems),
      initialTabIndex,
    );
    while (_menuCache.length > _maxCachedMenus) {
      _menuCache.remove(_menuCache.keys.first);
    }
  }

  Future<void> _fetchItems(Database db) async {
    try {
      // 1. Tout ce qui ne dépend de rien est lancé en même temps
      final tablesFuture = Future.wait([
        checkIfTableExists(db, 'Multimedia'),
        checkIfTableExists(db, 'DocumentMultimedia'),
        checkIfTableExists(db, 'BibleBook'),
        checkIfTableExists(db, 'DocumentMetadata'),
      ]);
      final contextTitleFuture = checkIfColumnsExists(db, 'Document', ['ContextTitle']);
      final featureTitleFuture = checkIfColumnsExists(db, 'Document', ['FeatureTitle']);
      final Future<List<Map<String, dynamic>>> tabsFuture = db.rawQuery('''
        SELECT pvi.PublicationViewItemId, pvi.Title,
               COALESCE(CASE WHEN pvi.ChildTemplateSchemaType != pvi.SchemaType THEN cvs.DataType END, vs.DataType) AS DataType
        FROM PublicationView pv
        INNER JOIN PublicationViewItem pvi ON pvi.PublicationViewId = pv.PublicationViewId AND pvi.ParentPublicationViewItemId = -1
        LEFT JOIN (SELECT SchemaType, MIN(DataType) AS DataType FROM PublicationViewSchema GROUP BY SchemaType) vs ON pvi.SchemaType = vs.SchemaType
        LEFT JOIN (SELECT SchemaType, MIN(DataType) AS DataType FROM PublicationViewSchema GROUP BY SchemaType) cvs ON pvi.ChildTemplateSchemaType = cvs.SchemaType
        WHERE pv.Symbol = 'jwpub';
      ''');

      // 2. Colonnes à vérifier (selon l'existence des tables), toujours en parallèle
      final tables = await tablesFuture;
      final bool multimediaExists = tables[0];
      final bool documentMultimediaExists = tables[1];
      final bool bibleBookExists = tables[2];
      final bool documentMetadataExists = tables[3];

      final Future<bool> multimediaColumnsFuture =
          multimediaExists ? checkIfColumnsExists(db, 'Multimedia', ['CategoryType']) : Future<bool>.value(false);
      final Future<bool> commentaryFuture =
          bibleBookExists ? _bibleBookHasCommentary(db) : Future<bool>.value(false);

      final List<Map<String, dynamic>> tabs = await tabsFuture;

      // 3. Bible : quels onglets contiennent les livres ? (une requête par onglet, en parallèle)
      final List<bool> bibleTabFlags = publication.isBible()
          ? await Future.wait(tabs.map((tab) => _isBibleTab(db, tab['PublicationViewItemId'] as int)))
          : List<bool>.filled(tabs.length, false);

      _multimediaExists = multimediaExists;
      _documentMultimediaExists = documentMultimediaExists;
      _hasDocumentMetadataTable = documentMetadataExists;
      _hasMultimediaColumns = await multimediaColumnsFuture;
      _hasContextTitleColumn = await contextTitleFuture;
      _hasFeatureTitleColumn = await featureTitleFuture;
      _hasCommentaryColumn = await commentaryFuture;

      // 4. La base MEPS est attachée UNE seule fois pour toutes les requêtes Bible
      final bool needsMeps = bibleTabFlags.any((isBibleTab) => isBibleTab);
      if (needsMeps && !await isDatabaseAttached(db, 'meps')) {
        final mepsFilePath = getMepsUnitDatabasePath();
        await attachDatabases(db, {'meps': mepsFilePath});
      }

      // 5. Les éléments de tous les onglets sont chargés en parallèle
      var rawItemsPerTab = <List<Map<String, dynamic>>>[];
      try {
        rawItemsPerTab = await Future.wait(List.generate(tabs.length, (i) {
          final parentId = tabs[i]['PublicationViewItemId'] as int;
          return bibleTabFlags[i] ? _getItemsForBible(db, parentId) : _getItemsForStandardPublication(db, parentId);
        }));
      } finally {
        if (needsMeps && await isDatabaseAttached(db, 'meps')) {
          await detachDatabases(db, ['meps']);
        }
      }

      // Rend la main au moteur de rendu : le spinner peut se repeindre avant la construction
      await Future<void>.delayed(Duration.zero);

      // 6. Construction des listes (dans l'ordre des onglets, comme avant)
      tabsWithItems.clear();
      for (int i = 0; i < tabs.length; i++) {
        tabsWithItems.add(TabWithItems(tab: tabs[i], items: _buildItemList(rawItemsPerTab[i], i)));
      }
    } catch (e) {
      throw Exception('PublicationMenuController._fetchItems: $e');
    }
  }

  Future<bool> _bibleBookHasCommentary(Database db) async {
    final bibleColumns = await getColumnsForTable(db, 'BibleBook');
    return bibleColumns.contains('HasCommentary');
  }

  Future<bool> _isBibleTab(Database db, int parentId) async {
    final check = await db.rawQuery('''
      SELECT 1 FROM PublicationViewItem pvi
      INNER JOIN Document d ON d.DocumentId = pvi.DefaultDocumentId
      WHERE d.Type = 2 AND (
        pvi.ParentPublicationViewItemId = ?
        OR pvi.ParentPublicationViewItemId IN (SELECT PublicationViewItemId FROM PublicationViewItem WHERE ParentPublicationViewItemId = ?)
      ) LIMIT 1
    ''', [parentId, parentId]);
    return check.isNotEmpty;
  }

  /// Transforme les lignes SQL d'un onglet en éléments de liste.
  /// Même résultat qu'avant, mais en un seul passage (avant : `any` / `where` relancés
  /// pour chaque élément, donc O(n²)).
  List<ListItem> _buildItemList(List<Map<String, dynamic>> rawItems, int tabIndex) {
    final List<ListItem> itemList = [];

    final Set<int?> itemIds = {};
    final Map<int?, List<Map<String, dynamic>>> childrenByParent = {};
    bool tabHasImage = false;

    for (final item in rawItems) {
      itemIds.add(item['PublicationViewItemId'] as int?);
      childrenByParent.putIfAbsent(item['ParentPublicationViewItemId'] as int?, () => []).add(item);
      if (item['FilePath'] != null) tabHasImage = true;
    }

    for (final item in rawItems) {
      final int? parentId = item['ParentPublicationViewItemId'] as int?;

      // On ne traite que les éléments racines de l'onglet (ceux dont le parent n'est pas dans la liste)
      if (itemIds.contains(parentId)) continue;

      // Titre de section (ex: Hébraïques) ou conteneur sans document
      if (item['MepsDocumentId'] == null && item['BookNumber'] == null) {
        final int currentId = item['PublicationViewItemId'] as int;
        final List<Map<String, dynamic>> subItemsRaw = childrenByParent[currentId] ?? const <Map<String, dynamic>>[];
        final bool groupHasImage = subItemsRaw.any((s) => s['FilePath'] != null);
        bool containsBibleBooks = false;
        final List<ListItem> subList = [];

        for (final s in subItemsRaw) {
          if (s['BookNumber'] != null) containsBibleBooks = true;
          subList.add(_mapToListItem(s, groupHasImage));
        }

        if (containsBibleBooks) initialTabIndex = tabIndex;

        itemList.add(ListItem(
          title: (item['DisplayTitle'] ?? item['Title'] ?? '') as String,
          isTitle: true,
          isBibleBooks: containsBibleBooks,
          showImage: false,
          subItems: subList,
        ));
      } else {
        itemList.add(_mapToListItem(item, tabHasImage));
      }
    }

    return itemList;
  }

  Future<List<Map<String, dynamic>>> _getItemsForStandardPublication(Database db, int parentId) async {
    final useMultimedia = _documentMultimediaExists && _multimediaExists && _hasMultimediaColumns;

    return await db.rawQuery('''
      SELECT pvi.PublicationViewItemId, pvi.ParentPublicationViewItemId, pvi.Title,
             d.Title AS DisplayTitle, d.MepsDocumentId, pvs.DataType,
             ${_hasContextTitleColumn ? 'd.ContextTitle AS ContextTitle,' : ''}
             ${_hasFeatureTitleColumn ? 'd.FeatureTitle AS FeatureTitle,' : ''}
             pvs.DataType
             ${_hasDocumentMetadataTable ? ', dmd.Value AS Description' : ', NULL AS Description'}
             ${useMultimedia ? ', MAX(CASE WHEN m.CategoryType = 9 THEN m.FilePath END) AS FilePath' : ', NULL AS FilePath'}
      FROM PublicationViewItem pvi
      INNER JOIN PublicationViewSchema pvs ON pvi.SchemaType = pvs.SchemaType
      LEFT JOIN Document d ON d.DocumentId = pvi.DefaultDocumentId
      ${_documentMultimediaExists ? 'LEFT JOIN DocumentMultimedia dm ON dm.DocumentId = pvi.DefaultDocumentId' : ''}
      ${useMultimedia ? 'LEFT JOIN Multimedia m ON dm.MultimediaId = m.MultimediaId' : ''}
      LEFT JOIN PublicationViewItem pvx ON pvx.PublicationViewItemId = pvi.ParentPublicationViewItemId AND pvx.ParentPublicationViewItemId = ? AND pvx.DefaultDocumentId = -1
      ${_hasDocumentMetadataTable ? 'LEFT JOIN DocumentMetadata dmd ON dmd.DocumentId = d.DocumentId AND dmd.MetadataKey = \'WEB:OnSiteAdDescription\'' : ''}
      WHERE pvi.ParentPublicationViewItemId = ? OR pvx.PublicationViewItemId IS NOT NULL
      GROUP BY pvi.PublicationViewItemId;
    ''', [parentId, parentId]);
  }

  /// La base MEPS doit déjà être attachée (voir [_fetchItems]).
  Future<List<Map<String, dynamic>>> _getItemsForBible(Database db, int parentId) async {
    return await db.rawQuery('''
        -- 1. On pré-calcule les IDs des sections en utilisant les métadonnées MEPS
        WITH Metadata AS (
            SELECT
                bi.FirstBookOfGreekScripturesNumber,
                bi.Name AS BibleName
            FROM meps.BibleInfo bi
            INNER JOIN BiblePublication bp ON bp.BibleVersion = bi.Name
            WHERE bp.BiblePublicationId = 1
            LIMIT 1
        ),
        SectionsInfo AS (
            SELECT
                item.PublicationViewItemId,
                (SELECT MIN(bb_sub.BibleBookId)
                FROM BibleBook bb_sub
                JOIN Document d_sub ON d_sub.DocumentId = bb_sub.BookDocumentId
                JOIN PublicationViewItem pvi_sub ON pvi_sub.DefaultDocumentId = d_sub.DocumentId
                WHERE pvi_sub.ParentPublicationViewItemId = item.PublicationViewItemId) as MinBookId
            FROM PublicationViewItem item
            CROSS JOIN Metadata
            WHERE item.ParentPublicationViewItemId = ?
        ),
        Map AS (
            SELECT
                (SELECT PublicationViewItemId FROM SectionsInfo
                WHERE MinBookId < (SELECT FirstBookOfGreekScripturesNumber FROM Metadata) LIMIT 1) AS HebSectionId,
                (SELECT PublicationViewItemId FROM SectionsInfo
                WHERE MinBookId >= (SELECT FirstBookOfGreekScripturesNumber FROM Metadata) LIMIT 1) AS GreSectionId
        )

        -- Requête finale
        SELECT
            p.PublicationViewItemId,
            p.ParentPublicationViewItemId,
            p.Title,
            NULL AS BookNumber,
            NULL AS MedTitle,
            NULL AS LargeTitle,
            NULL AS GroupId,
            NULL AS HasCommentary,
            NULL AS isBookExist
        FROM PublicationViewItem p
        WHERE p.ParentPublicationViewItemId = ?

        UNION ALL

        SELECT
            pvi.PublicationViewItemId,
            CASE
                WHEN bbn.BookNumber < (SELECT FirstBookOfGreekScripturesNumber FROM Metadata) THEN Map.HebSectionId
                ELSE Map.GreSectionId
            END AS ParentPublicationViewItemId,
            bbn.OfficialBookAbbreviation AS Title,
            bbn.BookNumber,
            bbn.StandardBookAbbreviation AS MedTitle,
            bbn.StandardBookName AS LargeTitle,
            bbg.GroupId,
            ${_hasCommentaryColumn ? 'bb.HasCommentary' : '0'} AS HasCommentary,
            MAX(CASE WHEN bb.BibleBookId IS NOT NULL THEN 1 ELSE 0 END) AS isBookExist
        FROM meps.BibleBookName bbn
        CROSS JOIN Map
        CROSS JOIN Metadata
        INNER JOIN meps.BibleCluesInfo bci ON bbn.BibleCluesInfoId = bci.BibleCluesInfoId
        INNER JOIN meps.BibleInfo bi ON bci.BibleInfoId = bi.BibleInfoId AND bi.Name = Metadata.BibleName
        INNER JOIN meps.BibleBookGroup bbg ON bbn.BookNumber = bbg.BookNumber
        LEFT JOIN BibleBook bb ON bb.BibleBookId = bbn.BookNumber
        LEFT JOIN Document d ON d.DocumentId = bb.BookDocumentId
        LEFT JOIN PublicationViewItem pvi ON pvi.DefaultDocumentId = d.DocumentId
        WHERE bci.LanguageId = ?
        GROUP BY bbn.BookNumber
        ORDER BY BookNumber ASC;
      ''', [parentId, parentId, publication.mepsLanguage.languageId]);
  }

  ListItem _mapToListItem(Map<String, dynamic> item, bool showImageContainer) {
    return ListItem(
      title: (item['Title'] ?? '').toString().trim(),
      subTitle: (item['ContextTitle'] ?? item['FeatureTitle'] ?? '').toString().trim(),
      mediumTitle: (item['MedTitle'] ?? '').toString().trim(),
      largeTitle: (item['LargeTitle'] ?? '').toString().trim(),
      displayTitle: item['DisplayTitle'] ?? '',
      imageFilePath: item['FilePath'] ?? '',
      description: item['Description'] ?? '',
      dataType: item['DataType'] ?? 'name',
      groupId: item['GroupId'],
      hasCommentary: (item['HasCommentary'] ?? 0) == 1,
      bibleBookNumber: item['BookNumber'],
      mepsDocumentId: item['MepsDocumentId'] ?? -1,
      isTitle: false,
      showImage: showImageContainer || item['FilePath'] != null,
      isBookExist: item['isBookExist'] == 1,
    );
  }

  Future<void> initAudio() async => await publication.fetchMedias();
}