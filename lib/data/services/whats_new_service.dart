import 'dart:convert';

import 'package:flutter/foundation.dart' show compute;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/databases/web_content_database.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/services/app_data_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  Nouveautés jw.org (classe CSS « whatsNewItems »)
//
//  Stockées dans web_content.db (tables WhatsNewItem, ContentMap, ImageAsset, ImageAssetMap).
//  À chaque mise à jour de la page (en-têtes HTTP modifiés), TOUTES les nouveautés de la langue
//  sont remplacées, comme pour les médias de mediator.db ; les images qui ne sont plus utilisées
//  par rien (ni nouveauté, ni article) sont supprimées de Tiles.
// ═══════════════════════════════════════════════════════════════════════════

/// Document « Nouveautés » de jw.org : le finder redirige vers la page de la langue.
const int _kWhatsNewDocId = 1011267;

/// Un élément de la liste « Nouveautés » (article, numéro de revue, publication, actualité).
class WhatsNewItem {
  final int? itemId;
  final String contextTitle;
  final String title;
  final String description;
  /// Date de publication (meta pubDate), au format yyyy-MM-dd.
  final String timestamp;
  /// Contenu de l'article : vide pour l'instant.
  final String content;
  final String languageSymbol;
  /// Classe « pub-xxx » → « xxx » (ex. « w », « ijwnews26 »).
  final String keySymbol;
  /// Classe « iss-202702 » → 20270200 (format du catalogue). 0 pour une publication classique.
  final int issueTagNumber;
  /// Classe « docId-xxx ».
  final int? mepsDocumentId;
  /// Classe « docClass-xxx ».
  final int? mepsDocumentClass;
  /// « PublicationArticle », « PublicationIssue », « Publication » ou « NewsArticlePage ».
  final String type;
  /// Nom du fichier de l'image carrée (« 2027287_univ_sqs_lg.jpg »). Vide si pas d'image.
  final String imageNameFragment;
  /// Sous-dossier dans l'URL de l'image (« art », « wpub »...). Par défaut « art ».
  final String imageSubfolder;
  /// Image déjà connue (adresse complète ou fichier local), à la place de [imageNameFragment].
  final String imageOverride;
  /// Page web utilisée quand le contenu n'a ni document ni publication.
  final String pageUrl;
  final bool hasVideo;

  const WhatsNewItem({
    this.itemId,
    required this.contextTitle,
    required this.title,
    required this.description,
    required this.timestamp,
    this.content = '',
    required this.languageSymbol,
    required this.keySymbol,
    required this.issueTagNumber,
    this.mepsDocumentId,
    this.mepsDocumentClass,
    required this.type,
    required this.imageNameFragment,
    this.imageSubfolder = 'art',
    this.imageOverride = '',
    this.pageUrl = '',
    this.hasVideo = false,
  });

  DateTime? get date => DateTime.tryParse(timestamp);

  /// Lien jw.org reconstruit (non stocké) : https://www.jw.org/finder?wtlocale=F&docid=702026153
  String get link {
    final built = contentLink(
      languageSymbol: languageSymbol,
      keySymbol: keySymbol,
      issueTagNumber: issueTagNumber,
      mepsDocumentId: mepsDocumentId,
    );
    return pageUrl.isNotEmpty ? pageUrl : built;
  }

  /// URL de l'image (reconstruite à partir du nom de fichier). Vide si pas d'image.
  String get imageLink {
    if (imageOverride.isNotEmpty) return imageOverride;
    return imageNameFragment.isEmpty ? '' : imageAssetUrl(imageNameFragment, subfolder: imageSubfolder);
  }

  bool get isIssue => type == 'PublicationIssue';

  /// Publication classique (clé + langue, sans numéro).
  bool get isPublication => type == 'Publication';

  /// Publication entière (numéro de revue ou publication classique) : à retrouver dans le catalogue.
  bool get isWholePublication => isIssue || isPublication;

  factory WhatsNewItem.fromDb(Map<String, Object?> row) {
    final int docId = parseDatabaseInt(row['MepsDocumentId']) ?? 0;
    return WhatsNewItem(
      itemId:            parseDatabaseInt(row['WhatsNewItemId']),
      contextTitle:      row['ContextTitle'] as String? ?? '',
      title:             row['Title'] as String? ?? '',
      description:       row['Description'] as String? ?? '',
      timestamp:         row['Timestamp'] as String? ?? '',
      content:           row['Content'] as String? ?? '',
      languageSymbol:    row['LanguageSymbol'] as String? ?? '',
      keySymbol:         row['KeySymbol'] as String? ?? '',
      issueTagNumber:    parseDatabaseInt(row['IssueTagNumber']) ?? 0,
      mepsDocumentId:    docId == 0 ? null : docId,
      mepsDocumentClass: parseDatabaseInt(row['MepsDocumentClass']),
      type:              row['Type'] as String? ?? '',
      imageNameFragment: row['ImageName'] as String? ?? '',
      imageSubfolder:    row['ImageSubfolder'] as String? ?? 'art',
    );
  }
}

