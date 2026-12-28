import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:html/parser.dart' as html_parser;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/web_content_database.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/services/app_data_service.dart';

// Articles de la page d'accueil de jw.org. Base : web_content.db (voir WebContentDatabase) ;
// les nouveautés sont dans whats_new_service.dart.

// ─────────────────────────────────────────────
//  Modèle Article
// ─────────────────────────────────────────────

class ArticleImage {
  final int? imageId;
  final String path;
  final String type; // 'lss' | 'lsr' | 'pnr'

  const ArticleImage({this.imageId, required this.path, required this.type});

}

class Article {
  final int? articleId;
  final String contextTitle;
  final String title;
  final String description;
  final String timestamp;
  final String content;
  final String buttonText;
  final String theme;
  final String languageSymbol;
  final bool hasVideo;
  /// Symbole de la publication (classe CSS « pub-xxx » → « xxx »), ex. « mrt ».
  final String keySymbol;
  /// Id du document MEPS (classe CSS « docId-xxx »). Null si inconnu.
  final int? mepsDocumentId;
  /// Classe du document MEPS (classe CSS « docClass-xxx »). Null si inconnue.
  final int? mepsDocumentClass;
  /// Numéro de la publication au format du catalogue (classe CSS « iss-202702 » → 20270200). 0 si absent.
  final int issueTagNumber;
  /// Type du document (classe CSS) : « PublicationArticle », « PublicationIssue », « NewsArticlePage »...
  final String type;
  final ArticleImage? imageLss;
  final ArticleImage? imageLsr;
  final ArticleImage? imagePnr;

  const Article({
    this.articleId,
    required this.contextTitle,
    required this.title,
    required this.description,
    required this.timestamp,
    this.content = '',
    required this.buttonText,
    required this.theme,
    required this.languageSymbol,
    required this.hasVideo,
    this.keySymbol = '',
    this.mepsDocumentId,
    this.mepsDocumentClass,
    this.issueTagNumber = 0,
    this.type = '',
    this.imageLss,
    this.imageLsr,
    this.imagePnr,
  });

  /// Lien jw.org reconstruit à partir de l'identité du contenu (aucune colonne Link en base) :
  String get link => contentLink(
        languageSymbol: languageSymbol,
        keySymbol: keySymbol,
        issueTagNumber: issueTagNumber,
        mepsDocumentId: mepsDocumentId,
      );

  ContentKey get contentKey => ContentKey(
        languageSymbol: languageSymbol,
        keySymbol: keySymbol,
        issueTagNumber: issueTagNumber,
        mepsDocumentId: mepsDocumentId,
        type: type,
      );

  // ── Depuis la BDD ──────────────────────────

  factory Article.fromDb(Map<String, dynamic> row) {
    final int docId = parseDatabaseInt(row['MepsDocumentId']) ?? 0;
    return Article(
    articleId:    parseDatabaseInt(row['ArticleId']),
    contextTitle: row['ContextTitle'] as String? ?? '',
    title:        row['Title'] as String? ?? '',
    description:  row['Description'] as String? ?? '',
    timestamp:    row['Timestamp'] as String? ?? '',
    content:      row['Content'] as String? ?? '',
    buttonText:   row['ButtonText'] as String? ?? '',
    theme:        row['Theme'] as String? ?? '',
    languageSymbol: row['LanguageSymbol'] as String? ?? '',
    hasVideo:     (parseDatabaseInt(row['HasVideo']) ?? 0) == 1,
    keySymbol:    row['KeySymbol'] as String? ?? '',
    mepsDocumentId:    docId == 0 ? null : docId,
    mepsDocumentClass: parseDatabaseInt(row['MepsDocumentClass']),
    issueTagNumber: parseDatabaseInt(row['IssueTagNumber']) ?? 0,
    type:         row['Type'] as String? ?? '',
    imageLss: _imageFrom(row['ImageLss'], 'lss'),
    imageLsr: _imageFrom(row['ImageLsr'], 'lsr'),
    imagePnr: _imageFrom(row['ImagePnr'], 'pnr'),
    );
  }

