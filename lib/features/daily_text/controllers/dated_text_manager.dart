import 'package:collection/collection.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/daily_text/models/dated_text.dart';

class DatedTextManager {
  Publication publication;
  DateTime? initDateTime;
  late Database database;
  int selectedDatedTextId = -1;
  List<DatedText> datedTexts = [];

  /// Années chargées : permet de savoir quelles années adjacentes peuvent encore être chargées
  int _minYearLoaded = 0;
  int _maxYearLoaded = 0;

  DatedTextManager({required this.publication, this.initDateTime});

  Future<void>? _initFuture;

  /// Vrai quand la base est ouverte et les textes chargés.
  bool isReady = false;

  /// Idempotent : si un préchauffage est en cours ou terminé, on réutilise son résultat.
  Future<void> initializeDatabaseAndData() => _initFuture ??= _initialize();

  Future<void> _initialize() async {
    try {
      database = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
      await fetchDatedText();
      isReady = true;
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de l\'initialisation de la base de données', error: e);
    }
  }

  Future<void> fetchDatedText() async {
    int dateInt = convertDateTimeToIntDate(initDateTime ?? DateTime.now());

    try {
      List<Map<String, dynamic>> result = await database.rawQuery("""
          SELECT 
            DatedText.DatedTextId,
            DatedText.DocumentId,
            DatedText.Link,
            DatedText.FirstDateOffset,
            DatedText.LastDateOffset,
            DatedText.BeginParagraphOrdinal,
            DatedText.EndParagraphOrdinal,
            DatedText.Content,
            Document.MepsDocumentId,
            Document.MepsLanguageIndex,
            Document.Class,
            Document.HasPronunciationGuide
          FROM DatedText
          INNER JOIN Document ON Document.DocumentId = DatedText.DocumentId
        """);

      datedTexts = result.map((e) => DatedText.fromMap(database, publication, e)).toList();
      selectedDatedTextId = datedTexts.indexWhere((element) => element.firstDateOffset == dateInt);

      // Initialiser les années chargées et la liste des publications
      if (datedTexts.isNotEmpty) {
        _minYearLoaded = int.parse(datedTexts.first.firstDateOffset.toString().substring(0, 4));
        _maxYearLoaded = int.parse(datedTexts.last.firstDateOffset.toString().substring(0, 4));
        _loadedPublications.clear();
        _loadedPublications.add(publication);
      }
    }
    catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des DatedTexts', error: e);
    }
  }

  DatedText getCurrentDatedText() => datedTexts[selectedDatedTextId];

  DatedText getPreviousDatedText() => datedTexts[selectedDatedTextId - 1];

  DatedText getNextDocument() => datedTexts[selectedDatedTextId + 1];

  DatedText getDatedTextAt(int index) => datedTexts[index];

  int getIndexFromMepsDocumentId(int mepsDocumentId) {
    return datedTexts.indexWhere((element) => element.mepsDocumentId == mepsDocumentId);
  }

  /// Vérifie si on est au premier jour de l'année (1er janvier)
  bool isAtFirstDay() => selectedDatedTextId == 0;

  /// Vérifie si on est au dernier jour de l'année (31 décembre)
  bool isAtLastDay() => selectedDatedTextId == datedTexts.length - 1;

  /// Récupère l'année du texte actuellement sélectionné
  int get currentYear {
    if (datedTexts.isEmpty || selectedDatedTextId < 0 || selectedDatedTextId >= datedTexts.length) {
      return DateTime.now().year;
    }
    // Le firstDateOffset est au format YYYYMMDD
    return int.parse(datedTexts[selectedDatedTextId].firstDateOffset.toString().substring(0, 4));
  }

  /// Année maximum chargée (pour savoir si on peut encore charger l'année suivante)
  int get maxYearLoaded => _maxYearLoaded;

  /// Année minimum chargée (pour savoir si on peut encore charger l'année précédente)
  int get minYearLoaded => _minYearLoaded;

  /// Cherche la publication de l'année suivante (téléchargée ou non)
  Future<Publication?> getNextYearPublication({bool downloadedOnly = true}) async {
    final nextYear = _maxYearLoaded + 1;

    // Chercher dans le catalogue pour la date du 1er janvier de l'année suivante
    final pubs = await CatalogDatabase().getPublicationsForTheDay(
      publication.mepsLanguage,
      date: DateTime(nextYear, 1, 1),
    );

    // Si on veut seulement les téléchargées
    if (downloadedOnly) {
      return pubs.firstWhereOrNull(
        (p) => p.keySymbol.contains('es') && p.isDownloadedNotifier.value,
      );
    }

    // Sinon, retourner n'importe quelle publication 'es'
    return pubs.firstWhereOrNull((p) => p.keySymbol.contains('es'));
  }

  /// Cherche la publication de l'année précédente (téléchargée ou non)
  Future<Publication?> getPreviousYearPublication({bool downloadedOnly = true}) async {
    final prevYear = _minYearLoaded - 1;

    // Chercher dans le catalogue pour la date du 31 décembre de l'année précédente
    final pubs = await CatalogDatabase().getPublicationsForTheDay(
      publication.mepsLanguage,
      date: DateTime(prevYear, 12, 31),
    );

    // Si on veut seulement les téléchargées
    if (downloadedOnly) {
      return pubs.firstWhereOrNull(
        (p) => p.keySymbol.contains('es') && p.isDownloadedNotifier.value,
      );
    }

    // Sinon, retourner n'importe quelle publication 'es'
    return pubs.firstWhereOrNull((p) => p.keySymbol.contains('es'));
  }

  /// Charge et ajoute les textes de l'année suivante à la suite
  Future<bool> loadNextYearTexts() async {
    final nextPub = await getNextYearPublication(downloadedOnly: true);
    if (nextPub == null || nextPub.databasePath == null) return false;

    Database? nextDb;
    try {
      nextDb = await openReadOnlyDatabase(nextPub.databasePath!, singleInstance: false);

      final result = await nextDb.rawQuery("""
        SELECT
          DatedText.DatedTextId,
          DatedText.DocumentId,
          DatedText.Link,
          DatedText.FirstDateOffset,
          DatedText.LastDateOffset,
          DatedText.BeginParagraphOrdinal,
          DatedText.EndParagraphOrdinal,
          DatedText.Content,
          Document.MepsDocumentId,
          Document.MepsLanguageIndex,
          Document.Class,
          Document.HasPronunciationGuide
        FROM DatedText
        INNER JOIN Document ON Document.DocumentId = DatedText.DocumentId
      """);

      // Utiliser la base principale pour les DatedText (le contenu est déjà chargé)
      final newTexts = result.map((e) => DatedText.fromMap(database, nextPub, e)).toList();
      datedTexts.addAll(newTexts);

      // Mettre à jour l'année maximum chargée
      if (newTexts.isNotEmpty) {
        _maxYearLoaded = int.parse(newTexts.last.firstDateOffset.toString().substring(0, 4));
      }

      // Mettre à jour les publications chargées
      _loadedPublications.add(nextPub);

      return true;
    } catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des textes de l\'année suivante', error: e);
      return false;
    } finally {
      // Fermer la base de données pour libérer le fichier
      await nextDb?.close();
    }
  }

  /// Charge et ajoute les textes de l'année précédente au début
  Future<bool> loadPreviousYearTexts() async {
    final prevPub = await getPreviousYearPublication(downloadedOnly: true);
    if (prevPub == null || prevPub.databasePath == null) return false;

    Database? prevDb;
    try {
      prevDb = await openReadOnlyDatabase(prevPub.databasePath!, singleInstance: false);

      final result = await prevDb.rawQuery("""
        SELECT
          DatedText.DatedTextId,
          DatedText.DocumentId,
          DatedText.Link,
          DatedText.FirstDateOffset,
          DatedText.LastDateOffset,
          DatedText.BeginParagraphOrdinal,
          DatedText.EndParagraphOrdinal,
          DatedText.Content,
          Document.MepsDocumentId,
          Document.MepsLanguageIndex,
          Document.Class,
          Document.HasPronunciationGuide
        FROM DatedText
        INNER JOIN Document ON Document.DocumentId = DatedText.DocumentId
      """);

      // Utiliser la base principale pour les DatedText (le contenu est déjà chargé)
      final newTexts = result.map((e) => DatedText.fromMap(database, prevPub, e)).toList();

      // Insérer au début et ajuster l'index courant
      final countBefore = newTexts.length;
      datedTexts.insertAll(0, newTexts);
      selectedDatedTextId += countBefore;

      // Mettre à jour l'année minimum chargée
      if (newTexts.isNotEmpty) {
        _minYearLoaded = int.parse(newTexts.first.firstDateOffset.toString().substring(0, 4));
      }

      // Mettre à jour les publications chargées
      _loadedPublications.insert(0, prevPub);

      return true;
    } catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des textes de l\'année précédente', error: e);
      return false;
    } finally {
      // Fermer la base de données pour libérer le fichier
      await prevDb?.close();
    }
  }

  /// Liste des publications chargées (pour gérer plusieurs années)
  final List<Publication> _loadedPublications = [];

  /// Nettoie les textes des publications qui ne sont plus téléchargées
  /// Retourne true si un nettoyage a été effectué
  bool cleanupDeletedPublications() {
    if (_loadedPublications.length <= 1) return false;

    bool cleaned = false;
    final pubsToRemove = <Publication>[];

    for (final pub in _loadedPublications) {
      // Ne pas supprimer la publication principale
      if (pub == publication) continue;

      // Vérifier si la publication est toujours téléchargée
      if (!pub.isDownloadedNotifier.value) {
        pubsToRemove.add(pub);
      }
    }

    for (final pub in pubsToRemove) {
      // Trouver les textes de cette publication
      final textsToRemove = datedTexts.where((dt) => dt.publication == pub).toList();

      if (textsToRemove.isEmpty) continue;

      // Calculer l'ajustement de l'index
      final firstRemovedIndex = datedTexts.indexOf(textsToRemove.first);
      final removeCount = textsToRemove.length;

      // Ajuster selectedDatedTextId si nécessaire
      if (firstRemovedIndex <= selectedDatedTextId) {
        if (selectedDatedTextId < firstRemovedIndex + removeCount) {
          // L'index courant est dans la zone supprimée : revenir au dernier de l'année principale
          selectedDatedTextId = firstRemovedIndex - 1;
        } else {
          // L'index courant est après la zone supprimée : décaler
          selectedDatedTextId -= removeCount;
        }
      }

      // Supprimer les textes
      datedTexts.removeWhere((dt) => dt.publication == pub);
      _loadedPublications.remove(pub);
      cleaned = true;

      AppLogger.logger.i('Nettoyage des textes de ${pub.keySymbol} (publication supprimée)');
    }

    // Recalculer les années chargées
    if (cleaned && datedTexts.isNotEmpty) {
      _minYearLoaded = int.parse(datedTexts.first.firstDateOffset.toString().substring(0, 4));
      _maxYearLoaded = int.parse(datedTexts.last.firstDateOffset.toString().substring(0, 4));
    }

    return cleaned;
  }

  /// Retourne la publication correspondant à un index donné
  Publication getPublicationForIndex(int index) {
    if (_loadedPublications.isEmpty) return publication;

    int cumulative = 0;
    for (final pub in _loadedPublications) {
      final count = datedTexts.where((dt) => dt.publication == pub).length;
      cumulative += count;
      if (index < cumulative) return pub;
    }
    return _loadedPublications.last;
  }

  /// Date du premier jour de l'année suivante (1er janvier)
  int get nextYearFirstDayOffset => (currentYear + 1) * 10000 + 101; // YYYYMMDD -> YYYY0101

  /// Date du dernier jour de l'année précédente (31 décembre)
  int get previousYearLastDayOffset => (currentYear - 1) * 10000 + 1231; // YYYYMMDD -> YYYY1231
}