// ─────────────────────────────────────────────
//  Parsing (isolate)
// ─────────────────────────────────────────────

/// Espaces normalisés SANS toucher aux espaces insécables (typographie française).
String _cleanText(String text) => text.replaceAll(RegExp(r'[ \t\r\n]+'), ' ').trim();

/// Première URL http(s) trouvée parmi ces attributs (les URL « // » sont complétées en https).
String _firstUrlAttribute(dom.Element? element, List<String> names) {
  if (element == null) return '';
  for (final name in names) {
    final value = (element.attributes[name] ?? '').trim();
    if (value.startsWith('http')) return value;
    if (value.startsWith('//')) return 'https:$value';
  }
  return '';
}

/// Image d'un élément `.synopsis`. Le balisage de jw.org varie (balise img avec data-largest / src,
/// ou élément `jsRespImg` avec data-img-size-*) : on essaie tout, de la plus grande à la plus petite.
/// Vide si l'élément n'a pas d'image (« placeholder »).
String _extractSynopsisImage(dom.Element synopsis) {
  final zone = synopsis.querySelector('.syn-img');
  if (zone == null) return '';

  const names = [
    'data-largest', 'data-img-size-lg', 'data-img-size-md', 'src', 'data-src',
    'data-img-size-sm', 'data-smallest', 'data-img-size-xs',
  ];

  for (final candidate in [
    zone.querySelector('img'),
    zone.querySelector('[data-img-size-lg]'),
    zone.querySelector('[data-img-size-md]'),
    zone.querySelector('[data-src]'),
  ]) {
    final url = _firstUrlAttribute(candidate, names);
    if (url.isNotEmpty) return url;
  }
  return '';
}

/// Exécuté dans un isolate (compute) : extrait les éléments de `.whatsNewItems`.
/// Ne renvoie que des types simples. Un élément sans document ni publication (impossible de
/// reconstruire son lien) est ignoré.
List<Map<String, Object?>> _extractWhatsNewFields(String html) {
  final root = html_parser.parse(html).querySelector('.whatsNewItems');
  if (root == null) return const [];

  final result = <Map<String, Object?>>[];

  for (final el in root.querySelectorAll('.synopsis')) {
    final classes = (el.attributes['class'] ?? '').split(RegExp(r'\s+'));

    String? classValue(String prefix) {
      for (final c in classes) {
        if (c.startsWith(prefix)) return c.substring(prefix.length);
      }
      return null;
    }

    final title = _cleanText(el.querySelector('h3 a')?.text ?? '');
    final keySymbol = classValue('pub-') ?? '';
    final docId = int.tryParse(classValue('docId-') ?? '');
    if (title.isEmpty || (docId == null && keySymbol.isEmpty)) continue;

    // Seules les images de documents (« 2027287_univ_sqs_lg.jpg ») sont conservées : on sait
    // reconstruire leur URL. Une vignette de publication vient du catalogue.
    final image = ImageAssetData.fromUrl(_extractSynopsisImage(el));

    result.add({
      'ContextTitle': _cleanText(el.querySelector('.contextTitle')?.text ?? ''),
      'Title': title,
      'Description': _cleanText(el.querySelector('.desc')?.text ?? ''),
      'Timestamp': _cleanText(el.querySelector('.pubDate')?.text ?? ''),
      'KeySymbol': keySymbol,
      // « iss-202601 » → 20260100 (format du catalogue : AAAAMM00 pour un mois)
      'IssueTagNumber': normalizeIssueTagNumber(classValue('iss-')),
      'MepsDocumentId': docId,
      'MepsDocumentClass': int.tryParse(classValue('docClass-') ?? ''),
      'Type': classes.firstWhere(kDocumentTypes.contains, orElse: () => ''),
      'ImageName': image?.nameFragment ?? '',
      'ImageMime': image?.mimeType ?? '',
      'ImageType': image?.type ?? '',
      'ImageSubfolder': image?.subfolder ?? 'art',
    });
  }

  return result;
}

// ─────────────────────────────────────────────
//  Lecture
// ─────────────────────────────────────────────