  /// [nameFragment] = nom de fichier (« 502000302_univ_lss_lg.jpg ») ; le chemin local est
  /// reconstruit : <dossier Tiles>/<nom de fichier>.
  static ArticleImage? _imageFrom(dynamic nameFragment, String type) {
    final s = nameFragment as String?;
    return (s != null && s.isNotEmpty) ? ArticleImage(path: imageAssetLocalPath(s), type: type) : null;
  }

  // ── Depuis le HTML parsé ──────────────────

  factory Article.fromHtml({
    required _ParsedBillboard billboard,
    required String languageSymbol,
    ArticleImage? imageLss,
    ArticleImage? imageLsr,
    ArticleImage? imagePnr,
  }) => Article(
    contextTitle:   billboard.contextTitle,
    title:          billboard.title,
    description:    billboard.description,
    timestamp:      _nowUtc(),
    buttonText:     billboard.buttonText,
    theme:          billboard.theme,
    languageSymbol: languageSymbol,
    hasVideo:       billboard.hasVideo,
    keySymbol:      billboard.keySymbol,
    mepsDocumentId:    billboard.mepsDocumentId,
    mepsDocumentClass: billboard.mepsDocumentClass,
    issueTagNumber: billboard.issueTagNumber,
    type: billboard.type,
    imageLss: imageLss,
    imageLsr: imageLsr,
    imagePnr: imagePnr,
  );

  // ── Persistance ───────────────────────────

  /// Sauvegarde l'article, son identité (ContentMap) et ses images (ImageAsset + ImageAssetMap).
  /// Retourne l'article avec son id.
  Future<Article> saveToDb(Database db) async {
    late final int id;

    await db.transaction((txn) async {
      final contentMapId = await upsertContentMap(txn, contentKey);

      id = await txn.insert('Article', {
        'ContentMapId':      contentMapId,
        'ContextTitle':      contextTitle,
        'Title':             title,
        'Description':       description,
        'Timestamp':         timestamp,
        'Content':           content,
        'ButtonText':        buttonText,
        'Theme':             theme,
        'HasVideo':          hasVideo ? 1 : 0,
        'MepsDocumentClass': mepsDocumentClass,
      });

      for (final image in [imageLss, imageLsr, imagePnr].whereType<ArticleImage>()) {
        final asset = ImageAssetData.fromName(p.basename(image.path), fallbackType: image.type);
        if (asset == null) continue;
        final assetId = await upsertImageAsset(txn, asset);
        await linkImageAsset(txn, assetId, articleId: id);
      }
    });

    return _withId(id);
  }

  Future<void> updateTimestamp(Database db) => db.update(
    'Article',
    {'Timestamp': timestamp},
    where: 'ArticleId = ?',
    whereArgs: [articleId],
  );

  // ── Comparaison de contenu ────────────────

  bool hasSameContentAs(Article other) =>
      title        == other.title &&
      contextTitle == other.contextTitle &&
      description  == other.description &&
      buttonText   == other.buttonText &&
      theme        == other.theme &&
      hasVideo     == other.hasVideo;

  // ── Helpers ───────────────────────────────

  Article _withId(int id) => copyWith(articleId: id);

  Article withTimestamp(String ts) => copyWith(timestamp: ts);

  Article copyWith({
    int? articleId,
    String? timestamp,
    String? keySymbol,
    int? mepsDocumentId,
    int? mepsDocumentClass,
    int? issueTagNumber,
    String? type,
  }) => Article(
    articleId:      articleId ?? this.articleId,
    contextTitle:   contextTitle,
    title:          title,
    description:    description,
    timestamp:      timestamp ?? this.timestamp,
    content:        content,
    buttonText:     buttonText,
    theme:          theme,
    languageSymbol: languageSymbol,
    hasVideo:       hasVideo,
    keySymbol:         keySymbol ?? this.keySymbol,
    mepsDocumentId:    mepsDocumentId ?? this.mepsDocumentId,
    mepsDocumentClass: mepsDocumentClass ?? this.mepsDocumentClass,
    issueTagNumber:    issueTagNumber ?? this.issueTagNumber,
    type:              type ?? this.type,
    imageLss:       imageLss,
    imageLsr:       imageLsr,
    imagePnr:       imagePnr,
  );

