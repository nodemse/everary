import 'dart:io';

import 'package:collection/collection.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:synchronized/synchronized.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/publication_repository.dart';

class CatalogDatabase {
  static final CatalogDatabase _instance = CatalogDatabase._internal();
  factory CatalogDatabase() => _instance;
  CatalogDatabase._internal();

  late Database database;
  bool _isDatabaseInitialized = false;

  /// true dès que Catalog.db est ouverte. Au 1er lancement, le catalogue n'existe pas encore
  /// (téléchargé quelques secondes après l'affichage de la Home) : les widgets qui y cherchent
  /// une publication écoutent ce signal pour relancer leur recherche quand il arrive.
  final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  bool get isReady => _isDatabaseInitialized;

  /// Verrou : ATTACH / DETACH agissent sur la connexion partagée, donc toutes les
  /// (dé)attaches de TOUT le code passent par ce seul verrou + ce compteur de références.
  /// Une base reste attachée tant qu'au moins un utilisateur l'a « acquise » : plus aucun
  /// DETACH au milieu de la requête d'un autre, qui perdrait alors sa base attachée.
  final Lock _attachLock = Lock();
  final Map<String, int> _attachRefs = {};

  /// Attache [dbs] (alias -> chemin) si ce n'est pas déjà fait, et la garde attachée
  /// jusqu'à ce que tous les utilisateurs aient appelé [releaseAttached].
  Future<void> acquireAttached(Map<String, String> dbs) {
    return _attachLock.synchronized(() async {
      final acquired = <String>[];
      try {
        for (final e in dbs.entries) {
          final alias = e.key;
          final refs = _attachRefs[alias] ?? 0;

          if (refs == 0) {
            final path = e.value;
            // ATTACH sur un fichier inexistant CRÉE une base vide : on vérifie donc avant.
            if (path.isEmpty ||
                !File(path).existsSync() ||
                File(path).lengthSync() == 0) {
              throw StateError(
                'Base de données $alias introuvable ou vide : "$path"',
              );
            }

            // Reste d'une attache précédente (non gérée par ce compteur) : on repart propre.
            if (await isDatabaseAttached(database, alias)) {
              await database.execute('DETACH DATABASE $alias');
            }

            final escapedPath = path.replaceAll("'", "''");
            await database.execute("ATTACH DATABASE '$escapedPath' AS $alias");
          }

          _attachRefs[alias] = refs + 1;
          acquired.add(alias);
        }
      } catch (_) {
        // Échec partiel : on annule ce qui vient d'être acquis dans cet appel.
        for (final alias in acquired) {
          await _releaseUnlocked(alias);
        }
        rethrow;
      }
    });
  }

  /// Libère [aliases] ; détache réellement quand le dernier utilisateur a fini.
  Future<void> releaseAttached(Iterable<String> aliases) {
    return _attachLock.synchronized(() async {
      for (final alias in aliases) {
        await _releaseUnlocked(alias);
      }
    });
  }

  Future<void> _releaseUnlocked(String alias) async {
    final refs = (_attachRefs[alias] ?? 1) - 1;
    if (refs > 0) {
      _attachRefs[alias] = refs;
      return;
    }
    _attachRefs.remove(alias);
    try {
      await database.execute('DETACH DATABASE $alias');
    } catch (e) {
      AppLogger.logger.w('Impossible de détacher $alias', error: e);
    }
  }

  static final String publicationSelectQuery = '''
    p.*,
    pa.LastModified, 
    pa.LastUpdated,
    pa.CatalogedOn,
    pa.GenerallyAvailableDate,
    pa.Size,
    pa.ExpandedSize,
    pa.SchemaVersion,
    pam.PublicationAttributeId,
    (SELECT ia.NameFragment 
     FROM PublicationAssetImageMap paim 
     JOIN ImageAsset ia ON paim.ImageAssetId = ia.Id 
     WHERE paim.PublicationAssetId = pa.Id AND ((ia.Width = 270 AND ia.Height = 270) OR (ia.Width = 100 AND ia.Height = 100))
     LIMIT 1) AS ImageSqr,
    -- Image paysage : 2:1 en priorité (1200x600), sinon la plus proche de 2:1 parmi les images
    -- plus larges que hautes (ex. traités / tracts qui n'ont pas de 2:1 exact).
    (SELECT ia.NameFragment 
     FROM PublicationAssetImageMap paim 
     JOIN ImageAsset ia ON paim.ImageAssetId = ia.Id 
     WHERE paim.PublicationAssetId = pa.Id AND ia.Width > ia.Height AND ia.Width <= 2.5 * ia.Height
     ORDER BY (ia.Width = 2 * ia.Height) DESC, (ia.Width = 1200) DESC, ABS(ia.Width - 2.0 * ia.Height) ASC, ia.Width DESC
     LIMIT 1) AS ImageLsr,
    (SELECT ia.NameFragment 
     FROM PublicationAssetImageMap paim 
     JOIN ImageAsset ia ON paim.ImageAssetId = ia.Id 
     WHERE paim.PublicationAssetId = pa.Id AND (ia.Width = 1800 AND ia.Height = 600)
     LIMIT 1) AS ImagePnr
  ''';

