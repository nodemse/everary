import 'dart:async';
import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:everary/data/models/media/marker.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/api/web_proxy.dart';
import 'package:everary/core/api/http_adapter_web.dart' if (dart.library.ffi) 'package:everary/core/api/http_adapter_io.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/gzip_helper.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/jwpub/jwpub_import.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/media_language.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/document/models/multimedia.dart';

// ─────────────────────────────────────────────
//  Modèle de requête Pub-Media
// ─────────────────────────────────────────────

class PubMediaQuery {
  final String langSymbol;
  final String fileFormat;
  final String? keySymbol;
  final int? issueTagNumber;
  final int? documentId;
  final int? track;
  final int? bookNumber;

  const PubMediaQuery({
    required this.langSymbol,
    required this.fileFormat,
    this.keySymbol,
    this.issueTagNumber,
    this.documentId,
    this.track,
    this.bookNumber,
  });

  Map<String, String> toQueryParameters() {
    final jwlversion = isDesktop() ? 'windows:${JwApi.jwlVersion.toString()}' : 'android:${JwApi.jwlVersion.toString()}';
    final isMp3 = fileFormat.toLowerCase().split(',').contains('mp3');
    return {
      'langwritten': langSymbol,
      'jwlversion': jwlversion,
      'fileformat': fileFormat,
      if (keySymbol != null && keySymbol!.isNotEmpty)
        'pub': isMp3 ? keySymbol!.contains('nwt') ? 'nwt' : keySymbol! : keySymbol!,
      if (issueTagNumber != null && issueTagNumber != 0)
        'issue': issueTagNumber.toString(),
      if (documentId != null && documentId != 0)
        'docid': documentId.toString(),
      if (track != null && track != 0)
        'track': track.toString(),
      if (bookNumber != null)
        'booknum': bookNumber.toString(),
    };
  }
}

// ─────────────────────────────────────────────
//  JwApi
// ─────────────────────────────────────────────

/// Réponse pub-media : audios (MP3) et vidéos (MP4/M4V/3GP, marqueurs inclus).
class PubMedias {
  final List<Audio> audios;
  final List<PubVideoMedia> videos;
  const PubMedias({required this.audios, required this.videos});
}

class JwApi {
  static const int jwlVersion = 2;

  /// Formats demandés à pub-media (la virgule est encodée en %2C par Uri) : m4v%2Cmp4%2C3gp%2Cmp3
  static const String pubMediaFileFormats = 'm4v,mp4,3gp,mp3';

  // --- Hosts ---
  static const String extensionWebsite = 'org';
  static const String jwCdn = 'jw-cdn';
  static const String jwOrgHost   = 'jw.$extensionWebsite';
  static const String apiHost   = 'app.$jwCdn.$extensionWebsite';
  static const String mediaHost = 'b.$jwCdn.$extensionWebsite';
  static const String wolName = 'wol';
  static const String hubName = 'hub';
  static const String wolHost   = '$wolName.$jwOrgHost';
  static const String hubHost   = '$hubName.$jwOrgHost';
  static const String _catVer    = 'v5';

  // --- Path ---
  static const String catalogsPublicationsPath = '/catalogs/publications/';
  static const String catalogsMediaPath   = '/catalogs/media/';
  static const String _pubMediaPath = '/apis/pub-media/GETPUBMEDIALINKS';

  static const String _hubApiPath = '/meetings/api';

  // --- Endpoints Catalogue ---
  static String get _manifestUrl => catalogsPublications('manifest.json');
  static String _catalogInfoUrl(String v) => catalogsPublications('catalog.info.json.gz', v: v);
  static String _catalogDbUrl(String v)   => catalogsPublications('catalog.db.zip', v: v);
  static String _deltaInfoUrl(String v)   => catalogsPublications('signed-delta.info.json.gz', v: v);
  static String _deltaUrl(String v, String f) => catalogsPublications(f, v: v);

  // --- Endpoints Médias ---
  static String get _tokenUrl        => ApiService.buildHttps(mediaHost, '/tokens/jworg.jwt');
  static String get _appConfigUrl    => ApiService.buildHttps(apiHost, '/config/app-config.json');
  static String get _allLanguagesUrl => ApiService.buildHttps(apiHost, '${catalogsMediaPath}languages.json.gz');
  static String _langCatalogUrl(String lang) => ApiService.buildHttps(apiHost, '$catalogsMediaPath$lang.json.gz');

  // --- Medias URLs ---
  static String getMediaUrl(String? lang, String naturalKey) => ApiService.buildHttps(mediaHost, '/apis/mediator/v1/media-items/${lang ?? EverarySettings().libraryLanguage.value.symbol}/$naturalKey');
  static String getMediaLanguageAvailability(String naturalKey) => ApiService.buildHttps(mediaHost, '/apis/mediator/v1/media-item-availability/$naturalKey');
  /// Le programme « Regarder maintenant », la même adresse que JW Library.
  static String watchNow(String languageSymbol) =>
      'https://b.jw-cdn.org/apis/mediator/v1/watch-now/$languageSymbol/?clientType=jwlibrary';

  static String getMediasInCategories(String? lang, String? categoryKey) => ApiService.buildHttps(mediaHost, '/apis/mediator/v1/categories/$lang/$categoryKey');

  // --- État ---
  static String? _currentVersion;
  static String? _currentJwToken;

  // ── Helpers ──────────────────────────────────

  static String catalogsPublications(String path, {String? v, bool useVersion = true}) {
    // If v is provided, append it as a sub-path; otherwise, just use the base path.
    final versionPath = (v != null) ? '$v/' : '';
    final catVersion = (v != null || useVersion) ? '$_catVer/' : '';
    
    return ApiService.buildHttps(
      apiHost, 
      '$catalogsPublicationsPath$catVersion$versionPath$path'
    );
  }

  static Uri _pubMediaUri(PubMediaQuery query) => Uri.https(apiHost, _pubMediaPath, query.toQueryParameters());

  static String _langSymbolFromId(int? id, String fallback) => MepsLanguages.fromId(id)?.symbol ?? fallback;

