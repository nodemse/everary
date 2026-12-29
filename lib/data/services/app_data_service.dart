import 'dart:async';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/data/services/articles_service.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/data/services/daily_text_service.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/meps_unit_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/features/daily_text/controllers/dated_text_manager.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/i18n/localization.dart';
import 'package:everary/shared/dialogs/messages.dart';

class AppDataService {
  static final AppDataService _instance = AppDataService._internal();
  factory AppDataService() => _instance;
  AppDataService._internal() {
    // Si l'API change l'ordre de la boîte à outils, on reconstruit uniquement ce bloc.
    AppConfigService().config.addListener(_onConfigChanged);
  }

  String? _toolboxSignature;

  void _onConfigChanged() {
    final config = AppConfigService();
    final signature = '${config.toolboxOrder}|${config.tractsOrder}';
    if (_toolboxSignature != null && _toolboxSignature != signature) {
      unawaited(loadAllContentData(isFirst: false, library: false, type: 'toolbox')
          .catchError((e) => AppLogger.logger.e('Erreur rechargement boîte à outils: $e')));
    }
  }

  // Home Page
  final isRefreshing = ValueNotifier<bool>(false);

  final alerts = ValueNotifier<List<dynamic>>([]);

  final dailyTextPublication = ValueNotifier<Publication?>(null);
  final dailyTextHtml = ValueNotifier<String>('');

  final articles = ValueNotifier<List<Article>>([]);
  final favorites = ValueNotifier<List<dynamic>>([]);
  /// Compteur de version des marque-pages. S'incrémente à chaque ajout/modification/suppression
  /// d'un marque-page. Les widgets qui écoutent ce notifier se reconstruisent pour rafraîchir
  /// l'état du marque-page.
  final bookmarksVersion = ValueNotifier<int>(0);
  final frequentlyUsed = ValueNotifier<List<Publication>>([]);
  final teachingToolboxMedias = ValueNotifier<List<Media>>([]);
  final teachingToolboxPublications = ValueNotifier<List<Publication?>>([]);
  /// Titre de chaque publication de la boîte à outils selon son numéro d'ordre (écran administrateur).
  Map<int, String> toolboxTitles = {};
  final teachingToolboxTractsPublications = ValueNotifier<List<Publication?>>([]);
  final latestPublications = ValueNotifier<List<Publication>>([]);
  final latestMedias = ValueNotifier<List<Media>>([]);

  /// Home : true dès que le chargement initial d'une section est TERMINÉ (même si elle est vide).
  /// Tant que c'est false, la section affiche un squelette au lieu du message « aucun contenu »
  /// (sinon on voit « Il n'y a aucune publication... » pendant le chargement).
  final articlesLoaded = ValueNotifier<bool>(false);
  final toolboxPublicationsLoaded = ValueNotifier<bool>(false);
  final toolboxMediasLoaded = ValueNotifier<bool>(false);
  final latestPublicationsLoaded = ValueNotifier<bool>(false);

  /// Nouveautés jw.org (classe « whatsNewItems »), les plus récentes : remplacent les « dernières
  /// publications » sur la Home. Mélangées avec les dernières vidéos (latestMedias) par date.
  final whatsNewItems = ValueNotifier<List<WhatsNewItem>>([]);
  final whatsNewLoaded = ValueNotifier<bool>(false);
  final favoritesLoaded = ValueNotifier<bool>(false);
  final frequentlyUsedLoaded = ValueNotifier<bool>(false);
  final latestMediasLoaded = ValueNotifier<bool>(false);

  // Library Page
  final publicationsCategories = ValueNotifier<List<PublicationCategory>>(PublicationCategory.all);
  final videoCategories = ValueNotifier<MediaCategory?>(null);
  final audioCategories = ValueNotifier<MediaCategory?>(null);

  /// false tant qu'on n'a pas de réponse définitive pour les catégories
  /// vidéo/audio. La Library affiche un getLoadingWidget() dans ces tabs tant
  /// que c'est false, et retire un tab seulement quand c'est true ET qu'il est vide.
  final mediaCategoriesLoaded = ValueNotifier<bool>(false);

  bool _mediaCategoriesRequested = false;
  bool _mediaCategoriesLoading = false;
  int _mediaCategoriesGeneration = 0;
  String? _mediaCategoriesSymbol;
  Future<void>? _mediaCategoriesFuture;

  /// Vrai tant que la vérification de mise à jour de la bibliothèque n'est pas
  /// terminée (1er lancement / changement de langue) : une base vide est alors
  /// « pas encore téléchargée » et non « il n'y a aucune vidéo ».
  bool _libraryCheckPending = true;

  // Workship Page
  final midweekMeetingPub = ValueNotifier<Publication?>(null);
  final midweekMeeting = ValueNotifier<Map<String, dynamic>?>(null);
  final weekendMeetingPub = ValueNotifier<Publication?>(null);
  final weekendMeeting = ValueNotifier<Map<String, dynamic>?>(null);
  final publicTalkPub = ValueNotifier<Publication?>(null);

  final otherMeetingsPublications = ValueNotifier<List<Publication>>([]);