/// [limit] = null → tout (page « Nouveautés »). Ordre de la page : plus récent d'abord.
Future<List<WhatsNewItem>> _loadLocalWhatsNew(Database db, String langSymbol, {int? limit = 10}) async {
  final rows = await db.rawQuery('''
    SELECT w.WhatsNewItemId, w.ContextTitle, w.Title, w.Description, w.Timestamp, w.Content, w.MepsDocumentClass,
           cm.LanguageSymbol, cm.KeySymbol, cm.IssueTagNumber, cm.MepsDocumentId, cm.Type,
           (SELECT ia.NameFragment
              FROM ImageAssetMap m
              JOIN ImageAsset ia ON ia.ImageAssetId = m.ImageAssetId
             WHERE m.WhatsNewItemId = w.WhatsNewItemId
             LIMIT 1) AS ImageName,
           (SELECT ia.Subfolder
              FROM ImageAssetMap m
              JOIN ImageAsset ia ON ia.ImageAssetId = m.ImageAssetId
             WHERE m.WhatsNewItemId = w.WhatsNewItemId
             LIMIT 1) AS ImageSubfolder
    FROM WhatsNewItem w
    JOIN ContentMap cm ON cm.ContentMapId = w.ContentMapId
    WHERE cm.LanguageSymbol = ?
    ORDER BY w.Timestamp DESC, w.WhatsNewItemId ASC
    ${limit != null ? 'LIMIT $limit' : ''}
  ''', [langSymbol]);

  return rows.map(WhatsNewItem.fromDb).toList();
}

/// Les [limit] nouveautés les plus récentes de CHAQUE langue, toutes langues mélangées par date.
Future<List<WhatsNewItem>> _loadLocalWhatsNewMulti(Database db, List<MepsLanguage> languages, {int? limit = 10}) async {
  final items = <WhatsNewItem>[];
  for (final language in languages) {
    items.addAll(await _loadLocalWhatsNew(db, language.symbol, limit: limit));
  }
  if (languages.length > 1) {
    // Tri stable par date décroissante (à date égale : ordre des langues puis de la page).
    final indexed = items.asMap().entries.toList()
      ..sort((a, b) {
        final da = a.value.date ?? DateTime.fromMillisecondsSinceEpoch(0);
        final dbb = b.value.date ?? DateTime.fromMillisecondsSinceEpoch(0);
        final byDate = dbb.compareTo(da);
        return byDate != 0 ? byDate : a.key.compareTo(b.key);
      });
    return indexed.map((e) => e.value).toList();
  }
  return items;
}

/// Publie tout de suite les nouveautés déjà en base (aucun réseau) pour les langues choisies. Limité
/// aux 10 plus récentes de chaque langue : c'est ce qu'affiche la Home (après mélange avec les
/// vidéos). Retourne le nombre publié.
Future<int> loadLocalWhatsNew(List<MepsLanguage> languages) async {
  final db = await WebContentDatabase().database;
  final items = await _loadLocalWhatsNewMulti(db, languages);
  AppDataService().whatsNewItems.value = items;
  return items.length;
}

/// Toutes les nouveautés enregistrées pour les langues choisies (page « Nouveautés »).
Future<List<WhatsNewItem>> loadAllWhatsNew(List<MepsLanguage> languages) async {
  final db = await WebContentDatabase().database;
  return _loadLocalWhatsNewMulti(db, languages, limit: null);
}

// ─────────────────────────────────────────────
//  Mise à jour en ligne
// ─────────────────────────────────────────────

/// File d'attente : deux appels simultanés (Home + changement de langue...) ne tournent jamais en
/// parallèle, sinon deux transactions d'écriture se bloquent mutuellement (« database is locked »).
Future<void> _fetchQueue = Future<void>.value();

/// ⏱ Mesure et affiche la durée de chaque étape (à retirer une fois le problème trouvé).
Future<T> _timed<T>(String label, Future<T> Function() action) async {
  final sw = Stopwatch()..start();
  try {
    final result = await action();
    logTiming('⏱ [Nouveautés] $label : ${sw.elapsedMilliseconds} ms');
    return result;
  } catch (_) {
    logTiming('⏱ [Nouveautés] $label : ÉCHEC après ${sw.elapsedMilliseconds} ms');
    rethrow;
  }
}

