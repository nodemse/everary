import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart' show Response;
import 'package:everary/core/utils/platform_utils.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/models/meps_language.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  web_content.db : base COMMUNE aux articles de la Home et aux nouveautés jw.org
//
//    Language       une ligne par langue : infos de langue + en-tête HTTP Last-Modified de la page
//                   des articles et de la page des nouveautés
//    ContentMap     identité d'un contenu : LanguageSymbol, KeySymbol, IssueTagNumber, MepsDocumentId, Type
//                   (partagée par Article et WhatsNewItem)
//    Article        articles de la page d'accueil (historique conservé)
//    WhatsNewItem   nouveautés (remplacées en bloc, par langue, à chaque mise à jour)
//    ImageAsset     images (NameFragment = nom de fichier, ex. « 502000302_univ_lss_lg.jpg »)
//    ImageAssetMap  associe une image à l'article ou à la nouveauté qui l'utilise
//
//  Le lien jw.org n'est PAS stocké : il se reconstruit avec [contentLink] (JwOrgUri).
// ═══════════════════════════════════════════════════════════════════════════

/// Hôte des images de documents : https://cms-imgp.jw-cdn.org/img/p/504000522/{univ|rtol}/art/504000522_univ_pnr_lg.jpg
const String kImageAssetHost = 'https://cms-imgp.jw-cdn.org';

/// Types de contenu reconnus dans les classes CSS des liens jw.org :
///  - PublicationArticle : un document d'une publication
///  - PublicationIssue   : un numéro (KeySymbol + IssueTagNumber)
///  - Publication        : une publication classique (KeySymbol + langue, sans IssueTagNumber)
///  - NewsArticlePage    : une actualité
const Set<String> kDocumentTypes = {
  'PublicationArticle',
  'PublicationIssue',
  'Publication',
  'NewsArticlePage',
};

// ─────────────────────────────────────────────
//  ContentKey / ContentMap
// ─────────────────────────────────────────────

/// Numéro de publication au FORMAT DU CATALOGUE (colonne IssueTagNumber) :
///  - mensuel : AAAAMM00  (jw.org « iss-202601 » → 20260100)
///  - journalier / hebdomadaire : AAAAMMJJ (déjà sur 8 chiffres : inchangé)
///  - publication sans numéro : 0
/// Accepte un entier, ou une chaîne (« 202601 », « 20260100 », « »).
int normalizeIssueTagNumber(Object? value) {
  final text = (value ?? '').toString().trim();
  if (text.isEmpty) return 0;
  if (text.length == 6) return int.tryParse('${text}00') ?? 0;
  return int.tryParse(text) ?? 0;
}

int? parseDatabaseInt(Object? value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '');
}

/// Identité d'un contenu web (une ligne de ContentMap).
class ContentKey {
  final String languageSymbol;
  final String keySymbol;
  /// Au format du catalogue (20260100 pour un mois), 0 si pas de numéro.
  final int issueTagNumber;
  final int? mepsDocumentId;
  final String type;

  const ContentKey({
    required this.languageSymbol,
    this.keySymbol = '',
    this.issueTagNumber = 0,
    this.mepsDocumentId,
    this.type = '',
  });

  /// Lien jw.org reconstruit (voir [contentLink]).
  String get link => contentLink(
        languageSymbol: languageSymbol,
        keySymbol: keySymbol,
        issueTagNumber: issueTagNumber,
        mepsDocumentId: mepsDocumentId,
      );
}

/// Lien jw.org d'un contenu, construit avec [JwOrgUri] (aucune colonne Link en base) :
///  - document  : https://www.jw.org/finder?wtlocale=F&docid=702026153
///  - numéro    : https://www.jw.org/finder?wtlocale=F&pub=w&issue=202702
///  - publication classique : https://www.jw.org/finder?wtlocale=F&pub=lff
/// Vide si on ne connaît ni document ni publication.
String contentLink({
  required String languageSymbol,
  String keySymbol = '',
  int issueTagNumber = 0,
  int? mepsDocumentId,
}) {
  if (mepsDocumentId != null && mepsDocumentId != 0) {
    return JwOrgUri(wtlocale: languageSymbol, docid: mepsDocumentId).toString();
  }
  if (keySymbol.isNotEmpty) {
    // JwOrgUri ramène AAAAMM00 à AAAAMM dans l'URL (issue=202601).
    return JwOrgUri(wtlocale: languageSymbol, pub: keySymbol, issue: issueTagNumber == 0 ? null : issueTagNumber).toString();
  }
  return '';
}

