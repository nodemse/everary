import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'dart:io';

import 'package:async/async.dart';
import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/jwpub/jwpub_import.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/daily_text/controllers/dated_text_manager.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/publication/controllers/words_suggestions_controller.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/download_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

// Compilées une seule fois : `Publication.fromJson` est appelé pour chaque ligne du catalogue (milliers).
final RegExp _windowsPathRegExp = RegExp(r'^[A-Za-z]:[\\/]');
final RegExp _leadingSlashesRegExp = RegExp(r'^/+');

class Publication {
  int id;
  MepsLanguage mepsLanguage;
  PublicationCategory category;
  List<PublicationAttribute> attributes;
  String title;
  String issueTitle;
  String shortTitle;
  String coverTitle;
  String undatedTitle;
  String undatedReferenceTitle;
  String description;
  int year;
  int issueTagNumber;
  String symbol;
  String keySymbol;
  int reserved;
  int size;
  int expandedSize;
  int schemaVersion;
  String catalogedOn;
  String lastUpdated;
  String? lastModified;
  String? generallyAvailableDate;
  int? conventionReleaseDayNumber;
  String? imageSqr;
  String? imageLsr;
  String? imagePnr;
  String? networkImageSqr;
  String? networkImageLsr;
  String? networkImagePnr;
  String? hash;
  String? timeStamp;
  String? path;
  String? databasePath;
  bool hasTopics = false;
  bool hasCommentary = false;
  bool hasHeading = false;
  bool isSingleDocument = false;
  DocumentsManager? documentsManager;
  DatedTextManager? datedTextManager;
  WordsSuggestionsController? wordsSuggestionsController;

  final ValueNotifier<List<Audio>> audiosNotifier;

  /// Vidéos de la publication lues en ligne (pub-media), avec leurs marqueurs (langue des signes).
  List<PubVideoMedia> pubVideos = [];
  bool _mediasFetched = false;
  Future<void>? _fetchMediasFuture;
  DateTime? _lastMediasAttempt;

  CancelableOperation? _downloadOperation;
  CancelableOperation? _updateOperation;
  CancelToken? _cancelToken;

  final ValueNotifier<double> progressNotifier;
  final ValueNotifier<bool> isDownloadingNotifier;
  final ValueNotifier<bool> isDownloadedNotifier;
  final ValueNotifier<bool> isFavoriteNotifier;
  final ValueNotifier<bool> hasUpdateNotifier;

  bool canCancelDownload = false;

  Publication({
    required this.id,
    required this.mepsLanguage,
    required this.category,
    required this.attributes,
    this.title = '',
    this.issueTitle = '',
    this.shortTitle = '',
    this.coverTitle = '',
    this.undatedTitle = '',
    this.undatedReferenceTitle = '',
    this.description = '',
    this.year = 0,
    this.issueTagNumber = 0,
    this.symbol = '',
    this.keySymbol = '',
    this.reserved = 0,
    this.size = 0,
    this.expandedSize = 0,
    this.schemaVersion = 0,
    this.catalogedOn = '',
    this.lastUpdated = '',
    this.lastModified,
    this.generallyAvailableDate,
    this.conventionReleaseDayNumber,
    this.imageSqr,
    this.imageLsr,
    this.imagePnr,
    this.networkImageSqr,
    this.networkImageLsr,
    this.networkImagePnr,
    this.hash,
    this.timeStamp,
    this.path,
    this.databasePath,
    this.hasTopics = false,
    this.hasCommentary = false,
    this.hasHeading = false,
    this.isSingleDocument = false,
    ValueNotifier<List<Audio>>? audiosNotifier,
    ValueNotifier<double>? progressNotifier,
    ValueNotifier<bool>? isDownloadingNotifier,
    ValueNotifier<bool>? isDownloadedNotifier,
    ValueNotifier<bool>? isFavoriteNotifier,
    ValueNotifier<bool>? hasUpdateNotifier,
  }) : audiosNotifier = audiosNotifier ?? ValueNotifier([]),
       progressNotifier = progressNotifier ?? ValueNotifier(0.0),
       isDownloadingNotifier = isDownloadingNotifier ?? ValueNotifier(false),
       isDownloadedNotifier = isDownloadedNotifier ?? ValueNotifier(false),
       isFavoriteNotifier = isFavoriteNotifier ?? ValueNotifier(false),
       hasUpdateNotifier = hasUpdateNotifier ?? ValueNotifier(false);