  /// Compatibilité avec l'ancien code qui utilisait des Map<String, dynamic>
  Map<String, dynamic> toMap() => {
    'ArticleId':    articleId,
    'ContextTitle': contextTitle,
    'Title':        title,
    'Description':  description,
    'Timestamp':    timestamp,
    'Link':         link,
    'Content':      content,
    'ButtonText':   buttonText,
    'Theme':        theme,
    'LanguageSymbol': languageSymbol,
    'HasVideo':     hasVideo ? 1 : 0,
    'KeySymbol':         keySymbol,
    'MepsDocumentId':    mepsDocumentId,
    'MepsDocumentClass': mepsDocumentClass,
    'IssueTagNumber':    issueTagNumber,
    'Type':              type,
    'ImagePathLss': imageLss?.path ?? '',
    'ImagePathLsr': imageLsr?.path ?? '',
    'ImagePathPnr': imagePnr?.path ?? '',
  };

  static String _nowUtc() =>
      DateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'").format(DateTime.now().toUtc());
}

// ─────────────────────────────────────────────
//  Parser HTML interne
// ─────────────────────────────────────────────

class _ParsedBillboard {
  final String contextTitle;
  final String title;
  final String description;
  final String link;
  final String fullLink;
  final String buttonText;
  final String theme;
  final bool hasVideo;
  final String keySymbol;
  final int? mepsDocumentId;
  final int? mepsDocumentClass;
  final int issueTagNumber;
  final String type;
  final String imageUrlLss;
  final String imageUrlLsr;
  final String imageUrlPnr;

  const _ParsedBillboard({
    required this.contextTitle,
    required this.title,
    required this.description,
    required this.link,
    required this.fullLink,
    required this.buttonText,
    required this.theme,
    required this.hasVideo,
    required this.keySymbol,
    required this.mepsDocumentId,
    required this.mepsDocumentClass,
    required this.issueTagNumber,
    required this.type,
    required this.imageUrlLss,
    required this.imageUrlLsr,
    required this.imageUrlPnr,
  });

  /// Construit depuis les champs extraits par [_extractBillboardFields].
  factory _ParsedBillboard.fromFields(Map<String, Object?> f) {
    final link = f['link'] as String;
    return _ParsedBillboard(
      contextTitle: f['contextTitle'] as String,
      title: f['title'] as String,
      description: f['description'] as String,
      link: link,
      fullLink: JwApi.jwOrgUrl(ietfCode: link),
      buttonText: f['buttonText'] as String,
      theme: f['theme'] as String,
      hasVideo: f['hasVideo'] as bool,
      keySymbol: f['keySymbol'] as String,
      mepsDocumentId: f['mepsDocumentId'] as int?,
      mepsDocumentClass: f['mepsDocumentClass'] as int?,
      issueTagNumber: f['issueTagNumber'] as int,
      type: f['type'] as String,
      imageUrlLss: f['imageUrlLss'] as String,
      imageUrlLsr: f['imageUrlLsr'] as String,
      imageUrlPnr: f['imageUrlPnr'] as String,
    );
  }
}