  static final String publicationQuery =
      '''
    $publicationSelectQuery
    FROM Publication p
    INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
    LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
  ''';

  Future<void> closeCatalog() async {
    try {
      // On vérifie le booléen AVANT de toucher à 'database'
      if (_isDatabaseInitialized) {
        _isDatabaseInitialized = false;
        ready.value = false;
        await database.close();
      }
    } catch (e) {
      AppLogger.logger.w("La base de donnée n'a pas pu être fermée", error: e);
    }
  }

  Future<void> init(String catalogFilePath) async {
    database = await openDatabase(catalogFilePath);
    _isDatabaseInitialized = true; // On indique qu'elle est initialisée
    ready.value = true;
  }

  Future<void> updateSqlRevisions(String sql) async {
    final statements = sql
        .split(RegExp(r';\s*(\r?\n|$)'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    await database.transaction((txn) async {
      final batch = txn.batch();
      for (final statement in statements) {
        batch.execute(statement);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> updateCatalogCategories(MepsLanguage language) async {
    if (!_isDatabaseInitialized) return; // catalogue pas encore téléchargé / ouvert
    // Charger le fichier de catalogue et ouvrir la base de données
    try {
      // Récupérer les catégories distinctes de publication de la base de données pour la langue actuelle
      List<Map<String, dynamic>> result1 = await database.rawQuery(
        '''
          SELECT DISTINCT 
            PublicationTypeId AS id
          FROM Publication
          WHERE MepsLanguageId = ?
        ''',
        [language.languageId],
      );

      List<Map<String, dynamic>> hasPubForConventionDay = await database
          .rawQuery(
            '''
          SELECT EXISTS (
            SELECT 1
            FROM PublicationAsset
            WHERE ConventionReleaseDayNumber IS NOT NULL
              AND MepsLanguageId = ?
              AND GenerallyAvailableDate IS NOT NULL
              AND date('now') <= date(GenerallyAvailableDate)
          ) AS HasConventionReleaseDayNumber;
        ''',
            [language.languageId],
          );

      // Convertir les résultats SQL en un Set pour une recherche rapide
      Set<int> existingIds = result1.map((e) => e['id'] as int).toSet();

      // Récupérer les publications en fonction de la langue actuelle
      List<Publication> publications = PublicationRepository()
          .getPublicationsFromLanguage(language);

      // Extraire les IDs des catégories existantes dans les publications
      Set<int> existingTypes = publications.map((e) => e.category.id).toSet();

      // PDF importés rangés dans une catégorie
      existingTypes.addAll(await PdfPublicationsDatabase().getCategoryIds(language));

      // Conserver uniquement les catégories existantes tout en respectant l'ordre
      List<PublicationCategory>
      matchedCategories = PublicationCategory.all.where((cat) {
        // Vérifier si l'ID de la catégorie correspond à l'un des ID existants
        return existingIds.contains(cat.id) || existingTypes.contains(cat.id);
      }).toList();

      if (hasPubForConventionDay.first['HasConventionReleaseDayNumber'] != 0 ||
          await MediatorDatabase().hasConventionReleases(language.symbol)) {
        matchedCategories.add(
          PublicationCategory.all.firstWhere((cat) => cat.type == 'Convention'),
        );
      }

      AppDataService().publicationsCategories.value = matchedCategories;
    } catch (e, stackTrace) {
      AppLogger.logger.e(
        'Erreur lors de la récupération des catégories',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<List<Publication>> getPublicationsForTheDay(
    MepsLanguage mepsLanguage, {
    DateTime? date,
  }) async {
    if (!_isDatabaseInitialized) return []; // catalogue pas encore téléchargé / ouvert
    // Obtenez la date du jour au format AAAA-mm-jj
    String formattedDate = '';
    date ??= DateTime.now();
    formattedDate =
        "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

    MepsLanguage language = mepsLanguage;

    try {
      final result = await database.rawQuery(
        '''
          SELECT DISTINCT
            $publicationSelectQuery
          FROM DatedText dt
          INNER JOIN Publication p ON dt.PublicationId = p.Id
          INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
          LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
          WHERE ? BETWEEN dt.Start AND dt.End AND p.MepsLanguageId = ?
        ''',
        [formattedDate, language.languageId],
      );

      return result
          .map((e) => Publication.fromJson(e, language: language))
          .toList();
    } catch (e) {
      AppLogger.logger.e('Erreur getPublicationsForTheDay', error: e);
      return [];
    }
  }

  /// Rechercher une publication par symbole et la date d'issue.
  Future<Publication?> searchPub(
    String keySymbol,
    int issueTagNumber,
    dynamic language,
  ) async {
    if (!_isDatabaseInitialized) return null; // catalogue pas encore téléchargé / ouvert
    final mepsLanguage = MepsLanguages.resolve(language);
    if (mepsLanguage == null) return null;

    final Publication? cached = PublicationRepository()
        .getPublicationWithMepsLanguageId(
          keySymbol,
          issueTagNumber,
          mepsLanguage.languageId,
        );
    if (cached != null) return cached;

    try {
      final publications = await database.rawQuery(
        '''
        SELECT
          $publicationQuery
        WHERE p.MepsLanguageId = ?
        AND (LOWER(p.Symbol) = LOWER(?) OR LOWER(p.KeySymbol) = LOWER(?))
        AND p.IssueTagNumber = ?
        LIMIT 1
      ''',
        [mepsLanguage.languageId, keySymbol, keySymbol, issueTagNumber],
      );

      return publications.isNotEmpty
          ? Publication.fromJson(publications.first)
          : null;
    } catch (e) {
      AppLogger.logger.e('Erreur searchPub', error: e);
      return null;
    }
  }

  /// Publication classique (sans numéro) retrouvée par sa clé et l'id de langue MEPS du catalogue
  /// (la correspondance symbole → id se fait avec [MepsLanguages]).
  Future<Publication?> searchPublicationByKeySymbol(
    String keySymbol,
    int mepsLanguageId,
  ) {
    // Dans le catalogue, une publication sans numéro est enregistrée avec IssueTagNumber = 0 :
    // c'est un détail interne, l'appelant n'a besoin que de la clé et de la langue.
    return searchPub(keySymbol, 0, mepsLanguageId);
  }

  Future<List<Publication>> searchPubs(
    List<String> keySymbols,
    List<int> issueTagNumbers,
    dynamic language,
  ) async {
    if (!_isDatabaseInitialized) return []; // catalogue pas encore téléchargé / ouvert
    final mepsLanguage = MepsLanguages.resolve(language);
    if (mepsLanguage == null) return [];

    List<Publication> foundPubs = [];
    List<String> missingKeySymbols = [];
    List<int> missingIssueTagNumbers = [];

    // 1. On s'assure que les listes de recherche sont de même taille pour itérer en parallèle
    int count = keySymbols.length < issueTagNumbers.length
        ? keySymbols.length
        : issueTagNumbers.length;

    // 1.1 Tente de récupérer chaque publication individuellement dans le Repository
    for (int i = 0; i < count; i++) {
      final keySymbol = keySymbols[i];
      final issueTagNumber = issueTagNumbers[i];

      Publication? pub;

      // Logique de langue
      pub = PublicationRepository().getPublicationWithMepsLanguageId(
        keySymbol,
        issueTagNumber,
        mepsLanguage.languageId,
      );

      if (pub != null) {
        foundPubs.add(pub);
      } else {
        // Si la publication n'est pas trouvée, on l'ajoute à la liste des manquantes
        missingKeySymbols.add(keySymbol);
        missingIssueTagNumbers.add(issueTagNumber);
      }
    }

    // Si toutes les publications ont été trouvées, on s'arrête ici
    if (missingKeySymbols.isEmpty) {
      return foundPubs;
    }

    // --- Étape 2: Recherche en base de données pour les publications manquantes ---
    // Crée les chaînes de placeholders '?, ?, ?'
    final keySymbolPlaceholders = List.filled(
      missingKeySymbols.length,
      '?',
    ).join(', ');
    final issueTagNumberPlaceholders = List.filled(
      missingIssueTagNumbers.length,
      '?',
    ).join(', ');

    // Les symboles apparaissent deux fois dans le SQL (KeySymbol et Symbol)
    final List<dynamic> sqlArguments = [
      mepsLanguage.languageId,
      ...missingKeySymbols.map(
        (s) => s.toLowerCase(),
      ), // Pour LOWER(p.KeySymbol)
      ...missingKeySymbols.map((s) => s.toLowerCase()), // Pour LOWER(p.Symbol)
      ...missingIssueTagNumbers, // Pour p.IssueTagNumber
    ];

    try {
      final publications = await database.rawQuery('''
        SELECT
          $publicationQuery
        WHERE p.MepsLanguageId = ?
        AND (LOWER(p.KeySymbol) IN ($keySymbolPlaceholders) OR LOWER(p.Symbol) IN ($keySymbolPlaceholders))
        AND p.IssueTagNumber IN ($issueTagNumberPlaceholders)
      ''', sqlArguments);

      // Ajoute les publications trouvées en base de données à la liste des résultats
      foundPubs.addAll(
        publications.map((json) => Publication.fromJson(json)).toList(),
      );
    } catch (e) {
      AppLogger.logger.e(
        'Erreur lors de la recherche en base de données',
        error: e,
      );
    }

    return foundPubs;
  }

  Future<String?> getKeySymbolFromCatalogue(
    String symbol,
    int issueTagNumber,
    int mepsLanguageId,
  ) async {
    if (!_isDatabaseInitialized) return null; // catalogue pas encore téléchargé / ouvert
    try {
      final result = await database.rawQuery(
        '''
          SELECT
            KeySymbol
          FROM Publication
          WHERE MepsLanguageId = ? 
          AND Symbol = ?
          AND IssueTagNumber = ?
          LIMIT 1
        ''',
        [mepsLanguageId, symbol, issueTagNumber],
      );

      return result.isNotEmpty ? result.first['KeySymbol'] as String : null;
    } catch (e) {
      AppLogger.logger.e('Erreur getKeySymbolFromCatalogue', error: e);
    }
    return null;
  }

  Future<Publication?> searchPubInCatalog(
    String pubSymbol,
    int issueTagNumber,
    int mepsLanguageId,
  ) async {
    if (!_isDatabaseInitialized) return null; // catalogue pas encore téléchargé / ouvert
    try {
      final publications = await database.rawQuery(
        '''
          SELECT DISTINCT
           $publicationQuery
          WHERE p.MepsLanguageId = ? AND LOWER(p.KeySymbol) = LOWER(?)  AND p.IssueTagNumber = ?
          LIMIT 1
          ''',
        [mepsLanguageId, pubSymbol, issueTagNumber],
      );

      return publications.isNotEmpty
          ? Publication.fromJson(publications.first)
          : null;
    } catch (e) {
      AppLogger.logger.e('Erreur searchPubInCatalog', error: e);
    }
    return null;
  }

  /// Rechercher une publication par bookNumber, le keySymbol et la langue.
  Future<Publication?> searchPubFromBookNumber(
    int book,
    String keySymbol,
    int mepsLanguageId,
  ) async {
    if (!_isDatabaseInitialized) return null; // catalogue pas encore téléchargé / ouvert
    try {
      final publications = await database.rawQuery(
        '''
        SELECT DISTINCT
          $publicationSelectQuery
        FROM AvailableBibleBook ab
        INNER JOIN Publication p ON ab.PublicationId = p.Id
        INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
        LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
        WHERE ab.Book = ? AND p.KeySymbol = ? AND p.MepsLanguageId = ?
        LIMIT 1
      ''',
        [book, keySymbol, mepsLanguageId],
      );

      return publications.isNotEmpty
          ? Publication.fromJson(publications.first)
          : null;
    } catch (e) {
      AppLogger.logger.e('Erreur searchPubFromBookNumber', error: e);
      return null;
    }
  }

  /// Rechercher une publication par mepsDocumentId et la langue.
  Future<Publication?> searchPubFromMepsDocumentId(
    int mepsDocumentId,
    int mepsLanguageId,
  ) async {
    if (!_isDatabaseInitialized) return null; // catalogue pas encore téléchargé / ouvert
    try {
      final publications = await database.rawQuery(
        '''
        SELECT DISTINCT
          $publicationSelectQuery
        FROM PublicationDocument pd
        INNER JOIN Publication p ON pd.PublicationId = p.Id
        INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
        LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
        WHERE pd.DocumentId = ? AND p.MepsLanguageId = ?
        LIMIT 1
      ''',
        [mepsDocumentId, mepsLanguageId],
      );

      return publications.isNotEmpty
          ? Publication.fromJson(publications.first)
          : null;
    } catch (e) {
      AppLogger.logger.e('Erreur searchPubFromMepsDocumentId', error: e);
      return null;
    }
  }

  /// Rechercher une publication où la date fournie est comprise entre Start et End
  Future<Publication?> searchPubFromDatedText(
    int dateAsInt,
    String keySymbol,
    int mepsLanguageId,
  ) async {
    if (!_isDatabaseInitialized) return null; // catalogue pas encore téléchargé / ouvert
    // Obtenez la date au format AAAA-mm-jj
    DateTime date = DateTime.parse(dateAsInt.toString());
    final formattedDate =
        "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

    try {
      // La logique : on cherche si la date est entre la colonne Start et la colonne End
      final publications = await database.rawQuery(
        '''
        SELECT DISTINCT
          $publicationSelectQuery
        FROM DatedText dt
        INNER JOIN Publication p ON dt.PublicationId = p.Id
        INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
        LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
        WHERE ? BETWEEN dt.Start AND dt.End 
          AND p.KeySymbol = ? 
          AND p.MepsLanguageId = ?
        LIMIT 1
      ''',
        [formattedDate, keySymbol, mepsLanguageId],
      );

      return publications.isNotEmpty
          ? Publication.fromJson(publications.first)
          : null;
    } catch (e) {
      AppLogger.logger.e('Erreur searchPubFromDatedText', error: e);
      return null;
    }
  }

  /// Rechercher une publication par mepsDocumentId et la langue.
  Future<Publication?> searchPubNoMepsFromMepsDocumentId(
    int mepsDocumentId,
    MepsLanguage mepsLanguage,
  ) async {
    if (!_isDatabaseInitialized) return null; // catalogue pas encore téléchargé / ouvert
    try {
      final publications = await database.rawQuery(
        '''
          SELECT DISTINCT
           $publicationQuery
          INNER JOIN PublicationDocument pd ON p.Id = pd.PublicationId
          WHERE pd.DocumentId = ? AND p.MepsLanguageId = ?
          LIMIT 1
        ''',
        [mepsDocumentId, mepsLanguage.languageId],
      );

      return publications.isNotEmpty
          ? Publication.fromJson(publications.first, language: mepsLanguage)
          : null;
    } catch (e) {
      AppLogger.logger.e('Erreur searchPubNoMepsFromMepsDocumentId', error: e);
      return null;
    }
  }

  /// Charge les publications d'une catégorie
  Future<Map<List<PublicationAttribute>, List<Publication>>>
  getPublicationsFromCategory(
    int category,
    MepsLanguage mepsLanguage, {
    int? year,
  }) async {
    try {
      // Paramètres dynamiques
      final queryParams = <dynamic>[mepsLanguage.languageId, category];

      // Condition sur l'année
      String yearCondition = '';
      if (year != null) {
        yearCondition = 'AND p.Year = ?';
        queryParams.add(year);
      }

      // Requête SQL
      final result = await database.rawQuery('''
        SELECT DISTINCT
          $publicationSelectQuery,
          GROUP_CONCAT(DISTINCT pam.PublicationAttributeId) AS PublicationAttributeIds
        FROM Publication p
        INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
        LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
        WHERE p.MepsLanguageId = ? AND p.PublicationTypeId = ?
          $yearCondition
        GROUP BY
          p.Id
        ORDER BY p.Id;
      ''', queryParams);

      // Groupement par attribut
      final Map<List<PublicationAttribute>, List<Publication>>
      groupedByCategory = {};
      for (final publication in result) {
        final pub = Publication.fromJson(publication, language: mepsLanguage);
        groupedByCategory.putIfAbsent(pub.attributes, () => []).add(pub);
      }

      return groupedByCategory;
    } catch (e) {
      AppLogger.logger.e('Erreur getPublicationsFromCategory', error: e);
    }
    return {};
  }

  Future<List<Map<String, dynamic>>> getItemsYearInCategory(
    int category, {
    int? mepsLanguageId,
  }) async {
    if (!_isDatabaseInitialized) return []; // catalogue pas encore téléchargé / ouvert
    mepsLanguageId ??= EverarySettings().libraryLanguage.value.languageId;

    try {
      final result = await database.rawQuery(
        ''' 
          SELECT DISTINCT
            Year
          FROM 
            Publication
          WHERE MepsLanguageId = ? AND PublicationTypeId = ?
          ORDER BY Year DESC
      ''',
        [mepsLanguageId, category],
      );

      // Années des PDF importés dans cette catégorie
      final pdfYears = await PdfPublicationsDatabase().getYears(category, mepsLanguageId);
      final years = {...result.map((r) => r['Year'] as int), ...pdfYears}.toList()
        ..sort((a, b) => b.compareTo(a));
      return [for (final y in years) {'Year': y}];
    } catch (e) {
      AppLogger.logger.e('Erreur getItemsYearInCategory', error: e);
    }
    return [];
  }

  Future<void> fetchAssemblyPublications(MepsLanguage mepsLanguage) async {
    if (!_isDatabaseInitialized) return; // catalogue pas encore téléchargé / ouvert
    List<Publication> assembliesPublications = [];

    try {
      // Récupération de toutes les publications d'assemblée de circonscription
      final allCircuitAssemblies = await database.rawQuery(
        '''
          SELECT
            $publicationQuery
          WHERE p.MepsLanguageId = ? AND (p.KeySymbol LIKE 'CA-copgm%' OR p.KeySymbol LIKE 'CA-brpgm%')
      ''',
        [mepsLanguage.languageId],
      );

      // Groupement et tri en Dart pour émuler ROW_NUMBER()
      final Map<String, List<Map<String, Object?>>> grouped = {};
      for (var pub in allCircuitAssemblies) {
        final keySymbol = pub['KeySymbol']?.toString() ?? '';
        final groupKey = keySymbol.startsWith('CA-copgm')
            ? 'CA-copgm'
            : keySymbol.startsWith('CA-brpgm')
            ? 'CA-brpgm'
            : 'other';
        grouped.putIfAbsent(groupKey, () => []).add(pub);
      }

      final circuitAssemblies = grouped.entries
          .map(
            (entry) => entry.value
              ..sort((a, b) => (b['Year'] as int).compareTo(a['Year'] as int)),
          )
          .map((sortedList) => sortedList.first)
          .toList();

      // Dernière publication d’assemblée régionale
      final convention = await database.rawQuery(
        '''
        SELECT
          $publicationQuery
        WHERE p.MepsLanguageId = ? AND p.KeySymbol LIKE 'CO-pgm%'
        ORDER BY p.Year DESC
        LIMIT 1;
      ''',
        [mepsLanguage.languageId],
      );

      // Fusion et transformation en objets Publication
      for (var publication in [...circuitAssemblies, ...convention]) {
        final pub = Publication.fromJson(publication, language: mepsLanguage);
        assembliesPublications.add(pub);
      }

      AppDataService().conventionPub.value = assembliesPublications
          .firstWhereOrNull((element) => element.keySymbol.contains('CO-pgm'));
      AppDataService().circuitCoPub.value = assembliesPublications
          .firstWhereOrNull(
            (element) => element.keySymbol.contains('CA-copgm'),
          );
      AppDataService().circuitBrPub.value = assembliesPublications
          .firstWhereOrNull(
            (element) => element.keySymbol.contains('CA-brpgm'),
          );
    } catch (e) {
      AppLogger.logger.e('Erreur fetchAssemblyPublications', error: e);
    }
  }

  /// Rechercher les publications des assemblées régionales
  Future<List<Publication>> fetchPubsFromConventionsDays(
    MepsLanguage mepsLanguage,
  ) async {
    if (!_isDatabaseInitialized) return []; // catalogue pas encore téléchargé / ouvert
    try {
      final publications = await database.rawQuery(
        '''
          SELECT
          $publicationSelectQuery,
          pa.ConventionReleaseDayNumber
          FROM PublicationAsset pa
          INNER JOIN Publication p ON pa.PublicationId = p.Id
          LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
          WHERE pa.MepsLanguageId = ? AND pa.ConventionReleaseDayNumber IS NOT NULL;
        ''',
        [mepsLanguage.languageId],
      );

      return publications.map((pub) => Publication.fromJson(pub)).toList();
    } catch (e) {
      AppLogger.logger.e('Erreur fetchPubsFromConventionsDays', error: e);
      return [];
    }
  }

  Future<List<Publication>> getAllUpdatePublications() async {
    // 1. Récupérer les publications locales
    List<Publication> localPubs = PublicationRepository()
        .getAllDownloadedPublications();

    if (localPubs.isEmpty) return [];

    // 2. Préparer les placeholders pour la requête SQL (ex: ?, ?, ?)
    final placeholders = localPubs.map((_) => '?').join(', ');

    // Extraire les listes de valeurs pour le filtrage
    final keySymbols = localPubs.map((p) => p.keySymbol).toList();
    final issueTagNumbers = localPubs.map((p) => p.issueTagNumber).toList();
    final mepsLanguageIds = localPubs
        .map((p) => p.mepsLanguage.languageId)
        .toList();

    try {
      final List<Map<String, dynamic>> results = await database.rawQuery(
        '''
        SELECT
          p.KeySymbol,
          p.Symbol,
          p.IssueTagNumber,
          p.MepsLanguageId,
          pa.LastModified,
          pa.LastUpdated,
          pa.Size,
          pa.ExpandedSize
        FROM PublicationAsset pa
        INNER JOIN Publication p ON pa.PublicationId = p.Id
        WHERE p.KeySymbol IN ($placeholders) 
          AND p.IssueTagNumber IN ($placeholders) 
          AND p.MepsLanguageId IN ($placeholders)
          AND pa.LastModified IS NOT NULL 
          AND pa.LastUpdated IS NOT NULL
      ''',
        [...keySymbols, ...issueTagNumbers, ...mepsLanguageIds],
      );

      for (var pub in localPubs) {
        final match = results.firstWhereOrNull(
          (element) =>
              element['KeySymbol'] == pub.keySymbol &&
              element['IssueTagNumber'] == pub.issueTagNumber &&
              element['MepsLanguageId'] == pub.mepsLanguage.languageId,
        );

        String? lastModified = match?['LastModified'] ?? pub.lastModified;
        String? lastUpdated = match?['LastUpdated'] ?? pub.lastUpdated;
        int? size = match?['Size'] ?? pub.size;
        int? expandedSize = match?['ExpandedSize'] ?? pub.expandedSize;

        if (lastModified != null &&
            lastUpdated != null &&
            size != null &&
            expandedSize != null) {
          pub.lastModified = lastModified;
          pub.lastUpdated = lastUpdated;
          pub.size = size;
          pub.expandedSize = expandedSize;
          pub.hasUpdateNotifier.value = pub.hasUpdate();
        }
      }

      // 4. Conversion des résultats
      return localPubs;
    } catch (e) {
      AppLogger.logger.e('Erreur getAllUpdatePublications', error: e);
      return [];
    }
  }

  Future<List<Publication>> fetchPubs(
    String query,
    MepsLanguage mepsLanguage, {
    int? limit,
  }) async {
    if (!_isDatabaseInitialized) return []; // catalogue pas encore téléchargé / ouvert
    try {
      final searchQuery = '%$query%';

      final List<Map<String, dynamic>> results = await database.rawQuery(
        '''
        SELECT DISTINCT
          $publicationQuery
        WHERE p.MepsLanguageId = ? 
        AND (p.Title LIKE ? OR p.KeySymbol LIKE ? OR p.Symbol LIKE ? OR p.Year LIKE ?)
        ORDER BY p.Year DESC
        ${limit != null ? 'LIMIT $limit' : ''}
      ''',
        [
          mepsLanguage.languageId,
          searchQuery,
          searchQuery,
          searchQuery,
          searchQuery,
        ],
      );

      // Transformation de la liste de Maps en liste d'objets Publication
      return results
          .map((json) => Publication.fromJson(json, language: mepsLanguage))
          .toList();
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la recherche', error: e);
      return [];
    }
  }

  Future<String> getCatalogDate() async {
    try {
      final result = await database.rawQuery('SELECT Created FROM Revision');
      if (result.isNotEmpty) {
        return result.first['Created'] as String;
      }
    } catch (e) {
      AppLogger.logger.e('Erreur getCatalogDate', error: e);
    }
    return '';
  }
}