/// Retourne l'id de la ligne ContentMap correspondante (créée si besoin).
/// MepsDocumentId et IssueTagNumber valent 0 quand ils sont absents.
Future<int> upsertContentMap(DatabaseExecutor db, ContentKey key) async {
  final values = {
    'LanguageSymbol': key.languageSymbol,
    'KeySymbol': key.keySymbol,
    'IssueTagNumber': key.issueTagNumber,
    'MepsDocumentId': key.mepsDocumentId ?? 0,
    'Type': key.type,
  };

  await db.insert('ContentMap', values, conflictAlgorithm: ConflictAlgorithm.ignore);

  final rows = await db.query(
    'ContentMap',
    columns: ['ContentMapId'],
    where: 'LanguageSymbol = ? AND KeySymbol = ? AND IssueTagNumber = ? AND MepsDocumentId = ? AND Type = ?',
    whereArgs: [values['LanguageSymbol'], values['KeySymbol'], values['IssueTagNumber'], values['MepsDocumentId'], values['Type']],
    limit: 1,
  );
  return rows.first['ContentMapId'] as int;
}

// ─────────────────────────────────────────────
//  ImageAsset / ImageAssetMap
// ─────────────────────────────────────────────

/// Nom d'une image de document : « 502000302_univ_lss_lg.jpg » ou « 1102026537_rtol_sqs_lg.jpg »
/// → docId, variante (univ, rtol...), type (lss, lsr, pnr, sqs...), taille.
/// La variante « rtol » est utilisée par jw.org pour les langues de droite à gauche (arabe, hébreu...).
final RegExp _imageNamePattern =
    RegExp(r'^(\d+)_([a-z]+)_([a-z]+)_[a-z]+\.(jpe?g|png|webp|gif)$', caseSensitive: false);

/// Une image : NameFragment (nom de fichier), MimeType, Type (lss, lsr, pnr, sqs...),
/// et Subfolder (art, wpub...) pour reconstruire l'URL distante.
class ImageAssetData {
  final String nameFragment;
  final String mimeType;
  final String type;
  /// Sous-dossier dans l'URL (ex. « art », « wpub »). Par défaut « art ».
  final String subfolder;

  const ImageAssetData({required this.nameFragment, required this.mimeType, required this.type, this.subfolder = 'art'});

  static String _mimeFromExtension(String extension) {
    switch (extension.toLowerCase().replaceFirst('.', '')) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }

  /// Depuis un nom de fichier. Null s'il ne s'agit pas d'une image de document (ex. vignette d'une
  /// publication) : on ne sait pas reconstruire son URL, donc on ne la stocke pas.
  /// [fallbackType] : type à utiliser quand le nom ne le contient pas (anciennes données).
  /// [subfolder] : sous-dossier dans l'URL (ex. « art », « wpub »). Par défaut « art ».
  static ImageAssetData? fromName(String name, {String? fallbackType, String subfolder = 'art'}) {
    final match = _imageNamePattern.firstMatch(name);
    if (match != null) {
      return ImageAssetData(
        nameFragment: name,
        mimeType: _mimeFromExtension(match.group(4)!),
        type: match.group(3)!.toLowerCase(),
        subfolder: subfolder,
      );
    }

    if (fallbackType != null && name.isNotEmpty) {
      return ImageAssetData(
        nameFragment: name,
        mimeType: _mimeFromExtension(p.extension(name)),
        type: fallbackType,
        subfolder: subfolder,
      );
    }
    return null;
  }