/// Exécuté dans un isolate (compute) : parser toute la page d'accueil de jw.org
/// sur le thread UI provoquait des saccades au démarrage. Ne renvoie que des
/// types simples (String / bool) et n'utilise aucun singleton de l'app.
Map<String, Object?>? _extractBillboardFields(String body) {
  final el = html_parser.parse(body).querySelector('.billboard');
  if (el == null) return null;

  String imageUrl(String cls) {
    final style = el.querySelector('$cls .billboard-media-image')?.attributes['style'] ?? '';
    return RegExp(r'url\(([^)]+)\)').firstMatch(style)?.group(1) ?? '';
  }

  final theme = (el.attributes['class'] ?? '')
      .split(' ')
      .firstWhere((c) => c != 'billboard', orElse: () => '');

  // Classes du lien : « pub-mrt docId-501100133 docClass-142 PublicationArticle »
  final linkClasses = (el.querySelector('a.billboardButton')?.attributes['class'] ??
          el.querySelector('.billboardTitle a')?.attributes['class'] ??
          '')
      .split(RegExp(r'\s+'));

  String? classValue(String prefix) {
    for (final c in linkClasses) {
      if (c.startsWith(prefix) && c.length > prefix.length) {
        return c.substring(prefix.length);
      }
    }
    return null;
  }

  return {
    'keySymbol': classValue('pub-') ?? '',
    'mepsDocumentId': int.tryParse(classValue('docId-') ?? ''),
    'mepsDocumentClass': int.tryParse(classValue('docClass-') ?? ''),
    // « iss-202601 » → 20260100 (format du catalogue)
    'issueTagNumber': normalizeIssueTagNumber(classValue('iss-')),
    'type': linkClasses.firstWhere(kDocumentTypes.contains, orElse: () => ''),
    'contextTitle': el.querySelector('.contextTitle')?.text.trim() ?? '',
    'title': el.querySelector('.billboardTitle a')?.text.trim() ?? '',
    'description': el.querySelector('.billboardDescription p')?.text.trim() ?? '',
    'link': el.querySelector('.billboardTitle a')?.attributes['href'] ?? '',
    'buttonText': el.querySelector('.billboardButton .buttonText')?.text.trim() ?? '',
    'theme': theme,
    'hasVideo': el.querySelector('.hasVideo') != null,
    'imageUrlLss': imageUrl('.lss'),
    'imageUrlLsr': imageUrl('.lsr'),
    'imageUrlPnr': imageUrl('.pnr'),
  };
}

// ─────────────────────────────────────────────
//  fetchArticles
// ─────────────────────────────────────────────

/// Affiche tout de suite les articles déjà en base (aucun réseau, requête ultra rapide).
/// Limité aux 4 plus récents (carrousel de la page d'accueil).
Future<void> loadLocalArticles(MepsLanguage language) async {
  final db = await WebContentDatabase().database;
  AppDataService().articles.value = await _loadLocalArticles(db, language.symbol);
}

/// Retourne TOUS les articles enregistrés pour la langue, du plus récent
/// au plus ancien (utilisé par la page « tous les articles »).
Future<List<Article>> loadAllArticles(MepsLanguage language) async {
  final db = await WebContentDatabase().database;
  return _loadLocalArticles(db, language.symbol, limit: null);
}

/// true : un NOUVEL article s'affiche tout de suite (texte), ses images arrivent ensuite, sans attendre
/// leur téléchargement (jusqu'à ~0,8 s gagnées). false : ancien comportement (tout d'un coup).
const bool _kShowArticleBeforeImages = true;

/// ⏱ Mesure et affiche la durée de chaque étape (à retirer une fois le problème trouvé).
Future<T> _timedA<T>(String label, Future<T> Function() action) async {
  final sw = Stopwatch()..start();
  try {
    final result = await action();
    logTiming('⏱ [Articles] $label : ${sw.elapsedMilliseconds} ms');
    return result;
  } catch (_) {
    logTiming('⏱ [Articles] $label : ÉCHEC après ${sw.elapsedMilliseconds} ms');
    rethrow;
  }
}

/// Récupération en ligne. [publishLocal] = false si loadLocalArticles a déjà
/// été appelé (évite de republier la même liste).
/// Article mis en avant sur l'accueil de jw.org, sans passer par les bases de données
/// (vérification en arrière-plan). Null si la page n'en a pas.
Future<Map<String, Object?>?> fetchBillboardFields(String languageSymbol) async {
  // Le lien « finder » sans document mène à l'accueil de la langue
  final page = await fetchPageIfChanged(
    'https://www.jw.org/finder?wtlocale=$languageSymbol',
    storedLastModified: null,
    haveLocalData: false,
  );
  if (!page.changed) return null;
  final dynamic data = page.response!.data;
  final String body = data is String ? data : utf8.decode(data as List<int>);
  final block = extractClassBlock(body, 'billboard');
  final fields = _extractBillboardFields(block ?? body);
  return fields == null || (fields['title'] as String).isEmpty ? null : fields;
}