  factory Publication.fromJson(
    Map<String, dynamic> json, {
    bool? isFavorite,
    MepsLanguage? language,
    bool updateValue = false,
  }) {
    final keySymbol = json['KeySymbol'] ?? json['UndatedSymbol'] ?? '';
    final issueTagNumber = json['IssueTagNumber'] ?? 0;
    final mepsLanguageId =
        json['MepsLanguageId'] as int? ?? language?.languageId ?? 0;

    // 1. Recherche de l'existant
    Publication? existing = PublicationRepository()
        .getPublicationWithMepsLanguageId(
          keySymbol,
          issueTagNumber,
          mepsLanguageId,
        );

    // 2. Logiques d'extraction réutilisables
    List<PublicationAttribute> extractAttributes() {
      final idsString = json['PublicationAttributeIds'] as String?;
      if (idsString?.isNotEmpty ?? false) {
        final ids = idsString!
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .toSet();
        return PublicationAttribute.all
            .where((a) => ids.contains(a.id))
            .toList();
      }

      final attrId = json['PublicationAttributeId'];
      if (attrId != null) {
        return [
          PublicationAttribute.all.firstWhere(
            (a) => a.id == attrId,
            orElse: () => PublicationAttribute.all.first,
          ),
        ];
      }

      final typesString = json['AttributeTypes'] as String?;
      if (typesString != null) {
        final types = typesString.split(',').map((e) => e.trim()).toSet();
        return PublicationAttribute.all
            .where((a) => types.contains(a.type))
            .toList();
      }

      final type = json['Attribute'] as String?;
      if (type != null) {
        return [
          PublicationAttribute.all.firstWhere(
            (a) => a.type == type,
            orElse: () => PublicationAttribute.all.first,
          ),
        ];
      }

      return [PublicationAttribute.all.first];
    }

    String? formatImageUrl(String? key, {bool isNetwork = false}) {
      final val = json[key]?.toString();
      if (val == null) return null;

      final isDownloadedRecord =
          json['Hash'] != null &&
          json['DatabasePath'] != null &&
          json['Path'] != null;
      final isWindowsPath = _windowsPathRegExp.hasMatch(val);
      // Ligne de pub_collections : le chemin (absolu, reconstitué) est forcément local ; inutile
      // d'interroger le disque (I/O synchrone) pour chaque image.
      final isExistingUnixPath = val.startsWith('/') &&
          (isDownloadedRecord || File(val).existsSync());
      final bool isLocal = isWindowsPath || isExistingUnixPath;

      // Si on veut du réseau mais que c'est du local, on dégage.
      if (isNetwork && isLocal) return null;

      if (isLocal) return val;
      if (Uri.tryParse(val)?.hasScheme == true) return val;
      if (isDownloadedRecord && !isNetwork) return val;

      // Les NameFragment du catalogue sont des chemins relatifs, parfois préfixés par « / ».
      final fragment = val.replaceFirst(_leadingSlashesRegExp, '');
      return JwApi.catalogsPublications(fragment, useVersion: false);
    }

    PublicationCategory extractCategory() {
      final typeId = json['PublicationTypeId'];
      if (typeId != null) {
        return PublicationCategory.all.firstWhere((e) => e.id == typeId);
      }

      final type = json['PublicationType'];
      if (type != null) {
        return PublicationCategory.all.firstWhere(
          (e) => e.type == type || e.type2 == type,
          orElse: () => PublicationCategory.all.first,
        );
      }
      return PublicationCategory.all.first;
    }

    // 3. Cas : Mise à jour ou Existant
    if (existing != null) {
      existing.id = json['PublicationId'] ?? existing.id;

      // Champs communs à mettre à jour peu importe l'état du téléchargement
      existing.reserved = json['Reserved'] ?? existing.reserved;
      existing.size = json['Size'] ?? existing.size;
      existing.expandedSize = json['ExpandedSize'] ?? existing.expandedSize;
      existing.schemaVersion = json['SchemaVersion'] ?? existing.schemaVersion;
      existing.catalogedOn = json['CatalogedOn'] ?? existing.catalogedOn;
      existing.lastUpdated = json['LastUpdated'] ?? existing.lastUpdated;
      existing.lastModified = json['LastModified'] ?? existing.lastModified;
      existing.generallyAvailableDate =
          json['GenerallyAvailableDate'] ?? existing.generallyAvailableDate;
      existing.conventionReleaseDayNumber =
          json['ConventionReleaseDayNumber'] ??
          existing.conventionReleaseDayNumber;
      existing.networkImageSqr =
          formatImageUrl('ImageSqr', isNetwork: true) ??
          existing.networkImageSqr;
      existing.networkImageLsr =
          formatImageUrl('ImageLsr', isNetwork: true) ??
          existing.networkImageLsr;
      existing.networkImagePnr =
          formatImageUrl('ImagePnr', isNetwork: true) ??
          existing.networkImagePnr;

      if (updateValue || !existing.isDownloadedNotifier.value) {
        existing.title = json['Title'] ?? existing.title;
        existing.issueTitle = json['IssueTitle'] ?? existing.issueTitle;
        existing.shortTitle = json['ShortTitle'] ?? existing.shortTitle;
        existing.coverTitle = json['CoverTitle'] ?? existing.coverTitle;
        existing.year = json['Year'] ?? existing.year;
        existing.symbol = json['Symbol'] ?? existing.symbol;
        existing.hash = json['Hash'] ?? existing.hash;
        existing.timeStamp = json['Timestamp'] ?? existing.timeStamp;
        existing.path = json['Path'] ?? existing.path;
        existing.databasePath = json['DatabasePath'] ?? existing.databasePath;
        existing.description = json['Description'] ?? existing.description;
        existing.imageSqr = formatImageUrl('ImageSqr') ?? existing.imageSqr;
        existing.imageLsr = formatImageUrl('ImageLsr') ?? existing.imageLsr;
        existing.imagePnr = formatImageUrl('ImagePnr') ?? existing.imagePnr;
        existing.hasTopics = json['TopicSearch'] == 1;
        existing.hasCommentary = json['VerseCommentary'] == 1;
        existing.hasHeading = json['HeadingSearch'] == 1;
        existing.isSingleDocument = json['IsSingleDocument'] == 1;

        if (updateValue) {
          existing.category = extractCategory();
          existing.attributes = extractAttributes();
          existing.isDownloadedNotifier.value = true;
        }
      }

      if (isFavorite != null) existing.isFavoriteNotifier.value = isFavorite;
      existing.hasUpdateNotifier.value = existing.hasUpdate();

      return existing;
    }

    // 4. Cas : Création d'une nouvelle publication
    final mepsLanguage =
        language ??
        MepsLanguages.fromJson(json) ??
        EverarySettings().libraryLanguage.value;
    final String? lastMod = json['LastModified'];
    final String? ts = json['Timestamp'];
    bool hasUpdateCalc = false;

    if (lastMod != null && ts != null) {
      hasUpdateCalc = DateTime.parse(lastMod).isAfter(DateTime.parse(ts));
    }

    final publication = Publication(
      id: json['Id'] ?? json['PublicationId'] ?? -1,
      mepsLanguage: mepsLanguage,
      title: json['Title'] ?? '',
      issueTitle: json['IssueTitle'] ?? '',
      shortTitle: json['ShortTitle'] ?? '',
      coverTitle: json['CoverTitle'] ?? '',
      undatedTitle: json['UndatedTitle'] ?? '',
      undatedReferenceTitle: json['UndatedReferenceTitle'] ?? '',
      description: json['Description'] ?? '',
      year: json['Year'] ?? 0,
      issueTagNumber: issueTagNumber,
      symbol: json['Symbol'] ?? keySymbol,
      keySymbol: keySymbol,
      reserved: json['Reserved'] ?? 0,
      category: extractCategory(),
      attributes: extractAttributes(),
      size: json['Size'] ?? 0,
      expandedSize: json['ExpandedSize'] ?? 0,
      schemaVersion: json['SchemaVersion'] ?? 0,
      catalogedOn: json['CatalogedOn'] ?? '',
      lastUpdated: json['LastUpdated'] ?? '',
      lastModified: lastMod,
      generallyAvailableDate: json['GenerallyAvailableDate'],
      conventionReleaseDayNumber: json['ConventionReleaseDayNumber'],
      imageSqr: formatImageUrl('ImageSqr'),
      imageLsr: formatImageUrl('ImageLsr'),
      imagePnr: formatImageUrl('ImagePnr'),
      networkImageSqr: formatImageUrl('ImageSqr', isNetwork: true),
      networkImageLsr: formatImageUrl('ImageLsr', isNetwork: true),
      networkImagePnr: formatImageUrl('ImagePnr', isNetwork: true),
      hash: json['Hash'],
      timeStamp: ts,
      path: json['Path'],
      databasePath: json['DatabasePath'],
      hasTopics: json['TopicSearch'] == 1,
      hasCommentary: json['VerseCommentary'] == 1,
      hasHeading: json['HeadingSearch'] == 1,
      isSingleDocument: json['IsSingleDocument'] == 1,
      isDownloadedNotifier: ValueNotifier(
        json['Hash'] != null &&
            json['DatabasePath'] != null &&
            json['Path'] != null,
      ),
      isFavoriteNotifier: ValueNotifier(
        isFavorite ??
            AppDataService().favorites.value.any(
              (p) =>
                  p is Publication &&
                  (p.keySymbol == keySymbol &&
                      p.mepsLanguage.languageId == mepsLanguageId &&
                      p.issueTagNumber == issueTagNumber),
            ),
      ),
      hasUpdateNotifier: ValueNotifier(hasUpdateCalc),
    );

    PublicationRepository().addPublication(publication);
    return publication;
  }

