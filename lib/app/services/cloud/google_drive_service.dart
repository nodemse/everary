import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:background_downloader/background_downloader.dart' as bd;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart' as gsi;
import 'package:google_sign_in_all_platforms/google_sign_in_all_platforms.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:path/path.dart' as p;

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/constants/keys.dart';

/// Référence vers un fichier delta présent sur le Drive.
class DriveFileRef {
  final String id;
  final String name;
  const DriveFileRef(this.id, this.name);
}

class GoogleDriveService {
  static const _backupFileName = 'everary_backup.jwlibrary';
  static const _credentialsKey = 'google_drive_credentials';
  // Android : refresh token OAuth, conservé dans le secure storage pour ne
  // plus jamais redemander le compte.
  static const _refreshKey = 'google_drive_refresh_token';
  static const _storage = FlutterSecureStorage();

  static const _scopes = [drive.DriveApi.driveAppdataScope];

  // ─── Auth ────────────────────────────────────────────────────────────────

  /// Page HTML affichée dans le navigateur après une connexion réussie (desktop)
  static const _successPage = '''
  <!DOCTYPE html>
  <html lang="fr">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>${Constants.appName} - Connexion réussie</title>
    <style>
      * { box-sizing: border-box; }
      body {
        margin: 0;
        min-height: 100vh;
        display: flex;
        align-items: center;
        justify-content: center;
        padding: 16px;
        font-family: -apple-system, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
        background: #f4f4f8;
        color: #222;
      }
      .card {
        max-width: 440px;
        width: 100%;
        background: #ffffff;
        padding: 40px 36px;
        border-radius: 18px;
        box-shadow: 0 6px 28px rgba(0, 0, 0, 0.08);
        text-align: center;
      }
      .icon {
        width: 72px;
        height: 72px;
        margin: 0 auto 20px;
        border-radius: 50%;
        background: #4a6da7;
        color: #ffffff;
        font-size: 40px;
        line-height: 72px;
      }
      h1 {
        margin: 0 0 12px;
        font-size: 24px;
      }
      p {
        margin: 0 0 8px;
        font-size: 15px;
        line-height: 1.6;
        color: #555;
      }
      .hint {
        margin-top: 20px;
        font-size: 13px;
        color: #999;
      }
      @media (prefers-color-scheme: dark) {
        body { background: #121212; color: #eee; }
        .card { background: #1e1e1e; box-shadow: none; }
        p { color: #bbb; }
        .hint { color: #777; }
      }
    </style>
  </head>
  <body>
    <div class="card">
      <div class="icon">&#10003;</div>
      <h1>Connexion réussie</h1>
      <p>Vous avez bien connecté votre compte Google à l'application ${Constants.appName}.</p>
      <p>Votre sauvegarde sera enregistrée sur Google Drive.</p>
      <p class="hint">Vous pouvez fermer cet onglet et retourner dans l'application.</p>
    </div>
  </body>
  </html>
  ''';

