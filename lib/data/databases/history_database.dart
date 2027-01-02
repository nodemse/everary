import 'package:everary/features/library/widgets/recently_viewed_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/jwhub/jwhub_reader.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:sqflite/sqflite.dart';
import 'package:synchronized/synchronized.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

class HistoryDatabase {
  static final HistoryDatabase _instance = HistoryDatabase._internal();
  factory HistoryDatabase() => _instance;
  HistoryDatabase._internal();

  late Database database;

  /// ATTACH / DETACH agissent sur la connexion partagée : un seul chargement à la fois, sinon l'un
  /// détache `catalog` au milieu de la requête de l'autre.
  final Lock _catalogLock = Lock();

  static const int _version = 4;

  Future<void> initialize() async {
    final historyFilePath = getHistoryDatabasePath();

    database = await openDatabase(
        historyFilePath,
        version: _version,
        onCreate: (db, version) async {
          await createDbHistory(db);
          await _createSearchHistory(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          // v2 : lien des articles jw.org (permet de les rouvrir depuis l'historique)
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE "History" ADD COLUMN "ArticleLink" TEXT');
          }
          // v3 : historique des recherches
          if (oldVersion < 3) await _createSearchHistory(db);
          // v4 : image des vidéos et des audios, pour « Consultés récemment »
          if (oldVersion < 4) {
            await db.execute('ALTER TABLE "History" ADD COLUMN "ImageUrl" TEXT');
          }
        },
    );
  }

  static Future<void> _createSearchHistory(Database db) => db.execute(
    'CREATE TABLE IF NOT EXISTS "SearchHistory" ("Query" TEXT NOT NULL PRIMARY KEY COLLATE NOCASE, '
    '"LastUsed" INTEGER NOT NULL, "UseCount" INTEGER NOT NULL DEFAULT 1)',
  );

  Future<void> addSearch(String query) async {
    final text = query.trim();
    if (text.length < 2) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final updated = await database.rawUpdate(
        'UPDATE SearchHistory SET Query = ?, LastUsed = ?, UseCount = UseCount + 1 WHERE Query = ?', [text, now, text]);
    if (updated == 0) await database.insert('SearchHistory', {'Query': text, 'LastUsed': now});
  }

  /// Dernières recherches contenant [text] (toutes si vide).
  Future<List<String>> searchHistory(String text, {int limit = 8}) async {
    final rows = await database.query('SearchHistory',
        where: text.isEmpty ? null : 'Query LIKE ?',
        whereArgs: text.isEmpty ? null : ['%$text%'],
        orderBy: 'LastUsed DESC',
        limit: limit);
    return [for (final row in rows) row['Query'] as String];
  }

  Future<void> removeSearch(String query) => database.delete('SearchHistory', where: 'Query = ?', whereArgs: [query]);

  Future<void> clearSearchHistory() => database.delete('SearchHistory');

  Future<void> close() async {
    await database.close();
  }

  Future<void> deleteAllHistory() async {
    await database.delete("History");
    changes.value++;
    await clearSearchHistory();
  }

