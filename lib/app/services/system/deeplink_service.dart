import 'package:everary/features/jwhub/jwhub_publication.dart';
import 'package:everary/features/study/collection_share.dart';
import 'package:everary/data/everary/everary_links.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:app_links/app_links.dart';
import 'package:everary/features/predication/pages/preaching_timer_page.dart';
import 'package:everary/app/shell/page_transition_override.dart';
import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:path/path.dart' as path;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/uri/uri_handler.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/jwpub/jwpub_import.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/predication/pages/bible_study_page.dart';
import 'package:everary/features/predication/pages/visits_page.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/media_import_service.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/confirm_dialog.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Fichier prêt à être lu (copié dans le cache si l'URI d'origine était un content://)
class _ResolvedFile {
  final File file;
  final String name;
  final bool isTemp;
  _ResolvedFile(this.file, this.name, this.isTemp);
}

class DeeplinkService {
  static final DeeplinkService _instance = DeeplinkService._internal();
  factory DeeplinkService() => _instance;
  DeeplinkService._internal();

  // ⚠️ Doit être EXACTEMENT le même nom que CHANNEL dans MainActivity.kt
  static const MethodChannel platform = MethodChannel('com.application.app/content_resolver');

  // Windows/Linux : fichiers ouverts via « Ouvrir avec » dans une instance déjà en cours
  static const MethodChannel _fileHandlerChannel = MethodChannel('nodemse.app.everary/file_handler');

  static const List<String> _supportedExtensions = ['everarycollection', 'everary', 'jwpub', 'jwlibrary', 'jwlplaylist', 'pdf', 'mp3', 'mp4', 'm4v', '3gp'];
  // Gère aussi "fichier.jwpub.bin", "fichier.jwpub (1)", etc.
  static final RegExp _extRegExp = RegExp(r'\.(everarycollection|everary|jwpub|jwlibrary|jwlplaylist|pdf|mp3|mp4|m4v|3gp)(?![a-z0-9])', caseSensitive: false);
  static final RegExp _urlRegExp = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  // ───────────────────────── File d'attente unique ─────────────────────────
  // Tout ce qui arrive (lien, fichier, partage, notification) passe par ici :
  //  • s'il arrive avant que l'UI soit prête (démarrage à froid) il attend tout seul
  //    (plus besoin que la HomePage appelle processPendingContent, même si elle peut toujours le faire) ;
  //  • les doublons (app_links émet parfois le lien initial 2 fois) sont ignorés ;
  //  • les traitements sont exécutés l'un après l'autre (pas de 2 dialogues d'import en même temps).
  final List<Future<void> Function()> _pendingTasks = [];
  bool _waitingForUi = false;
  Future<void> _processing = Future.value();
  final Map<String, DateTime> _recent = {};

  bool get _isUiReady =>
      GlobalKeyService.mainPageKey.currentState != null &&
      GlobalKeyService.mainPageKey.currentContext != null;

  /// Même clé reçue dans la fenêtre [window] = doublon. Les liens ordinaires gardent 5 s (app_links peut
  /// émettre le lien initial deux fois) ; un clic de widget n'attend que ~1,2 s : sinon un 2e appui sur le même
  /// widget (retour à l'accueil puis nouvel appui) était ignoré pendant 5 s et « ne faisait rien ».
  bool _isDuplicate(String key, {Duration window = const Duration(seconds: 5)}) {
    final now = DateTime.now();
    _recent.removeWhere((_, t) => now.difference(t) > const Duration(seconds: 5));
    final last = _recent[key];
    if (last != null && now.difference(last) < window) return true;
    _recent[key] = now;
    return false;
  }

  void _enqueue(String key, Future<void> Function() task, {Duration dedupeWindow = const Duration(seconds: 5)}) {
    if (_isDuplicate(key, window: dedupeWindow)) {
      debugPrint('Deeplink: doublon ignoré ($key)');
      return;
    }
    _pendingTasks.add(task);
    _flushPending();
  }

