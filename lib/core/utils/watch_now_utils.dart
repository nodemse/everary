/// Lecture de la réponse de l'API des médias pour « Regarder maintenant ».
library;

/// Les chaînes diffusées en continu : sous-catégories de « VideoOnDemand » que jw.org
/// propose en continu et n'écarte pas de « Regarder maintenant ».
List<String> watchNowChannels(Object? category) => [
  if (category case {'subcategories': final List<dynamic> channels})
    for (final channel in channels)
      if (channel case {'key': final String key, 'tags': final List<dynamic> tags})
        if (tags.contains('StreamThisChannelEnabled') && !tags.contains('WatchNowExclude')) key,
];

/// Clés des vidéos d'une chaîne, rangées dans ses sous-catégories.
Set<String> videoKeys(Object? category) {
  final keys = <String>{};
  void walk(Object? node) {
    if (node is! Map) return;
    for (final item in (node['media'] as List?) ?? const []) {
      if (item case {'languageAgnosticNaturalKey': final String key}) {
        if (item['type'] != 'audio') keys.add(key);
      }
    }
    for (final sub in (node['subcategories'] as List?) ?? const []) {
      walk(sub);
    }
  }

  walk(category);
  return keys;
}