  Future<List<Map<String, dynamic>>> loadAllHistory(int? bottomBarIndex) async {
    // Gestion dynamique de la clause WHERE et des arguments
    String whereClause = '';
    List<dynamic> arguments = [];
    
    if (bottomBarIndex != null) {
      whereClause = 'WHERE History.NavigationBottomBarIndex = ?';
      arguments.add(bottomBarIndex);
    }

    // Sans catalogue (premier lancement, hors ligne), l'historique s'affiche sans les titres du catalogue
    final result = !CatalogDatabase().isReady
        ? await database.rawQuery('SELECT History.* FROM History $whereClause ORDER BY History.LastVisited DESC', arguments)
        : await _catalogLock.synchronized(() async {
      await attachDatabases(database, {
        'catalog': CatalogDatabase().database.path,
      });
      try {
        return await database.rawQuery('''
        SELECT 
          History.*,
          cat.ShortTitle AS PublicationTitle,
          cat.IssueTitle AS PublicationIssueTitle,
          cat.PublicationTypeId,
          History.MepsLanguageId
        FROM History
        LEFT JOIN catalog.Publication cat 
          ON cat.MepsLanguageId = History.MepsLanguageId 
          AND cat.KeySymbol = History.KeySymbol
          AND cat.IssueTagNumber = History.IssueTagNumber
        $whereClause
        ORDER BY History.LastVisited DESC
      ''', arguments);
      } finally {
        await detachDatabases(database, ['catalog']);
      }
    });

    return [
      for (final row in result)
        if (MepsLanguages.fromId(row['MepsLanguageId'] as int?) case final language?)
          {
            ...row,
            'LanguageSymbol': language.symbol,
            'LanguageVernacularName': language.vernacularName,
            'IsSignLanguage': language.isSignLanguage ? 1 : 0,
            'IsRTL': language.isRtl ? 1 : 0,
          }
        else
          row,
    ];
  }

  Future<List<Map<String, dynamic>>> getMostUsedLanguages() async {
    final result = await database.rawQuery('''
       SELECT MepsLanguageId, COUNT(*) AS Occurrences
       FROM History
       GROUP BY MepsLanguageId
       ORDER BY Occurrences DESC
       LIMIT 5;
    ''');

    return result;
  }

  /// [articleLink] : URL d'un article jw.org (sans numéro de document fiable) ; il sert alors de clé et
  /// l'entrée se rouvre avec le même lecteur d'articles que partout ailleurs (showPageArticle).
  Future<void> insertDocument(String displayTitle, Publication pub, int docId, int? startParagraphId, int? endParagraphId, {String? articleLink}) async {
    final bool isArticle = articleLink != null && articleLink.isNotEmpty;
    List<Map<String, dynamic>> existing = await database.query(
      "History",
      where: isArticle
          ? "ArticleLink = ? AND Type = ?"
          : "DocumentId = ? AND MepsLanguageId = ? AND Type = ? AND ArticleLink IS NULL",
      whereArgs: isArticle
          ? [articleLink, "document"]
          : [docId, pub.mepsLanguage.languageId, "document"],
    );

    if (existing.isNotEmpty) {
      await database.update(
        "History",
        {
          "DisplayTitle": displayTitle,
          "ArticleLink": isArticle ? articleLink : null,
          "StartBlockIdentifier": startParagraphId,
          "EndBlockIdentifier": endParagraphId,
          "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value,
        },
        where: "HistoryId = ?",
        whereArgs: [existing.first["HistoryId"]],
      );
      changes.value++;
    }
    else {
      await database.insert("History", {
        "DisplayTitle": displayTitle,
        "DocumentId": docId,
        "StartBlockIdentifier": startParagraphId,
        "EndBlockIdentifier": endParagraphId,
        "KeySymbol": pub.keySymbol,
        "IssueTagNumber": pub.issueTagNumber,
        "MepsLanguageId": pub.mepsLanguage.languageId,
        "ArticleLink": isArticle ? articleLink : null,
        "Type": "document",
        "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value
      });
      changes.value++;
    }
  }

  Future<void> insertBibleChapter(String displayTitle, Publication bible, int bibleBook, int bibleChapter, int? startVerse, int? endVerse) async {
    List<Map<String, dynamic>> existing = await database.query(
      "History",
      where: "KeySymbol = ? AND BookNumber = ? AND ChapterNumber = ? AND MepsLanguageId = ? AND Type = ?",
      whereArgs: [bible.keySymbol, bibleBook, bibleChapter, bible.mepsLanguage.languageId, "chapter"],
    );

    String lastDisplayTitle = startVerse == null && endVerse == null ? displayTitle : BibleCluesInfo().getVerses(bibleBook, bibleChapter, startVerse ?? 0, bibleBook, bibleChapter, endVerse ?? 0);

    if (existing.isNotEmpty) {
      await database.update(
        "History",
        {
          "DisplayTitle": lastDisplayTitle,
          "StartBlockIdentifier": startVerse,
          "EndBlockIdentifier": endVerse,
          "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value,
        },
        where: "HistoryId = ?",
        whereArgs: [existing.first["HistoryId"]],
      );
      changes.value++;
    }
    else {
      await database.insert("History", {
        "DisplayTitle": lastDisplayTitle,
        "BookNumber": bibleBook,
        "ChapterNumber": bibleChapter,
        "StartBlockIdentifier": startVerse,
        "EndBlockIdentifier": endVerse,
        "KeySymbol": bible.keySymbol,
        "MepsLanguageId": bible.mepsLanguage.languageId,
        "Type": "chapter",
        "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value
      });
      changes.value++;
    }
  }

