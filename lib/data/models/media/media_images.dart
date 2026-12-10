class MediaImages {
  final String? prefixUrl;
  final String? squareImageUrl;
  final String? squareFullSizeImageUrl;
  final String? wideImageUrl;
  final String? wideFullSizeImageUrl;
  final String? extraWideImageUrl;
  final String? extraWideFullSizeImageUrl;

  const MediaImages({
    this.prefixUrl,
    this.squareImageUrl,
    this.squareFullSizeImageUrl,
    this.wideImageUrl,
    this.wideFullSizeImageUrl,
    this.extraWideImageUrl,
    this.extraWideFullSizeImageUrl,
  });

  /// --- LECTURE DEPUIS LA BASE ---
  /// Reconstruit les URLs complètes avec le protocole pour l'usage UI.
  factory MediaImages.fromMap(Map<String, dynamic> map) {
    final String? pfx = map['PrefixUrl'] as String?;
    final String base = (pfx != null && pfx.isNotEmpty) ? 'https://$pfx' : '';

    String? buildUrl(dynamic val) {
      if (val == null || val is! String || val.isEmpty) return null;
      return '$base$val';
    }

    return MediaImages(
      prefixUrl: pfx,
      squareImageUrl: buildUrl(map['SquareImageUrl']),
      squareFullSizeImageUrl: buildUrl(map['SquareFullSizeImageUrl']),
      wideImageUrl: buildUrl(map['WideImageUrl']),
      wideFullSizeImageUrl: buildUrl(map['WideFullSizeImageUrl']),
      extraWideImageUrl: buildUrl(map['ExtraWideImageUrl']),
      extraWideFullSizeImageUrl: buildUrl(map['ExtraWideFullSizeImageUrl']),
    );
  }

  /// --- ECRITURE VERS LA BASE ---
  /// Extrait le préfixe (sans https) et les chemins relatifs pour gagner de la place.
  Map<String, dynamic> toMap() {
    final cleanPrefix = prefixUrl?.replaceFirst(RegExp(r'^https?://'), '');
    final String fullPrefixWithProtocol = cleanPrefix != null ? 'https://$cleanPrefix' : '';

    String? cleanPath(String? url) {
      if (url == null || fullPrefixWithProtocol.isEmpty) return url;
      return url.startsWith(fullPrefixWithProtocol) 
          ? url.replaceFirst(fullPrefixWithProtocol, '') 
          : url;
    }

    return {
      'PrefixUrl': cleanPrefix,
      'SquareImageUrl': cleanPath(squareImageUrl),
      'SquareFullSizeImageUrl': cleanPath(squareFullSizeImageUrl),
      'WideImageUrl': cleanPath(wideImageUrl),
      'WideFullSizeImageUrl': cleanPath(wideFullSizeImageUrl),
      'ExtraWideImageUrl': cleanPath(extraWideImageUrl),
      'ExtraWideFullSizeImageUrl': cleanPath(extraWideFullSizeImageUrl),
    };
  }

  /// --- PARSING DEPUIS L'API ---
  static MediaImages? fromApiJson(dynamic images, {required bool isCategory}) {
    if (images is! Map<String, dynamic>) return null;

    final Map<String, dynamic> sqr = (images['sqr'] as Map<String, dynamic>?) ?? {};
    final Map<String, dynamic> cvr = (images['cvr'] as Map<String, dynamic>?) ?? {};
    final Map<String, dynamic> lsr = (images['lsr'] as Map<String, dynamic>?) ?? {};
    final Map<String, dynamic> pnr = (images['pnr'] as Map<String, dynamic>?) ?? {};

    String? sq = isCategory ? (sqr['md'] ?? sqr['xs']) : (sqr['xs'] ?? sqr['md']);
    String? sqFull = isCategory ? (sqr['lg'] ?? sqr['xl']) : (sqr['xl'] ?? sqr['lg']);
    sq ??= cvr['xs'];
    sqFull ??= cvr['lg'];

    final String? lsrXs = lsr['xs'];
    final String? lsrXl = lsr['xl'];
    final String? pnrSm = pnr['sm'];
    final String? pnrLg = pnr['lg'];

    // Calcul du préfixe et retrait immédiat du https://
    final String? autoPrefix = _calculatePrefix([sq, sqFull, lsrXs, lsrXl, pnrSm, pnrLg]);

    final result = MediaImages(
      prefixUrl: autoPrefix,
      squareImageUrl: _stripPrefix(sq, autoPrefix),
      squareFullSizeImageUrl: _stripPrefix(sqFull, autoPrefix),
      wideImageUrl: _stripPrefix(lsrXs, autoPrefix),
      wideFullSizeImageUrl: _stripPrefix(lsrXl, autoPrefix),
      extraWideImageUrl: _stripPrefix(pnrSm, autoPrefix),
      extraWideFullSizeImageUrl: _stripPrefix(pnrLg, autoPrefix),
    );

    return result.isEmpty ? null : result;
  }

  bool get isEmpty =>
      squareImageUrl == null &&
      squareFullSizeImageUrl == null &&
      wideImageUrl == null &&
      wideFullSizeImageUrl == null &&
      extraWideImageUrl == null &&
      extraWideFullSizeImageUrl == null;

  /// --- LOGIQUE INTERNE ---

  static String? _calculatePrefix(List<String?> urls) {
    final validUrls = urls.whereType<String>().toList();
    if (validUrls.isEmpty) return null;

    String candidate;
    if (validUrls.length == 1) {
      final url = validUrls.first;
      candidate = url.substring(0, url.lastIndexOf('/') + 1);
    } else {
      String first = validUrls.first;
      int lastSlashIndex = first.lastIndexOf('/');
      if (lastSlashIndex == -1) return null;

      candidate = first.substring(0, lastSlashIndex + 1);

      for (int i = 1; i < validUrls.length; i++) {
        if (!validUrls[i].startsWith(candidate)) {
          return _calculatePrefix([candidate.substring(0, candidate.length - 1), validUrls[i]]);
        }
      }
    }
    // Retire le protocole pour le stockage
    return candidate.replaceFirst(RegExp(r'^https?://'), '');
  }

  static String? _stripPrefix(dynamic value, String? prefixWithoutProtocol) {
    if (value == null || value is! String) return null;
    if (prefixWithoutProtocol == null || prefixWithoutProtocol.isEmpty) return value;
    
    final fullPrefix = 'https://$prefixWithoutProtocol';
    final fullPrefixHttp = 'http://$prefixWithoutProtocol';

    if (value.startsWith(fullPrefix)) return value.replaceFirst(fullPrefix, '');
    if (value.startsWith(fullPrefixHttp)) return value.replaceFirst(fullPrefixHttp, '');
    
    return value;
  }
}
