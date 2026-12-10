import 'package:everary/core/constants/constants.dart';

class ApiService {
  static String buildHttps(String host, String path) => 'https://$host$path';

  // Domaines
  // Fichiers bruts du dépôt servis directement par le CDN : passer par github.com/.../raw/ ajoute
  // une redirection vers ce domaine, donc une 2e connexion TLS (le temps de réponse doublait).
  static const String _githubHost = 'raw.githubusercontent.com';
  static const String _imgbbHost = 'api.imgbb.com';
  static const String _translateHost = 'simplytranslate.org';
  static String _wikiHost(String lang) => '$lang.wikipedia.org';
  static const String _forebearsHost = 'forebears.io';
  static const String _flagHost = 'flagcdn.com';
  static const String _googleHost = 'www.google.com';

  // Chemins de base
  static const String _githubRepoPath = '/${Constants.githubOwner}/${Constants.appRepo}/refs/heads/main/api/';
  static const String _imgbbUploadPath = '/1/upload';
  static const String _translatePath = '/api/translate';
  static const String _wikiSearchPath = '/w/rest.php/v1/search/title';
  static const String _wikiSummaryPath = '/api/rest_v1/page/summary/';
  static const String _forebearsPath = '/data/cache/ps/';
  static const String _googleMepsPath = '/maps/search/';

  // URLs complètes générées proprement
  static final String githubApi = buildHttps(_githubHost, _githubRepoPath);
  /// CHANGELOG.md à la racine du dépôt : source de l'historique des versions.
  static final String githubChangelog = buildHttps(
    _githubHost,
    '/${Constants.githubOwner}/${Constants.appRepo}/refs/heads/main/CHANGELOG.md',
  );
  static final String imgbbApi = buildHttps(_imgbbHost, _imgbbUploadPath);

  // --- SIMPLYTRANSLATE API (CORRIGÉ) ---
  static Uri buildTranslateUri({
    required String text,
    required String targetLang,
    String? sourceLang,
  }) {
    // Le code Go de SimplyTranslate attend 'to', 'from', 'text' et optionnellement 'engine'
    final Map<String, String> queryParams = {
      'to': targetLang,
      'from': (sourceLang == null || sourceLang == 'auto') ? '' : sourceLang,
      'text': text.replaceAll('\u00A0', ' '), // Supprime l'espace insécable crashogène
      'engine': 'google',
    };

    return Uri.https(_translateHost, _translatePath, queryParams);
  }


  // --- WIKIPEDIA ---
  static Uri buildWikiSearchUri({required String query, required String lang, int limit = 4}) {
    return Uri.https(_wikiHost(lang), _wikiSearchPath, {
      'q': query.toLowerCase(),
      'limit': limit.toString(),
    });
  }

  static Uri buildWikiSummaryUri({required String pageKey, required String lang}) {
    // On ajoute la clé de la page directement à la fin du chemin
    return Uri.https(_wikiHost(lang), '$_wikiSummaryPath${Uri.encodeComponent(pageKey)}');
  }


  // --- FOREBEARS ---
  static Uri buildForebearsUri(String query) {
    final cleanQuery = query.trim().toLowerCase();
    return Uri.https(_forebearsHost, '$_forebearsPath$cleanQuery.json');
  }

  static Uri buildForebearsPageUri({required String path, required String lang}) {
    // Forebears n'utilise pas de préfixe pour l'anglais ('en')
    // Pour les autres, le format est 'x/code/'
    final String languagePrefix = (lang == 'en') ? '' : 'x/$lang/';
    
    // On combine le préfixe et le chemin (path)
    // On s'assure que le path ne commence pas par un '/' pour éviter les doubles '//'
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    
    return Uri.https(_forebearsHost, '$languagePrefix$cleanPath');
  }

  // -- FLAGCDN ---
  static String getFlagUrl(String countryCode, {int width = 40}) {
    final String cleanCode = countryCode.trim().toLowerCase();
    
    // FlagCDN utilise un format de chemin simple : /w[largeur]/[code].png
    return Uri.https(_flagHost, '/w$width/$cleanCode.png').toString();
  }

  // -- GOOGLE MAPS ---
  static Uri getGoogleMapsUrl(double latitude, double longitude) {
    return Uri.https(_googleHost, _googleMepsPath, {
      'api': '1',
      'query': '$latitude,$longitude',
    });
  }

  static Map<String, String> getHeaders() {
    return {
      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Safari/537.36',
      'Accept': '*/*',
      'sec-ch-ua': '"Google Chrome";v="149", "Chromium";v="149", "Not)A;Brand";v="24"',
      'sec-ch-ua-mobile': '?0',
      'sec-ch-ua-platform': '"Android"',
      'Connection': 'keep-alive',
    };
  }
}