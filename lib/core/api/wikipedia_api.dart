import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/logging/app_logger.dart';

class WikipediaApi {
  static Future<List<WikipediaArticle>> getWikipediaSummary(String query) async {
    final List<WikipediaArticle> articles = [];

    try {
      final language = EverarySettings().libraryLanguage.value;
      final lang = language.primaryIetfCode ?? language.isoAlpha2Code ?? 'en';

      // 1️⃣ Recherche des pages
      final searchUri = ApiService.buildWikiSearchUri(query: query, lang: lang);
      final searchResponse = await JwApi.httpGetUri(searchUri);

      if (searchResponse.statusCode != 200) return articles;

      final pages = searchResponse.data['pages'] as List<dynamic>? ?? [];
      if (pages.isEmpty) return articles;

      // 2️⃣ Requêtes de résumé en parallèle
      final futures = pages.map((page) async {
        final pageMap = page as Map<String, dynamic>;
        final pageKey = pageMap['key'] as String?;
        if (pageKey == null) return null;

        // Utilisation de l'URI construite dans ApiService
        final summaryUri = ApiService.buildWikiSummaryUri(pageKey: pageKey, lang: lang);
        final summaryResponse = await JwApi.httpGetUri(summaryUri);

        if (summaryResponse.statusCode != 200) return null;

        return WikipediaArticle.fromJson(summaryResponse.data);
      }).toList();

      // 3️⃣ & 4️⃣ Attente et filtrage
      final results = await Future.wait(futures);
      articles.addAll(results.whereType<WikipediaArticle>());
      
    } 
    catch (e) {
      AppLogger.logger.e('Error fetching Wikipedia summary: $e');
    }

    return articles;
  }
}

class WikipediaArticle {
  final String title;
  final String description;
  final String extract;
  final String extractHtml;
  final String? thumbnailUrl;
  final String? originalImageUrl;
  final String? url;

  WikipediaArticle({
    required this.title,
    required this.description,
    required this.extract,
    required this.extractHtml,
    this.thumbnailUrl,
    this.originalImageUrl,
    this.url,
  });

  factory WikipediaArticle.fromJson(Map<String, dynamic> json) {
    // Option 1 : Utiliser le chaînage conditionnel de manière complète
    final contentUrls = json['content_urls'] as Map<String, dynamic>?;
    final mobileUrls = contentUrls?['mobile'] as Map<String, dynamic>?;
    final pageUrl = mobileUrls?['page'] as String?;

    return WikipediaArticle(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      extract: json['extract'] as String? ?? '',
      extractHtml: json['extract_html'] as String? ?? '',
      thumbnailUrl: (json['thumbnail'] as Map<String, dynamic>?)?['source'] as String?,
      originalImageUrl: (json['originalimage'] as Map<String, dynamic>?)?['source'] as String?,
      // URL corrigée : s'assure que 'mobile' n'est pas null avant d'accéder à 'page'
      url: pageUrl,
    );
  }
}