  void _flushPending() {
    if (_pendingTasks.isEmpty) return;

    if (_isUiReady) {
      final tasks = List<Future<void> Function()>.from(_pendingTasks);
      _pendingTasks.clear();
      for (final task in tasks) {
        _processing = _processing.then((_) => task()).catchError((Object e, StackTrace s) {
          AppLogger.logger.e('Erreur traitement deeplink', error: e, stackTrace: s);
        });
      }
      return;
    }

    if (_waitingForUi) return;
    _waitingForUi = true;
    _waitForUi();
  }

  Future<void> _waitForUi() async {
    final deadline = DateTime.now().add(const Duration(seconds: 90));
    while (!_isUiReady && DateTime.now().isBefore(deadline)) {
      await Future.delayed(const Duration(milliseconds: 200));
    }
    _waitingForUi = false;
    _flushPending();
  }

  /// Conservé pour compatibilité (appelé par la HomePage) : force simplement un passage.
  void processPendingContent() => _flushPending();

  // ───────────────────────── Initialisation ─────────────────────────

  Future<void> initialize() async {
    // 1. Canal natif Android : le handler est posé AVANT de demander les partages en attente
    if (Platform.isAndroid) {
      platform.setMethodCallHandler(_handleNativeCall);
      try {
        AppDimensions.multiWindow = await platform.invokeMethod<bool>('isInMultiWindowMode') ?? false;
      } catch (_) {}
    }

    // 1b. Windows/Linux : fichiers ouverts via « Ouvrir avec » dans une instance déjà en cours
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      _fileHandlerChannel.setMethodCallHandler(_handleFileOpen);
    }

