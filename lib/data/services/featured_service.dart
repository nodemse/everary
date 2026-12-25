import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier, compute;
import 'package:html/parser.dart' as html_parser;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/web_content_database.dart';
import 'package:everary/data/models/meps_language.dart';

// « Notre sélection » de la page d'accueil de jw.org (table FeaturedItem de web_content.db)
// et la page « Récemment en page d'accueil » (table RecentItem).

const String kFeaturedTable = 'FeaturedItem';
const String kRecentTable = 'RecentItem';

class FeaturedItem {
  final String languageSymbol;
  final String title;
  final String description;
  final String keySymbol;
  final int issueTagNumber;
  final int? mepsDocumentId;
  final String type;
  final bool hasVideo;
  final String imageUrl;
  final String pageUrl;

  const FeaturedItem({
    required this.languageSymbol,
    required this.title,
    this.description = '',
    this.keySymbol = '',
    this.issueTagNumber = 0,
    this.mepsDocumentId,
    this.type = '',
    this.hasVideo = false,
    this.imageUrl = '',
    this.pageUrl = '',
  });

  /// Lien qui permet à l'application d'ouvrir le contenu ; à défaut, la page web.
  String get link {
    final built = contentLink(
      languageSymbol: languageSymbol,
      keySymbol: keySymbol,
      issueTagNumber: issueTagNumber,
      mepsDocumentId: mepsDocumentId,
    );
    return built.isNotEmpty ? built : pageUrl;
  }

  String get imagePath => imageUrl.isEmpty ? '' : p.join(PathService().tilesDirectory.path, Uri.parse(imageUrl).pathSegments.last);

  Map<String, Object?> toRow(int position) => {
    'LanguageSymbol': languageSymbol,
    'Position': position,
    'Title': title,
    'Description': description,
    'KeySymbol': keySymbol,
    'IssueTagNumber': issueTagNumber,
    'MepsDocumentId': mepsDocumentId ?? 0,
    'Type': type,
    'HasVideo': hasVideo ? 1 : 0,
    'ImageUrl': imageUrl,
    'PageUrl': pageUrl,
  };

  factory FeaturedItem.fromRow(Map<String, Object?> row) {
    final docId = parseDatabaseInt(row['MepsDocumentId']) ?? 0;
    return FeaturedItem(
      languageSymbol: row['LanguageSymbol'] as String? ?? '',
      title: row['Title'] as String? ?? '',
      description: row['Description'] as String? ?? '',
      keySymbol: row['KeySymbol'] as String? ?? '',
      issueTagNumber: parseDatabaseInt(row['IssueTagNumber']) ?? 0,
      mepsDocumentId: docId == 0 ? null : docId,
      type: row['Type'] as String? ?? '',
      hasVideo: (parseDatabaseInt(row['HasVideo']) ?? 0) == 1,
      imageUrl: row['ImageUrl'] as String? ?? '',
      pageUrl: row['PageUrl'] as String? ?? '',
    );
  }
}

/// Éléments « synopsis » d'une page jw.org, et adresse du bouton « Voir plus » s'il y en a un.
/// Exécuté dans un isolate.
({List<Map<String, Object?>> items, String more}) parseJwSynopsis(String body) {
  final document = html_parser.parse(body);
  final section = document.querySelector('.homeFeaturedGrid');
  final root = section ?? document.querySelector('#article') ?? document.documentElement!;
  final items = <Map<String, Object?>>[];
  for (final block in root.querySelectorAll('div.synopsis')) {
    final anchor = block.querySelector('h3 a');
    if (anchor == null || block.querySelector('.syn-img') == null) continue;
    final classes = (block.attributes['class'] ?? '').split(RegExp(r'\s+'));
    String value(String prefix) => classes.where((c) => c.startsWith(prefix)).map((c) => c.substring(prefix.length)).firstOrNull ?? '';
    final image = block.querySelector('.jsRespImg');
    final href = anchor.attributes['href'] ?? '';
    items.add({
      'title': anchor.text.trim(),
      'description': block.querySelector('p.desc')?.text.trim() ?? '',
      'keySymbol': value('pub-'),
      'issue': value('iss-'),
      'docId': int.tryParse(value('docId-')),
      'type': classes.where(kDocumentTypes.contains).firstOrNull ?? '',
      'video': classes.contains('hasVideo'),
      'image': image?.attributes['data-img-size-md'] ?? image?.attributes['data-img-size-sm'] ?? '',
      'href': href.startsWith('/') ? 'https://www.jw.org$href' : href,
    });
  }
  final more = section?.querySelector('.sect-syn-header-button a')?.attributes['href'] ?? '';
  return (items: items, more: more.startsWith('/') ? 'https://www.jw.org$more' : more);
}