  Future<void> insertDatedText(String displayTitle, Publication pub, int firstDatedTextOffset, int lastDatedTextOffset) async {
    List<Map<String, dynamic>> existing = await database.query(
      "History",
      where: "FirstDatedTextOffset = ? AND LastDatedTextOffset = ? AND KeySymbol = ? AND MepsLanguageId = ? AND Type = ?",
      whereArgs: [firstDatedTextOffset, lastDatedTextOffset, pub.keySymbol, pub.mepsLanguage.languageId, "datedText"],
    );

    if (existing.isNotEmpty) {
      await database.update(
        "History",
        {
          "DisplayTitle": displayTitle,
          "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value,
        },
        where: "HistoryId = ?",
        whereArgs: [existing.first["HistoryId"]],
      );
      changes.value++;
    }
    else {
      await database.insert("History", {
        "DisplayTitle": displayTitle,
        "FirstDatedTextOffset": firstDatedTextOffset,
        "LastDatedTextOffset": lastDatedTextOffset,
        "KeySymbol": pub.keySymbol,
        "IssueTagNumber": pub.issueTagNumber,
        "MepsLanguageId": pub.mepsLanguage.languageId,
        "Type": "datedText",
        "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value
      });
      changes.value++;
    }
  }

  Future<void> insertMedia(Media media) async {
    if(media is Audio) {
      insertAudio(media);
    }
    else if(media is Video) {
      insertVideo(media);
    }
  }

  /// Image d'une vidéo ou d'un audio, la plus adaptée à une vignette carrée.
  static String? mediaImage(Media media) =>
      media.imagePath ??
      media.images?.squareImageUrl ??
      media.images?.squareFullSizeImageUrl ??
      media.images?.wideImageUrl ??
      media.images?.wideFullSizeImageUrl;

  Future<void> insertVideo(Video video) async {
    String? keySymbol = video.keySymbol;
    int? track = video.track;
    int? documentId = video.documentId;
    int? issueTagNumber = video.issueTagNumber;
    String? displayTitle = video.title;
    final mepsLanguageId = video.mepsLanguage.languageId;

    String whereClause = "Type = ?";
    List<dynamic> whereArgs = ["video"];

    if (keySymbol != null) {
      whereClause += " AND KeySymbol = ?";
      whereArgs.add(keySymbol);
    }

    if (track != null) {
      whereClause += " AND Track = ?";
      whereArgs.add(track);
    }

    if (documentId != null) {
      whereClause += " AND DocumentId = ?";
      whereArgs.add(documentId);
    }

    if (issueTagNumber != null) {
      whereClause += " AND IssueTagNumber = ?";
      whereArgs.add(issueTagNumber);
    }

    whereClause += " AND MepsLanguageId = ?";
    whereArgs.add(mepsLanguageId);

    List<Map<String, dynamic>> existing = await database.query(
      "History",
      where: whereClause,
      whereArgs: whereArgs,
    );

    if (existing.isNotEmpty) {
      await database.update(
        "History",
        {
          "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value,
          "ImageUrl": mediaImage(video),
        },
        where: "HistoryId = ?",
        whereArgs: [existing.first["HistoryId"]],
      );
      changes.value++;
    }
    else {
      await database.insert("History", {
        "DisplayTitle": displayTitle,
        "DocumentId": documentId,
        "KeySymbol": keySymbol,
        "Track": track,
        "IssueTagNumber": issueTagNumber ?? 0,
        "MepsLanguageId": mepsLanguageId,
        "ImageUrl": mediaImage(video),
        "Type": "video",
        "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value,
      });
      changes.value++;
    }
  }
  