Future<void> fetchArticles(MepsLanguage language, {bool publishLocal = true}) async {
  final total = Stopwatch()..start();
  try {
    await _fetchArticlesImpl(language, publishLocal: publishLocal);
  } finally {
    logTiming('⏱ [Articles] TOTAL fetchArticles : ${total.elapsedMilliseconds} ms');
  }
}

Future<void> _fetchArticlesImpl(MepsLanguage language, {bool publishLocal = true}) async {
  final db = await _timedA('ouverture web_content.db', () => WebContentDatabase().database);

  // 1. Chargement local
  final localArticles = await _timedA('lecture locale', () => _loadLocalArticles(db, language.symbol));
  if (publishLocal) AppDataService().articles.value = localArticles;

  if (!await _timedA('test connexion internet', () => hasInternetConnection())) return;

  // 2. Vérification de l'en-tête (HEAD) : si la page jw.org n'a pas changé depuis le dernier
  // téléchargement réussi (colonne LastModifiedArticle de Language) et qu'on a déjà des articles,
  // on ne la retélécharge pas.
  final jwOrgApiLink = JwApi.jwOrgUrl(
    ietfCode: language.primaryIetfCode ?? language.isoAlpha2Code ?? language.isoAlpha3Code ?? '',
  );
  final stored = await _timedA('languageRow', () => WebContentDatabase().languageRow(language.symbol));

  // UNE seule requête : GET avec If-Modified-Since (304 si inchangée, sinon la page) au lieu de
  // HEAD puis GET. Aucune donnée locale → simple GET.
  final page = await _timedA('requête jw.org (conditionnelle)', () => fetchPageIfChanged(
        jwOrgApiLink,
        storedLastModified: stored?['LastModifiedArticle'] as String?,
        haveLocalData: localArticles.isNotEmpty,
      ));
  if (!page.changed) return;

  // 3. Scraping jw.org (parsing dans un isolate)
  final response = page.response!;
  final remote = page.header;

  final dynamic data = response.data;
  final String body = data is String ? data : utf8.decode(data as List<int>);

  // Parser la page jw.org ENTIÈRE dans un isolate coûtait ~1 s (copie de la page + DOM complet).
  // On isole d'abord le seul bloc « billboard » (quelques Ko) et on le parse tout de suite,
  // sans isolate. Si le bloc n'est pas trouvé / incomplet, on retombe sur l'ancien chemin.
  final fields = await _timedA('parsing HTML', () async {
    final slice = extractClassBlock(body, 'billboard');
    if (slice != null) {
      final quick = _extractBillboardFields(slice);
      if (quick != null && (quick['title'] as String).isNotEmpty) return quick;
    }
    return compute(_extractBillboardFields, body);
  });
  if (fields == null) return;
  final billboard = _ParsedBillboard.fromFields(fields);

  // 4. Comparaison avec le cache local
  // Un article est « le même » seulement si le texte ET les images sont identiques :
  // si seule l'image change sur jw.org, on crée un nouvel article.
  Article? matching = localArticles.firstWhereOrNull(
    (a) => a.title        == billboard.title &&
            a.contextTitle == billboard.contextTitle &&
            a.description  == billboard.description &&
            a.buttonText   == billboard.buttonText &&
            a.theme        == billboard.theme &&
            a.hasVideo     == billboard.hasVideo &&
            _sameImage(a.imageLss, billboard.imageUrlLss) &&
            _sameImage(a.imageLsr, billboard.imageUrlLsr) &&
            _sameImage(a.imagePnr, billboard.imageUrlPnr),
  );

  // Anciens articles (identité incomplète : sans document, sans type...) : on complète la ligne
  // existante avec les infos du billboard actuel (nouvelle identité dans ContentMap).
  if (matching != null &&
      ((matching.mepsDocumentId == null && billboard.mepsDocumentId != null) ||
       (matching.type.isEmpty && billboard.type.isNotEmpty))) {
    final filled = matching.copyWith(
      keySymbol: billboard.keySymbol,
      mepsDocumentId: billboard.mepsDocumentId,
      mepsDocumentClass: billboard.mepsDocumentClass,
      issueTagNumber: billboard.issueTagNumber,
      type: billboard.type,
    );
    final filledId = matching.articleId;

    final contentMapId = await upsertContentMap(db, filled.contentKey);
    await db.update(
      'Article',
      {
        'ContentMapId': contentMapId,
        'MepsDocumentClass': filled.mepsDocumentClass,
      },
      where: 'ArticleId = ?',
      whereArgs: [matching.articleId],
    );
    AppDataService().articles.value = AppDataService()
        .articles
        .value
        .map((a) => a.articleId == filledId ? filled : a)
        .toList();
    matching = filled;
  }

  if (matching == null) {
    // Nouvel article → téléchargement images + insertion BDD
    final tilesDir = PathService().tilesDirectory;

    // Affichage immédiat : l'article (texte seul) est publié avant le téléchargement des images.
    // Il n'est PAS encore en base : la base reçoit l'article avec ses images une fois celles-ci
    // téléchargées (comme avant), pour qu'une interruption ne laisse jamais d'article sans images.
    Article? preview;
    if (_kShowArticleBeforeImages) {
      preview = Article.fromHtml(billboard: billboard, languageSymbol: language.symbol);
      AppDataService().articles.value = [preview, ...AppDataService().articles.value];
    }

    final paths = await _timedA('téléchargement des 3 images (en parallèle)', () => Future.wait([
      _timedA('  image lss', () => _downloadImage(billboard.imageUrlLss, tilesDir)),
      _timedA('  image lsr', () => _downloadImage(billboard.imageUrlLsr, tilesDir)),
      _timedA('  image pnr', () => _downloadImage(billboard.imageUrlPnr, tilesDir)),
    ]));

    final newArticle = Article.fromHtml(
      billboard:      billboard,
      languageSymbol: language.symbol,
      imageLss: paths[0].isNotEmpty ? ArticleImage(path: paths[0], type: 'lss') : null,
      imageLsr: paths[1].isNotEmpty ? ArticleImage(path: paths[1], type: 'lsr') : null,
      imagePnr: paths[2].isNotEmpty ? ArticleImage(path: paths[2], type: 'pnr') : null,
    );

    final saved = await _timedA('saveToDb', () => newArticle.saveToDb(db));

    // L'aperçu est remplacé par l'article complet (avec id et images). Si la liste a été remplacée
    // entre-temps (changement de langue...), on n'y ajoute rien : l'article est en base.
    final current = AppDataService().articles.value;
    if (preview == null) {
      AppDataService().articles.value = [saved, ...current];
    }
    else if (current.any((a) => identical(a, preview))) {
      AppDataService().articles.value = current.map((a) => identical(a, preview) ? saved : a).toList();
    }
  } else if (!matching.hasSameContentAs(
    Article.fromHtml(billboard: billboard, languageSymbol: language.symbol),
  ) || localArticles.first.articleId != matching.articleId) {
    // Article existant qui remonte en tête
    final matchedId = matching.articleId;
    final updated = matching.withTimestamp(Article._nowUtc());
    await _timedA('updateTimestamp', () => updated.updateTimestamp(db));

    final list = AppDataService().articles.value
        .where((m) => m.articleId != matchedId)
        .toList();

    AppDataService().articles.value = [updated, ...list];
  }

  // Tout s'est bien passé : en-têtes mémorisés pour le prochain démarrage.
  await _timedA('saveLanguageHeader', () => WebContentDatabase().saveLanguageHeader(language, remote, articles: true));
}