  /// Depuis une URL d'image (guillemets éventuels du style CSS retirés).
  /// Extrait le nom de fichier ET le sous-dossier (art, wpub...) pour reconstruire l'URL.
  static ImageAssetData? fromUrl(String url) {
    final clean = url.replaceAll('"', '').replaceAll("'", '').trim();
    if (clean.isEmpty) return null;
    try {
      final segments = Uri.parse(clean).pathSegments;
      if (segments.isEmpty) return null;
      final name = segments.last;
      // URL type : .../img/p/{docId}/{variant}/{subfolder}/{filename}
      // segments : [img, p, docId, variant, subfolder, filename]
      // Le subfolder est l'avant-dernier segment (index = length - 2).
      final subfolder = (segments.length >= 2) ? segments[segments.length - 2] : 'art';
      return fromName(name, subfolder: subfolder);
    } catch (_) {
      return null;
    }
  }

  /// URL distante reconstruite (la variante est lue dans le nom du fichier) :
  /// 504000522_univ_pnr_lg.jpg → https://cms-imgp.jw-cdn.org/img/p/504000522/univ/wpub/504000522_univ_pnr_lg.jpg
  /// 1102026537_rtol_sqs_lg.jpg → https://cms-imgp.jw-cdn.org/img/p/1102026537/rtol/art/1102026537_rtol_sqs_lg.jpg
  String get url => imageAssetUrl(nameFragment, subfolder: subfolder);

  /// Chemin local reconstruit : <dossier Tiles>/<NameFragment>
  String get localPath => imageAssetLocalPath(nameFragment);
}

String imageAssetUrl(String nameFragment, {String subfolder = 'art'}) {
  final parts = nameFragment.split('_');
  final docId = parts.first;
  // Variante du dossier : « univ » par défaut, « rtol » pour les langues de droite à gauche.
  final variant = parts.length > 1 ? parts[1] : 'univ';
  return '$kImageAssetHost/img/p/$docId/$variant/$subfolder/$nameFragment';
}

String imageAssetLocalPath(String nameFragment) => p.join(PathService().tilesDirectory.path, nameFragment);

/// Retourne l'id de l'image (créée si besoin). Un même fichier n'existe qu'une fois.
Future<int> upsertImageAsset(DatabaseExecutor db, ImageAssetData asset) async {
  await db.insert(
    'ImageAsset',
    {
      'NameFragment': asset.nameFragment,
      'MimeType': asset.mimeType,
      'Type': asset.type,
      'Subfolder': asset.subfolder,
    },
    conflictAlgorithm: ConflictAlgorithm.ignore,
  );

  final rows = await db.query(
    'ImageAsset',
    columns: ['ImageAssetId'],
    where: 'NameFragment = ?',
    whereArgs: [asset.nameFragment],
    limit: 1,
  );
  return rows.first['ImageAssetId'] as int;
}

/// Associe une image à un article OU à une nouveauté.
Future<void> linkImageAsset(DatabaseExecutor db, int imageAssetId, {int? articleId, int? whatsNewItemId}) async {
  await db.insert('ImageAssetMap', {
    'ImageAssetId': imageAssetId,
    'ArticleId': articleId,
    'WhatsNewItemId': whatsNewItemId,
  });
}

/// Supprime de la base (et des fichiers) les images qui ne sont plus associées à rien.
/// Une image encore utilisée par un article est conservée : seules celles que plus aucune ligne
/// n'utilise (typiquement après le remplacement des nouveautés) sont effacées de Tiles.
Future<void> deleteUnusedImageAssets(DatabaseExecutor db, Future<void> Function(String nameFragment) deleteFile) async {
  final unused = await db.rawQuery(
    'SELECT ImageAssetId, NameFragment FROM ImageAsset '
    'WHERE ImageAssetId NOT IN (SELECT ImageAssetId FROM ImageAssetMap)',
  );

  for (final row in unused) {
    await deleteFile(row['NameFragment'] as String);
    await db.delete('ImageAsset', where: 'ImageAssetId = ?', whereArgs: [row['ImageAssetId']]);
  }
}

