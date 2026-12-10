/// Modèle représentant une langue (table Language).
class MediaLanguage {
  final String symbol;
  final String? locale;
  final String? vernacular;
  final String? name;
  final bool isLanguagePair;
  final bool isSignLanguage;
  final bool isRtl;
  final String? eTag;
  final String? lastModified;

  const MediaLanguage({
    required this.symbol,
    this.locale,
    this.vernacular,
    this.name,
    this.isLanguagePair = false,
    this.isSignLanguage = false,
    this.isRtl = false,
    this.eTag,
    this.lastModified,
  });

  Map<String, dynamic> toMap() => {
        'Symbol': symbol,
        'Locale': locale,
        'Vernacular': vernacular,
        'Name': name,
        'IsLanguagePair': isLanguagePair ? 1 : 0,
        'IsSignLanguage': isSignLanguage ? 1 : 0,
        'IsRtl': isRtl ? 1 : 0,
        'Etag': eTag,
        'LastModified': lastModified,
      };

  factory MediaLanguage.fromMap(Map<String, dynamic> map) => MediaLanguage(
        symbol: map['Symbol'] as String,
        locale: map['Locale'] as String?,
        vernacular: map['Vernacular'] as String?,
        name: map['Name'] as String?,
        isLanguagePair: (map['IsLanguagePair'] as int? ?? 0) == 1,
        isSignLanguage: (map['IsSignLanguage'] as int? ?? 0) == 1,
        isRtl: (map['IsRtl'] as int? ?? 0) == 1,
        eTag: map['Etag'] as String?,
        lastModified: map['LastModified'] as String?,
      );

  /// Construit une Language depuis la map brute JSON de l'API.
  factory MediaLanguage.fromApiJson(
    Map<String, dynamic> data, {
    String? eTag,
    String? lastModified,
  }) =>
      MediaLanguage(
        symbol: data['code'] as String? ?? '',
        locale: data['locale'] as String?,
        vernacular: data['vernacular'] as String?,
        name: data['name'] as String?,
        isLanguagePair: data['isLangPair'] as bool? ?? false,
        isSignLanguage: data['isSignLanguage'] as bool? ?? false,
        isRtl: data['isRTL'] as bool? ?? false,
        eTag: eTag,
        lastModified: lastModified,
      );
}