// ─────────────────────────────────────────────
//  Helpers privés
// ─────────────────────────────────────────────

/// [limit] = null → aucun plafond (tous les articles).
/// Les images sont retrouvées par ImageAssetMap + ImageAsset (nom de fichier ; chemin local reconstruit).
Future<List<Article>> _loadLocalArticles(Database db, String langSymbol, {int? limit = 4}) async {
  String image(String type) => """
      (SELECT ia.NameFragment
         FROM ImageAssetMap m
         JOIN ImageAsset ia ON ia.ImageAssetId = m.ImageAssetId
        WHERE m.ArticleId = a.ArticleId AND ia.Type = '$type'
        LIMIT 1)""";

  final rows = await db.rawQuery('''
    SELECT a.ArticleId, a.ContextTitle, a.Title, a.Description, a.Timestamp, a.Content,
           a.ButtonText, a.Theme, a.HasVideo, a.MepsDocumentClass,
           cm.LanguageSymbol, cm.KeySymbol, cm.IssueTagNumber, cm.MepsDocumentId, cm.Type,
           ${image('lss')} AS ImageLss,
           ${image('lsr')} AS ImageLsr,
           ${image('pnr')} AS ImagePnr
    FROM Article a
    JOIN ContentMap cm ON cm.ContentMapId = a.ContentMapId
    WHERE cm.LanguageSymbol = ?
    ORDER BY a.Timestamp DESC
    ${limit != null ? 'LIMIT $limit' : ''}
  ''', [langSymbol]);

  return rows.map(Article.fromDb).toList();
}