  /// Code affiché sous le titre.
  String get displaySymbol => keySymbol;

  /// Ligne « année · code » des listes.
  String get listSubtitle => '${formatYear(year, localeCode: mepsLanguage.getSafeLocale())} · $keySymbol';

  /// « Autres langues » : on choisit une langue puis on ouvre la publication.
  Future<void> showLanguages(BuildContext context) async {
    final other = await showLanguagePubDialog(context, this);
    if (other != null && context.mounted) await other.showMenu(context);
  }

  void setCategory(PublicationCategory category) {
    this.category = category;
  }

  String shareLink({hide = false}) {
    String uri = JwOrgUri.publication(
      wtlocale: mepsLanguage.symbol,
      pub: keySymbol,
      issue: issueTagNumber,
    ).toString();

    // Partager le lien
    if (!hide) {
      SharePlus.instance.share(
        ShareParams(title: getTitle(), uri: Uri.tryParse(uri)),
      );
    }

    return uri;
  }

  Future<void> notifyDownload(String title) async {
    if (EverarySettings().notificationDownload) {
      // Notification de fin avec bouton "Ouvrir"
      await NotificationService().showCompletionNotification(
        id: hashCode,
        title: title,
        body: getTitle(),
        payload: JwOrgUri.publication(
          wtlocale: mepsLanguage.symbol,
          pub: keySymbol,
          issue: issueTagNumber,
        ).toString(),
      );
    } else {
      BuildContext context = GlobalKeyService.mainPageKey.currentState!
          .getCurrentState()
          .context;
      showBottomMessageWithAction(
        getTitle(),
        SnackBarAction(
          label: i18n().action_open_uppercase,
          textColor: Theme.of(context).primaryColor,
          onPressed: () {
            showMenu(context);
          },
        ),
      );
    }
  }

