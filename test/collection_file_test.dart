import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:everary/features/study/collection_file.dart';

void main() {
  test('une collection partagée ne transporte pas de données locales', () {
    final text = encodeCollection({'name': 'Espérance'}, [
      {'kind': 'note', 'guid': 'abc', 'title': 'Note', 'text': 'texte', 'done': true},
      {'kind': 'tag', 'tagId': 4, 'title': 'Prière'},
    ]);
    final (collection, entries) = decodeCollection(text);

    expect(collection['name'], 'Espérance');
    expect(entries.first.keys, ['kind', 'title', 'text']);
    expect(entries.last['kind'], 'text');
  });

  test('un fichier reçu ne peut pas désigner un fichier local', () {
    final (_, entries) = decodeCollection(jsonEncode({
      'format': 'everary-collection',
      'collection': {'name': 'x'},
      'entries': [
        {'kind': 'image', 'path': '/data/secret', 'title': 'a'},
        {'kind': 'link', 'url': 'file:///data/secret'},
      ],
    }));

    expect(entries.first.containsKey('path'), isFalse);
    expect(entries.last.containsKey('url'), isFalse);
  });

  test('un autre fichier est refusé', () {
    expect(() => decodeCollection('{"format":"everary-theme"}'), throwsFormatException);
  });
}