/// Supprime les identités de contenu qui ne servent plus ni à un article ni à une nouveauté.
Future<void> deleteUnusedContentMaps(DatabaseExecutor db) async {
  await db.rawDelete(
    'DELETE FROM ContentMap WHERE ContentMapId NOT IN '
    '(SELECT ContentMapId FROM Article UNION SELECT ContentMapId FROM WhatsNewItem)',
  );
}

// ─────────────────────────────────────────────
//  Outils de performance
// ─────────────────────────────────────────────

/// Mettre à false pour couper tous les logs « ⏱ » de durée.
const bool kLogTimings = false;

void logTiming(String message) {
  // ignore: avoid_print
  if (kLogTimings) print(message);
}

/// Extrait de [html] le PREMIER élément portant la classe [className] (balise ouvrante, contenu et
/// balise fermante, en comptant les balises imbriquées de même nom). Permet de ne parser que
/// quelques Ko au lieu de toute la page jw.org. Retourne null si introuvable ou mal fermé : l'appelant
/// retombe alors sur le parsing de la page entière.
String? extractClassBlock(String html, String className) {
  final start = RegExp(
    '<([a-zA-Z][a-zA-Z0-9]*)\\b[^>]*\\sclass=["\'](?:[^"\']*\\s)?$className(?:\\s[^"\']*)?["\']',
  ).firstMatch(html);
  if (start == null) return null;

  final tag = start.group(1)!;
  final tokens = RegExp('<$tag\\b|</$tag\\s*>', caseSensitive: false);

  int depth = 0;
  for (final t in tokens.allMatches(html, start.start)) {
    depth += t.group(0)!.startsWith('</') ? -1 : 1;
    if (depth == 0) return html.substring(start.start, t.end);
  }
  return null;
}

// ─────────────────────────────────────────────
//  En-têtes HTTP (ETag / Last-Modified)
// ─────────────────────────────────────────────

/// En-tête HTTP Last-Modified d'une page distante (pas d'ETag).
class RemoteHeader {
  final String? lastModified;
  const RemoteHeader({this.lastModified});

  bool get hasValue => lastModified?.isNotEmpty ?? false;
}

/// Requête HEAD : lit le Last-Modified d'une page sans la télécharger.
Future<RemoteHeader> fetchRemoteHeader(String url) async {
  final response = await JwApi.httpHead(url);
  if (response == null || (response.statusCode ?? 500) >= 400) return const RemoteHeader();

  final modified = response.headers.value('last-modified');
  return RemoteHeader(lastModified: (modified != null && modified.isNotEmpty) ? modified : null);
}

/// La page distante a-t-elle changé depuis le dernier téléchargement réussi ?
/// Sans Last-Modified (distant ou mémorisé) on ne peut pas savoir → oui (on télécharge).
bool remoteHeaderChanged(RemoteHeader remote, String? storedLastModified) {
  if (remote.lastModified == null || storedLastModified == null) return true;
  return remote.lastModified != storedLastModified;
}

// ─────────────────────────────────────────────
//  Requête conditionnelle (1 seule requête au lieu de HEAD + GET)
// ─────────────────────────────────────────────

/// Résultat de [fetchPageIfChanged].
class PageFetch {
  /// false → la page n'a pas changé : rien à parser ni à enregistrer.
  final bool changed;

  /// La page téléchargée (seulement si [changed]).
  final Response? response;

  /// En-tête à mémoriser après un traitement réussi.
  final RemoteHeader header;

  const PageFetch({required this.changed, this.response, required this.header});
}

/// URLs dont le serveur a ignoré `If-Modified-Since` (réponse 200 identique) : pour celles-là on
/// revient à l'ancien chemin HEAD puis GET, jusqu'à la fin de la session.
final Set<String> _conditionalUnsupported = {};

RemoteHeader _headerOf(Response response) {
  final modified = response.headers.value('last-modified');
  return RemoteHeader(lastModified: (modified != null && modified.isNotEmpty) ? modified : null);
}

void _ensureOk(String url, Response response) {
  if (response.statusCode != 200) {
    throw Exception('Échec du chargement de $url (${response.statusCode})');
  }
}