  Future<void> insertAudio(Audio audio) async {
    String? keySymbol = audio.keySymbol;
    int? track = audio.track;
    int? documentId = audio.documentId;
    int? issueTagNumber = audio.issueTagNumber;
    String? displayTitle = audio.title;
    final mepsLanguageId = audio.mepsLanguage.languageId;

    String whereClause = "Type = ?";
    List<dynamic> whereArgs = ["audio"];

    if (keySymbol != null) {
      whereClause += " AND KeySymbol = ?";
      whereArgs.add(keySymbol);
    }

    if (track != null) {
      whereClause += " AND Track = ?";
      whereArgs.add(track);
    }

    if (documentId != null) {
      whereClause += " AND DocumentId = ?";
      whereArgs.add(documentId);
    }

    if (issueTagNumber != null) {
      whereClause += " AND IssueTagNumber = ?";
      whereArgs.add(issueTagNumber);
    }

    whereClause += " AND MepsLanguageId = ?";
    whereArgs.add(mepsLanguageId);


    List<Map<String, dynamic>> existing = await database.query(
      "History",
      where: whereClause,
      whereArgs: whereArgs,
    );

    if (existing.isNotEmpty) {
      await database.update(
        "History",
        {
          "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value,
          "ImageUrl": mediaImage(audio),
        },
        where: "HistoryId = ?",
        whereArgs: [existing.first["HistoryId"]],
      );
      changes.value++;
    }
    else {
      await database.insert("History", {
        "DisplayTitle": displayTitle,
        "DocumentId": documentId,
        "KeySymbol": keySymbol,
        "Track": track,
        "IssueTagNumber": issueTagNumber ?? 0,
        "MepsLanguageId": mepsLanguageId,
        "Type": "audio",
        "ImageUrl": mediaImage(audio),
        "NavigationBottomBarIndex": GlobalKeyService.mainPageKey.currentState!.currentNavigationBottomBarIndex.value
      });
      changes.value++;
    }
  }

  Future<List<dynamic>> searchUsedItems(List<dynamic> items, String sortType) async {
    Map<int, int> visitsMap = {};

    for (var item in items) {
      int? langId;
      String symbol = (item is Publication) ? item.keySymbol : (item as Media).keySymbol ?? '';
      int issueTag = (item is Publication) ? item.issueTagNumber : (item as Media).issueTagNumber ?? 0;

      if (item is Publication) {
        // Pour les publications, l'ID est déjà là
        langId = item.mepsLanguage.languageId;
      } else if (item is Media) {
        langId = MepsLanguages.fromSymbol(item.mepsLanguageSymbol)?.languageId;
      }

      // On récupère le nombre de visites dans la table History
      if (langId != null) {
        final result = await database.rawQuery('''
        SELECT SUM(VisitCount) as Total 
        FROM History 
        WHERE KeySymbol = ? AND IssueTagNumber = ? AND MepsLanguageId = ?
      ''', [symbol, issueTag, langId]);

        visitsMap[item.hashCode] = Sqflite.firstIntValue(result) ?? 0;
      } else {
        visitsMap[item.hashCode] = 0;
      }
    }

    // On trie la liste originale
    items.sort((a, b) {
      int scoreA = visitsMap[a.hashCode] ?? 0;
      int scoreB = visitsMap[b.hashCode] ?? 0;

      if (sortType == 'frequently_used') {
        return scoreB.compareTo(scoreA); // Plus visités en premier
      } else {
        return scoreA.compareTo(scoreB); // Moins visités en premier
      }
    });

    return items;
  }