class FeaturedService {
  FeaturedService._();

  static final ValueNotifier<List<FeaturedItem>> featured = ValueNotifier([]);
  static final ValueNotifier<List<FeaturedItem>> recent = ValueNotifier([]);

  /// Langues déjà rafraîchies depuis le lancement.
  static final Set<String> _refreshed = {};
  static final Map<String, String> _moreUrl = {};

  static Future<Database> _database() async {
    final db = await WebContentDatabase().database;
    for (final table in [kFeaturedTable, kRecentTable]) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $table (
          ${table}Id INTEGER PRIMARY KEY AUTOINCREMENT,
          LanguageSymbol TEXT NOT NULL,
          Position INTEGER NOT NULL,
          Title TEXT NOT NULL,
          Description TEXT NOT NULL DEFAULT '',
          KeySymbol TEXT NOT NULL DEFAULT '',
          IssueTagNumber INTEGER NOT NULL DEFAULT 0,
          MepsDocumentId INTEGER NOT NULL DEFAULT 0,
          Type TEXT NOT NULL DEFAULT '',
          HasVideo INTEGER NOT NULL DEFAULT 0,
          ImageUrl TEXT NOT NULL DEFAULT '',
          PageUrl TEXT NOT NULL DEFAULT ''
        )
      ''');
    }
    return db;
  }

  static Future<List<FeaturedItem>> _read(Database db, String table, String symbol) async {
    final rows = await db.query(table, where: 'LanguageSymbol = ?', whereArgs: [symbol], orderBy: 'Position');
    return rows.map(FeaturedItem.fromRow).toList();
  }

  static String _homeUrl(MepsLanguage language) =>
      JwApi.jwOrgUrl(ietfCode: language.primaryIetfCode ?? language.isoAlpha2Code ?? language.isoAlpha3Code ?? '');

  /// Affiche ce qui est enregistré, puis met à jour depuis jw.org.
  static Future<void> loadFeatured(MepsLanguage language) => _load(language, kFeaturedTable, featured);

  static Future<void> loadRecent(MepsLanguage language) => _load(language, kRecentTable, recent);

  static Future<void> _load(MepsLanguage language, String table, ValueNotifier<List<FeaturedItem>> target) async {
    try {
      final db = await _database();
      final symbol = language.symbol;
      target.value = await _read(db, table, symbol);

      final key = '$table:$symbol';
      if (_refreshed.contains(key) || !await hasInternetConnection()) return;

      var url = _homeUrl(language);
      if (table == kRecentTable) {
        // L'adresse de la page dépend de la langue : c'est le bouton « Voir plus » de l'accueil
        url = _moreUrl[symbol] ?? (await _fetch(_homeUrl(language))).more;
        if (url.isEmpty) return;
      }
      final page = await _fetch(url);
      if (table == kFeaturedTable && page.more.isNotEmpty) _moreUrl[symbol] = page.more;

      final items = [
        for (final item in page.items)
          FeaturedItem(
            languageSymbol: symbol,
            title: item['title'] as String,
            description: item['description'] as String,
            keySymbol: item['keySymbol'] as String,
            issueTagNumber: normalizeIssueTagNumber(item['issue']),
            mepsDocumentId: item['docId'] as int?,
            type: item['type'] as String,
            hasVideo: item['video'] as bool,
            imageUrl: item['image'] as String,
            pageUrl: item['href'] as String,
          ),
      ];
      if (items.isEmpty) return;

      await db.transaction((txn) async {
        await txn.delete(table, where: 'LanguageSymbol = ?', whereArgs: [symbol]);
        for (var i = 0; i < items.length; i++) {
          await txn.insert(table, items[i].toRow(i));
        }
      });
      _refreshed.add(key);
      target.value = items;

      await Future.wait(items.map(_download));
      target.value = [...items];
    } catch (_) {
      // Hors ligne ou page modifiée : on garde ce qui est enregistré
    }
  }

  static Future<({List<Map<String, Object?>> items, String more})> _fetch(String url) async {
    final response = await JwApi.httpGet(url);
    if (response.statusCode != 200) return (items: <Map<String, Object?>>[], more: '');
    final data = response.data;
    // La page est en UTF-8 : lue octet par octet, les accents et apostrophes seraient illisibles
    return compute(parseJwSynopsis, data is String ? data : utf8.decode(data as List<int>, allowMalformed: true));
  }

  static Future<void> _download(FeaturedItem item) async {
    if (item.imagePath.isEmpty || await File(item.imagePath).exists()) return;
    try {
      final response = await JwApi.httpGet(item.imageUrl);
      if (response.statusCode == 200) await File(item.imagePath).writeAsBytes(response.data as List<int>);
    } catch (_) {}
  }
}