  /// [skipConnectionCheck] : à mettre à true quand l'appelant a déjà vérifié
  /// la connexion (téléchargement groupé, ou vérification juste avant l'appel)
  /// pour éviter d'afficher plusieurs fois le même dialog.
  Future<bool> download(
    BuildContext context, {
    bool skipConnectionCheck = false,
  }) async {
    if (skipConnectionCheck ||
        await hasInternetConnection(context: context, type: 'download')) {
      if (!isDownloadingNotifier.value) {
        isDownloadingNotifier.value = true;
        progressNotifier.value = 0;

        canCancelDownload = true;
        final cancelToken = CancelToken();
        _cancelToken = cancelToken;

        _downloadOperation = CancelableOperation.fromFuture(
          JwApi.downloadOrUpdateJwpub(
            publication: this,
            cancelToken: cancelToken,
            update: false,
          ),
          onCancel: () {
            isDownloadingNotifier.value = false;
            isDownloadedNotifier.value = false;
            progressNotifier.value = 0;
            canCancelDownload = false;
            // Annuler la notification
            NotificationService().cancelNotification(hashCode);
          },
        );

        Publication? pubDownloaded = await _downloadOperation!
            .valueOrCancellation();
        bool hasBible = PublicationRepository().getAllBibles().isNotEmpty;

        if (pubDownloaded != null) {
          // Notification de fin avec bouton "Ouvrir"
          isDownloadingNotifier.value = false;
          progressNotifier.value = 1.0;
          canCancelDownload = false;
          notifyDownload(i18n().message_download_complete);

          if (category.id == 1) {
            if (!hasBible) {
              String bibleKey = pubDownloaded.getKey();
              EverarySettings().lookupBible.value = bibleKey;
              AppSharedPreferences().setLookUpBible(bibleKey);
            }

            WebViewSettingsService().addBibleToBibleSet(this);
          }
          // Recharger les éléments si on télécharge le guide de recherche ou une autre publciation qui contient des commentaires
          if (pubDownloaded.hasCommentary) {
            WebViewSettingsService().updateHasBibles();
          }
          return true; // <-- SUCCÈS
        } else {
          // Téléchargement annulé ou échoué (valueOrCancellation() retourne null)
          await NotificationService().cancelNotification(hashCode);
          isDownloadingNotifier.value = false;
          canCancelDownload = false;
          return false; // <-- ÉCHEC/ANNULATION
        }
      }
    }
    return false;
  }