/// Nom de fichier d'une image distante, calculé comme dans [_downloadImage]
/// (dernier segment de l'URL, sans la query). Vide si l'URL est vide ou invalide.
String _remoteImageName(String imageUrl) {
  if (imageUrl.isEmpty) return '';
  try {
    return Uri.parse(imageUrl).pathSegments.last;
  } catch (_) {
    return '';
  }
}

/// L'image locale correspond-elle à l'image actuellement affichée sur jw.org ?
/// - pas d'image sur jw.org : identique seulement si on n'en a pas non plus en local ;
/// - image sur jw.org mais jamais téléchargée en local (échec réseau) : on considère
///   « identique » pour ne pas recréer un doublon à chaque lancement ;
/// - sinon : comparaison du nom de fichier.
bool _sameImage(ArticleImage? local, String remoteUrl) {
  final remoteName = _remoteImageName(remoteUrl);
  if (remoteName.isEmpty) return local == null;
  if (local == null) return true;
  return p.basename(local.path) == remoteName;
}

Future<String> _downloadImage(String imageUrl, Directory dir) async {
  if (imageUrl.isEmpty) return '';
  try {
    final response = await JwApi.httpGet(imageUrl);
    if (response.statusCode == 200) {
      final filename = Uri.parse(imageUrl).pathSegments.last;
      final file = File(p.join(dir.path, filename));
      await file.writeAsBytes(response.data as List<int>);
      return file.path;
    }
  } catch (_) {}
  return '';
}

// ─────────────────────────────────────────────
//  Export / Import (zip : articles.db + images/)
// ─────────────────────────────────────────────

class ArticlesExport {
  final String fileName;
  final Uint8List bytes;
  final int count;
  const ArticlesExport({required this.fileName, required this.bytes, required this.count});
}

class ArticlesImportResult {
  final int added;
  final int skipped;
  const ArticlesImportResult({required this.added, required this.skipped});
}

String _dateOnly(String? timestamp) {
  final d = DateTime.tryParse(timestamp ?? '')?.toLocal();
  return d == null ? 'inconnu' : DateFormat('yyyy-MM-dd').format(d);
}

/// Construit le zip « article_<premier>_<dernier>.zip » contenant :
///  - articles.db  : base d'export (même schéma que web_content.db, articles uniquement)
///  - images/...   : toutes les images référencées (nom de fichier = NameFragment)
/// Retourne null s'il n'y a aucun article.
Future<ArticlesExport?> buildArticlesExport() async {
  final db = await WebContentDatabase().database;
  final records = await readArticleRecords(db);
  if (records.isEmpty) return null;

  final tmpDir = await Directory.systemTemp.createTemp('articles_export_');
  try {
    final archive = Archive();
    final addedImages = <String>{};

    // Base d'export reconstruite : indépendante de l'appareil.
    final dbPath = p.join(tmpDir.path, 'articles.db');
    final out = await openDatabase(dbPath, version: 1, onCreate: (d, _) => WebContentDatabase.createSchema(d));
    try {
      await out.transaction((txn) async {
        for (final record in records) {
          await insertArticleRecord(txn, record);

          for (final image in record.images) {
            if (!addedImages.add(image.nameFragment)) continue;
            final file = File(image.localPath);
            if (await file.exists()) {
              final data = await file.readAsBytes();
              archive.addFile(ArchiveFile('images/${image.nameFragment}', data.length, data));
            }
          }
        }
      });
    } finally {
      await out.close();
    }

    final dbBytes = await File(dbPath).readAsBytes();
    archive.addFile(ArchiveFile('articles.db', dbBytes.length, dbBytes));

    final List<int>? zipped = ZipEncoder().encode(archive);
    if (zipped == null) throw Exception("Impossible de créer l'archive zip");

    final first = _dateOnly(records.first.fields['Timestamp'] as String?);
    final last = _dateOnly(records.last.fields['Timestamp'] as String?);

    return ArticlesExport(
      fileName: 'article_${first}_$last.zip',
      bytes: Uint8List.fromList(zipped),
      count: records.length,
    );
  } finally {
    try {
      await tmpDir.delete(recursive: true);
    } catch (_) {}
  }
}