  /// Exécute un appel GET et gère les erreurs de manière uniforme.
  static Future<Response?> _get(
    String url, {
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) async {
    try {
      final response = await dio.get<dynamic>(
        url,
        options: Options(headers: headers ?? ApiService.getHeaders(), responseType: responseType),
      );
      if (response.statusCode == 200) return response;
      AppLogger.logger.w('HTTP ${response.statusCode} pour $url');
    }
    on DioException catch (e) {
      // Mode hors ligne : refus attendu, pas une erreur (aucun log)
      if (e.error is OfflineModeException) return null;
      if (e.response?.statusCode == 404) {
        debugPrint('Media not found for $url');
        return null; // Return null gracefully
      }
      else if (e.response?.statusCode == 400) {
        debugPrint('Access denied for $url');
        return null; // Return null gracefully
      }
      rethrow; // Rethrow other errors (like timeout or 500)
    }
    catch (e, stack) {
      AppLogger.logger.e('Erreur GET $url', error: e, stackTrace: stack);
    }
    return null;
  }

  static Future<Response?> _getUri(
    Uri uri, {
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
  }) => _get(uri.toString(), headers: headers, responseType: responseType);


  // ═════════════════════════════════════════════
  //  RÉSEAU CENTRALISÉ (toutes les requêtes Dio + téléchargements)
  // ═════════════════════════════════════════════

  /// Instance Dio unique de l'application. À utiliser uniquement via JwApi.
  static final Dio dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 30),
      headers: ApiService.getHeaders(),
      // Garde les connexions TLS ouvertes : évite un handshake par requête.
      persistentConnection: true,
    ),
  )
    ..httpClientAdapter = createHttpAdapter()
    // HTTP/2 interdit les en-têtes propres à la connexion (Connection, Keep-Alive, Host…) → le serveur répond 400.
    ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      // Mode hors ligne : aucune requête ne part sans accord ponctuel de l'utilisateur
      try {
        ensureNetworkAllowed(image: options.extra['offlineImage'] == true);
      } on OfflineModeException catch (e) {
        return handler.reject(
          DioException(requestOptions: options, type: DioExceptionType.connectionError, error: e),
          true,
        );
      }
      options.headers.removeWhere((k, _) => const {'connection', 'host', 'transfer-encoding', 'upgrade', 'proxy-connection'}.contains(k.toLowerCase()));
      // Un navigateur fixe ces en-têtes lui-même et refuse qu'on les donne.
      if (kIsWeb) options.headers.removeWhere((k, _) => k.toLowerCase() == 'user-agent' || k.toLowerCase().startsWith('sec-'));
      if (kIsWeb) _throughProxy(options);
      handler.next(options);
    }));

  static void _throughProxy(RequestOptions options) {
    final url = proxiedUrl(options.uri);
    if (url == null) return;
    options
      ..baseUrl = ''
      ..queryParameters = {}
      ..path = url;
  }

  /// Client dédié aux gros téléchargements desktop : HTTP/1.1 avec plusieurs connexions TCP,
  /// pour que les segments en parallèle ne partagent pas une seule connexion HTTP/2.
  static final Dio _downloadDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 2),
      headers: ApiService.getHeaders(),
    ),
  )..httpClientAdapter = kIsWeb
        ? createHttpAdapter()
        : IOHttpClientAdapter(
            createHttpClient: () => HttpClient()
              ..maxConnectionsPerHost = 16
              ..autoUncompress = false,
          );

  /// GET générique (utilisé par le catalogue, les langues, etc.). Ne lève pas d'exception :
  /// renvoie une réponse 500 en cas d'erreur réseau.
  static Future<Response> httpGet(
    String url, {
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.bytes,
    bool followRedirects = true,
    bool isImage = false,
  }) =>
      httpGetUri(
        Uri.parse(url),
        headers: headers,
        responseType: responseType,
        followRedirects: followRedirects,
        isImage: isImage,
      );

  static Future<Response> httpGetUri(
    Uri uri, {
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
    bool followRedirects = true,
    bool isImage = false,
  }) async {
    try {
      return await dio.getUri(
        uri,
        options: Options(
          // Une image n'a jamais de dialog en mode hors ligne (voir ensureNetworkAllowed)
          extra: {'offlineImage': isImage},
          headers: headers ?? ApiService.getHeaders(),
          validateStatus: (s) => s != null && s < 500,
          responseType: responseType,
          followRedirects: followRedirects,
        ),
      );
    } catch (e) {
      // Mode hors ligne : refus attendu, on ne pollue pas les logs
      if (!(e is DioException && e.error is OfflineModeException)) {
        AppLogger.logger.e('Erreur HTTP GET : $e');
      }
      return Response(data: '', requestOptions: RequestOptions(path: uri.toString()), statusCode: 500);
    }
  }

  /// HEAD (suit les redirections) : sert à lire ETag / Last-Modified d'une page sans la
  /// télécharger (vérification « a-t-elle changé ? » au démarrage). Renvoie null en cas d'erreur.
  static Future<Response?> httpHead(String url) async {
    try {
      return await dio.headUri(
        Uri.parse(url),
        options: Options(
          headers: ApiService.getHeaders(),
          validateStatus: (s) => s != null && s < 500,
        ),
      );
    } catch (e) {
      AppLogger.logger.e('Erreur HTTP HEAD : $e');
      return null;
    }
  }

  /// GET sans suivre les redirections (utile pour lire l'en-tête Location, ex. WOL).
  static Future<Response> httpGetNoRedirect(String url) => dio.get(
        url,
        options: Options(
          followRedirects: false,
          maxRedirects: 0,
          validateStatus: (_) => true,
        ),
      );

  static final Set<String> _activeTaskIds = {};

  /// Initialise le downloader natif. À appeler une fois au démarrage (main / init de l'app).
  static Future<void> initDownloader() async {
    await FileDownloader().configure(globalConfig: [
      // Jusqu'à 6 téléchargements en parallèle, 3 par hôte.
      (Config.holdingQueue, (6, 6, 3)),
    ]);
  }

  /// Télécharge [url] directement vers [savePath] (jamais en mémoire).
  ///
  /// Android / iOS / macOS : `background_downloader` (WorkManager / URLSession).
  /// Windows / Linux : téléchargement segmenté en parallèle via Dio (voir [_desktopDownload]).
  ///
  /// Le fichier est d'abord écrit en `.part` puis renommé : [savePath] n'existe
  /// que si le téléchargement est complet. Lève une [DioException] de type cancel
  /// si [cancelToken] est annulé (comportement identique à l'ancien code).
  static Future<File> downloadToFile(
    String url,
    String savePath, {
    CancelToken? cancelToken,
    void Function(double progress)? onProgress,
    Map<String, String>? headers,
  }) async {
    // Mode hors ligne : pas de téléchargement (couvre aussi background_downloader et le client desktop)
    try {
      ensureNetworkAllowed();
    } on OfflineModeException catch (e) {
      throw DioException(
        requestOptions: RequestOptions(path: url),
        type: DioExceptionType.connectionError,
        error: e,
      );
    }

    final partPath = '$savePath.part';
    final partFile = File(partPath);
    await Directory(path.dirname(savePath)).create(recursive: true);
    if (await partFile.exists()) await partFile.delete();

    double last = 0;
    void report(double p) {
      if (onProgress == null) return;
      if (p - last >= 0.02 || p >= 1.0) {
        last = p;
        onProgress(p);
      }
    }

    // Un navigateur télécharge en une fois ; le fichier va dans le système de fichiers en mémoire.
    if (kIsWeb) {
      final response = await dio.get<List<int>>(
        url,
        cancelToken: cancelToken,
        options: Options(responseType: ResponseType.bytes, headers: headers, receiveTimeout: const Duration(minutes: 10)),
        onReceiveProgress: (received, total) {
          if (total > 0) report(received / total);
        },
      );
      return File(savePath).writeAsBytes(response.data!);
    }

    try {
      if (Platform.isWindows || Platform.isLinux) {
        // Desktop : téléchargement segmenté en parallèle (plusieurs connexions) directement sur disque.
        await _desktopDownload(url, partPath, cancelToken: cancelToken, onProgress: report, headers: headers);
      } else {
        await _nativeDownload(url, partPath, cancelToken: cancelToken, onProgress: report, headers: headers);
      }
      if (await File(savePath).exists()) await File(savePath).delete();
      return await partFile.rename(savePath);
    } catch (_) {
      if (await partFile.exists()) {
        try { await partFile.delete(); } catch (_) {}
      }
      rethrow;
    }
  }

  /// Téléchargement rapide desktop : découpe le fichier en jusqu'à 8 segments (Range) téléchargés
  /// en parallèle dans des fichiers temporaires, puis assemblés. Repli sur un flux unique si le
  /// serveur ne supporte pas Range ou si le fichier est petit.
  static Future<void> _desktopDownload(
    String url,
    String partPath, {
    CancelToken? cancelToken,
    required void Function(double) onProgress,
    Map<String, String>? headers,
  }) async {
    final h = headers ?? ApiService.getHeaders();
    final inner = CancelToken();
    cancelToken?.whenCancel.then((_) => inner.cancel());

    int? total;
    try {
      final probe = await _downloadDio.get<List<int>>(
        url,
        cancelToken: inner,
        options: Options(
          headers: {...h, 'Range': 'bytes=0-0'},
          responseType: ResponseType.bytes,
          validateStatus: (s) => s != null && s < 400,
        ),
      );
      if (probe.statusCode == 206) {
        total = int.tryParse(probe.headers.value('content-range')?.split('/').last ?? '');
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
    }

    const minSegment = 1024 * 1024;
    if (total == null || total < 2 * minSegment) {
      await _downloadDio.download(
        url,
        partPath,
        cancelToken: inner,
        options: Options(headers: h),
        onReceiveProgress: (r, t) {
          if (t > 0) onProgress(r / t);
        },
      );
      return;
    }

    final fileSize = total;
    var segCount = (fileSize / minSegment).ceil();
    if (segCount > 8) segCount = 8;
    final segSize = (fileSize / segCount).ceil();
    final received = List<int>.filled(segCount, 0);
    final segFiles = List.generate(segCount, (i) => File('$partPath.seg$i'));

    Future<void> fetch(int i) async {
      final start = i * segSize;
      final end = (start + segSize - 1) < fileSize - 1 ? start + segSize - 1 : fileSize - 1;
      final expected = end - start + 1;

      for (var attempt = 0;; attempt++) {
        received[i] = 0;
        try {
          final r = await _downloadDio.get<ResponseBody>(
            url,
            cancelToken: inner,
            options: Options(headers: {...h, 'Range': 'bytes=$start-$end'}, responseType: ResponseType.stream),
          );
          if (r.statusCode != 206) throw Exception('Range non supporté (${r.statusCode})');

          final sink = segFiles[i].openWrite();
          try {
            await for (final chunk in r.data!.stream) {
              if (inner.isCancelled) {
                throw DioException.requestCancelled(requestOptions: RequestOptions(path: url), reason: 'Téléchargement annulé');
              }
              sink.add(chunk);
              received[i] += chunk.length;
              onProgress(received.fold<int>(0, (a, b) => a + b) / fileSize);
            }
          } finally {
            await sink.close();
          }

          if (received[i] != expected) throw Exception('Segment $i incomplet (${received[i]}/$expected)');
          return;
        } catch (e) {
          if ((e is DioException && CancelToken.isCancel(e)) || attempt >= 2) rethrow;
        }
      }
    }

    Object? firstError;
    StackTrace? firstStack;
    await Future.wait(List.generate(
      segCount,
      (i) => fetch(i).catchError((Object e, StackTrace st) {
        firstError ??= e;
        firstStack ??= st;
        inner.cancel();
      }),
    ));

    Future<void> cleanup() async {
      for (final f in segFiles) {
        try { if (await f.exists()) await f.delete(); } catch (_) {}
      }
    }

    if (firstError != null) {
      await cleanup();
      Error.throwWithStackTrace(firstError!, firstStack!);
    }

    try {
      final out = File(partPath).openWrite();
      try {
        for (final f in segFiles) {
          await out.addStream(f.openRead());
        }
      } finally {
        await out.close();
      }
    } finally {
      await cleanup();
    }
  }

  static Future<void> _nativeDownload(
    String url,
    String filePath, {
    CancelToken? cancelToken,
    required void Function(double) onProgress,
    Map<String, String>? headers,
  }) async {
    final task = DownloadTask(
      url: url,
      filename: path.basename(filePath),
      directory: path.dirname(filePath),
      baseDirectory: BaseDirectory.root, // chemin absolu
      headers: headers ?? {'User-Agent': ApiService.getHeaders()['User-Agent']!},
      updates: Updates.statusAndProgress,
      retries: 3,
      allowPause: true,
    );

    _activeTaskIds.add(task.taskId);
    cancelToken?.whenCancel.then((_) => FileDownloader().cancelTaskWithId(task.taskId));

    try {
      final result = await FileDownloader().download(
        task,
        onProgress: (p) {
          if (p >= 0) onProgress(p);
        },
      );

      switch (result.status) {
        case TaskStatus.complete:
          return;
        case TaskStatus.canceled:
          throw DioException.requestCancelled(requestOptions: RequestOptions(path: url), reason: 'Téléchargement annulé');
        case TaskStatus.notFound:
          throw Exception('Fichier introuvable (404) : $url');
        default:
          throw Exception('Téléchargement échoué (${result.status}) : ${result.exception?.description ?? ''}');
      }
    } finally {
      _activeTaskIds.remove(task.taskId);
    }
  }

  /// Récupère les octets d'un fichier via le downloader (ex. JWPUB) avec suppression du fichier temporaire.
  static Future<Uint8List> downloadBytes(
    String url, {
    CancelToken? cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    final tmp = path.join(PathService().dataDirectory.path, 'tmp_${url.hashCode}_${DateTime.now().microsecondsSinceEpoch}');
    final file = await downloadToFile(url, tmp, cancelToken: cancelToken, onProgress: onProgress);
    try {
      return await file.readAsBytes();
    } finally {
      try { await file.delete(); } catch (_) {}
    }
  }

  /// Télécharge un fichier vers un dossier (ex. PDF) et renvoie son chemin.
  static Future<String> downloadFileToDirectory(String url, String directory, {String? fileName, CancelToken? cancelToken}) async {
    final target = path.join(directory, fileName ?? url.split('/').last.split('?').first);
    await downloadToFile(url, target, cancelToken: cancelToken);
    return target;
  }

  // ── Authentification ─────────────────────────

  static Future<String> get version async {
    _currentVersion ??= await _fetchVersion();
    return _currentVersion ?? '';
  }

  static Future<String> get token async {
    _currentJwToken ??= await _fetchToken();
    return _currentJwToken ?? '';
  }

  static Future<Map<String, String>> get authorizationHeader async =>
      {'Authorization': 'Bearer ${await token}'};

  static Future<String?> _fetchVersion() async {
    final r = await _get(_manifestUrl);
    final v = (r?.data as Map<String, dynamic>?)?['current'] as String?;
    AppLogger.logger.d('JW API Version : $v');
    return v;
  }

  static Future<String?> _fetchToken() async {
    final r = await _get(_tokenUrl, responseType: ResponseType.plain);
    return (r?.data as String?)?.trim();
  }

  // ── Catalogue ────────────────────────────────

  static Future<int> fetchCatalogInfo() async {
    final v = await version;
    if (v.isEmpty) return 0;
    final r = await httpGet(_catalogInfoUrl(v));
    if (r.statusCode != 200) return 0;
    final json = await GZipHelper.decompressJson(r.data);
    return (json['revision'] as int?) ?? 0;
  }

  static Future<bool> isCatalogUpdateAvailable() async {
    try {
      final filePath = getCatalogDatabasePath();
      final local = AppSharedPreferences().getLastCatalogRevision();
      final remote = await fetchCatalogInfo();
      bool isCatalogUpdateAvailable = local != remote || !await isDatabaseExist(filePath);
      return isCatalogUpdateAvailable;
    }
    catch (_) {
      return false;
    }
  }

  static Future<void> updateCatalog() async {
    final v = await version;
    final filePath = getCatalogDatabasePath();

    if (!await isDatabaseExist(filePath)) {
      await _downloadFullCatalog(v, filePath);
      return;
    }

    if (!await _applyDeltaUpdates(v)) {
      AppLogger.logger.w('Deltas échoués → téléchargement complet');
      await _downloadFullCatalog(v, filePath);
    }
  }

  static Future<void> _downloadFullCatalog(String v, String catalogFilePath) async {
    final Uint8List zipBytes;
    try {
      zipBytes = await downloadBytes(_catalogDbUrl(v));
    } catch (e, stack) {
      AppLogger.logger.e('Erreur téléchargement catalogue', error: e, stackTrace: stack);
      return;
    }

    // On ferme la connexion actuelle avant de remplacer le fichier
    await CatalogDatabase().closeCatalog();

    // Décompression du ZIP
    final archive = ZipDecoder().decodeBytes(zipBytes);
    final dbEntry = archive.files.firstWhere((f) => f.isFile && f.name.endsWith('.db'));

    // --- ÉCRITURE DE LA BASE DE DONNÉES ---
    await databaseFactory.writeDatabaseBytes(catalogFilePath,  dbEntry.content);

    // Réinitialisation avec le nouveau fichier/chemin
    await CatalogDatabase().init(catalogFilePath);
    
    final rev = await fetchCatalogInfo();
    AppSharedPreferences().setNewCatalogRevision(rev);
    AppLogger.logger.i('Catalogue complet mis à jour (Rév: $rev)');
  }

  static Future<bool> _applyDeltaUpdates(String v) async {
    try {
      final r = await httpGet(_deltaInfoUrl(v));
      if (r.statusCode != 200) return false;

      final json = await GZipHelper.decompressJson(r.data);
      final localRev = AppSharedPreferences().getLastCatalogRevision();

      final pending = json.entries
          .where((e) => int.tryParse(e.key) != null && int.parse(e.key) > localRev)
          .toList()
        ..sort((a, b) => int.parse(a.key).compareTo(int.parse(b.key)));

      if (pending.isEmpty) {
        AppLogger.logger.i('Catalogue déjà à jour (Rév: $localRev)');
        return true;
      }

      AppLogger.logger.i('${pending.length} delta(s) à appliquer...');

      for (final entry in pending) {
        final rev          = int.parse(entry.key);
        final nameFragment = entry.value['nameFragment'] as String;
        final signature    = entry.value['signature'] as String;

        if (!await _downloadAndApplyDelta(v, nameFragment, signature)) {
          AppLogger.logger.e('Échec delta $rev ($nameFragment)');
          return false;
        }

        AppSharedPreferences().setNewCatalogRevision(rev);
        AppLogger.logger.i('Delta $rev appliqué ✓');
      }
      return true;
    } catch (e, stack) {
      AppLogger.logger.e('Erreur _applyDeltaUpdates', error: e, stackTrace: stack);
      return false;
    }
  }

  static Future<bool> _downloadAndApplyDelta(String v, String nameFragment, String expectedSig) async {
    try {
      final bytes = await downloadBytes(_deltaUrl(v, nameFragment));
      if (sha256.convert(bytes).toString() != expectedSig) {
        AppLogger.logger.e('Signature invalide : $nameFragment');
        return false;
      }

      final sql = _extractSqlFromZip(bytes);
      if (sql == null || sql.isEmpty) return false;

      await CatalogDatabase().updateSqlRevisions(sql);
      return true;
    } 
    catch (e, stack) {
      AppLogger.logger.e('Erreur delta $nameFragment', error: e, stackTrace: stack);
      return false;
    }
  }

  static String? _extractSqlFromZip(List<int> bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final file = archive.files.firstWhere((f) => f.isFile && f.name.endsWith('.jwl'));
      return utf8.decode(file.content as List<int>);
    } 
    catch (e) {
      AppLogger.logger.e('Erreur extraction ZIP : $e');
      return null;
    }
  }

  // ── Bibliothèque par langue ───────────────────

  static Future<bool> isLibraryUpdateAvailable(String langSymbol) async {
    try {
      final r = await httpGet(_langCatalogUrl(langSymbol));
      final serverETag = r.headers.value('etag');
      final serverDate = r.headers.value('last-modified');
      final rows = await MediatorDatabase().database.query(
        MediatorDatabase.tableLanguage,
        where: 'Symbol = ?',
        whereArgs: [langSymbol],
      );
      if (rows.isEmpty) return true;
      final lang = MediaLanguage.fromMap(rows.first);
      return lang.eTag != serverETag || lang.lastModified != serverDate;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> updateLibrary(String langSymbol) async {
    try {
      final r = await httpGet(_langCatalogUrl(langSymbol));
      if (r.statusCode != 200) return false;
      await MediatorDatabase().convertMediaJsonToSql(
        r.data,
        r.headers.value('etag') ?? '',
        r.headers.value('last-modified') ?? '',
      );
      return true;
    } catch (e) {
      AppLogger.logger.e('Erreur updateLibrary ($langSymbol)', error: e);
      return false;
    }
  }

  // ── Pub-Media (fichiers audio/vidéo/jwpub) ────

  /// Toutes les listes de fichiers de la langue, par format (« MP3 », « MP4 », « M4V », « 3GP »…).
  static Future<Map<String, dynamic>?> _fetchPubMediaFormats(PubMediaQuery query) async {
    final r = await _getUri(_pubMediaUri(query), responseType: ResponseType.json);
    final data = r?.data as Map<String, dynamic>?;
    final files = data?['files']?[query.langSymbol];
    return files is Map ? Map<String, dynamic>.from(files) : null;
  }

  /// Récupère les fichiers d'une publication pour un format donné.
  static Future<List<dynamic>?> _fetchPubMediaFiles(
    PubMediaQuery query,
    String format,
  ) async {
    final files = await _fetchPubMediaFormats(query);
    return files?[format] as List?;
  }

  /// Audios + vidéos (avec leurs marqueurs, lus en ligne) d'une publication.
  /// [bookNumber] / [track] / [documentId] ciblent un seul média.
  static Future<PubMedias?> fetchPubMedias({
    required String keySymbol,
    required int issueTagNumber,
    required String langSymbol,
    int? bookNumber,
    int? track,
    int? documentId,
    String? fileFormats,
  }) async {
    final query = PubMediaQuery(
      langSymbol: langSymbol,
      // Les Bibles n'acceptent que « mp3 » (sinon « Access denied »).
      fileFormat: fileFormats ?? pubMediaFileFormats,
      keySymbol: keySymbol,
      issueTagNumber: issueTagNumber,
      documentId: documentId,
      track: track,
      bookNumber: (bookNumber ?? 0) > 0 ? bookNumber : null,
    );

    final files = await _fetchPubMediaFormats(query);
    if (files == null) return null;

    final audios = ((files['MP3'] as List?) ?? const []).whereType<Map>().map((raw) {
      final item = Map<String, dynamic>.from(raw);
      final file = (item['file'] as Map<String, dynamic>?) ?? {};
      return Audio.fromJson(
        json: {
          'KeySymbol':        item['pub'] ?? '',
          'DocumentId':       item['docid'] ?? '',
          'Track':            item['track'] ?? 0,
          'BookNumber':       item['booknum'] ?? 0,
          'Title':            item['title'] ?? '',
          'FileSize':         item['filesize'] ?? 0,
          'FileUrl':          file['url'] ?? '',
          'ModifiedDateTime': file['modifiedDatetime'] ?? '',
          'Markers':          item['markers']?['markers'] ?? [],
          'Version':          1,
          'MimeType':         item['mimetype'] ?? '',
          'BitRate':          item['bitRate'] ?? 0,
          'Duration':         item['duration'] ?? 0,
          'Checksum':         file['checksum'] ?? '',
          'Source':           0,
        },
        languageSymbol: langSymbol,
      );
    }).toList();

    return PubMedias(
      audios: audios,
      videos: PubVideoMedia.parseAll(files, langSymbol, issueTagNumber),
    );
  }

  /// Marqueurs en ligne d'une vidéo (extrait, chapitre…) : liste vide si la vidéo n'en a pas.
  static Future<List<VideoMarker>> fetchVideoMarkers({
    required String keySymbol,
    String? langSymbol,
    int? langId,
    int? issueTagNumber,
    int? track,
    int? bookNumber,
  }) async {
    final lang = (langSymbol != null && langSymbol.isNotEmpty) ? langSymbol : _langSymbolFromId(langId, '');
    if (lang.isEmpty) return const [];

    try {
      final medias = await fetchPubMedias(
        keySymbol: keySymbol,
        issueTagNumber: issueTagNumber ?? 0,
        langSymbol: lang,
        bookNumber: bookNumber,
        track: track,
      );
      if (medias == null) return const [];

      for (final v in medias.videos) {
        if (v.markers.isEmpty) continue;
        if ((track ?? 0) != 0 && v.track != track) continue;
        if ((bookNumber ?? 0) != 0 && v.bookNumber != bookNumber) continue;
        return v.markers;
      }
      return const [];
    } catch (e, stack) {
      AppLogger.logger.w('Impossible de charger les marqueurs vidéo', error: e, stackTrace: stack);
      return const [];
    }
  }

  /// Marqueurs d'un audio de publication (ex. cantique) : pour chaque paragraphe MEPS,
  /// l'instant de début et la durée dans l'audio. Liste vide si l'audio n'en a pas.
  static Future<List<Marker>> fetchAudioMarkers({
    required String keySymbol,
    required String langSymbol,
    int? issueTagNumber,
    int? documentId,
    int? track,
    int? bookNumber,
  }) async {
    try {
      final files = await _fetchPubMediaFiles(
        PubMediaQuery(
          langSymbol: langSymbol,
          fileFormat: 'mp3',
          keySymbol: keySymbol,
          issueTagNumber: issueTagNumber,
          documentId: documentId,
          track: track,
          bookNumber: (bookNumber ?? 0) > 0 ? bookNumber : null,
        ),
        'MP3',
      );
      if (files == null || files.isEmpty) return const [];

      // La réponse peut contenir plusieurs pistes : on prend celle demandée.
      Map<String, dynamic>? item;
      for (final f in files) {
        if (f is! Map<String, dynamic>) continue;
        final bool trackMatches = (track ?? 0) == 0 || f['track'] == track;
        final bool docMatches = (documentId ?? 0) == 0 || f['docid'] == documentId;
        if (trackMatches && docMatches) {
          item = f;
          break;
        }
      }

      final rawMarkers = item?['markers']?['markers'];
      if (rawMarkers is! List) return const [];

      return rawMarkers.whereType<Map<String, dynamic>>().map(Marker.fromJson).toList();
    }
    catch (e, stack) {
      AppLogger.logger.w('Impossible de charger les marqueurs audio', error: e, stackTrace: stack);
      return const [];
    }
  }

  static Future<Video?> fetchVideo({
    String? keySymbol,
    int? issueTagNumber,
    int? documentId,
    int? track,
    String? langSymbol,
    int? langId,
    String? naturalKey,
  }) async {
    final lang = langSymbol ?? _langSymbolFromId(langId, '');
    if (lang.isEmpty) return null;

    try {
      // Cas Mediator (naturalKey)
      if (naturalKey != null && naturalKey.isNotEmpty) {
        final r = await _get(getMediaUrl(lang, naturalKey), responseType: ResponseType.json);
        final mediaItem = (r?.data?['media'] as List?)?.firstOrNull as Map<String, dynamic>?;
        final file = (mediaItem?['files'] as List?)?.firstOrNull as Map<String, dynamic>?;
        if (file == null) return null;
        return Video.fromJson(json: _mapVideoFile(file, lang, keySymbol, issueTagNumber, documentId, track));
      }

      // Cas Pub-Media
      final query = PubMediaQuery(
        langSymbol: lang,
        fileFormat: 'mp4',
        keySymbol: keySymbol,
        issueTagNumber: issueTagNumber,
        documentId: documentId,
        track: track,
      );

      final files = await _fetchPubMediaFiles(query, 'MP4');
      if (files == null || files.isEmpty) return null;

      final file = files.firstWhere(
        (f) => f['label'] == '720p',
        orElse: () => files.first,
      ) as Map<String, dynamic>;

      return Video.fromJson(json: _mapVideoFile(file, lang, keySymbol, issueTagNumber, documentId, track));
    } 
    catch (e, stack) {
      AppLogger.logger.e('Erreur fetchVideo', error: e, stackTrace: stack);
      return null;
    }
  }

  static Map<String, dynamic> _mapVideoFile(
    Map<String, dynamic> file,
    String lang,
    String? keySymbol,
    int? issueTagNumber,
    int? documentId,
    int? track,
  ) => {
    'KeySymbol':        file['pub'] ?? keySymbol,
    'DocumentId':       file['docid'] ?? documentId,
    'BookNumber':       file['booknum'] ?? 0,
    'IssueTagNumber':   issueTagNumber,
    'Track':            file['track'] ?? track,
    'MepsLanguage':     lang,
    'Title':            file['title'] ?? '',
    'Duration':         file['duration'] ?? 0,
    'NaturalKey':       file['languageAgnosticNaturalKey'] ?? '',
    'FrameHeight':      file['frameHeight'] ?? 0,
    'FrameWidth':       file['frameWidth'] ?? 0,
    'Label':            file['label'] ?? '',
    'BitRate':          file['bitRate'] ?? 0,
    'FileUrl':          file['file']?['url'] ?? '',
  };

  static Future<Map<String, dynamic>?> fetchDocument({
    String? keySymbol,
    int? issueTagNumber,
    int? documentId,
    int? track,
    String? langSymbol,
    String? fileFormat,
    int? langId,
    String? naturalKey,
  }) async {
    final lang = langSymbol ?? _langSymbolFromId(langId, '');
    if (lang.isEmpty) return null;

    try {
      // Cas Pub-Media
      final query = PubMediaQuery(
        langSymbol: lang,
        fileFormat: fileFormat ?? 'PDF',
        keySymbol: keySymbol,
        issueTagNumber: issueTagNumber,
        documentId: documentId,
        track: track,
      );

      final files = await _fetchPubMediaFiles(query, fileFormat ?? 'PDF');
      if (files == null || files.isEmpty) return null;

      final file = files.first;

       return {
        'Title': file['title'] ?? '',
        'FileName': file['file']['url'].split('/').last ?? '',
        'FileSize': file['filesize'] ?? 0,
        'FileFormat': fileFormat ?? 'PDF',
        'ModifiedDateTime': file['file']['modifiedDatetime'] ?? '',
        'FileUrl': file['file']['url'] ?? '',
      };
    } 
    catch (e, stack) {
      AppLogger.logger.e('Erreur fetchDocument', error: e, stackTrace: stack);
      return null;
    }
  }

  /// Raccourcis typés pour `fetchVideo`
  static Future<Video?> fetchVideoFromMultimedia({required Multimedia m}) {
    final langId = m.mepsLanguage?.languageId ?? EverarySettings().libraryLanguage.value.languageId;
    return fetchVideo(
      keySymbol:      m.keySymbol,
      issueTagNumber: m.issueTagNumber,
      documentId:     m.mepsDocumentId,
      track:          m.track,
      langId:         langId,
    );
  }

  static Future<Video?> getVideoFromPub({
    String? pub, int? issue, int? docId, int? track, required int langId,
  }) => fetchVideo(
    keySymbol:      pub,
    issueTagNumber: issue,
    documentId:     docId,
    track:          track,
    langId:         langId,
  );

  // Dans JwApi, ajouter :
  static Future<List<dynamic>?> fetchVideoResolutions({
    String? naturalKey,
    String? keySymbol,
    int? issueTagNumber,
    int? documentId,
    int? track,
    String? langSymbol,
    int? bookNumber,
    int? langId,
  }) async {
    final lang = langSymbol ?? _langSymbolFromId(langId, '');
    if (lang.isEmpty) return null;

    if (naturalKey != null && naturalKey.isNotEmpty) {
      final r = await _get(getMediaUrl(lang, naturalKey), responseType: ResponseType.json);
      return (r?.data?['media']?[0]?['files'] as List?);
    }

    return _fetchPubMediaFiles(
      PubMediaQuery(
        langSymbol:     lang,
        fileFormat:     'mp4',
        keySymbol:      keySymbol,
        issueTagNumber: issueTagNumber,
        documentId:     documentId,
        track:          track,
        bookNumber:     bookNumber,
      ),
      'MP4',
    );
  }

  // ── Mises à jour des médias téléchargés ───────

  static bool _mediaUpdatesChecked = false;
  static Future<int>? _mediaUpdatesRunning;

  /// Cherche les mises à jour de tous les médias téléchargés.
  /// Fait une seule fois par session (sauf [force]). Retourne le nombre de médias
  /// ayant une mise à jour (0 si déjà vérifié ou hors ligne).
  static Future<int> checkDownloadedMediaUpdates(Iterable<Media> medias, {bool force = false}) {
    if (_mediaUpdatesRunning != null) return _mediaUpdatesRunning!;
    if (_mediaUpdatesChecked && !force) return Future.value(0);

    final future = _runMediaUpdatesCheck(medias.toList()).whenComplete(() => _mediaUpdatesRunning = null);
    _mediaUpdatesRunning = future;
    return future;
  }

  static Future<int> _runMediaUpdatesCheck(List<Media> medias) async {
    if (medias.isEmpty) return 0;
    if (!await hasInternetConnection()) return 0;

    final cache = <String, Future<List<dynamic>?>>{};
    int found = 0;
    int next = 0;

    Future<void> worker() async {
      while (next < medias.length) {
        final media = medias[next++];
        if (await checkMediaUpdate(media, cache: cache)) found++;
      }
    }

    await Future.wait(List.generate(4, (_) => worker()));
    _mediaUpdatesChecked = true;
    return found;
  }

  /// Compare un média téléchargé avec la version en ligne et met à jour
  /// `hasUpdateNotifier`. Retourne true si une mise à jour existe.
  static Future<bool> checkMediaUpdate(Media media, {Map<String, Future<List<dynamic>?>>? cache}) async {
    if (!media.isDownloadedNotifier.value || media.isDownloadingNotifier.value) return false;
    media.updateChecked = true;

    try {
      final lang = media.mepsLanguage.symbol;

      final files = await _fetchMediaFiles(media, lang, cache ?? {});
      if (files == null || files.isEmpty) return false;

      final index = _findRemoteFileIndex(media, files);
      if (index < 0) return false;

      final file = files[index] as Map;
      final String? modified = _fileField(file, 'modifiedDatetime')?.toString();
      final String? checksum = _fileField(file, 'checksum')?.toString();
      final String? url = (_fileField(file, 'url') ?? file['progressiveDownloadURL'])?.toString();

      if (modified != null && modified.isNotEmpty) media.lastModified = modified;

      final String? localSum = media.checkSum;
      final bool hasLocalSum = localSum != null && localSum.isNotEmpty;
      final bool hasRemoteSum = checksum != null && checksum.isNotEmpty;

      // La date de modification (ModifiedDateTime) décide ; le checksum ne sert que
      // quand une des deux dates est inconnue.
      final bool update;
      if (media.timeStamp != null && modified != null && modified.isNotEmpty) {
        update = media.hasUpdate();
      } else {
        update = hasLocalSum && hasRemoteSum && localSum != checksum;
      }

      if (update) {
        media.remoteFiles = files;
        media.remoteFileIndex = index;
        if (url != null && url.isNotEmpty) media.fileUrl = url;
      }
      media.hasUpdateNotifier.value = update;
      return update;
    } catch (e, stack) {
      AppLogger.logger.w('Impossible de vérifier la mise à jour du média', error: e, stackTrace: stack);
      return false;
    }
  }

  static Future<List<dynamic>?> _fetchMediaFiles(Media media, String lang, Map<String, Future<List<dynamic>?>> cache) async {
    final naturalKey = await media.getNaturalKey();
    if (naturalKey.isNotEmpty) {
      return cache.putIfAbsent('mediator|$lang|$naturalKey', () async {
        final r = await _get(getMediaUrl(lang, naturalKey), responseType: ResponseType.json);
        return r?.data?['media']?[0]?['files'] as List?;
      });
    }

    if (media is Audio) {
      return cache.putIfAbsent('mp3|$lang|${media.keySymbol}|${media.issueTagNumber}', () => _fetchPubMediaFiles(
        PubMediaQuery(
          langSymbol: lang,
          fileFormat: 'mp3',
          keySymbol: media.keySymbol,
          issueTagNumber: media.issueTagNumber,
        ),
        'MP3',
      ));
    }

    return cache.putIfAbsent('mp4|$lang|${media.keySymbol}|${media.issueTagNumber}|${media.documentId}|${media.track}', () => fetchVideoResolutions(
      keySymbol: media.keySymbol,
      issueTagNumber: media.issueTagNumber,
      documentId: media.documentId,
      track: media.track,
      langSymbol: lang,
    ));
  }

  /// Source lisible directement par une WebView : le fichier téléchargé, sinon le flux en ligne (480p de préférence).
  static Future<String?> playableUrlFor(Media media) async {
    final String? local = media.filePath;
    if (media.isDownloadedNotifier.value && local != null && local.isNotEmpty) {
      return Uri.file(local).toString();
    }
    try {
      final files = await _fetchMediaFiles(media, media.mepsLanguage.symbol, {});
      final videos = (files ?? const []).whereType<Map>().where((f) => f['mimetype'] == 'video/mp4').toList();
      if (videos.isEmpty) return null;
      Map chosen = videos.first;
      for (final String label in const ['240p', '360p', '720p', '480p']) {
        chosen = videos.firstWhere((f) => f['label'] == label, orElse: () => chosen);
      }
      return (_fileField(chosen, 'url') ?? chosen['progressiveDownloadURL'])?.toString();
    } catch (e) {
      debugPrint('Flux vidéo indisponible : $e');
      return null;
    }
  }

  /// Les fichiers pub-media ont {file: {url, checksum, modifiedDatetime}}, ceux du mediator aussi
  /// (ou ces champs à plat) : on lit les deux.
  static dynamic _fileField(Map f, String key) {
    final inner = f['file'];
    if (inner is Map && inner[key] != null) return inner[key];
    return f[key];
  }

  /// Retrouve dans la liste distante le fichier qui correspond au média téléchargé.
  static int _findRemoteFileIndex(Media media, List<dynamic> files) {
    bool idsMatch(Map f) {
      final doc = f['docid'];
      if ((media.documentId ?? 0) != 0 && doc != null && doc != media.documentId) return false;
      final track = f['track'];
      if ((media.track ?? 0) != 0 && track != null && track != media.track) return false;
      final book = f['booknum'];
      if ((media.bookNumber ?? 0) != 0 && book != null && book != media.bookNumber) return false;
      return true;
    }

    final candidates = <int>[
      for (int i = 0; i < files.length; i++)
        if (files[i] is Map && idsMatch(files[i] as Map)) i,
    ];
    if (candidates.isEmpty) return -1;

    if (media is Audio) return candidates.first;

    // Vidéo : même checksum, sinon même résolution, sinon fichier unique
    final localSum = media.checkSum;
    if (localSum != null && localSum.isNotEmpty) {
      for (final i in candidates) {
        if (_fileField(files[i] as Map, 'checksum')?.toString() == localSum) return i;
      }
    }
    if (media is Video) {
      final label = media.label;
      if (label != null && label.isNotEmpty) {
        for (final i in candidates) {
          if ((files[i] as Map)['label'] == label) return i;
        }
      }
      final height = media.frameHeight;
      if (height != null && height > 0) {
        for (final i in candidates) {
          if ((files[i] as Map)['frameHeight'] == height) return i;
        }
      }
    }
    return candidates.length == 1 ? candidates.first : -1;
  }

  // ── JWPUB ─────────────────────────────────────

  /// Le .jwpub officiel d'une publication, ou null (hors ligne, publication inconnue de JW).
  static Future<Uint8List?> downloadOfficialJwpub(Publication publication) async {
    try {
      final lang = publication.mepsLanguage.symbol;
      final r = await dio.getUri(_pubMediaUri(PubMediaQuery(
        langSymbol:     lang,
        fileFormat:     'jwpub',
        keySymbol:      publication.keySymbol,
        issueTagNumber: publication.issueTagNumber,
      )));
      final url = (r.data as Map<String, dynamic>?)?['files']?[lang]?['JWPUB']?[0]?['file']?['url'] as String?;
      return url == null ? null : await downloadBytes(url);
    } catch (e) {
      AppLogger.logger.w('JWPUB officiel introuvable : $e');
      return null;
    }
  }

  static Future<Publication?> downloadOrUpdateJwpub({
    required Publication publication,
    CancelToken? cancelToken,
    required bool update,
    bool refreshUi = true,
  }) async {
    try {
      final lang = publication.mepsLanguage.symbol;
      final query = PubMediaQuery(
        langSymbol:     lang,
        fileFormat:     'jwpub',
        keySymbol:      publication.keySymbol,
        issueTagNumber: publication.issueTagNumber,
      );

      final r = await dio.getUri(_pubMediaUri(query), cancelToken: cancelToken);
      if (r.statusCode != 200 || r.data == null) {
        throw Exception('Métadonnées introuvables (Code: ${r.statusCode})');
      }

      final fileData = (r.data as Map<String, dynamic>)['files']?[lang]?['JWPUB']?[0]?['file'] as Map<String, dynamic>?;
      final downloadUrl = fileData?['url'] as String?;
      if (downloadUrl == null) throw Exception('Aucun lien JWPUB trouvé.');

      AppLogger.logger.d('Lien JWPUB : $downloadUrl');

      final bytes = await downloadBytes(
        downloadUrl,
        cancelToken: cancelToken,
        onProgress: (p) => publication.progressNotifier.value = p,
      );

      publication.progressNotifier.value = -1;
      return await jwpubUnzip(bytes, publication: publication, update: update, refreshUi: refreshUi);
    } catch (e, stack) {
      publication.progressNotifier.value = 0;
      if (e is DioException && CancelToken.isCancel(e)) {
        AppLogger.logger.i('Téléchargement annulé');
      } else {
        AppLogger.logger.e('Erreur downloadOrUpdateJwpub', error: e, stackTrace: stack);
      }
      rethrow;
    }
  }

  // ── Recherche ─────────────────────────────────

  static Map<String, dynamic> _normalizeItem(dynamic item) => {
    'type':     item['type']          ?? '',
    'subtype':  item['subtype']       ?? '',
    'title':    item['title']         ?? '',
    'label':    item['label']         ?? '',
    'snippet':  item['snippet']       ?? '',
    'context':  item['context']       ?? '',
    'lank':     item['lank']          ?? '',
    'duration': item['duration']      ?? '',
    'imageUrl': item['image']?['url'] ?? '',
    'links':    item['links']         ?? {},
    'deepLinks':item['deepLinks']     ?? [],
    'layout':   item['layout']        ?? [],
    'results':  ((item['results'] as List?) ?? [])
                    .map((r) => _normalizeItem(r))
                    .toList(),
  };

  static String jwOrgFinderUrl(JwOrgUri uri) {
    final params = {
      'wtlocale': uri.wtlocale,
      if (uri.pub != null)                  'pub':     uri.pub!,
      if (uri.issue != null && uri.issue != 0) 'issue': uri.issue.toString(),
      if (uri.docid != null)                'docid':   uri.docid.toString(),
      if (uri.par != null)                  'par':     uri.par!,
      if (uri.book != null)                 'book':    uri.book.toString(),
      if (uri.bible != null)                'bible':   uri.bible!,
      if (uri.lank != null)                 'lank':    uri.lank!,
      if (uri.ts != null)                   'ts':      uri.ts!,
      if (uri.alias != null)                'alias':   uri.alias!,
      if (uri.date != null)                 'date':    uri.date!,
      if (uri.srcid != null)                'srcid':   uri.srcid!,
    };
    return Uri.https(jwOrgHost, '/finder', params).toString();
  }

  static Future<Map<String, dynamic>> jwOrgSearch({
    required String query,
    required String path,
    required String langSymbol,
    String? sort,
    int?    offset,
    int?    limit,
  }) async {
    try {
      final uri = Uri.https(mediaHost, '/apis/search/results/$langSymbol/$path', {
        'q': query,
        'sort':   ?sort,
        if (offset != null) 'offset': offset.toString(),
        if (limit  != null) 'limit':  limit.toString(),
      });

      final r    = await _getUri(uri, headers: await authorizationHeader);
      final data = r?.data as Map<String, dynamic>? ?? {};

      final results = ((data['results'] as List?) ?? [])
          .map<Map<String, dynamic>>((item) => _normalizeItem(item))
          .toList();

      return {
        'results':    results,
        'pagination': data['pagination'] as Map<String, dynamic>?,
        'sorts':      (data['sorts'] as List?)?.cast<Map<String, dynamic>>() ?? [],
        'insight':    data['insight']    as Map<String, dynamic>?,
      };
    } catch (e, stack) {
      AppLogger.logger.e('Erreur jwOrgSearch ($path)', error: e, stackTrace: stack);
      return {'results': [], 'pagination': null, 'sorts': [], 'insight': null};
    }
  }

  /// Alertes d'information : celles que JW Library affiche (servies avec son jeton public), puis celles de
  /// l'accueil de jw.org. Les premières n'existent pas sur le site.
  static Future<List<dynamic>> fetchAlerts(String langSymbol) async {
    if (isNetworkBlockedByOfflineMode) return []; // mode hors ligne : rien à récupérer

    Future<List<dynamic>> list(Uri uri, Future<Map<String, String>> headers) async {
      try {
        final r = await _getUri(uri, headers: await headers);
        return (r?.data?['alerts'] as List?) ?? [];
      } catch (e, stack) {
        AppLogger.logger.e('Erreur fetchAlerts', error: e, stackTrace: stack);
        return [];
      }
    }

    final query = {'type': 'news', 'lang': langSymbol};
    final results = await Future.wait([
      list(Uri.https(_appHost, '/apis/alerts/list', query), _libraryHeader()),
      list(Uri.https(mediaHost, '/apis/alerts/list', {...query, 'context': 'homePage'}), authorizationHeader),
    ]);
    final seen = <String>{};
    return [
      for (final alert in [...results[0], ...results[1]])
        if (seen.add('${alert['title']}')) alert,
    ];
  }

  static const String _appHost = 'app.jw-cdn.org';

  static Future<Map<String, String>> _libraryHeader() async {
    final r = await _get('https://$_appHost/tokens/jwl-public.jwt', responseType: ResponseType.plain);
    return {'Authorization': 'Bearer ${(r?.data as String?)?.trim()}'};
  }

  // ── WOL — Watchtower Online Library ──────────

  static String wolPath(String type, MepsLanguage language) => '/$wolName/$type/${language.rsconf}/${language.lib}';

  static String wolFinderUrl({required String wtlocale}) => ApiService.buildHttps(wolHost, '/$wolName/finder?wtlocale=$wtlocale');

  static String wolOnlineLibraryUrl({required String wtlocale}) => wolFinderUrl(wtlocale: wtlocale);

  static String wolAddPathUrl(String path) => ApiService.buildHttps(wolHost, path.startsWith('/') ? path : '/$path');

  static Uri wolYeartextUri({required String wtlocale, int? year}) {
    final y = year ?? DateTime.now().year;
    return Uri.https(wolHost, '/$wolName/finder', {
      'docid': '110${y}800',
      'format': 'json',
      'snip': 'yes',
      'wtlocale': wtlocale,
    });
  }

  static Uri wolSearchUri({
    required MepsLanguage language,
    required String query,
    String r = 'occ',
    String p = 'par',
  }) => Uri.https(wolHost, wolPath('s', language), {'q': query, 'r': r, 'p': p});

  static Uri wolSuggestionsUri({
    required MepsLanguage language,
    required String query,
  }) => Uri.https(wolHost, wolPath('sg', language), {'q': query});

  static Uri wolBibleUri({
    required MepsLanguage language,
    required String query,
  }) => Uri.https(wolHost, wolPath('l', language), {'q': query});

  static Future<List<Map<String, dynamic>>> searchWol({
    required String query,
    MepsLanguage? mepsLanguage,
    String r = 'occ',
    String p = 'par',
  }) async {
    try {
      final lang = mepsLanguage ?? EverarySettings().libraryLanguage.value;
      final res = await _getUri(wolSearchUri(language: lang, query: query, r: r, p: p));
      final items = (res?.data?['items'] as List?) ?? [];
      return items.map<Map<String, dynamic>>((item) => {
        'url':               item['url'] ?? '',
        'caption':           item['caption'] ?? '',
        'content':           item['content'] ?? '',
        'documentImageUrl':  item['documentImageUrl'] ?? '',
        'articleClasses':    item['articleClasses'] ?? [],
        'reference':         item['reference'] ?? '',
        'englishSymbol':     item['englishSymbol'] ?? '',
        'occurrenceCounts':  item['occurrenceCounts'] ?? 0,
      }).toList();
    } catch (e, stack) {
      AppLogger.logger.e('Erreur searchWol', error: e, stackTrace: stack);
      return [];
    }
  }

  // ── JW.org — liens publics ────────────────────

  static String jwOrgUrl({required String ietfCode}) => ApiService.buildHttps(jwOrgHost, '/$ietfCode');

  static String jwOrgBroadcastingUrl({required String wtlocale}) => ApiService.buildHttps(jwOrgHost, '/open?docid=1011214&wtlocale=$wtlocale');

  static String jwOrgDonationUrl({required String symbol}) => ApiService.buildHttps('donate.$jwOrgHost', '/ui/$symbol/donate-home.html');

  // ── Langues ───────────────────────────────────

  // Cache de la liste des langues en ligne : <dataDirectory>/languages.json
  static const String _languagesCacheFileName = 'languages.json';
  static const Duration _languagesCacheTtl = Duration(days: 7);
  static const Duration _languagesRetryDelay = Duration(minutes: 10);

  static List<String>? _languageSymbolsMemory;
  static DateTime? _languageSymbolsFetchedAt;
  static DateTime? _languageSymbolsLastAttempt;
  static Future<List<String>>? _languageSymbolsInFlight;

  static File? get _languagesCacheFile {
    if (isWeb()) return null;
    try {
      return File(path.join(PathService().dataDirectory.path, _languagesCacheFileName));
    } catch (_) {
      return null;
    }
  }

  static bool _isLanguagesCacheStale(DateTime? fetchedAt) =>
      fetchedAt == null || DateTime.now().difference(fetchedAt) > _languagesCacheTtl;

  /// Retourne les symboles des langues disponibles en ligne.
  ///
  /// Ordre : mémoire → fichier languages.json → réseau.
  /// Si le cache existe mais a plus de 7 jours, il est renvoyé immédiatement
  /// et rafraîchi en arrière-plan (la prochaine ouverture sera à jour).
  static Future<List<String>> getAllLanguageSymbols({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final memory = _languageSymbolsMemory;
      if (memory != null) {
        if (_isLanguagesCacheStale(_languageSymbolsFetchedAt)) _refreshLanguageSymbolsInBackground();
        return memory;
      }

      final cached = await _readLanguagesCache();
      if (cached != null) {
        _languageSymbolsMemory = cached.symbols;
        _languageSymbolsFetchedAt = cached.fetchedAt;
        if (_isLanguagesCacheStale(cached.fetchedAt)) _refreshLanguageSymbolsInBackground();
        return cached.symbols;
      }
    }

    // Pas de cache (ou rafraîchissement forcé) : on attend le réseau
    final online = await _refreshLanguageSymbols();
    return online.isNotEmpty ? online : (_languageSymbolsMemory ?? const <String>[]);
  }

  static void _refreshLanguageSymbolsInBackground() {
    final last = _languageSymbolsLastAttempt;
    if (last != null && DateTime.now().difference(last) < _languagesRetryDelay) return;
    unawaited(_refreshLanguageSymbols());
  }

  /// Télécharge la liste, met à jour la mémoire + le fichier. Les appels simultanés sont fusionnés.
  static Future<List<String>> _refreshLanguageSymbols() {
    return _languageSymbolsInFlight ??= () async {
      _languageSymbolsLastAttempt = DateTime.now();
      try {
        final r = await httpGet(_allLanguagesUrl, responseType: ResponseType.bytes);
        if (r.statusCode == 200) {
          final symbols = await compute(_parseLanguagesIsolate, r.data as Uint8List);
          if (symbols.isNotEmpty) {
            _languageSymbolsMemory = symbols;
            _languageSymbolsFetchedAt = DateTime.now();
            await _writeLanguagesCache(symbols);
            return symbols;
          }
        }
      } catch (e) {
        AppLogger.logger.e('Erreur getAllLanguageSymbols : $e');
      }
      return <String>[];
    }().whenComplete(() => _languageSymbolsInFlight = null);
  }

  static Future<_LanguageSymbolsCache?> _readLanguagesCache() async {
    final file = _languagesCacheFile;
    if (file == null) return null;
    try {
      if (!await file.exists()) return null;
      final map = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final symbols = (map['symbols'] as List).cast<String>();
      if (symbols.isEmpty) return null;
      return _LanguageSymbolsCache(
        symbols,
        DateTime.fromMillisecondsSinceEpoch(map['fetchedAt'] as int),
      );
    } catch (e) {
      AppLogger.logger.w('Cache languages.json illisible : $e');
      return null;
    }
  }

  static Future<void> _writeLanguagesCache(List<String> symbols) async {
    final file = _languagesCacheFile;
    if (file == null) return;
    try {
      // Écriture atomique : fichier temporaire puis renommage
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({'fetchedAt': DateTime.now().millisecondsSinceEpoch, 'symbols': symbols}),
        flush: true,
      );
      await tmp.rename(file.path);
    } catch (e) {
      AppLogger.logger.w('Impossible d\'écrire languages.json : $e');
    }
  }

  // --- Hub URLs (Refactorisées) ---

  /// Récupère les langues. Si languageGuid est fourni, il est ajouté aux paramètres.
  static Uri getLanguagesUri({String? languageGuid}) {
    return Uri.https(
      hubHost, 
      '$_hubApiPath/languages', 
      languageGuid != null ? {'languageGuid': languageGuid} : {}
    );
  }

  /// Récupère les thèmes des assemblées de circonscription.
  static Uri getAssemblyThemesUri({required String languageGuid}) =>
      Uri.https(hubHost, '$_hubApiPath/assembly-themes', {'languageGuid': languageGuid});

  /// Recherche des suggestions d'assemblées locales (congrégations).
  static Uri getCongregationsUri({required String congregationName}) =>
      Uri.https(hubHost, '$_hubApiPath/congregations', {'congregationName': congregationName});

  /// Recherche d'une assemblée spécifique.
  /// Note : J'ai corrigé les paramètres ici pour correspondre à ton lien d'exemple (first, meetingLocationEventGuid, search).
  static Uri getMeetingsSearchUri({
    required String meetingLocationEventGuid,
    String? search,
    String first = '20',
  }) =>
      Uri.https(hubHost, '$_hubApiPath/meeting-search', {
        'first': first,
        'meetingLocationEventGuid': meetingLocationEventGuid,
        'search': search,
      });

  /// Récupère la date du Mémorial (l'API n'attend pas de paramètre selon ton lien).
  static Uri getMemorialUri() => Uri.https(hubHost, '$_hubApiPath/memorial');

  /// Récupère les types de réunions (l'API n'attend pas de paramètre selon ton lien).
  static Uri getMeetingTypesUri() => Uri.https(hubHost, '$_hubApiPath/meeting-types');
}

// ─────────────────────────────────────────────
//  Isolate helper
// ─────────────────────────────────────────────

List<String> _parseLanguagesIsolate(Uint8List bytes) {
  final lines = LineSplitter.split(utf8.decode(GZipDecoder().decodeBytes(bytes)));
  for (final line in lines) {
    final entry = json.decode(line) as Map<String, dynamic>;
    if (entry['type'] == 'languages') {
      return (entry['o'] as List).map((e) => e['code'].toString()).toList();
    }
  }
  return [];
}

class _LanguageSymbolsCache {
  final List<String> symbols;
  final DateTime fetchedAt;
  const _LanguageSymbolsCache(this.symbols, this.fetchedAt);
}