  final conventionPub = ValueNotifier<Publication?>(null);
  final circuitBrPub = ValueNotifier<Publication?>(null);
  final circuitCoPub = ValueNotifier<Publication?>(null);

  // ───────────────────────────────────────────────────────────────────────
  //  Catégories vidéo / audio : chargées À LA DEMANDE (plus au démarrage)
  // ───────────────────────────────────────────────────────────────────────

  /// Appelé par la Library à son ouverture. Ne fait rien si déjà chargé / en cours.
  Future<void> ensureMediaCategoriesLoaded() {
    if (_mediaCategoriesRequested) return _mediaCategoriesFuture ?? Future.value();
    return loadMediaCategories();
  }

  /// Recharge seulement si quelqu'un a déjà demandé ces catégories
  /// (sinon elles seront chargées fraîches à la première demande).
  Future<void> refreshMediaCategoriesIfRequested() {
    return _mediaCategoriesRequested ? loadMediaCategories() : Future.value();
  }

  Future<void> loadMediaCategories({MepsLanguage? language}) {
    _mediaCategoriesRequested = true;
    final symbol = (language ?? EverarySettings().libraryLanguage.value).symbol;
    final int generation = ++_mediaCategoriesGeneration;

    // Changement de langue : on repasse en « chargement » (getLoadingWidget).
    if (_mediaCategoriesSymbol != symbol) {
      _mediaCategoriesSymbol = symbol;
      videoCategories.value = null;
      audioCategories.value = null;
      mediaCategoriesLoaded.value = false;
    }

    return _mediaCategoriesFuture = _loadMediaCategories(symbol, generation);
  }

  Future<void> _loadMediaCategories(String symbol, int generation) async {
    _mediaCategoriesLoading = true;
    final mediator = MediatorDatabase();

    // Les deux catégories se chargent en parallèle et s'affichent chacune
    // dès qu'elle est prête.
    Future<void> load(String key, ValueNotifier<MediaCategory?> target) => _guard('catégories $key', () async {
      final category = await mediator.loadCategory(key, symbol);
      if (generation == _mediaCategoriesGeneration) target.value = category;
    });

    await Future.wait([
      load('VideoOnDemand', videoCategories),
      load('Audio', audioCategories),
    ]);

    // Un chargement plus récent a pris le relais (changement de langue rapide).
    if (generation != _mediaCategoriesGeneration) return;

    _mediaCategoriesLoading = false;
    if (videoCategories.value != null || audioCategories.value != null || !_libraryCheckPending) {
      mediaCategoriesLoaded.value = true;
    }
  }

  /// Fin de la vérification des mises à jour : si la base est toujours vide,
  /// c'est maintenant définitif (les tabs vides pourront être retirés).
  void _finishLibraryCheck() {
    _libraryCheckPending = false;
    if (_mediaCategoriesRequested && !_mediaCategoriesLoading && !mediaCategoriesLoaded.value) {
      mediaCategoriesLoaded.value = true;
    }
  }

  Future<void> _guard(String label, Future<void> Function() action) async {
    try {
      await action();
    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors du chargement ($label)', error: e, stackTrace: stackTrace);
    }
  }