    // 2. app_links : liens jw.org + fichiers ouverts (ACTION_VIEW)
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        debugPrint('App Links: URI initiale: $initialUri');
        _onIncomingUri(initialUri);
      }
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération de l\'URI initiale: $e');
    }

    _linkSubscription = _appLinks.uriLinkStream.listen(
      (Uri uri) {
        debugPrint('App Links: URI reçue: $uri');
        _onIncomingUri(uri);
      },
      onError: (err) => AppLogger.logger.e('Erreur du flux AppLinks: $err'),
    );

    // 3. Partages (ACTION_SEND : liens/fichiers envoyés vers l'app) reçus pendant le démarrage à froid
    if (Platform.isAndroid) {
      try {
        final raw = await platform.invokeMethod<List<dynamic>>('getInitialShare');
        for (final item in raw ?? const <dynamic>[]) {
          _onNativeShare(Map<dynamic, dynamic>.from(item as Map));
        }
      } catch (e) {
        AppLogger.logger.e('Erreur getInitialShare: $e');
      }
    }
  }

  /// Desktop (Windows / Linux) : « Ouvrir avec » transmet le chemin du fichier dans les arguments de main().
  /// À appeler depuis main() : DeeplinkService().handleLaunchArguments(args);
  void handleLaunchArguments(List<String> args) {
    for (final arg in args) {
      if (arg.startsWith('-')) continue;
      // « Nouvelle fenêtre » : le lien de l'élément à ouvrir
      final Uri? link = Uri.tryParse(arg);
      if (link != null && link.scheme == 'https' && _isJwOrgHost(link.host)) {
        _onIncomingUri(link);
        continue;
      }
      try {
        if (File(arg).existsSync()) {
          final uri = Uri.file(arg);
          _enqueue('file:$uri', () => handleIncomingUri(uri));
        }
      } catch (_) {}
    }
  }

  void _onIncomingUri(Uri uri) {
    // Page ouverte depuis l'extérieur (widget, lien) : pas d'animation de page (démarrage plus fluide)
    PageTransitionOverride.suppressFor(const Duration(seconds: 20));
    final bool isWidgetClick = uri.scheme == 'everary' && uri.host == 'widget';
    _enqueue(
      'uri:$uri',
      () => handleIncomingUri(uri),
      dedupeWindow: isWidgetClick ? const Duration(milliseconds: 1200) : const Duration(seconds: 5),
    );
  }

  void _onNativeShare(Map<dynamic, dynamic> args) {
    final type = args['type']?.toString();
    if (type == 'file') {
      final uriString = args['uri']?.toString();
      if (uriString != null && uriString.isNotEmpty) {
        _enqueue('file:$uriString', () => handleIncomingUri(Uri.parse(uriString)));
      }
    } else {
      final text = args['url']?.toString();
      if (text != null && text.isNotEmpty) {
        _enqueue('text:$text', () => _handleSharedText(text));
      }
    }
  }

  /// Windows/Linux/macOS : fichier ouvert par une autre instance (single instance).
  Future<dynamic> _handleFileOpen(MethodCall call) async {
    if (call.method == 'openFile' && call.arguments is String) {
      final filePath = call.arguments as String;
      if (filePath.isNotEmpty) {
        try {
          if (File(filePath).existsSync()) {
            final uri = Uri.file(filePath);
            _enqueue('file:$uri', () => handleIncomingUri(uri));
          }
        } catch (e) {
          AppLogger.logger.e('Erreur _handleFileOpen: $e');
        }
      }
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onMultiWindowChanged') {
      AppDimensions.multiWindow = call.arguments == true;
      return;
    }
    switch (call.method) {
      case 'onSharedUrl':
      case 'onSharedFile':
        final args = call.arguments;
        if (args is Map) {
          _onNativeShare({
            'type': call.method == 'onSharedFile' ? 'file' : 'url',
            ...args,
          });
        }
        break;

      case 'onMenuAction':
        final Map<dynamic, dynamic> arguments = call.arguments;
        final String action = arguments['action'];
        final String text = arguments['text'];

        // Enlever le clavier mobile
        FocusManager.instance.primaryFocus?.unfocus();

        switch (action) {
          case 'everary':
            if (text.isNotEmpty) {
              processJwOrgUrl(text, openInCurrentContext: true);
            }
            break;
          case 'search':
            showPage(SearchPage(query: text));
            break;
          case 'translate':
            final context = GlobalKeyService.mainPageKey.currentState?.getCurrentState().context;
            if (context == null) return;
            showTranslateDialog(context, text);
            break;
        }
        break;
    }
  }

  void handleMenuAction(String action, String text) {
    // Enlever le clavier mobile
    FocusManager.instance.primaryFocus?.unfocus();

    switch (action) {
      case 'everary':
        if (text.isNotEmpty) {
          processJwOrgUrl(text, openInCurrentContext: true);
        }
        break;
      case 'search':
        showPage(SearchPage(query: text));
        break;
      case 'translate':
        final context = GlobalKeyService.mainPageKey.currentState?.getCurrentState().context;
        if (context == null) return;
        showTranslateDialog(context, text);
        break;
    }
  }

  void dispose() {
    _linkSubscription?.cancel();
  }

  // ───────────────────────── Routage d'une URI entrante ─────────────────────────

  Future<void> handleIncomingUri(Uri uri) async {
    try {
      if (uri.scheme.length == 1) {
        // Chemin Windows brut (C:\\...) reçu comme URI
        await _handleFileUri(Uri.file(uri.toString()));
      } else if (uri.scheme == 'file' || uri.scheme == 'content') {
        // ⚠️ On ne décode JAMAIS une URI content:// (Uri.decodeFull casse les ids de documents
        // du type "primary%3ADownload%2Ffichier" et les noms avec % ? #) : on la passe telle quelle.
        await _handleFileUri(uri);
      } else if (uri.scheme == 'everary' && uri.host == 'widget') {
        // Clic sur un widget de l'écran d'accueil : everary://widget/<action>
        await _handleWidgetAction(uri.pathSegments.isEmpty ? '' : uri.pathSegments.first, params: uri.queryParameters);
      } else if (_isJwOrgHost(uri.host)) {
        await processJwOrgUrl(uri.toString());
      } else {
        debugPrint('Deeplink: URI ignorée: $uri');
      }
    } catch (e, s) {
      AppLogger.logger.e('Erreur handleIncomingUri: $uri', error: e, stackTrace: s);
    }
  }

  /// Démarrage à froid : le catalogue des publications s'ouvre APRÈS l'interface. Sans lui,
  /// impossible de retrouver le texte du jour ou la réunion : on attend (max 60 s).
  Future<bool> _waitForCatalog() async {
    final deadline = DateTime.now().add(const Duration(seconds: 60));
    while (!CatalogDatabase().isReady && DateTime.now().isBefore(deadline)) {
      await Future.delayed(const Duration(milliseconds: 250));
    }
    return CatalogDatabase().isReady;
  }

  /// Actions des widgets de l'écran d'accueil (voir WidgetUtils.openAction côté Android).
  /// [params] : paramètres de l'URI (ex. everary://widget/meeting?type=midweek&ts=...).
  Future<void> _handleWidgetAction(String action, {Map<String, String> params = const {}}) async {
    // UI pas prête (démarrage à froid depuis un widget) : mise en file, traité automatiquement
    if (!_isUiReady) {
      _enqueue('widget:$action:${params.hashCode}', () => _handleWidgetAction(action, params: params));
      return;
    }

    final main = GlobalKeyService.mainPageKey.currentState;
    if (main == null) return;

    switch (action) {
      case 'daily-text':
        // Catalogue requis pour trouver la publication du jour
        await _waitForCatalog();
        await processJwOrgUrl(JwOrgUri.dailyText(
          wtlocale: EverarySettings().dailyTextLanguage.value.symbol,
          date: 'today',
        ).toString());
        break;
      case 'meeting':
        await _openMeetingFromWidget(
          type: params['type'] ?? '',
          date: DateTime.fromMillisecondsSinceEpoch(int.tryParse(params['ts'] ?? '') ?? DateTime.now().millisecondsSinceEpoch),
        );
        break;
      case 'meetings':
      case 'memorial':
        await _waitForCatalog();
        await processJwOrgUrl(JwOrgUri.meetings(
          wtlocale: EverarySettings().workshipLanguage.value.symbol,
          date: convertDateTimeToIntDate(DateTime.now()).toString(),
        ).toString());
        break;
      case 'reading':
        await EveraryLinks.open(EveraryLinks.reading);
        break;
      case 'timer':
        showPage(const PreachingTimerPage());
        break;
      case 'ministry':
        // L'onglet prédication peut être masqué dans les réglages : on retombe sur l'accueil
        main.changeNavBarIndex(EverarySettings().showPreachingTab.value ? 4 : 0, goToFirstPage: true);
        break;
      case 'visits':
      case 'studies':
        main.changeNavBarIndex(EverarySettings().showPreachingTab.value ? 4 : 0, goToFirstPage: true);
        if (EverarySettings().showPreachingTab.value) {
          await Future.delayed(const Duration(milliseconds: 300));
          showPage(action == 'visits' ? const VisitsPage() : const BibleStudyPage());
        }
        break;
      case 'bible':
        main.changeNavBarIndex(1, goToFirstPage: true);
        break;
      case 'media':
        main.changeNavBarIndex(2, goToFirstPage: true);
        break;
      case 'workship':
        main.changeNavBarIndex(3, goToFirstPage: true);
        break;
      case 'search':
        showPage(const SearchPage(query: ''));
        break;
      default: // 'home', 'yeartext'… : simplement l'accueil
        main.changeNavBarIndex(0, goToFirstPage: true);
    }
  }

  /// Ouvre directement le DOCUMENT de la réunion (cahier de la semaine ou article d'étude
  /// de La Tour de Garde), pas seulement la page Réunions.
  Future<void> _openMeetingFromWidget({required String type, required DateTime date}) async {
    final main = GlobalKeyService.mainPageKey.currentState;
    if (main == null) return;

    if (!await _waitForCatalog()) return;

    final pubs = await CatalogDatabase().getPublicationsForTheDay(EverarySettings().workshipLanguage.value, date: date);
    await refreshMeetingsPubs(pubs: pubs, date: date);

    // Va sur l'onglet Culte et sélectionne le jour de la réunion
    GlobalKeyService.workShipKey.currentState?.refreshSelectedDay(date);
    main.changeNavBarIndex(3, goToFirstPage: true);

    final isMidweek = type == 'midweek';
    final data = AppDataService();

    // Les données de la réunion arrivent après le chargement du cahier / de la revue
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    Map<String, dynamic>? meeting;
    Publication? pub;
    while (DateTime.now().isBefore(deadline)) {
      meeting = isMidweek ? data.midweekMeeting.value : data.weekendMeeting.value;
      pub = isMidweek ? data.midweekMeetingPub.value : data.weekendMeetingPub.value;
      if (meeting != null && pub != null) break;
      // Publication non téléchargée : on ne peut pas lire le document, la page Réunions suffit
      if (pub != null && !pub.isDownloadedNotifier.value) return;
      await Future.delayed(const Duration(milliseconds: 250));
    }

    final docId = meeting?['MepsDocumentId'];
    if (meeting == null || pub == null || docId is! int) return;
    await showPageDocument(pub, docId);
  }

  bool _isJwOrgHost(String host) {
    final h = host.toLowerCase();
    return h == 'jw.org' || h.endsWith('.jw.org');
  }

  /// Texte partagé vers l'app : on en extrait le 1er lien jw.org
  Future<void> _handleSharedText(String text) async {
    String? jwUrl;
    for (final m in _urlRegExp.allMatches(text)) {
      final candidate = _trimUrl(m.group(0)!);
      final host = Uri.tryParse(candidate)?.host ?? '';
      if (_isJwOrgHost(host)) {
        jwUrl = candidate;
        break;
      }
    }

    if (jwUrl == null) {
      debugPrint('Deeplink: aucun lien jw.org dans le texte partagé');
      return;
    }

    if (Uri.tryParse(jwUrl)?.host.toLowerCase() == 'docs.jw.org') {
      await openJwDocsLink(jwUrl);
      return;
    }
    await processJwOrgUrl(jwUrl, openInCurrentContext: true);
  }

  /// Retire la ponctuation collée au lien dans un message ("…voici le lien: https://…/finder?x=1).")
  String _trimUrl(String url) => url.replaceAll(RegExp(r'[.,;:!?)\]}>\u0027"]+$'), '');

  // ───────────────────────── Fichiers ─────────────────────────

  Future<_ResolvedFile?> _resolveFile(Uri uri) async {
    // file:// accessible directement
    if (uri.scheme == 'file') {
      try {
        final local = File(uri.toFilePath());
        if (await local.exists()) {
          return _ResolvedFile(local, path.basename(local.path), false);
        }
      } catch (e) {
        debugPrint('Deeplink: file:// illisible directement ($e), copie via ContentResolver');
      }
    }

    // content:// (ou file:// refusé) : copie native dans le cache
    if (!Platform.isAndroid) return null;
    try {
      final res = await platform.invokeMapMethod<String, String>(
        'getFilePathFromContentUri',
        {'uri': uri.toString()},
      );
      final p = res?['path'];
      if (p == null) return null;
      return _ResolvedFile(File(p), res?['name'] ?? path.basename(p), true);
    } catch (e, s) {
      AppLogger.logger.e('Copie du fichier impossible: $uri', error: e, stackTrace: s);
      return null;
    }
  }

  Future<void> _handleFileUri(Uri uri) async {
    final resolved = await _resolveFile(uri);
    if (resolved == null) {
      // TODO i18n
      showBottomMessage('Impossible de lire le fichier.');
      return;
    }

    final file = resolved.file;
    bool handedOff = false; // le service d'import supprime lui-même le fichier temporaire
    try {
      final fileType = await _detectFileType(file, resolved.name);
      debugPrint('Fichier prêt: ${file.path} (nom: ${resolved.name}, type: $fileType)');

      switch (fileType) {
        case 'everarycollection':
          await importCollectionFile(file);
          break;
        case 'jwlibrary':
        case 'everary': // sauvegarde Everary : même format que .jwlibrary
          await processJwLibraryFile(file);
          break;
        case 'jwlplaylist':
          await processJwPlaylistFile(file);
          break;
        case 'jwpub':
          await processJwPubFile(file);
          break;
        case 'pdf':
          // Copié dans le dossier des PDF : le fichier temporaire peut être supprimé ensuite
          await importPdfFile(file, originalName: resolved.name);
          break;
        case 'mp3':
        case 'mp4':
        case 'm4v':
        case '3gp':
          // Le nom d'ORIGINE (resolved.name) sert à lire symbole / langue / piste, pas le nom du fichier en cache
          handedOff = true;
          await MediaImportService().importFiles([
            ImportSource(file: file, displayName: resolved.name, isTemp: resolved.isTemp),
          ]);
          break;
        default:
          // 'apk' ou 'unknown' : fichier reçu via un filtre "bin/zip" mais qui n'est pas pour nous
          final context = GlobalKeyService.mainPageKey.currentContext;
          if (context != null) {
            showInvalidExtensionDialog(
              context,
              filePath: resolved.name.isNotEmpty ? resolved.name : uri.toString(),
              expectedExtensions: _supportedExtensions,
            );
          }
      }
    } finally {
      if (resolved.isTemp && !handedOff) await _cleanupTemp(file);
    }
  }

  Future<void> _cleanupTemp(File file) async {
    try {
      final dir = file.parent;
      if (path.basename(dir.parent.path) == 'shared_imports') {
        await dir.delete(recursive: true);
      } else if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  /// 1) extension du NOM d'origine (pas de l'URI : content://…/item/1234 n'en a pas)
  /// 2) sinon inspection du ZIP (fichiers reçus en .bin / .zip)
  Future<String> _detectFileType(File file, String name) async {
    final byName = _extRegExp.firstMatch(name.toLowerCase());
    if (byName != null) return byName.group(1)!;
    return _sniffZip(file);
  }

  Future<String> _sniffZip(File file) async {
    try {
      if (!await file.exists()) return 'unknown';

      // Signature ZIP "PK" : évite de décoder en mémoire un fichier qui n'est pas une archive
      final raf = await file.open();
      final head = await raf.read(4);
      await raf.close();
      if (head.length < 4 || head[0] != 0x50 || head[1] != 0x4B) return 'unknown';

      final archive = ZipDecoder().decodeBytes(await file.readAsBytes());
      final names = archive.files.map((f) => f.name).toSet();

      // Les APK sont aussi des ZIP : on les écarte explicitement
      if (names.contains('AndroidManifest.xml') || names.contains('classes.dex')) return 'apk';

      Map<String, dynamic>? manifest;
      final manifestFile = archive.findFile('manifest.json');
      if (manifestFile != null) {
        try {
          manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>)) as Map<String, dynamic>;
        } catch (_) {}
      }

      // Le manifest garde le nom d'origine du fichier (ex: UserDataBackup_….jwlibrary)
      final originalName = (manifest?['name'] ?? '').toString().toLowerCase();
      final byManifestName = _extRegExp.firstMatch(originalName);
      if (byManifestName != null) {
        debugPrint('Deeplink: nom d\'origine détecté dans le manifest: $originalName');
        return byManifestName.group(1)!;
      }

      // Un .jwpub = manifest.json + "contents", sans userData.db (sans ambiguïté avec jwlibrary/jwlplaylist)
      if (names.contains('contents') && !names.contains('userData.db')) return 'jwpub';
    } catch (e) {
      debugPrint('Deeplink: le fichier n\'est pas une archive lisible: $e');
    }
    return 'unknown';
  }

  // ───────────────────────── Liens jw.org ─────────────────────────

  Future<void> processJwOrgUrl(String url, {bool openInCurrentContext = false}) async {
    // UI pas prête (démarrage à froid, notification…) : mise en file, traité automatiquement
    if (!_isUiReady) {
      _enqueue('jw:$openInCurrentContext:$url',
          () => processJwOrgUrl(url, openInCurrentContext: openInCurrentContext));
      return;
    }

    try {
      // Démarrage à froid (widget, lien) : le catalogue s'ouvre APRÈS l'interface. Sans lui, la publication
      // est introuvable et ne s'ouvre pas : on l'attend (max 60 s).
      if (!CatalogDatabase().isReady) await _waitForCatalog();

      final uri = JwOrgUri.parse(url);
      final state = GlobalKeyService.mainPageKey.currentState!;
      final context = openInCurrentContext ? state.getCurrentState().context : state.context;
      await handleUri(uri, currentContext: context, openInCurrentContext: openInCurrentContext);
    } on FormatException catch (e) {
      // Lien jw.org que l'app ne sait pas interpréter : on l'ouvre dans le navigateur
      debugPrint('Lien jw.org non géré, ouverture externe: $e');
      try {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } catch (_) {}
    } catch (e, s) {
      AppLogger.logger.e('Erreur URL JW.org: $url', error: e, stackTrace: s);
    }
  }

  // ───────────────────────── Traitement des fichiers ─────────────────────────

  Future<void> processJwLibraryFile(File file) async {
    try {
      if (await file.exists()) {
        await _importJwLibraryFile(file);
      }
    } catch (e) {
      AppLogger.logger.e('Erreur de fichier avec .jwlibrary: $e');
    }
  }

  Future<void> processJwPlaylistFile(File file) async {
    try {
      if (await file.exists()) {
        await _importJwPlaylistFile(file);
      }
    } catch (e) {
      AppLogger.logger.e('Erreur de fichier avec .jwlplaylist: $e');
    }
  }

  Future<void> processJwPubFile(File file, {String keySymbol = '', int issueTagNumber = 0, int mepsLanguageId = 0}) async {
    try {
      if (await file.exists()) {
        await _importJwPubFile(file, keySymbol: keySymbol, issueTagNumber: issueTagNumber, mepsLanguageId: mepsLanguageId);
        // On ne supprime que si c'est un fichier temporaire (Android cache)
        if (file.path.contains('cache') || file.path.contains('app_cache')) {
          if (await file.exists()) await file.delete();
        }
      }
    } catch (e) {
      AppLogger.logger.e('Erreur de fichier avec .jwpub: $e');
    }
  }

  // Méthodes d'importation existantes
  Future<void> _importJwLibraryFile(File file) async {
    BuildContext context = GlobalKeyService.mainPageKey.currentState!.getCurrentState().context;

    // Teste que c'est bien une archive ZIP valide
    bool isValidZip = false;
    try {
      final bytes = file.readAsBytesSync();
      ZipDecoder().decodeBytes(bytes);
      isValidZip = true;
    } catch (_) {
      isValidZip = false;
    }

    if (!isValidZip) {
      await showAppDialog(
        context: context,
        titleText: i18n().message_restore_failed,
        contentText: i18n().message_restore_failed_explanation,
        buttons: [
          AppDialogButton(
            label: i18n().action_ok,
            closeDialog: true,
          ),
        ],
        buttonAxisAlignment: MainAxisAlignment.end,
      );
      return;
    }

    // Récupération des infos de sauvegarde
    final info = await getBackupInfo(file);
    if (info == null) {
      await showAppDialog(
        context: context,
        titleText: i18n().message_restore_failed,
        contentText: i18n().message_restore_failed_explanation,
        buttons: [
          AppDialogButton(
            label: i18n().action_ok,
            closeDialog: true,
          ),
        ],
        buttonAxisAlignment: MainAxisAlignment.end,
      );
      return;
    }

    // Confirmation avant restauration
    final shouldRestore = await showAppDialog<bool>(
      context: context,
      useHorizontalPadding: true,
      titleText: i18n().action_restore_a_backup,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.s10),
          Text(
            i18n().message_restore_a_backup_explanation,
          ),
          const SizedBox(height: AppSpacing.s15),
          Text(
            info.deviceName,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(timeAgo(info.lastModified)),
        ],
      ),
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
          result: false,
        ),
        AppDialogButton(
          label: i18n().action_restore_uppercase,
          closeDialog: true,
          result: true,
        ),
      ],
      buttonAxisAlignment: MainAxisAlignment.end,
    );

    if (shouldRestore == true) {
      BuildContext? dialogContext;

      showAppDialog(
        context: context,
        adaptHeightToContent: true,
        titleText: i18n().message_restore_in_progress,
        content: Builder(
          builder: (ctx) {
            dialogContext = ctx;
            return getLoadingWidget(size: kDialogContentHeight, Theme.of(context).primaryColor);
          },
        ),
      );

      await UserdataDatabase().importBackup(file);

      await showAppDialog(
        context: context,
        adaptHeightToContent: true,
        titleText: i18n().message_restore_successful,
        content: Center(
          child: Icon(
            JwIcons.check,
            color: Theme.of(context).primaryColor,
            size: kDialogContentHeight,
          ),
        ),
        buttons: [
          AppDialogButton(
            label: i18n().action_ok,
            closeDialog: true,
          ),
        ],
        buttonAxisAlignment: MainAxisAlignment.end,
      );

      closeJwImport(dialogContext);
      GlobalKeyService.personalKey.currentState?.reloadData();
    }
  }

  Future<void> _importJwPlaylistFile(File file) async {
    final navState = GlobalKeyService.mainPageKey.currentState;
    if (navState == null) return;
    
    final context = GlobalKeyService.mainPageKey.currentContext!;
    String fileName = path.basename(file.path);

    BuildContext? dialogContext = await showJwImport(context, fileName);
    Playlist? playlist = await UserdataDatabase().importPlaylistFromFile(file);
    closeJwImport(dialogContext);

    if (playlist == null) {
      showImportFileError(context, '.jwplaylist');
    } else {
      GlobalKeyService.personalKey.currentState?.openPlaylist(playlist);
      showBottomMessage(i18n().message_import_playlist_successful);
    }
  }

  Future<void> _importJwPubFile(File file, {String keySymbol = '', int issueTagNumber = 0, int mepsLanguageId = 0}) async {
    final navState = GlobalKeyService.mainPageKey.currentState;
    if (navState == null) return;

    final context = GlobalKeyService.mainPageKey.currentContext!;
    String fileName = path.basename(file.path);

    BuildContext? dialogContext = await showJwImport(context, fileName);
    Publication? jwpub = await jwpubUnzip(
      file.readAsBytesSync(),
      onUnofficialSignature: (result) => showJwpubUnofficialSignatureDialog(context, result: result),
    );
    closeJwImport(dialogContext);

    if (jwpub == null) {
      showImportFileError(context, '.jwpub');
    }
    else {
      if (keySymbol.isNotEmpty && keySymbol != jwpub.keySymbol) {
        showJwPubNotGoodFile(keySymbol);
      } 
      else {
        CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);
        showPage(PublicationMenuPage(publication: jwpub));
      }
    }
  }
}