  Future<void> cancelDownload() async {
    if (canCancelDownload && isDownloadingNotifier.value) {
      // Annuler le token Dio (ce qui stoppe le flux réseau immédiatement)
      _cancelToken?.cancel();

      // Annuler l'opération Async (ce qui déclenche le callback onCancel)
      _downloadOperation?.cancel();
      _updateOperation?.cancel();

      _cancelToken = null;
      _downloadOperation = null;
      _updateOperation = null;

      isDownloadingNotifier.value = false;
      progressNotifier.value = hasUpdateNotifier.value ? 1 : 0;

      // Message dynamique selon le contexte
      showBottomMessage(
        hasUpdateNotifier.value
            ? i18n().message_update_cancel
            : i18n().message_download_cancel,
      );
    }
  }

  /// [skipConnectionCheck] : voir [download].
  Future<bool> update(
    BuildContext context, {
    bool refreshUi = true,
    bool skipConnectionCheck = false,
  }) async {
    if (skipConnectionCheck ||
        await hasInternetConnection(context: context, type: 'download')) {
      if (!isDownloadingNotifier.value) {
        isDownloadingNotifier.value = true;
        progressNotifier.value = 0;

        canCancelDownload = true;
        final cancelToken = CancelToken();
        _cancelToken = cancelToken;

        _updateOperation = CancelableOperation.fromFuture(
          JwApi.downloadOrUpdateJwpub(
            publication: this,
            cancelToken: cancelToken,
            update: true,
            refreshUi: refreshUi,
          ),
          onCancel: () {
            isDownloadingNotifier.value = false;
            progressNotifier.value = 0;
            canCancelDownload = false;
            // Annuler la notification
            NotificationService().cancelNotification(hashCode);
          },
        );

        Publication? pubDownloaded = await _updateOperation!
            .valueOrCancellation();

        if (pubDownloaded != null) {
          if (category.id == 1) {
            GlobalKeyService.bibleKey.currentState?.goToTheBooksTab();
          }

          // Notification de fin avec bouton "Ouvrir"
          isDownloadingNotifier.value = false;
          hasUpdateNotifier.value = false;
          progressNotifier.value = 1.0;
          canCancelDownload = false;
          notifyDownload(i18n().message_download_complete);

          if (category.id == 1) {
            if (AppSharedPreferences().getLookUpBible() ==
                pubDownloaded.getKey()) {
              String bibleKey = pubDownloaded.getKey();
              EverarySettings().lookupBible.value = pubDownloaded.getKey();
              AppSharedPreferences().setLookUpBible(bibleKey);
            }
          }
          return true; // <-- SUCCÈS
        } else {
          // Téléchargement annulé ou échoué
          await NotificationService().cancelNotification(hashCode);
          isDownloadingNotifier.value = false;
          canCancelDownload = false;
          return false; // <-- ÉCHEC/ANNULATION
        }
      }
    }
    return false;
  }