/// Télécharge [url] seulement si la page a changé depuis [storedLastModified].
///
/// - Données locales + Last-Modified mémorisé → GET avec `If-Modified-Since` : le serveur répond
///   304 (quelques octets, page non retéléchargée) ou 200 (page changée) en UNE requête.
/// - Sinon (rien en base, ou jamais mémorisé) → simple GET.
/// - Serveur qui ignore l'en-tête conditionnel → détecté, puis ancien chemin HEAD + GET.
/// Lève une exception si la réponse n'est ni 304 ni 200.
Future<PageFetch> fetchPageIfChanged(
  String url, {
  required String? storedLastModified,
  required bool haveLocalData,
}) async {
  final stored = (storedLastModified != null && storedLastModified.isNotEmpty) ? storedLastModified : null;
  final canCompare = haveLocalData && stored != null;

  // Ancien chemin : le serveur n'a pas honoré If-Modified-Since.
  if (canCompare && _conditionalUnsupported.contains(url)) {
    final remote = await fetchRemoteHeader(url);
    if (!remoteHeaderChanged(remote, stored)) return PageFetch(changed: false, header: remote);

    final response = await JwApi.httpGet(url);
    _ensureOk(url, response);
    return PageFetch(changed: true, response: response, header: remote);
  }

  final headers = canCompare
      ? <String, String>{...Map<String, String>.from(ApiService.getHeaders()), 'If-Modified-Since': stored}
      : null;

  final response = await JwApi.httpGet(url, headers: headers);

  if (response.statusCode == 304) {
    logTiming('⏱ [HTTP] 304 Not Modified (page non retéléchargée)');
    return PageFetch(changed: false, header: RemoteHeader(lastModified: stored));
  }

  _ensureOk(url, response);
  final header = _headerOf(response);

  // 200 avec le même Last-Modified : le serveur a ignoré la condition (page déjà téléchargée pour rien).
  if (canCompare && header.lastModified == stored) {
    _conditionalUnsupported.add(url);
    logTiming('⏱ [HTTP] If-Modified-Since ignoré par le serveur → retour à HEAD + GET pour cette URL');
    return PageFetch(changed: false, header: header);
  }

  return PageFetch(changed: true, response: response, header: header);
}

// ─────────────────────────────────────────────
//  La base
// ─────────────────────────────────────────────

class WebContentDatabase {
  static final WebContentDatabase _instance = WebContentDatabase._internal();
  factory WebContentDatabase() => _instance;
  WebContentDatabase._internal();

  static const int _version = 2; // v2 : ImageAsset.Subfolder

  Database? _database;
  Future<Database>? _opening;