/// Fonction globale pour importer des fichiers via drag & drop / sélection manuelle (XFile)
Future<void> importFiles(BuildContext context, List<XFile> files) async {
  // 1. Les médias (.mp3 / .mp4) vont tous dans UN seul dialog d'import
  final mediaSources = <ImportSource>[];
  final others = <XFile>[];

  for (XFile f in files) {
    if (FileSystemEntity.isDirectorySync(f.path)) continue;

    final ext = path.extension(f.path).toLowerCase();
    if (isMediaExtension(ext)) {
      mediaSources.add(ImportSource(file: File(f.path), displayName: path.basename(f.path)));
    } else {
      others.add(f);
    }
  }

  if (mediaSources.isNotEmpty) {
    await MediaImportService().importFiles(mediaSources, context: context);
  }

  // 2. Le reste : comportement existant
  for (XFile f in others) {
    final ext = path.extension(f.path).toLowerCase();
    File file = File(f.path);
    Uri uri = Uri.file(file.path);
    if(Platform.isAndroid) {
      await DeeplinkService().handleIncomingUri(uri);
    }
    else {
      if (ext == '.jwpub') {
        BuildContext? dialogContext = await showJwImport(context, path.basename(file.path));
        Publication? jwpub = await jwpubUnzip(
          file.readAsBytesSync(),
          onUnofficialSignature: (result) => showJwpubUnofficialSignatureDialog(context, result: result),
        );
        closeJwImport(dialogContext);

        if (jwpub != null) {
          if (jwpub.keySymbol == 'S-34') refreshPublicTalks();
          if (f == others.last) {
            CatalogDatabase().updateCatalogCategories(EverarySettings().libraryLanguage.value);
            showPage(PublicationMenuPage(publication: jwpub));
          }
        }
      }
      else if (ext == '.everarycollection') {
        await importCollectionFile(file);
      }
      else if (ext == '.jwlibrary' || ext == '.everary') {
        await DeeplinkService().processJwLibraryFile(file);
      }
      else if (ext == '.jwlplaylist') {
        await DeeplinkService().processJwPlaylistFile(file);
      }
      else if (ext == '.pdf') {
        await importPdfFile(file);
      }
    }
  }
}