/// Récupération en ligne des nouveautés de toutes les langues choisies (une page par langue).
/// [publishLocal] = false si loadLocalWhatsNew a déjà publié. Les nouveautés de toutes les langues sont
/// publiées ensemble à la fin (et dès qu'une langue vient d'être mise à jour).
/// Les appels sont exécutés l'un après l'autre.
Future<void> fetchWhatsNew(List<MepsLanguage> languages, {bool publishLocal = true}) {
  final run = _fetchQueue.then((_) => _fetchWhatsNewImpl(languages, publishLocal: publishLocal));
  _fetchQueue = run.catchError((_) {});
  return run;
}

Future<void> _fetchWhatsNewImpl(List<MepsLanguage> languages, {bool publishLocal = true}) async {
  final total = Stopwatch()..start();
  final db = await _timed('ouverture web_content.db', () => WebContentDatabase().database);

  if (publishLocal) {
    AppDataService().whatsNewItems.value = await _timed('lecture locale (publication initiale)', () => _loadLocalWhatsNewMulti(db, languages));
  }

  // Toutes les langues en parallèle : le réseau (HEAD + page) se chevauche ; les écritures en base
  // restent sérialisées par la connexion unique.
  await Future.wait(languages.map((language) async {
    try {
      final bool updated = await _timed('langue ${language.symbol} (total)', () => _fetchWhatsNewLanguage(db, language));
      if (updated) {
        AppDataService().whatsNewItems.value = await _timed('relecture locale après ${language.symbol}', () => _loadLocalWhatsNewMulti(db, languages));
      }
    }
    catch (e, stackTrace) {
      // Une langue en échec ne bloque pas les autres.
      AppLogger.logger.e('Nouveautés ${language.symbol} impossibles à récupérer', error: e, stackTrace: stackTrace);
    }
  }));
  logTiming('⏱ [Nouveautés] TOTAL fetchWhatsNew : ${total.elapsedMilliseconds} ms');
}

/// Nouveautés de jw.org sans passer par les bases de données (vérification en arrière-plan).
Future<List<({String id, WhatsNewItem item})>> fetchWhatsNewNotices(String symbol) async {
  final url = JwOrgUri.document(wtlocale: symbol, docid: _kWhatsNewDocId).toString();
  final page = await fetchPageIfChanged(url, storedLastModified: null, haveLocalData: false);
  if (!page.changed) return const [];
  final dynamic data = page.response!.data;
  final String body = data is String ? data : utf8.decode(data as List<int>);
  final block = extractClassBlock(body, 'whatsNewItems');
  return [
    for (final f in _extractWhatsNewFields(block ?? body))
      (
        id: '${f['MepsDocumentId'] ?? f['Title']}_${f['KeySymbol']}_${f['IssueTagNumber']}',
        item: WhatsNewItem.fromDb({...f, 'LanguageSymbol': symbol}),
      ),
  ];
}

