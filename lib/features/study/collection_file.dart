import 'dart:convert';

/// Extension des collections partagées entre utilisateurs.
const String collectionExtension = 'everarycollection';

const String _format = 'everary-collection';

String encodeCollection(Map<String, dynamic> collection, List<Map<String, dynamic>> entries) => jsonEncode({
  'format': _format,
  'collection': collection,
  'entries': [
    for (final entry in entries)
      if (entry['kind'] == 'tag')
        // Une catégorie n'existe que chez celui qui partage : il reste son nom
        {'kind': 'text', 'title': entry['title'], 'text': ''}
      else
        {
          for (final e in entry.entries)
            if (e.key != 'guid' && e.key != 'path' && e.key != 'done') e.key: e.value,
        },
  ],
});

/// Fichier reçu : on ne garde ni chemin de fichier local ni lien d'un autre type que web ou jwpub.
(Map<String, dynamic>, List<Map<String, dynamic>>) decodeCollection(String text) {
  final json = jsonDecode(text) as Map<String, dynamic>;
  if (json['format'] != _format) throw const FormatException('format');
  final entries = <Map<String, dynamic>>[];
  for (final raw in json['entries'] as List) {
    final entry = Map<String, dynamic>.from(raw as Map)
      ..remove('guid')
      ..remove('path');
    final url = '${entry['url'] ?? ''}';
    if (url.isNotEmpty && !const ['http', 'https', 'jwpub'].contains(Uri.tryParse(url)?.scheme)) entry.remove('url');
    entries.add(entry);
  }
  return (Map<String, dynamic>.from(json['collection'] as Map), entries);
}