  Future<void> remove() async {
    progressNotifier.value = -1;
    if (documentsManager?.online != true) {
      await documentsManager?.database.close();
    }
    await datedTextManager?.database.close();
    documentsManager = null;
    datedTextManager = null;

    await removePublication(this);

    // Une publication téléchargée ne porte pas la taille du catalogue (0 octet) : on la relit dans le catalogue
    // pour que le nuage de téléchargement affiche la vraie taille une fois la publication supprimée.
    if (size == 0 || expandedSize == 0) {
      try {
        final Publication? catalogPub = await CatalogDatabase().searchPubInCatalog(
          keySymbol,
          issueTagNumber,
          mepsLanguage.languageId,
        );
        if (catalogPub != null) {
          if (size == 0) size = catalogPub.size;
          if (expandedSize == 0) expandedSize = catalogPub.expandedSize;
        }
      } catch (e) {
        AppLogger.logger.w('Taille du catalogue indisponible pour $keySymbol : $e');
      }
    }

    hash = null;
    path = null;
    databasePath = null;
    path = null;
    timeStamp = null;
    imageSqr = networkImageSqr;
    imageLsr = networkImageLsr;
    imagePnr = networkImagePnr;
    isDownloadingNotifier.value = false;
    isDownloadedNotifier.value = false;
    hasUpdateNotifier.value = false;
    canCancelDownload = false;
    progressNotifier.value = 0;

    showBottomMessage(i18n().message_delete_item(title));

    if (category.id == 1) {
      // Récupérer la liste des Bibles
      final List<Publication> bibles = PublicationRepository().getAllBibles();

      // Variable pour stocker la clé finale de la Bible
      String? bibleKeyToUse;

      if (bibles.isEmpty) {
        // Cas 1 : Aucune Bible trouvée
        bibleKeyToUse = '';
      } else {
        // Cas 3 : Plusieurs Bibles trouvées - Rechercher celle qui correspond à la langue actuelle
        // Correction de l'erreur : Utilisation de '==' pour la comparaison au lieu de '=' pour l'affectation.
        final Publication? matchingBible = bibles.firstWhereOrNull(
          (element) => element.mepsLanguage.symbol == mepsLanguage.symbol,
        );

        if (matchingBible != null) {
          // Sous-cas 3a : Bible correspondante trouvée
          bibleKeyToUse = matchingBible.getKey();
        } else {
          // Sous-cas 3b : Aucune Bible correspondante trouvée, utiliser la première par défaut
          final Publication defaultBible = bibles.first;
          bibleKeyToUse = defaultBible.getKey();
        }
      }

      // Application unique des mises à jour pour éviter la duplication de code
      EverarySettings().lookupBible.value = bibleKeyToUse;
      AppSharedPreferences().setLookUpBible(bibleKeyToUse);

      WebViewSettingsService().removeBibleFromBibleSet(this);
    }

    if (keySymbol == 'S-34') {
      refreshPublicTalks();
    }

    // on cherche si la publication est dans le catalogue
    String? keySymbolString = await CatalogDatabase().getKeySymbolFromCatalogue(
      symbol,
      issueTagNumber,
      mepsLanguage.languageId,
    );
    if (keySymbolString == null) {
      // on enlève du repository
      PublicationRepository().removePublication(this);
    }
  }

  Future<void> showMenu(
    BuildContext context, {
    bool showDownloadDialog = true,
  }) async {
    if (isDownloadedNotifier.value && !isDownloadingNotifier.value) {
      if (hasUpdateNotifier.value) {
        showBottomMessageWithAction(
          i18n().message_updated_publication,
          SnackBarAction(
            label: i18n().action_update.toUpperCase(),
            textColor: Theme.of(context).primaryColor,
            onPressed: () {
              update(context);
            },
          ),
        );
      }
      // Un gestionnaire créé pour la lecture en ligne ne doit pas servir à la version téléchargée
      if (documentsManager?.online == true) documentsManager = null;

      if (EverarySettings().autoOpenSingleDocument && isSingleDocument) {
        // On réutilise le manager existant (base déjà ouverte) au lieu d'en recréer un à chaque fois
        documentsManager ??= DocumentsManager(publication: this);
        await documentsManager!.initializeDatabaseAndData();
        try {
          List<Map<String, dynamic>> result = await documentsManager!.database
              .rawQuery('''
            SELECT Document.MepsDocumentId FROM Document
            INNER JOIN PublicationViewItemDocument ON Document.DocumentId = PublicationViewItemDocument.DocumentId
            LIMIT 1
          ''');

          showPageDocument(this, result.first['MepsDocumentId']);
        } catch (e) {
          print('Erreur lors de la lecture du premier document: $e');
          showPage(PublicationMenuPage(publication: this));
        }
      } else {
        await showPage(PublicationMenuPage(publication: this));
      }
    } else {
      // Pas téléchargée et pas en cours de téléchargement : lecture directe en ligne (WOL),
      // sans question. Le téléchargement se fait avec le nuage.
      if (!isDownloadingNotifier.value) {
        // Publication d'un seul document (ex. S-478) : directement le document, pas son menu
        if (EverarySettings().autoOpenSingleDocument && await tryShowOnlineSingleDocument(this)) return;
        // La vérification (mode hors ligne / données cellulaires) est faite par showOnlinePublicationMenu
        await showOnlinePublicationMenu(this);
        return;
      }

      // Téléchargement en cours : on garde le comportement habituel (dialog de téléchargement)
      if (await hasInternetConnection(context: context, type: 'download')) {
        if (showDownloadDialog) {
          await showDownloadPublicationDialog(context, this);
        } else {
          await download(context, skipConnectionCheck: true);
        }
      }
    }
  }