  /// Ouverte à la demande (une seule fois) puis gardée ouverte pendant toute la vie de l'app.
  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    return _opening ??= _openWithRetry().whenComplete(() => _opening = null);
  }

  /// Ferme la connexion SQLite et réinitialise le singleton pour forcer
  /// une recréation propre au prochain accès.
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// Supprime web_content.db (et ses fichiers -wal / -shm / -journal),
  /// ainsi que les images associées dans Tiles.
  /// Aucune réouverture ici : le fichier n'existe plus tant que [database] n'est pas rappelé
  /// (la base sera alors recréée vide).
  Future<void> deleteDatabase() async {
    final path = getWebContentDatabasePath();
    final mainFile = File(path);

    // 1. Récupère les noms d'images AVANT de supprimer la base (best effort, hors Web),
    //    seulement si le fichier existe (sinon l'ouverture le recréerait).
    final imageNames = <String>[];
    if (!isWeb() && await mainFile.exists()) {
      try {
        final db = await database;
        final rows = await db.query('ImageAsset', columns: ['NameFragment']);
        imageNames.addAll(rows.map((r) => r['NameFragment'] as String));
      } catch (_) {}
    }

    // 2. Ferme la base pour libérer le verrou.
    await close();

    // 3. Supprime la base (sqflite gère IndexedDB sur Web + fichiers -wal/-shm/-journal sur Mobile/Desktop).
    await databaseFactory.deleteDatabase(path);

    // Double sécurité sur Mobile/Desktop si un fichier résiduel subsiste
    if (!isWeb()) {
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        final file = File('$path$suffix');
        if (await file.exists()) {
          await file.delete();
        }
      }

      if (await mainFile.exists()) {
        throw Exception('web_content.db est toujours présent après suppression ($path)');
      }

      // 4. Supprime les images devenues orphelines.
      for (final name in imageNames) {
        try {
          final file = File(imageAssetLocalPath(name));
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
    }
  }

  /// Un autre processus (ex. un ancien everary.exe resté ouvert après un hot restart / crash)
  /// peut tenir le fichier quelques secondes : on réessaie avant d'abandonner.
  Future<Database> _openWithRetry({int maxAttempts = 5}) async {
    for (int attempt = 1; ; attempt++) {
      try {
        return await _open();
      } catch (e) {
        final locked = e.toString().contains('database is locked');
        if (!locked || attempt >= maxAttempts) rethrow;
        await Future.delayed(Duration(milliseconds: 500 * attempt));
      }
    }
  }

  Future<Database> _open() async {
    final openSw = Stopwatch()..start();
    final db = await openDatabase(
      getWebContentDatabasePath(),
      version: _version,
      onConfigure: (db) async {
        // En premier : attend jusqu'à 5 s qu'un verrou se libère au lieu d'échouer tout de suite
        // (« database is locked », code 5).
        await db.rawQuery('PRAGMA busy_timeout = 5000');
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // v1 -> v2 : ajout de Subfolder (art, wpub...) pour reconstruire l'URL des images.
        if (oldVersion < 2) {
          final cols = await db.rawQuery('PRAGMA table_info(ImageAsset)');
          final hasSubfolder = cols.any((c) => c['name'] == 'Subfolder');
          if (!hasSubfolder) {
            await db.execute("ALTER TABLE ImageAsset ADD COLUMN Subfolder TEXT NOT NULL DEFAULT 'art'");
          }
        }
      },
    );

    _database = db;
    logTiming('⏱ [web_content.db] ouverte en ${openSw.elapsedMilliseconds} ms');
    return db;
  }

  /// Schéma complet (aussi utilisé par l'export des articles).
  static Future<void> _createLanguageTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS Language (
        Symbol TEXT PRIMARY KEY,
        Locale TEXT,
        Vernacular TEXT,
        Name TEXT,
        IsLanguagePair INTEGER NOT NULL DEFAULT 0,
        IsSignLanguage INTEGER NOT NULL DEFAULT 0,
        IsRtl INTEGER NOT NULL DEFAULT 0,
        LastModifiedArticle TEXT,
        LastModifiedWhatsNews TEXT
      )
    ''');
  }

  static Future<void> createSchema(Database db) async {
    await _createLanguageTable(db);

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ContentMap (
        ContentMapId INTEGER PRIMARY KEY AUTOINCREMENT,
        LanguageSymbol TEXT NOT NULL,
        KeySymbol TEXT NOT NULL DEFAULT '',
        IssueTagNumber INTEGER NOT NULL DEFAULT 0,
        MepsDocumentId INTEGER NOT NULL DEFAULT 0,
        Type TEXT NOT NULL DEFAULT '',
        UNIQUE (LanguageSymbol, KeySymbol, IssueTagNumber, MepsDocumentId, Type)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS Article (
        ArticleId INTEGER PRIMARY KEY AUTOINCREMENT,
        ContentMapId INTEGER NOT NULL,
        ContextTitle TEXT,
        Title TEXT,
        Description TEXT,
        Timestamp TEXT,
        Content TEXT,
        ButtonText TEXT,
        Theme TEXT,
        HasVideo INTEGER DEFAULT 0,
        MepsDocumentClass INTEGER,
        FOREIGN KEY (ContentMapId) REFERENCES ContentMap (ContentMapId)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS WhatsNewItem (
        WhatsNewItemId INTEGER PRIMARY KEY AUTOINCREMENT,
        ContentMapId INTEGER NOT NULL,
        ContextTitle TEXT,
        Title TEXT,
        Description TEXT,
        Timestamp TEXT,
        Content TEXT DEFAULT '',
        MepsDocumentClass INTEGER,
        FOREIGN KEY (ContentMapId) REFERENCES ContentMap (ContentMapId)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ImageAsset (
        ImageAssetId INTEGER PRIMARY KEY AUTOINCREMENT,
        NameFragment TEXT NOT NULL UNIQUE,
        MimeType TEXT NOT NULL,
        Type TEXT NOT NULL DEFAULT '',
        Subfolder TEXT NOT NULL DEFAULT 'art'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ImageAssetMap (
        ImageAssetMapId INTEGER PRIMARY KEY AUTOINCREMENT,
        ImageAssetId INTEGER NOT NULL,
        ArticleId INTEGER,
        WhatsNewItemId INTEGER,
        FOREIGN KEY (ImageAssetId) REFERENCES ImageAsset (ImageAssetId) ON DELETE CASCADE,
        FOREIGN KEY (ArticleId) REFERENCES Article (ArticleId) ON DELETE CASCADE,
        FOREIGN KEY (WhatsNewItemId) REFERENCES WhatsNewItem (WhatsNewItemId) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS IdxArticleContent ON Article (ContentMapId, Timestamp)');
    await db.execute('CREATE INDEX IF NOT EXISTS IdxWhatsNewContent ON WhatsNewItem (ContentMapId)');
    await db.execute('CREATE INDEX IF NOT EXISTS IdxImageMapArticle ON ImageAssetMap (ArticleId)');
    await db.execute('CREATE INDEX IF NOT EXISTS IdxImageMapWhatsNew ON ImageAssetMap (WhatsNewItemId)');
    await db.execute('CREATE INDEX IF NOT EXISTS IdxImageMapAsset ON ImageAssetMap (ImageAssetId)');
  }

  // ── Language ────────────────────────────────

  Future<Map<String, Object?>?> languageRow(String symbol) async {
    final db = await database;
    final rows = await db.query('Language', where: 'Symbol = ?', whereArgs: [symbol], limit: 1);
    return rows.firstOrNull;
  }

  /// Enregistre la langue (infos comme pour les médias) et les en-têtes de la page téléchargée.
  /// [articles] = true : page des articles ; false : page des nouveautés.
  Future<void> saveLanguageHeader(MepsLanguage language, RemoteHeader header, {required bool articles}) async {
    final db = await database;

    await db.insert(
      'Language',
      {'Symbol': language.symbol},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    await db.update(
      'Language',
      {
        'Locale': language.primaryIetfCode,
        'Vernacular': language.vernacularName,
        'Name': language.vernacularName,
        'IsLanguagePair': 0,
        'IsSignLanguage': language.isSignLanguage ? 1 : 0,
        'IsRtl': language.isRtl ? 1 : 0,
        if (articles) 'LastModifiedArticle': header.lastModified else 'LastModifiedWhatsNews': header.lastModified,
      },
      where: 'Symbol = ?',
      whereArgs: [language.symbol],
    );
  }
}

// ─────────────────────────────────────────────
//  Articles « à plat » (migration, export, import)
// ─────────────────────────────────────────────

/// Un article indépendant du schéma : champs, identité et images.
class ArticleRecord {
  final Map<String, Object?> fields;
  final ContentKey key;
  final List<ImageAssetData> images;

  const ArticleRecord({required this.fields, required this.key, required this.images});
}

/// Colonnes d'Article (hors identité et images) recopiées telles quelles.
const List<String> _articleFieldNames = [
  'ContextTitle', 'Title', 'Description', 'Timestamp', 'Content',
  'ButtonText', 'Theme', 'HasVideo', 'MepsDocumentClass',
];

/// Lit tous les articles d'une base, au NOUVEAU schéma (web_content.db, export) ou à l'ANCIEN
/// (articles.db : table Image avec chemins, colonnes LanguageSymbol / KeySymbol... dans Article).
Future<List<ArticleRecord>> readArticleRecords(Database src) async {
  final tables = (await src.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'"))
      .map((r) => r['name'] as String)
      .toSet();
  if (!tables.contains('Article')) return const [];

  final bool isNewSchema = tables.contains('ImageAsset');

  if (isNewSchema) {
    // Les exports d'une version précédente ont encore la colonne IssueDate (texte).
    final cmColumns = (await src.rawQuery('PRAGMA table_info(ContentMap)')).map((r) => r['name']).toSet();
    final issueColumn = cmColumns.contains('IssueTagNumber') ? 'IssueTagNumber' : 'IssueDate';

    final rows = await src.rawQuery('''
      SELECT a.*, cm.LanguageSymbol, cm.KeySymbol, cm.$issueColumn AS CmIssue, cm.MepsDocumentId AS CmDocId, cm.Type AS CmType
      FROM Article a
      JOIN ContentMap cm ON cm.ContentMapId = a.ContentMapId
      ORDER BY a.Timestamp ASC
    ''');

    final imageRows = await src.rawQuery('''
      SELECT m.ArticleId, ia.NameFragment, ia.Type, ia.Subfolder
      FROM ImageAssetMap m
      JOIN ImageAsset ia ON ia.ImageAssetId = m.ImageAssetId
      WHERE m.ArticleId IS NOT NULL
    ''');
    final imagesByArticle = groupBy(imageRows, (r) => parseDatabaseInt(r['ArticleId']));

    return rows.map((row) {
      final docId = parseDatabaseInt(row['CmDocId']) ?? 0;
      return ArticleRecord(
        fields: {for (final name in _articleFieldNames) name: row[name]},
        key: ContentKey(
          languageSymbol: row['LanguageSymbol'] as String? ?? '',
          keySymbol: row['KeySymbol'] as String? ?? '',
          issueTagNumber: normalizeIssueTagNumber(row['CmIssue']),
          mepsDocumentId: docId == 0 ? null : docId,
          type: row['CmType'] as String? ?? '',
        ),
        images: [
          for (final img in imagesByArticle[parseDatabaseInt(row['ArticleId'])] ?? const <Map<String, Object?>>[])
            ImageAssetData.fromName(
              img['NameFragment'] as String,
              fallbackType: img['Type'] as String?,
              subfolder: (img['Subfolder'] as String?) ?? 'art',
            ),
        ].whereType<ImageAssetData>().toList(),
      );
    }).toList();
  }

  // Ancien schéma
  final rows = await src.query('Article', orderBy: 'Timestamp ASC');
  final imageRows = tables.contains('Image') ? await src.query('Image') : const <Map<String, Object?>>[];
  final imagesByArticle = groupBy(imageRows, (r) => parseDatabaseInt(r['ArticleId']));

  return rows.map((row) {
    return ArticleRecord(
      fields: {for (final name in _articleFieldNames) name: row[name]},
      key: ContentKey(
        languageSymbol: row['LanguageSymbol'] as String? ?? '',
        keySymbol: row['KeySymbol'] as String? ?? '',
        issueTagNumber: normalizeIssueTagNumber(row['IssueDate']),
        mepsDocumentId: parseDatabaseInt(row['MepsDocumentId']),
        type: row['Type'] as String? ?? '',
      ),
      images: [
        for (final img in imagesByArticle[parseDatabaseInt(row['ArticleId'])] ?? const <Map<String, Object?>>[])
          ImageAssetData.fromName(
            p.basename(img['Path'] as String? ?? ''),
            fallbackType: img['Type'] as String?,
          ),
      ].whereType<ImageAssetData>().toList(),
    );
  }).toList();
}

/// Insère un article (identité, ligne Article, images). Retourne l'ArticleId créé.
Future<int> insertArticleRecord(DatabaseExecutor db, ArticleRecord record) async {
  final contentMapId = await upsertContentMap(db, record.key);

  final articleId = await db.insert('Article', {
    'ContentMapId': contentMapId,
    ...record.fields,
  });

  for (final image in record.images) {
    final imageAssetId = await upsertImageAsset(db, image);
    await linkImageAsset(db, imageAssetId, articleId: articleId);
  }
  return articleId;
}