  // Desktop (Windows/Linux/macOS) : le paquet gère le flux OAuth via le
  // navigateur par défaut (redirect http://localhost:8000) et persiste les
  // credentials grâce aux callbacks *AccessToken.
  // Android : on n'utilise PAS ce flux (pas de refresh token) mais
  // google_sign_in + serverAuthCode, voir _androidInteractiveSignIn.
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    params: GoogleSignInParams(
      clientId: Platform.isAndroid ? Keys.webIdentifier : Keys.identifier,
      clientSecret: Platform.isAndroid ? null : Keys.secret,
      scopes: _scopes,
      redirectPort: 8000,
      customPostAuthPage: _successPage,
      saveAccessToken: (String token) => _storage.write(key: _credentialsKey, value: token),
      retrieveAccessToken: () => _storage.read(key: _credentialsKey),
      deleteAccessToken: () => _storage.delete(key: _credentialsKey),
    ),
  );

  // Client OAuth « Application Web » (échange du serverAuthCode + refresh).
  // Nécessite Keys.webSecret (le secret du client Web).
  static final _webClientId = auth.ClientId(Keys.webIdentifier, Keys.webSecret);

  // DriveApi déjà authentifié, réutilisé tant qu'il fonctionne.
  static drive.DriveApi? _cachedApi;

  // Client authentifié courant : sert à récupérer un jeton d'accès frais pour
  // les téléchargements via JwApi.downloadToFile.
  // Typé http.Client car authenticatedClient (desktop) renvoie un Client simple.
  static http.Client? _client;

  // Connexion en cours : si plusieurs appels arrivent en même temps, ils
  // attendent tous la même connexion au lieu d'en lancer plusieurs
  // (Credential Manager n'accepte qu'une demande à la fois).
  static Future<drive.DriveApi>? _pendingApi;

  static bool _gsiInitialized = false;

  /// Retourne un DriveApi authentifié.
  /// [forceInteractive] : ignore le cache et la session silencieuse, et
  /// redemande directement le compte Google (utilisé quand la session a expiré).
  static Future<drive.DriveApi> _getApi({bool forceInteractive = false}) {
    if (forceInteractive) {
      _cachedApi = null;
    } else {
      final cached = _cachedApi;
      if (cached != null) return Future.value(cached);
    }

    return _pendingApi ??=
        _authenticate(forceInteractive: forceInteractive).whenComplete(() {
      _pendingApi = null;
    });
  }

  // ─── Android : refresh token persistant ─────────────────────────────────

  /// Reconstruit un client depuis le refresh token stocké (aucune interaction).
  /// Le jeton d'accès est renouvelé automatiquement par googleapis_auth.
  static Future<drive.DriveApi?> _apiFromStoredRefreshToken() async {
    final rt = await _storage.read(key: _refreshKey);
    if (rt == null || rt.isEmpty) return null;

    final expired = auth.AccessCredentials(
      auth.AccessToken('Bearer', '', DateTime.utc(1970)), // force un refresh immédiat
      rt,
      _scopes,
    );
    final client = auth.autoRefreshingClient(_webClientId, expired, http.Client());
    _client = client;
    return drive.DriveApi(client);
  }

  /// Connexion interactive Android : récupère un serverAuthCode, l'échange
  /// contre un refresh token et le stocke dans le secure storage.
  static Future<drive.DriveApi?> _androidInteractiveSignIn() async {
    final g = gsi.GoogleSignIn.instance;
    if (!_gsiInitialized) {
      await g.initialize(serverClientId: Keys.webIdentifier);
      _gsiInitialized = true;
    }

    final account = await g.authenticate(scopeHint: _scopes);
    final serverAuth = await account.authorizationClient.authorizeServer(_scopes);
    final code = serverAuth?.serverAuthCode;
    if (code == null) {
      debugPrint('[Drive] pas de serverAuthCode');
      return null;
    }

    final r = await http.post(
      Uri.https('oauth2.googleapis.com', '/token'),
      body: {
        'code': code,
        'client_id': Keys.webIdentifier,
        'client_secret': Keys.webSecret,
        'grant_type': 'authorization_code',
      },
    );
    if (r.statusCode != 200) {
      debugPrint('[Drive] échange du code échoué (${r.statusCode}) : ${r.body}');
      return null;
    }

    final json = jsonDecode(r.body) as Map<String, dynamic>;
    final refresh = json['refresh_token'] as String?;
    if (refresh == null || refresh.isEmpty) {
      // Arrive si l'app a déjà été autorisée : révoquer l'accès de l'app dans
      // le compte Google puis se reconnecter.
      debugPrint('[Drive] Google n\'a pas renvoyé de refresh_token');
      return null;
    }

    await _storage.write(key: _refreshKey, value: refresh);
    return _apiFromStoredRefreshToken();
  }

  // ─── Desktop ─────────────────────────────────────────────────────────────

  /// Construit un DriveApi à partir de la session courante du paquet.
  /// Retourne null si le paquet ne peut pas fournir de client valide
  /// (jeton expiré non rafraîchissable : le paquet se déconnecte alors seul).
  static Future<drive.DriveApi?> _apiFromSession() async {
    final client = await _googleSignIn.authenticatedClient;
    debugPrint('[Drive] authenticatedClient -> ${client != null}');
    if (client == null) return null;
    _client = client;
    return drive.DriveApi(client);
  }

  static Future<drive.DriveApi> _authenticateAndroid(
      {required bool forceInteractive}) async {
    if (!forceInteractive) {
      final api = await _apiFromStoredRefreshToken();
      if (api != null) return _cachedApi = api;
    } else {
      await _storage.delete(key: _refreshKey);
    }

    final api = await _androidInteractiveSignIn();
    if (api == null) {
      throw const GoogleDriveException('Connexion à Google Drive annulée');
    }
    return _cachedApi = api;
  }

  static Future<drive.DriveApi> _authenticate(
      {required bool forceInteractive}) async {
    try {
      if (Platform.isAndroid) {
        return await _authenticateAndroid(forceInteractive: forceInteractive);
      }

      // 1. Session existante (aucune interaction), sauf si on force le choix
      //    du compte parce que la session précédente a expiré.
      if (!forceInteractive) {
        final silent = await _googleSignIn.silentSignIn();
        debugPrint('[Drive] silentSignIn -> ${silent != null}');
        if (silent != null) {
          final api = await _apiFromSession();
          if (api != null) return _cachedApi = api;
          debugPrint('[Drive] session silencieuse inutilisable (expirée ?)');
        }
      } else {
        // On repart d'une session propre (supprime aussi le token stocké)
        await _googleSignIn.signOut();
      }

      // 2. Connexion interactive : popup rapide (lightweight) puis flux
      //    complet avec choix du compte (online).
      // Le paquet avale les exceptions et renvoie null, donc on logge chaque étape.
      GoogleSignInCredentials? credentials;
      try {
        credentials = await _googleSignIn.lightweightSignIn();
        debugPrint('[Drive] lightweight -> ${credentials != null}');
      } catch (e) {
        debugPrint('[Drive] lightweight ERREUR: $e');
      }
      if (credentials == null) {
        try {
          credentials = await _googleSignIn.signInOnline();
          debugPrint('[Drive] online -> ${credentials != null}');
        } catch (e) {
          debugPrint('[Drive] online ERREUR: $e');
        }
      }

      if (credentials == null) {
        throw const GoogleDriveException('Connexion à Google Drive annulée');
      }

      debugPrint('[Drive] scopes accordés: ${credentials.scopes}');

      var api = await _apiFromSession();

      // Les identifiants obtenus ne donnent pas de client valide (jeton déjà
      // expiré, scope refusé...) : une dernière tentative avec le flux complet.
      if (api == null) {
        debugPrint('[Drive] client null après connexion, nouvel essai online');
        credentials = await _googleSignIn.signInOnline();
        if (credentials != null) api = await _apiFromSession();
      }

      if (api == null) {
        throw const GoogleDriveException(
            'Impossible d\'obtenir un client authentifié (scope Drive refusé ?)');
      }

      return _cachedApi = api;
    } catch (e, st) {
      debugPrint('[Drive] ERREUR _authenticate: $e\n$st');
      rethrow;
    }
  }

  /// Exécute [action] avec un DriveApi authentifié.
  ///
  /// - Drive répond 401 (session expirée) : on redemande le compte Google puis
  ///   on relance [action] une seule fois.
  /// - Android, refresh token révoqué / invalide (invalid_grant) : on le
  ///   supprime et on refait une connexion interactive, une seule fois.
  /// Les autres erreurs (403, 404, réseau...) ne déclenchent PAS de nouvelle
  /// connexion.
  static Future<T> _withApi<T>(
      Future<T> Function(drive.DriveApi api) action) async {
    // Mode hors ligne : aucune synchronisation cloud
    ensureNetworkAllowed();
    try {
      return await action(await _getApi());
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status != 401) rethrow;
      debugPrint('[Drive] 401 : session expirée, choix du compte demandé');
      return await action(await _getApi(forceInteractive: true));
    } on auth.AccessDeniedException catch (e) {
      debugPrint('[Drive] refresh token refusé : $e');
      _cachedApi = null;
      await _storage.delete(key: _refreshKey);
      return await action(await _getApi(forceInteractive: true));
    }
  }

  /// Déconnecte et supprime les tokens stockés
  static Future<void> signOut() async {
    _cachedApi = null;
    _client = null;
    await _storage.delete(key: _refreshKey);
    if (Platform.isAndroid && _gsiInitialized) {
      // Sans ça, Android peut reprendre automatiquement le même compte
      try {
        await gsi.GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('[Drive] gsi signOut ERREUR: $e');
      }
    }
    await _googleSignIn.signOut();
  }

  /// Change de compte Google : déconnecte le compte actuel puis rouvre le
  /// choix du compte. Lève une [GoogleDriveException] si l'utilisateur annule.
  static Future<void> switchAccount() async {
    await signOut();
    await _getApi(forceInteractive: true);
  }

  /// Vérifie si l'utilisateur est déjà connecté (sans interaction)
  static Future<bool> isSignedIn() async {
    if (_cachedApi != null) return true;
    if (Platform.isAndroid) {
      final rt = await _storage.read(key: _refreshKey);
      return rt != null && rt.isNotEmpty;
    }
    return await _googleSignIn.silentSignIn() != null;
  }

  // ─── Fichier distant ─────────────────────────────────────────────────────

  static Future<drive.File?> _findRemote(drive.DriveApi api) async {
    final result = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      $fields: 'files(id,name,modifiedTime,size)',
      pageSize: 1,
    );
    return result.files?.firstOrNull;
  }

  static Future<DateTime?> getRemoteModifiedTime() => _withApi((api) async {
        return (await _findRemote(api))?.modifiedTime?.toLocal();
      });

  // ─── Upload (via background_downloader, session « resumable » de Drive) ───
  //
  // 1. On cherche l'ID existant (création sinon).
  // 2. On ouvre une session d'envoi resumable (métadonnées en JSON) : Drive
  //    renvoie une URL de session dans l'en-tête Location.
  // 3. background_downloader envoie le fichier en binaire (PUT) vers cette URL,
  //    directement depuis le disque (jamais en mémoire), même en arrière-plan.
  // Avantage : aucun fichier vide n'est créé si l'envoi échoue.

  static Future<void> _upload(
    File file,
    String name, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final total = await file.length();

    final existingId = await _withApi((api) async {
      final r = await api.files.list(
        spaces: 'appDataFolder',
        q: "name = '$name' and trashed = false",
        $fields: 'files(id)',
        pageSize: 1,
      );
      return r.files?.firstOrNull?.id;
    });

    final token = await _freshToken();

    final uri = existingId == null
        ? Uri.https('www.googleapis.com', '/upload/drive/v3/files', {'uploadType': 'resumable'})
        : Uri.https('www.googleapis.com', '/upload/drive/v3/files/$existingId', {'uploadType': 'resumable'});
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json; charset=UTF-8',
      'X-Upload-Content-Length': '$total',
    };
    final body = jsonEncode({
      if (existingId == null) ...{'name': name, 'parents': ['appDataFolder']},
      'modifiedTime': DateTime.now().toUtc().toIso8601String(),
    });

    final init = existingId == null
        ? await http.post(uri, headers: headers, body: body)
        : await http.patch(uri, headers: headers, body: body);
    if (init.statusCode != 200) {
      throw GoogleDriveException('Initialisation de l\'envoi échouée (${init.statusCode})');
    }
    final sessionUrl = init.headers['location'];
    if (sessionUrl == null || sessionUrl.isEmpty) {
      throw const GoogleDriveException('URL de session d\'envoi introuvable');
    }

    final task = bd.UploadTask(
      url: sessionUrl,
      filename: p.basename(file.path),
      directory: p.dirname(file.path),
      baseDirectory: bd.BaseDirectory.root, // chemin absolu
      httpRequestMethod: 'PUT',
      post: 'binary', // corps = contenu brut du fichier
      headers: {'Content-Type': 'application/octet-stream'},
      updates: bd.Updates.statusAndProgress,
      retries: 3,
    );

    onProgress?.call(0, total);
    final result = await bd.FileDownloader().upload(
      task,
      onProgress: (pr) {
        if (pr >= 0) onProgress?.call((pr * total).round(), total);
      },
    );

    if (result.status != bd.TaskStatus.complete) {
      throw GoogleDriveException(
          'Envoi échoué (${result.status}) : ${result.exception?.description ?? ''}');
    }
    onProgress?.call(total, total);
  }

  /// [onProgress] reçoit (octets envoyés, taille totale).
  static Future<void> uploadBackup(File file,
          {void Function(int sent, int total)? onProgress}) =>
      _upload(file, _backupFileName, onProgress: onProgress);

  // ─── Download (via JwApi.downloadToFile) ─────────────────────────────────

  static String _mediaUrl(String id) =>
      'https://www.googleapis.com/drive/v3/files/$id?alt=media';

  /// Jeton d'accès valide : un appel léger force le refresh automatique (et la
  /// reconnexion en cas de 401 / refresh token révoqué) si nécessaire.
  static Future<String> _freshToken() => _withApi((api) async {
        await api.files.list(
          spaces: 'appDataFolder',
          pageSize: 1,
          $fields: 'files(id)',
        );
        String? t;
        final c = _client;
        if (c is auth.AuthClient) {
          t = c.credentials.accessToken.data;
        } else {
          // Desktop : le paquet ne renvoie pas toujours un AuthClient,
          // on prend le jeton de la session courante.
          t = (await _googleSignIn.silentSignIn())?.accessToken;
        }
        if (t == null || t.isEmpty) {
          throw const GoogleDriveException('Jeton Google Drive indisponible');
        }
        return t;
      });

  static Future<File?> _download(
    String id,
    String name,
    int total,
    void Function(int received, int total)? onProgress,
  ) async {
    final token = await _freshToken();
    onProgress?.call(0, total);
    return JwApi.downloadToFile(
      _mediaUrl(id),
      p.join(PathService().tempDirectory.path, name),
      headers: {'Authorization': 'Bearer $token'},
      onProgress: (pr) => onProgress?.call((pr * total).round(), total),
    );
  }

  /// [onProgress] reçoit (octets reçus, taille totale ; 0 si inconnue).
  static Future<File?> downloadBackup(
      {void Function(int received, int total)? onProgress}) async {
    final remote = await _withApi(_findRemote);
    if (remote == null) return null;
    final total = int.tryParse(remote.size ?? '') ?? 0;
    return _download(remote.id!, _backupFileName, total, onProgress);
  }

  // ─── Deltas (un fichier par appareil et par numéro : everary_delta_<appareil>_<n°>.jwdelta) ───

  static const _deltaPrefix = 'everary_delta_';

  static Future<void> uploadDelta(File file, String name,
          {void Function(int sent, int total)? onProgress}) =>
      _upload(file, name, onProgress: onProgress);

  /// Tous les deltas présents sur le Drive (le dossier appData ne contient que la
  /// sauvegarde et les deltas : on liste tout et on filtre par préfixe).
  static Future<List<DriveFileRef>> listDeltaFiles() => _withApi((api) async {
        final out = <DriveFileRef>[];
        String? token;
        do {
          final r = await api.files.list(
            spaces: 'appDataFolder',
            q: 'trashed = false',
            $fields: 'nextPageToken, files(id,name)',
            pageSize: 200,
            pageToken: token,
          );
          for (final f in r.files ?? <drive.File>[]) {
            if (f.id != null &&
                f.name != null &&
                f.name!.startsWith(_deltaPrefix)) {
              out.add(DriveFileRef(f.id!, f.name!));
            }
          }
          token = r.nextPageToken;
        } while (token != null);
        return out;
      });

  static Future<File?> downloadDelta(String id, String name,
          {void Function(int received, int total)? onProgress}) =>
      _download(id, name, 0, onProgress);
}

class GoogleDriveException implements Exception {
  final String message;
  const GoogleDriveException(this.message);
  @override
  String toString() => message;
}