  bool isBible() {
    return category.id == 1;
  }

  bool isStudyBible() {
    return category.id == 1 && keySymbol.contains('sty');
  }

  bool hasUpdate() {
    if (lastModified == null || timeStamp == null) {
      return false;
    }

    DateTime lastModDate = DateTime.parse(lastModified!);
    DateTime pubDate = DateTime.parse(timeStamp!);

    return lastModDate.isAfter(pubDate);
  }

  /// Récupère en ligne (pub-media : m4v, mp4, 3gp, mp3) les audios et les vidéos avec leurs marqueurs.
  /// Un seul appel réseau, partagé entre tous les appelants ; réessayé plus tard en cas d'échec / hors ligne.
  Future<void> fetchMedias() {
    if (_mediasFetched) return Future.value();

    final last = _lastMediasAttempt;
    if (_fetchMediasFuture == null && last != null && DateTime.now().difference(last) < const Duration(seconds: 30)) {
      return Future.value();
    }
    return _fetchMediasFuture ??= _doFetchMedias();
  }

  Future<void> _doFetchMedias() async {
    try {
      if (!await hasInternetConnection()) return;

      final medias = await JwApi.fetchPubMedias(
        keySymbol: keySymbol,
        issueTagNumber: issueTagNumber,
        langSymbol: mepsLanguage.symbol,
        // Bible (catégorie 1) : pub-media refuse m4v/mp4/3gp → mp3 uniquement.
        fileFormats: category.id == 1 ? 'mp3' : null,
      );
      if (medias == null) return;

      pubVideos = medias.videos;
      if (audiosNotifier.value.isEmpty) {
        audiosNotifier.value = medias.audios;
      }
      _mediasFetched = true;
    } catch (e, stack) {
      AppLogger.logger.w('Erreur fetchMedias', error: e, stackTrace: stack);
    } finally {
      _lastMediasAttempt = DateTime.now();
      _fetchMediasFuture = null;
    }
  }

  String getTitle() {
    if (issueTitle.isNotEmpty) {
      return issueTitle;
    } else {
      return title;
    }
  }

  String getCoverTitle() {
    if (coverTitle.isNotEmpty) {
      return coverTitle;
    } else {
      return title;
    }
  }

  String getShortTitle() {
    if (issueTitle.isNotEmpty) {
      return issueTitle;
    } else {
      return shortTitle;
    }
  }

  String getSymbolAndIssue() {
    return issueTagNumber != 0 ? '$keySymbol • $issueTagNumber' : keySymbol;
  }

  String getKey() {
    return '${keySymbol}_${mepsLanguage.symbol}';
  }

  // ─── Présentation image (SVG) / texte ──────────────────────────────────────

  /// Choix de l'utilisateur pour cette publication ('image' | 'text'), mémorisé par symbole.
  /// null = jamais changé : on suit le preferredPresentation du document.
  String? get userPresentation =>
      AppSharedPreferences().getPublicationPresentation(keySymbol);

  /// true si le document doit s'afficher en image (SVG).
  /// [documentPresentation] = preferredPresentation du document en base :
  ///   null → SVG par défaut, 'text' / 'texte' → texte par défaut.
  /// Le choix de l'utilisateur (par symbole de publication) est prioritaire.
  bool showsImageFor({
    required String? documentPresentation,
    required bool hasSvgs,
  }) {
    if (!hasSvgs) return false;

    final user = userPresentation;
    if (user != null) return user == 'image';

    return documentPresentation == null;
  }