/// Retourne true si les nouveautés de la langue ont été remplacées.
/// Requête HEAD d'abord : la page n'est téléchargée que si son Last-Modified (colonne
/// LastModifiedWhatsNews de Language) a changé, ou si on n'a encore rien.
Future<bool> _fetchWhatsNewLanguage(Database db, MepsLanguage language) async {
  final s = language.symbol;
  final local = await _timed('[$s] lecture locale', () => _loadLocalWhatsNew(db, language.symbol));

  if (!await _timed('[$s] test connexion internet', () => hasInternetConnection())) return false;
  final jwOrgUri = JwOrgUri.document(wtlocale: language.symbol, docid: _kWhatsNewDocId);
  final url = jwOrgUri.toString();
  final stored = await _timed('[$s] languageRow', () => WebContentDatabase().languageRow(language.symbol));

  // UNE seule requête : GET avec If-Modified-Since (304 si inchangée, sinon la page) au lieu de
  // HEAD puis GET. Aucune nouveauté en base → simple GET.
  final page = await _timed('[$s] requête jw.org (conditionnelle)', () => fetchPageIfChanged(
        url,
        storedLastModified: stored?['LastModifiedWhatsNews'] as String?,
        haveLocalData: local.isNotEmpty,
      ));
  if (!page.changed) return false;

  final response = page.response!;
  final remote = page.header;

  final dynamic data = response.data;
  final String body = data is String ? data : utf8.decode(data as List<int>);

  // On ne parse que le bloc « whatsNewItems » (et non toute la page jw.org) : bien plus rapide.
  // Bloc introuvable / mal fermé → ancien chemin (page entière).
  // Mesuré : parser le bloc (45 Ko) prend ~30 ms, mais démarrer un isolate + lui copier le texte en
  // coûtait ~1 s. On parse donc le bloc directement ; l'isolate ne sert plus que de secours quand le
  // bloc est introuvable (page entière, lourde).
  final parsed = await _timed('[$s] parsing HTML (total)', () async {
    final sw = Stopwatch()..start();
    final block = extractClassBlock(body, 'whatsNewItems');
    logTiming('⏱ [Nouveautés] [$s] extraction du bloc : ${sw.elapsedMilliseconds} ms '
        '(${block == null ? 'introuvable → page entière' : '${(block.length / 1024).round()} Ko'} '
        'sur ${(body.length / 1024).round()} Ko)');

    if (block != null) {
      final items = _extractWhatsNewFields(block);
      if (items.isNotEmpty) return items;
    }
    return compute(_extractWhatsNewFields, body);
  });

  AppLogger.logger.i('Nouveautés ${language.symbol} : ${parsed.length} éléments, '
      '${parsed.where((f) => (f['ImageName'] as String).isNotEmpty).length} avec image');

  // Page inattendue (balisage changé, erreur...) : on garde ce qu'on a plutôt que tout effacer.
  if (parsed.isEmpty) return false;

  final removedImages = <String>[];

  final txSw = Stopwatch()..start();
  await db.transaction((txn) async {
    logTiming('⏱ [Nouveautés] [$s] transaction ouverte après ${txSw.elapsedMilliseconds} ms (attente verrou)');
    // 1. On remplace TOUTES les nouveautés de la langue (les articles ne sont pas touchés).
    await txn.rawDelete(
      'DELETE FROM ImageAssetMap WHERE WhatsNewItemId IN ('
      'SELECT w.WhatsNewItemId FROM WhatsNewItem w '
      'JOIN ContentMap cm ON cm.ContentMapId = w.ContentMapId WHERE cm.LanguageSymbol = ?)',
      [language.symbol],
    );
    await txn.rawDelete(
      'DELETE FROM WhatsNewItem WHERE ContentMapId IN (SELECT ContentMapId FROM ContentMap WHERE LanguageSymbol = ?)',
      [language.symbol],
    );

    logTiming('⏱ [Nouveautés] [$s] suppression anciennes données : ${txSw.elapsedMilliseconds} ms');
    // 2. Réinsertion dans l'ordre de la page.
    for (final f in parsed) {
      final contentMapId = await upsertContentMap(
        txn,
        ContentKey(
          languageSymbol: language.symbol,
          keySymbol: f['KeySymbol'] as String,
          issueTagNumber: f['IssueTagNumber'] as int,
          mepsDocumentId: f['MepsDocumentId'] as int?,
          type: f['Type'] as String,
        ),
      );

      final itemId = await txn.insert('WhatsNewItem', {
        'ContentMapId': contentMapId,
        'ContextTitle': f['ContextTitle'],
        'Title': f['Title'],
        'Description': f['Description'],
        'Timestamp': f['Timestamp'],
        'Content': '',
        'MepsDocumentClass': f['MepsDocumentClass'],
      });

      final imageName = f['ImageName'] as String;
      if (imageName.isNotEmpty) {
        final imageAssetId = await upsertImageAsset(
          txn,
          ImageAssetData(
            nameFragment: imageName,
            mimeType: f['ImageMime'] as String,
            type: f['ImageType'] as String,
            subfolder: f['ImageSubfolder'] as String? ?? 'art',
          ),
        );
        await linkImageAsset(txn, imageAssetId, whatsNewItemId: itemId);
      }
    }

    logTiming('⏱ [Nouveautés] [$s] réinsertion ${parsed.length} éléments : ${txSw.elapsedMilliseconds} ms');
    // 3. Nettoyage : images que plus rien n'utilise (les images d'articles restent, car ils
    // sont toujours en base) et identités orphelines. Les fichiers sont effacés après le commit.
    await deleteUnusedImageAssets(txn, (name) async => removedImages.add(name));
    await deleteUnusedContentMaps(txn);
    logTiming('⏱ [Nouveautés] [$s] nettoyage : ${txSw.elapsedMilliseconds} ms (juste avant COMMIT)');
  });
  logTiming('⏱ [Nouveautés] [$s] transaction + COMMIT : ${txSw.elapsedMilliseconds} ms');

  await _timed('[$s] suppression ${removedImages.length} images cache', () async {
    for (final name in removedImages) {
      await TilesCacheDatabase().removeImage(name);
    }
  });

  // Tout s'est bien passé : Last-Modified mémorisé pour le prochain démarrage.
  await _timed('[$s] saveLanguageHeader', () => WebContentDatabase().saveLanguageHeader(language, remote, articles: false));
  return true;
}