  /// Réessaie une opération DB qui échoue avec SQLITE_BUSY (base verrouillée
  /// momentanément par une autre connexion). Évite de faire planter tout le
  /// chargement des données pour une contention passagère et rare.
  Future<void> _retryOnBusy(Future<void> Function() action, {int maxAttempts = 4}) async {
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        await action();
        return;
      }
      catch (e) {
        final isBusy = e.toString().contains('database is locked') || e.toString().contains('SQLITE_BUSY');
        if (!isBusy || attempt == maxAttempts) rethrow;
        await Future.delayed(Duration(milliseconds: 150 * attempt));
      }
    }
  }

  // ───────────────────────────────────────────────────────────────────────
  //  Accès EXCLUSIF au catalogue (ATTACH / DETACH de history)
  //
  //  Toutes les opérations qui attachent la base d'historique au catalogue passent par
  //  cette file pour éviter les conflits d'attachement. Sert au chargement de la Home
  //  et aux pages « voir tout ».
  // ───────────────────────────────────────────────────────────────────────
  Future<void> _catalogLock = Future.value();

  Future<T> _runCatalogExclusive<T>(Future<T> Function() job) {
    final completer = Completer<T>();
    _catalogLock = _catalogLock.whenComplete(() async {
      try {
        completer.complete(await job());
      } catch (e, s) {
        completer.completeError(e, s);
      }
    });
    return completer.future;
  }

  Future<List<Publication>> _queryCatalogPublications(
    Future<List<Publication>> Function(Database db) query, {
    bool withHistory = false,
  }) {
    return _runCatalogExclusive<List<Publication>>(() async {
      if (!await isDatabaseExist(getCatalogDatabasePath())) return <Publication>[];

      final bool historyExists = withHistory && await isDatabaseExist(getHistoryDatabasePath());
      if (withHistory && !historyExists) return <Publication>[];

      final attachments = <String, String>{
        if (historyExists) 'history': getHistoryDatabasePath(),
      };
      bool acquired = false;

      try {
        final db = CatalogDatabase().database;

        await _retryOnBusy(() => CatalogDatabase().acquireAttached(attachments));
        acquired = true;

        return await query(db);
      }
      catch (e, stackTrace) {
        AppLogger.logger.e('Erreur lors de la requête du catalogue (pages « voir tout »)', error: e, stackTrace: stackTrace);
        return <Publication>[];
      }
      finally {
        if (acquired) await CatalogDatabase().releaseAttached(attachments.keys);
      }
    });
  }

  // ───────────────────────────────────────────────────────────────────────
  //  Listes COMPLÈTES pour les pages « voir tout »
  //  (la Home garde ses listes courtes : 10 fréquentes, 50 jours, ordre curaté)
  // ───────────────────────────────────────────────────────────────────────

  /// Toutes les publications utilisées, de la plus à la moins consultée.
  Future<List<Publication>> loadAllFrequentlyUsedPublications({int limit = 500}) {
    return _queryCatalogPublications(withHistory: true, (db) async {
      final rows = await db.rawQuery('''
        SELECT DISTINCT
          SUM(hp.VisitCount) AS TotalVisits,
          ${CatalogDatabase.publicationSelectQuery}
        FROM history.History hp
        INNER JOIN Publication p ON p.KeySymbol = hp.KeySymbol
          AND p.IssueTagNumber = hp.IssueTagNumber
          AND p.MepsLanguageId = hp.MepsLanguageId
        INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
        LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
        GROUP BY p.KeySymbol, p.IssueTagNumber, p.MepsLanguageId
        ORDER BY TotalVisits DESC
        LIMIT $limit;
      ''');

      return rows.map((item) => Publication.fromJson(item)).toList();
    });
  }

  /// Nouveautés sur une période plus large que la Home (365 jours par défaut).
  Future<List<Publication>> loadAllLatestPublications(MepsLanguage language, {int days = 365}) {
    return _queryCatalogPublications((db) async {
      final rows = await db.rawQuery('''
        SELECT
          ${CatalogDatabase.publicationQuery}
        WHERE p.MepsLanguageId = ?
          AND p.Year >= strftime('%Y', 'now', '-2 year')
          AND (
            pa.CatalogedOn >= date('now', '-$days days')
            OR pa.GenerallyAvailableDate >= date('now', '-$days days')
          )
        GROUP BY p.Id, pa.Id
        ORDER BY COALESCE(pa.GenerallyAvailableDate, pa.CatalogedOn) DESC;
      ''', [language.languageId]);

      return rows.map((item) => Publication.fromJson(item, language: language)).toList();
    });
  }

  /// TOUTES les publications de la panoplie d'enseignement (sans le filtre
  /// d'ordre de la Home), dans l'ordre du catalogue.
  Future<List<Publication>> loadAllToolboxPublications(MepsLanguage language) {
    return _queryCatalogPublications((db) async {
      final rows = await db.rawQuery('''
        SELECT
          ca.SortOrder,
          ${CatalogDatabase.publicationSelectQuery}
        FROM CuratedAsset ca
        INNER JOIN PublicationAsset pa ON ca.PublicationAssetId = pa.Id
        INNER JOIN Publication p ON pa.PublicationId = p.Id
        LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
        WHERE pa.MepsLanguageId = ? AND ca.ListType = ?
        ORDER BY ca.SortOrder;
      ''', [language.languageId, 2]);

      final seen = <String>{};
      final result = <Publication>[];
      for (final row in rows) {
        final pub = Publication.fromJson(row, language: language);
        if (seen.add(pub.getUniqueKey())) result.add(pub);
      }
      return result;
    });
  }

  Future<void> checkUpdatesAndRefreshContent(BuildContext? context, {bool isFirst = false, String type = 'all'}) async {
    try {
      await _checkUpdatesAndRefreshContent(context, isFirst: isFirst, type: type);
    }
    finally {
      _finishLibraryCheck();
    }
  }

  Future<void> _checkUpdatesAndRefreshContent(BuildContext? context, {bool isFirst = false, String type = 'all'}) async {
    if (!await hasInternetConnection(context: context)) {
      if(context == null) {
        // Mode hors ligne activé par l'utilisateur : on le dit, plutôt que « Aucune connexion Internet »
        showBottomMessage(EverarySettings().offlineMode
            ? i18n().message_offline_mode_enabled
            : i18n().message_no_internet_connection_title);
      }
      return;
    }

    final settings = EverarySettings();
    // Sélection de la langue basée sur le type
    MepsLanguage language;
    if (type == 'toolbox') {
      language = settings.teachingToolboxLanguage.value;
    }
    else if (type == 'latest') {
      language = settings.latestLanguage.value;
    }
    else {
      language = settings.libraryLanguage.value;
    }

    if (!isFirst) showBottomMessage(i18n().message_catalog_downloading);

    // 1. Définition propre des conditions
    final bool checkLibrary = ['all', 'library', 'toolbox', 'latest'].contains(type);
    final bool checkCatalog = ['all', 'workship', 'toolbox', 'latest'].contains(type);

    // 2. Récupération sécurisée des résultats
    bool libraryUpdate = false;
    bool catalogUpdate = false;

    try {
      final results = await Future.wait([
        if (checkLibrary) JwApi.isLibraryUpdateAvailable(language.symbol),
        if (checkCatalog) JwApi.isCatalogUpdateAvailable(),
      ]);

      // Extraction sécurisée selon ce qui a été ajouté à la liste
      int index = 0;
      if (checkLibrary) libraryUpdate = results[index++];
      if (checkCatalog) catalogUpdate = results[index++];

      if (!catalogUpdate && !libraryUpdate) {
        if (!isFirst) showBottomMessage(i18n().message_catalog_up_to_date);
        return;
      }

      if (!isFirst) showBottomMessage(i18n().label_update_available);

      isRefreshing.value = true;

      final List<Future> updateTasks = [];

      if (libraryUpdate) {
        updateTasks.add(JwApi.updateLibrary(language.symbol).then((_) async {
          // Rechargement des données après mise à jour
          teachingToolboxMedias.value = await MediatorDatabase().loadTeachingToolboxVideos(settings.teachingToolboxLanguage.value);
          latestMedias.value = await _loadLatestMediasForLanguages();
          await refreshMediaCategoriesIfRequested();
        }));
      }

      if (catalogUpdate) {
        updateTasks.add(JwApi.updateCatalog().then((_) => loadAllContentData(isFirst: false, library: false)));
      }

      await Future.wait(updateTasks);
      showBottomMessage(i18n().message_catalog_success);

    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de la mise à jour', error: e, stackTrace: stackTrace);
    }
    finally {
      isRefreshing.value = false;
    }
  }

  Future<void> changeLanguageAndRefreshContent() async {
    loadAllContentData(isFirst: false);
  }

  Future<void> changeLibraryLanguageAndRefresh() async {
    _libraryCheckPending = true;
    loadAllContentData(isFirst: false, type: 'library');
  }

  Future<void> changeDailyTextLanguageAndRefresh() async {
    loadAllContentData(isFirst: false, type: 'dailyText');
  }

  Future<void> changeArticlesLanguageAndRefresh() async {
    loadAllContentData(isFirst: false, type: 'articles');
  }

  Future<void> changeWorkshipLanguageAndRefresh() async {
    loadAllContentData(isFirst: false, type: 'workship');
  }

  Future<void> changeTeachingToolboxLanguageAndRefresh() async {
    loadAllContentData(isFirst: false, type: 'toolbox');
  }

  Future<void> changeLatestLanguageAndRefresh() async {
    loadAllContentData(isFirst: false, type: 'latest');
  }

  /// Langues choisies pour les nouveautés : une ou plusieurs (au moins la langue principale).
  List<MepsLanguage> _latestLanguages() {
    final settings = EverarySettings();
    final languages = settings.latestLanguages.value;
    return languages.isNotEmpty ? languages : [settings.latestLanguage.value];
  }

  /// Dernières vidéos / audios de toutes les langues choisies (chaque langue est lue séparément).
  Future<List<Media>> _loadLatestMediasForLanguages() async {
    final medias = <Media>[];
    for (final language in _latestLanguages()) {
      medias.addAll(await MediatorDatabase().loadLatestMedias(language));
    }
    return medias;
  }

  // ───────────────────────────────────────────────────────────────────────
  //  Chargement progressif de la Home
  //
  //  Principe : chaque étape est indépendante, protégée par _guard, et publie
  //  son résultat dans son ValueNotifier dès qu'elle est prête. Dans l'ordre :
  //    ① tâches sans catalogue (alertes, articles, médias) → lancées en parallèle
  //    ② texte du jour + réunions   ③ dernières publications
  //    ④ les plus utilisées         ⑤ boîte à outils     ⑥ autres réunions
  //    ⑦ catégories, mises à jour réseau, tâches de fond
  // ───────────────────────────────────────────────────────────────────────
  Future<void> loadAllContentData({bool isFirst = true, bool library = true, String type = 'all'}) async {
    final settings = EverarySettings();

    final bool isAll = type == 'all';
    final bool loadDailyText = isAll || type == 'dailyText';
    final bool loadWorkship = isAll || type == 'workship';
    final bool loadToolbox = isAll || type == 'toolbox';
    final bool loadLatest = isAll || type == 'latest';
    final bool loadLibrary = isAll || type == 'library';
    final bool loadArticles = isAll || type == 'articles';
    final bool loadFrequentlyUsed = (isFirst || type == 'frequentlyUsed');
    final bool refreshMeetings = (!isFirst && isAll) || type == 'workship';

    final MepsLanguage libraryLanguage = settings.libraryLanguage.value;
    final MepsLanguage workshipLanguage = settings.workshipLanguage.value;

    // Option désactivée : rien à charger, donc plus de squelette (sinon la section « Fréquemment
    // utilisés » restait en squelette jusqu'à la fin du chargement du catalogue, voire à jamais).

    // ① Tâches indépendantes du catalogue : lancées tout de suite, sans attendre.
    final Future<AppLocalizations>? localizations = isFirst ? i18nLocale(settings.locale) : null;

    // Texte du jour mémorisé (même jour + même langue) : visible dès la 1re frame.
    if (isFirst && dailyTextHtml.value.isEmpty) {
      dailyTextHtml.value = loadDailyTextCache();
    }

    // Réseau étalé : alertes → mises à jour (+3 s) → articles en ligne (+6 s),
    // au lieu de tout lancer en même temps pendant l'affichage de la Home. (Le coût CPU du parsing étant
    // devenu très faible, articles en ligne et nouveautés partent désormais presque tout de suite.)
    if (isFirst) {
      unawaited(Future.delayed(const Duration(milliseconds: 1500), () => _guard('alertes', () async {
        final loc = await localizations!;
        alerts.value = await JwApi.fetchAlerts(loc.meps_language);
      })));
    }

    // Articles : la base locale s'affiche en PREMIER (requête instantanée, sans réseau).
    // La recherche en ligne est repoussée : elle ne doit jamais ralentir la Home.
    if (loadArticles) {
      final articlesLanguage = settings.articlesLanguage.value;
      // Ordre d'affichage de la Home : texte du jour → ARTICLE → favoris → ... L'article part tout
      // de suite (base locale, requête instantanée) : plus de délai, c'était lui qui arrivait en retard.
      unawaited(_guard('articles locaux', () async {
        try {
          await loadLocalArticles(articlesLanguage);
        } finally {
          articlesLoaded.value = true;
        }
      }));

      unawaited(Future.delayed(const Duration(milliseconds: 600), () => _guard('articles en ligne', () => fetchArticles(articlesLanguage, publishLocal: false))));
    }

    // Nouveautés jw.org (remplacent les dernières publications) : la base locale s'affiche tout de
    // suite. Le réseau (HEAD sur les en-têtes, puis GET seulement si la page a changé) est repoussé
    // au démarrage, SAUF si la base est vide (1er lancement / nouvelle langue) : là, on n'a rien à
    // montrer, donc on télécharge tout de suite.
    if (loadLatest) {
      final latestLanguages = _latestLanguages();
      if (!isFirst) whatsNewLoaded.value = false; // changement de langue → squelette

      unawaited(_guard('nouveautés', () async {
        try {
          final int localCount = await loadLocalWhatsNew(latestLanguages);
          if (localCount > 0) whatsNewLoaded.value = true;

          if (localCount == 0 || !isFirst) {
            await fetchWhatsNew(latestLanguages, publishLocal: false);
          }
          else {
            unawaited(Future.delayed(const Duration(milliseconds: 1200),
                () => _guard('nouveautés en ligne', () => fetchWhatsNew(latestLanguages, publishLocal: false))));
          }
        }
        finally {
          whatsNewLoaded.value = true;
        }
      }));
    }

    // Favoris (userdata.db, indépendant du catalogue) : juste sous l'article dans la Home.
    if (isFirst) {
      unawaited(_guard('favoris', () async {
        try {
          favorites.value = await UserdataDatabase().fetchFavorites();
        }
        finally {
          favoritesLoaded.value = true;
        }
      }));
    }

    // Les catégories vidéo/audio ne sont PLUS chargées au démarrage : c'est la
    // Library qui les demande (ensureMediaCategoriesLoaded). Au changement de
    // langue, on ne recharge que si elles avaient déjà été demandées.
    if (loadLibrary && !isFirst) {
      unawaited(refreshMediaCategoriesIfRequested());
    }

    // ② → ⑥ Catalogue
    final existence = await Future.wait([
      isDatabaseExist(getCatalogDatabasePath()),
      isDatabaseExist(getHistoryDatabasePath()),
    ]);
    final bool isCatalogFileExist = existence[0];
    final bool isHistoryFileExist = existence[1];

    if (isCatalogFileExist) {
      try {
        await _runCatalogExclusive(() => _loadCatalogStages(
          isFirst: isFirst,
          library: library,
          isHistoryFileExist: isHistoryFileExist,
          loadDailyText: loadDailyText,
          loadWorkship: loadWorkship,
          loadToolbox: loadToolbox,
          loadLatest: loadLatest,
          loadFrequentlyUsed: loadFrequentlyUsed,
        ));
      }
      finally {
        // Quoi qu'il arrive, la Home ne doit jamais rester sur un squelette.
        toolboxPublicationsLoaded.value = true;
        latestPublicationsLoaded.value = true;
        frequentlyUsedLoaded.value = true;
      }

      // ⑦ Catégories de publications / réunions / assemblées
      // (après le detach : ces fonctions gèrent elles-mêmes leurs ATTACH)
      try {
        await Future.wait([
          if (loadLibrary) CatalogDatabase().updateCatalogCategories(libraryLanguage),

          if (refreshMeetings) refreshMeetingsPubs(pubs: [
            if (midweekMeetingPub.value != null) midweekMeetingPub.value!,
            if (weekendMeetingPub.value != null) weekendMeetingPub.value!,
          ]),

          if (refreshMeetings) CatalogDatabase().fetchAssemblyPublications(workshipLanguage),
        ]);
      }
      catch (e, stackTrace) {
        AppLogger.logger.e('Erreur lors des catégories des publications, des réunions ou des assemblées', error: e, stackTrace: stackTrace);
      }

      if (refreshMeetings) refreshPublicTalks();

      // Réunions préchargées en arrière-plan : l'onglet Culte s'ouvre avec le contenu
      // déjà prêt (connexions SQLite indépendantes, sans verrou catalogue).
      if (isFirst && loadWorkship) {
        unawaited(Future.delayed(const Duration(seconds: 2), () => _guard('réunions (préchargement)', () => refreshMeetingsPubs(pubs: [
          if (midweekMeetingPub.value != null) midweekMeetingPub.value!,
          if (weekendMeetingPub.value != null) weekendMeetingPub.value!,
        ]))));
      }
    }
    else {
      AppLogger.logger.i('Affichage de la page principale sans publications');
      toolboxPublicationsLoaded.value = true;
      latestPublicationsLoaded.value = true;
      frequentlyUsedLoaded.value = true;
      if (library) _loadHomeMedias(loadToolbox: loadToolbox, loadLatest: loadLatest);
    }

    // Le réseau (mises à jour) démarre dès que les données locales sont publiées,
    // avant les derniers chargements locaux non urgents.
    if (library && type != 'articles' && type != 'dailyText') {
      unawaited(Future.delayed(
        isFirst ? const Duration(seconds: 3) : Duration.zero,
        () => checkUpdatesAndRefreshContent(null, isFirst: true, type: type),
      ));
    }

    if (isFirst) {
      await _guard('indices bibliques', () async {
        final loc = await localizations!;
        await MepsunitDatabase.loadBibleCluesInfo(loc.meps_language);
      });
    }

    // Auto-update et téléchargement des assets : gérés par AppConfigService
    // (dès l'arrivée de l'API, en parallèle du chargement ci-dessus).
  }

  Future<void> _loadCatalogStages({
    required bool isFirst,
    required bool library,
    required bool isHistoryFileExist,
    required bool loadDailyText,
    required bool loadWorkship,
    required bool loadToolbox,
    required bool loadLatest,
    required bool loadFrequentlyUsed,
  }) async {
    final settings = EverarySettings();

    try {
      await CatalogDatabase().init(getCatalogDatabasePath());
    }
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de l\'initialisation de Catalog.db', error: e, stackTrace: stackTrace);
      return;
    }

    final Database db = CatalogDatabase().database;

    // Les favoris ont pu être demandés avant l'ouverture du catalogue (appareil rapide) : les publications
    // restées « brutes » (Map) sont alors rechargées maintenant que catalog.db est prête.
    if (isFirst && favoritesLoaded.value && favorites.value.any((f) => f is Map)) {
      unawaited(_guard('favoris (rechargement)', () async {
        favorites.value = await UserdataDatabase().fetchFavorites();
      }));
    }

    // ② PRIORITÉ ABSOLUE : texte du jour (tout en haut de la Home) + réunions.
    // Cette requête n'a besoin ni de history : on la lance avant l'ATTACH et avant les
    // favoris, pour qu'elle s'affiche le plus tôt possible.
    if (loadDailyText || loadWorkship) {
      await _guard('texte du jour / réunions', () => _loadDailyTextAndMeetingsPubs(db, loadDailyText: loadDailyText, loadWorkship: loadWorkship));
    }

    // Plus d'ATTACH de history sur la Home : l'historique est lu via sa propre connexion
    // (voir fetchFrequentlyUsedPublications) → pas de verrou, pas de SQLITE_BUSY, pas de DETACH.
    {
      // Les sections se chargent DANS L'ORDRE OÙ ELLES S'AFFICHENT sur la Home (de haut en bas) :
      // texte du jour, article, favoris (déjà lancés plus haut), puis :
      //   ③ les plus utilisées  ④ boîte à outils (pubs puis médias)  ⑤ nouveautés (pubs puis médias)
      if (loadFrequentlyUsed && isHistoryFileExist) {
        await _guard('publications fréquentes', () => fetchFrequentlyUsedPublications(db));
      }

      if (loadToolbox) {
        await _guard('boîte à outils', () => _loadTeachingToolboxPublications(db, settings.teachingToolboxLanguage.value));
        toolboxPublicationsLoaded.value = true;
        // Les médias (Mediator.db) de la boîte à outils partent dès que ses publications sont prêtes.
        if (library) _loadHomeMedias(loadToolbox: true, loadLatest: false);
      }

      if (loadLatest) {
        // Ancien affichage « Nouveautés » (dernières publications du catalogue) : remplacé par les
        // nouveautés jw.org (voir plus haut). Code conservé en commentaire.
        // await _guard('dernières publications', () => _loadLatestPublications(db, settings.latestLanguage.value));
        // latestPublicationsLoaded.value = true;
        if (library) _loadHomeMedias(loadToolbox: false, loadLatest: true);
      }

      // ⑥ Secondaire (onglet Culte)
      if (loadWorkship) {
        await _guard('autres réunions', () => _loadOtherMeetingsPublications(db, settings.workshipLanguage.value));
      }
    }
  }

  void _loadHomeMedias({required bool loadToolbox, required bool loadLatest}) {
    final settings = EverarySettings();

    if (loadToolbox) {
      unawaited(_guard('médias boîte à outils', () async {
        try {
          teachingToolboxMedias.value = await MediatorDatabase().loadTeachingToolboxVideos(settings.teachingToolboxLanguage.value);
        } finally {
          toolboxMediasLoaded.value = true;
        }
      }));
    }
    if (loadLatest) {
      unawaited(_guard('derniers médias', () async {
        try {
          latestMedias.value = await _loadLatestMediasForLanguages();
        } finally {
          latestMediasLoaded.value = true;
        }
      }));
    }
  }

  Future<void> _loadDailyTextAndMeetingsPubs(DatabaseExecutor db, {required bool loadDailyText, required bool loadWorkship}) async {
    final settings = EverarySettings();
    final dailyTextLanguage = settings.dailyTextLanguage.value;
    final workshipLanguage = settings.workshipLanguage.value;

    final String formattedDate = DateTime.now().toIso8601String().split('T').first;

    final List<String> conditions = [];
    final List<dynamic> params = [formattedDate];

    if (loadDailyText) {
      // Recherche exacte pour l'examen des écritures (es)
      conditions.add("(p.MepsLanguageId = ? AND p.KeySymbol LIKE '%es%')");
      params.add(dailyTextLanguage.languageId);
    }

    if (loadWorkship) {
      // mwb OU (commence par w mais n'est pas mwb) : 'w%' attrape 'w' et 'wp' (La Tour de Garde)
      conditions.add("(p.MepsLanguageId = ? AND (p.KeySymbol LIKE '%mwb%' OR (p.KeySymbol LIKE 'w%' AND p.KeySymbol NOT LIKE 'mwb%')))");
      params.add(workshipLanguage.languageId);
    }

    Publication? dailyText;
    Publication? midweek;
    Publication? weekend;

    try {
      final rows = await db.rawQuery('''
        SELECT DISTINCT 
          ${CatalogDatabase.publicationSelectQuery}
        FROM DatedText dt
        INNER JOIN Publication p ON dt.PublicationId = p.Id
        INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
        LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
        WHERE ? BETWEEN dt.Start AND dt.End 
        AND (${conditions.join(' OR ')})
      ''', params);

      for (final Map<String, dynamic> pubMap in rows) {
        final String keySymbol = pubMap['KeySymbol'] ?? '';

        if (keySymbol.contains('es') && loadDailyText) {
          dailyText = Publication.fromJson(pubMap, language: dailyTextLanguage);
        }
        else if (keySymbol.contains('mwb') && loadWorkship) {
          midweek = Publication.fromJson(pubMap, language: workshipLanguage);
        }
        else if (keySymbol.contains(RegExp(r'(?<!m)w')) && loadWorkship) {
          weekend = Publication.fromJson(pubMap, language: workshipLanguage);
        }
      }
    }
    catch (e, stackTrace) {
      dailyText = null;
      midweek = null;
      weekend = null;
      AppLogger.logger.e('Erreur lors de la récupération des publications (DatedText, Workship)', error: e, stackTrace: stackTrace);
    }

    if (loadDailyText) {
      dailyTextPublication.value = dailyText;

      // Pas de texte du jour dans cette langue → « Bienvenue » (et surtout PAS l'ancien texte
      // de la langue précédente). Sinon on ne garde que le texte déjà connu pour CETTE langue
      // (cache du jour), le temps que celui de la nouvelle publication soit lu.
      if (dailyText == null) {
        dailyTextHtml.value = '';
        clearDailyTextCache();
      }
      else {
        dailyTextHtml.value = loadDailyTextCache();
      }

      if (dailyText != null) {
        final Publication pub = dailyText;
        unawaited(fetchVerseOfTheDay(pub).catchError((e) => AppLogger.logger.e('Erreur texte du jour: $e')));

        // Préchauffage : ouvre la base + charge les 366 textes en arrière-plan pour que
        // la page du texte du jour s'ouvre sans attente (idempotent, voir DatedTextManager).
        unawaited(Future.delayed(const Duration(seconds: 3), () async {
          if (!pub.isDownloadedNotifier.value || pub.databasePath == null) return;
          pub.datedTextManager ??= DatedTextManager(publication: pub);
          await pub.datedTextManager!.initializeDatabaseAndData();
        }).catchError((e) => AppLogger.logger.e('Erreur préchauffage texte du jour: $e')));
      }
    }

    if (loadWorkship) {
      midweekMeetingPub.value = midweek;
      weekendMeetingPub.value = weekend;
    }
  }

  Future<void> _loadLatestPublications(DatabaseExecutor db, MepsLanguage language) async {
    final rows = await db.rawQuery('''
      SELECT
        ${CatalogDatabase.publicationQuery}
      WHERE p.MepsLanguageId = ?
        AND p.Year >= strftime('%Y', 'now', '-2 year')
        AND (
          pa.CatalogedOn >= date('now', '-50 days')
          OR pa.GenerallyAvailableDate >= date('now', '-50 days')
        )
      GROUP BY p.Id, pa.Id
      ORDER BY COALESCE(pa.GenerallyAvailableDate, pa.CatalogedOn) DESC;
    ''', [language.languageId]);

    latestPublications.value = rows.map((item) => Publication.fromJson(item, language: language)).toList();
  }

  Future<void> _loadTeachingToolboxPublications(DatabaseExecutor db, MepsLanguage language) async {
    final rows = await db.rawQuery('''
      SELECT
        ca.SortOrder,
        ${CatalogDatabase.publicationSelectQuery}
      FROM CuratedAsset ca
      INNER JOIN PublicationAsset pa ON ca.PublicationAssetId = pa.Id
      INNER JOIN Publication p ON pa.PublicationId = p.Id
      LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
      WHERE pa.MepsLanguageId = ? AND ca.ListType = ?
      ORDER BY ca.SortOrder;
    ''', [language.languageId, 2]);

    // Ordre fourni par l'API (cache si hors-ligne). -1 = séparateur (null) dans la grille
    final List<int> toolboxOrder = AppConfigService().toolboxOrder;
    final List<int> tractsOrder = AppConfigService().tractsOrder;
    _toolboxSignature = '$toolboxOrder|$tractsOrder';

    toolboxTitles = {
      for (final row in rows) row['SortOrder'] as int: Publication.fromJson(row, language: language).getShortTitle(),
    };

    List<Publication?> build(List<int> order) {
      final result = <Publication?>[];
      for (final sortOrder in order) {
        if (sortOrder == -1) {
          result.add(null);
          continue;
        }
        final row = rows.firstWhereOrNull((e) => e['SortOrder'] == sortOrder);
        if (row != null) result.add(Publication.fromJson(row, language: language));
      }
      // Supprimer les null inutiles à la fin
      while (result.isNotEmpty && result.last == null) {
        result.removeLast();
      }
      return result;
    }

    teachingToolboxPublications.value = build(toolboxOrder);
    teachingToolboxTractsPublications.value = build(tractsOrder);
  }

  Future<void> _loadOtherMeetingsPublications(DatabaseExecutor db, MepsLanguage language) async {
    final rows = await db.rawQuery('''
      SELECT DISTINCT
        ca.SortOrder,
        ${CatalogDatabase.publicationSelectQuery}
      FROM CuratedAsset ca
      INNER JOIN PublicationAsset pa ON ca.PublicationAssetId = pa.Id
      INNER JOIN Publication p ON pa.PublicationId = p.Id
      LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
      WHERE pa.MepsLanguageId = ? AND ca.ListType = ?
      ORDER BY ca.SortOrder;
    ''', [language.languageId, 0]);

    otherMeetingsPublications.value = rows.map((pub) => Publication.fromJson(pub, language: language)).toList();
  }

  /// Exécutée sur la connexion du catalogue avec 'history' attachée.
  /// Sans ATTACH : (1) le top des visites est lu dans history.db (sa propre connexion),
  /// (2) seules ces publications sont chargées depuis le catalogue, (3) l'ordre est rétabli en Dart.
  Future<void> fetchFrequentlyUsedPublications(DatabaseExecutor db, {int limit = 10}) async {
    // Marge : certaines publications de l'historique peuvent ne plus exister dans le catalogue.
    final top = await HistoryDatabase().database.rawQuery('''
      SELECT KeySymbol, IssueTagNumber, MepsLanguageId, SUM(VisitCount) AS TotalVisits
      FROM History
      WHERE KeySymbol IS NOT NULL AND MepsLanguageId IS NOT NULL
      GROUP BY KeySymbol, IssueTagNumber, MepsLanguageId
      ORDER BY TotalVisits DESC
      LIMIT ${limit * 4};
    ''');
    if (top.isEmpty) return;

    final conditions = List.filled(top.length, '(p.KeySymbol = ? AND p.IssueTagNumber = ? AND p.MepsLanguageId = ?)').join(' OR ');
    final args = [for (final r in top) ...[r['KeySymbol'], r['IssueTagNumber'] ?? 0, r['MepsLanguageId']]];

    final rows = await db.rawQuery('''
      SELECT
        ${CatalogDatabase.publicationSelectQuery}
      FROM Publication p
      INNER JOIN PublicationAsset pa ON p.Id = pa.PublicationId
      LEFT JOIN PublicationAttributeMap pam ON p.Id = pam.PublicationId
      WHERE $conditions
      GROUP BY p.KeySymbol, p.IssueTagNumber, p.MepsLanguageId;
    ''', args);

    final byKey = {
      for (final r in rows) '${r['KeySymbol']}|${r['IssueTagNumber']}|${r['MepsLanguageId']}': r,
    };

    final ordered = <Publication>[];
    for (final r in top) {
      final row = byKey['${r['KeySymbol']}|${r['IssueTagNumber'] ?? 0}|${r['MepsLanguageId']}'];
      if (row != null) ordered.add(Publication.fromJson(row));
      if (ordered.length >= limit) break;
    }

    if (ordered.isNotEmpty) frequentlyUsed.value = ordered;
  }
}