  Future<void> setUserPresentation(String presentation) {
    return AppSharedPreferences().setPublicationPresentation(
      keySymbol,
      presentation,
    );
  }

  String getRelativeDateText() {
    try {
      DateTime firstPublished = DateTime.parse(
        generallyAvailableDate ?? catalogedOn,
      );

      return "${mepsLanguage.vernacularName} · ${timeAgo(firstPublished)}";
    } catch (e) {
      return "";
    }
  }

  String getFullPath(String? path) {
    if (this.path != null && path != null) {
      return p.join(this.path!, path);
    }
    return '';
  }

  /// Vidéos de la publication. Pour une Bible, [bookNumber] limite aux vidéos du livre.
  Future<List<Video>> getPubVideos({int? bookNumber}) async {
    // Langue des signes = publication avec des vidéos à marqueurs (même détection que le reste de l'app)
    bool isSignLanguage = false;
    try {
      isSignLanguage = (await SignLanguageRepository.getDocumentVideos(this))
          .isNotEmpty;
    } catch (_) {}

    Database? db;

    try {
      db = await getDatabase();

      if (db == null) return [];

      final List<Map<String, dynamic>> result = bookNumber == null
          ? await db.rawQuery('''
              SELECT * FROM Multimedia
              WHERE MimeType = 'video/mp4'
            ''')
          : await db.rawQuery(
              '''
              SELECT DISTINCT m.*
              FROM Multimedia m
              INNER JOIN DocumentMultimedia dm
                  ON dm.MultimediaId = m.MultimediaId
              INNER JOIN Document d
                  ON d.DocumentId = dm.DocumentId
              WHERE m.MimeType = 'video/mp4'
                AND d.Type = 2
                AND d.ChapterNumber = ?
            ''',
              [bookNumber],
            );

      // Même normalisation que pour les vidéos en langue des signes : jamais de DocumentId / FilePath du jwpub
      // (la vidéo est retrouvée par sa clé : symbole, numéro, piste, langue), et le titre vient du Label / Caption.
      // Sans langue dans la ligne (ex. sjjm), Video.fromJson prendrait la langue de la bibliothèque :
      // on met alors celle de la publication, sinon les résolutions sont demandées dans la mauvaise langue.
      final Set<String> seen = {};
      final List<Video> videos = [];
      for (final row in result) {
        final json = Map<String, dynamic>.from(row);

        // Langue des signes uniquement : les médias sjjm (cantiques) ne sont pas des vidéos supplémentaires.
        // Dans les autres langues, ils restent dans la liste.
        if (isSignLanguage &&
            (json['KeySymbol'] ?? '').toString().toLowerCase() == 'sjjm') {
          continue;
        }

        if (json['MepsLanguage'] == null &&
            json['LanguageSymbol'] == null &&
            json['MepsLanguageIndex'] == null) {
          json['MepsLanguage'] = mepsLanguage.symbol;
        }

        // Une même vidéo peut être liée à plusieurs documents : une seule fois dans la liste
        final key = [
          json['KeySymbol'] ?? '',
          json['IssueTagNumber'] ?? 0,
          json['Track'] ?? 0,
          json['MepsLanguageIndex'] ?? json['MepsLanguage'] ?? 0,
          json['BookNumber'] ?? 0,
          if ((json['KeySymbol'] ?? '').toString().isEmpty)
            json['MultimediaId'],
        ].join('|');
        if (!seen.add(key)) continue;

        videos.add(SignLanguageRepository.buildVideo(json));
      }

      return videos;
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la lecture des vidéos', error: e);
    } finally {
      if (db != null) {
        try {
          await closeDatabase(db);
        } catch (_) {}
      }
    }

    return [];
  }

  Future<Database?> getDatabase() async {
    if (documentsManager != null) {
      try {
        final db = documentsManager!.database;
        if (db.isOpen) {
          return db;
        }
      } catch (_) {
        // Le champ 'late Database database' n'est pas encore initialisé :
        // on continue vers le fallback openReadOnlyDatabase(path) ci-dessous.
      }
    }

    final path = databasePath;
    if (path != null && path.isNotEmpty) {
      return await openReadOnlyDatabase(path, singleInstance: false);
    }

    return null;
  }

  Future<void> closeDatabase(Database db) async {
    if (documentsManager == null) await db.close();
  }

  String getUniqueKey() {
    return '${keySymbol}_${issueTagNumber}_${mepsLanguage.languageId}';
  }
}