  /// Fenêtre « Consultés récemment », comme JW Library.
  Future<void> showHistoryDialog(BuildContext mainContext, {int? bottomBarIndex}) async {
    final buildContext = GlobalKeyService.currentPageKey?.currentContext ?? mainContext;
    if (!buildContext.mounted) return;

    await showAppDialog<void>(
      context: buildContext,
      titleText: 'Consultés récemment',
      maxWidth: kMaxDialogWidth,
      useHorizontalPadding: true,
      content: Builder(
        builder: (context) {
          final bool isDark = Theme.of(context).brightness == Brightness.dark;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: RecentlyViewedList(
                    bottomBarIndex: bottomBarIndex,
                    max: 100,
                    onOpen: (item) {
                      Navigator.of(context).pop();
                      openHistoryItem(mainContext, item);
                    },
                  ),
                ),
              ),
              const Divider(height: 1),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: TextButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await deleteAllHistory();
                    },
                    child: Text('Tout effacer', style: TextStyle(fontSize: 16, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> deleteHistory(int historyId) async {
    await database.delete('History', where: 'HistoryId = ?', whereArgs: [historyId]);
    changes.value++;
  }

  /// Incrémenté à chaque nouvelle entrée (carte « Reprendre la lecture »).
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Rouvre une entrée de l'historique là où elle se trouvait.
  static Future<void> openHistoryItem(BuildContext mainContext, Map<String, dynamic> item) async {
                          if (item["Type"] == "video") {
                            final video = await MediatorDatabase().getMediaItem(
                              keySymbol: item['KeySymbol'] as String?,
                              track: item['Track'] as int?,
                              documentId: item['DocumentId'] as int?,
                              issueTagNumber: item['IssueTagNumber'] as int?,
                              mepsLanguage: item['MepsLanguageId'],
                              isVideo: true,
                            );
                            video?.showPlayer(mainContext);
                          } else if (item["Type"] == "audio") {
                            final audio = await MediatorDatabase().getMediaItem(
                              keySymbol: item['KeySymbol'] as String?,
                              track: item['Track'] as int?,
                              documentId: item['DocumentId'] as int?,
                              issueTagNumber: item['IssueTagNumber'] as int?,
                              mepsLanguage: item['MepsLanguageId'],
                              isVideo: false,
                            );
                            audio?.showPlayer(mainContext);
                          } else if (item["Type"] == "chapter") {
                            showChapterView(
                              mainContext,
                              item["KeySymbol"],
                              item["MepsLanguageId"],
                              item["BookNumber"],
                              item["ChapterNumber"],
                              firstVerseNumber: item["StartBlockIdentifier"],
                              lastVerseNumber: item["EndBlockIdentifier"],
                            );
                          } else if (item["Type"] == "document" && item["KeySymbol"] == 'jwdocs') {
                            await reopenJwArticle(item["DocumentId"] as int);
                          } else if (item["Type"] == "document" && '${item["ArticleLink"] ?? ''}'.isNotEmpty) {
                            // Article jw.org : même lecteur que la recherche, les nouveautés, les liens…
                            showPageArticle(
                              item["DisplayTitle"] ?? '',
                              item["ArticleLink"],
                              language: MepsLanguages.fromId(item["MepsLanguageId"] as int?),
                            );
                          } else if (item["Type"] == "document") {
                            showDocumentPage(
                              mainContext,
                              item["DocumentId"],
                              item["MepsLanguageId"],
                              startParagraphId: item["StartBlockIdentifier"],
                              endParagraphId: item["EndBlockIdentifier"],
                              launchInWeb: false,
                            );
                          } else if (item["Type"] == "datedText") {
                            showDailyText(
                              mainContext,
                              item["FirstDatedTextOffset"],
                              item["LastDatedTextOffset"],
                              item["KeySymbol"],
                              item["MepsLanguageId"],
                            );
                          }
  }

  IconData getIcon(Map item, Publication? pub) {
    int? publicationTypeId = item['PublicationTypeId'] ?? pub?.category.id;
    // 1. Cas spécifique du document avec PublicationTypeId
    if (item["Type"] == 'document' && publicationTypeId != null) {
      try {
        return PublicationCategory.all
            .firstWhere((cat) => cat.id == publicationTypeId)
            .icon;
      } 
      catch (e) {
        return JwIcons.document; // Sécurité si l'ID n'est pas trouvé
      }
    }

    // 2. Autres types
    switch (item["Type"]) {
      case 'datedText':
        return JwIcons.calendar;
      case 'chapter':
        return JwIcons.bible;
      case 'video':
        return JwIcons.video;
      case 'audio':
        return JwIcons.music;
      default:
        return JwIcons.document;
    }
  }

  Future<void> createDbHistory(Database db) async {
    await db.transaction((txn) async {
      // 1. Création de la table avec le format de date par défaut correct
      await txn.execute("""
        CREATE TABLE IF NOT EXISTS "History" (
          "HistoryId" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          "BookNumber" INTEGER,
          "ChapterNumber" INTEGER,
          "FirstDatedTextOffset" INTEGER,
          "LastDatedTextOffset" INTEGER,
          "DocumentId" INTEGER,
          "StartBlockIdentifier" INTEGER,
          "EndBlockIdentifier" INTEGER,
          "Track" INTEGER,
          "IssueTagNumber" INTEGER DEFAULT 0,
          "KeySymbol" TEXT,
          "MepsLanguageId" INTEGER,
          "DisplayTitle" TEXT,
          "Type" TEXT,
          "NavigationBottomBarIndex" INTEGER DEFAULT 0,
          "ArticleLink" TEXT,
          "ImageUrl" TEXT,
          "ScrollPosition" INTEGER DEFAULT 0,
          "VisitCount" INTEGER DEFAULT 1,
          "LastVisited" TEXT DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ', 'now'))
        );
      """);

      // 2. UN SEUL Trigger pour tout gérer
      await txn.execute("""
        CREATE TRIGGER IF NOT EXISTS tr_History_Update_All
        AFTER UPDATE ON History
        FOR EACH ROW
        BEGIN
          UPDATE History 
          SET 
            -- Met à jour la date ISO systématiquement
            LastVisited = strftime('%Y-%m-%dT%H:%M:%SZ', 'now'),
            
            -- Logique d'incrémentation :
            VisitCount = CASE 
              -- CONDITION D'EXCEPTION : On ne fait rien si SEUL le scroll a bougé
              -- (Tous les autres paramètres doivent être identiques à l'ancien record)
              WHEN (
                NEW.ScrollPosition IS NOT OLD.ScrollPosition AND
                NEW.NavigationBottomBarIndex IS OLD.NavigationBottomBarIndex AND
                NEW.DisplayTitle IS OLD.DisplayTitle AND
                NEW.KeySymbol IS OLD.KeySymbol AND
                NEW.ChapterNumber IS OLD.ChapterNumber AND
                NEW.BookNumber IS OLD.BookNumber AND
                NEW.StartBlockIdentifier IS OLD.StartBlockIdentifier AND
                NEW.EndBlockIdentifier IS OLD.EndBlockIdentifier AND
                NEW.DocumentId IS OLD.DocumentId AND
                NEW.MepsLanguageId IS OLD.MepsLanguageId AND
                NEW.Type IS OLD.Type AND
                NEW.Track IS OLD.Track AND
                NEW.IssueTagNumber IS OLD.IssueTagNumber AND
                NEW.FirstDatedTextOffset IS OLD.FirstDatedTextOffset AND
                NEW.LastDatedTextOffset IS OLD.LastDatedTextOffset
              ) THEN OLD.VisitCount

              -- TOUS LES AUTRES CAS : (+1)
              -- Inclut : changement d'onglet, changement de titre, ou même contenu réouvert (NEW == OLD)
              ELSE OLD.VisitCount + 1
            END
          WHERE HistoryId = NEW.HistoryId;
        END;
      """);
    });
  }
}