/// Importe un zip produit par [buildArticlesExport] (ou par une ancienne version de l'app). Fusionne
/// avec la base locale : les articles déjà présents (même contenu) ne sont pas dupliqués.
Future<ArticlesImportResult> importArticlesZip(Uint8List zipBytes) async {
  final archive = ZipDecoder().decodeBytes(zipBytes);

  final dbEntry = archive.files.firstWhereOrNull((f) => f.isFile && f.name == 'articles.db');
  if (dbEntry == null) {
    throw const FormatException("Archive invalide : articles.db introuvable");
  }

  final imageEntries = <String, ArchiveFile>{
    for (final f in archive.files)
      if (f.isFile && f.name.startsWith('images/')) p.basename(f.name): f,
  };

  final tilesDir = PathService().tilesDirectory;
  await tilesDir.create(recursive: true);

  final tmpDir = await Directory.systemTemp.createTemp('articles_import_');
  Database? src;
  try {
    final srcPath = p.join(tmpDir.path, 'articles.db');
    await File(srcPath).writeAsBytes(dbEntry.content as List<int>);

    src = await openDatabase(srcPath, readOnly: true);
    final records = await readArticleRecords(src);

    final local = await WebContentDatabase().database;
    int added = 0, skipped = 0;

    await local.transaction((txn) async {
      for (final record in records) {
        final f = record.fields;

        final existing = await txn.rawQuery(
          'SELECT a.ArticleId, a.Timestamp FROM Article a '
          'JOIN ContentMap cm ON cm.ContentMapId = a.ContentMapId '
          'WHERE cm.LanguageSymbol = ? AND a.Title = ? AND a.ContextTitle = ? AND a.Description = ? '
          'AND a.ButtonText = ? AND a.Theme = ? AND a.HasVideo = ? LIMIT 1',
          [
            record.key.languageSymbol, f['Title'], f['ContextTitle'], f['Description'],
            f['ButtonText'], f['Theme'], f['HasVideo'],
          ],
        );

        if (existing.isNotEmpty) {
          // Déjà présent : on garde seulement la date la plus récente.
          final localTs = (existing.first['Timestamp'] as String?) ?? '';
          final importedTs = (f['Timestamp'] as String?) ?? '';
          if (importedTs.compareTo(localTs) > 0) {
            await txn.update('Article', {'Timestamp': importedTs},
                where: 'ArticleId = ?', whereArgs: [existing.first['ArticleId']]);
          }
          skipped++;
          continue;
        }

        // Images : copiées dans Tiles (si absentes) ; celles qui manquent dans le zip sont ignorées.
        final available = <ImageAssetData>[];
        for (final image in record.images) {
          final target = File(image.localPath);
          if (!await target.exists()) {
            final entry = imageEntries[image.nameFragment];
            if (entry == null) continue; // image absente du zip
            await target.writeAsBytes(entry.content as List<int>);
          }
          available.add(image);
        }

        await insertArticleRecord(txn, ArticleRecord(fields: f, key: record.key, images: available));
        added++;
      }
    });

    return ArticlesImportResult(added: added, skipped: skipped);
  } finally {
    await src?.close();
    try {
      await tmpDir.delete(recursive: true);
    } catch (_) {}
  }
}