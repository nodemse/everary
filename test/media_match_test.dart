import 'package:everary/core/utils/media_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("les pistes sont associées par clé, pas par position", () {
    final index = indexByNaturalKey([
      {'naturalKey': 'b', 'files': []},
      {'title': 'sans clé'},
      {'naturalKey': 'a'},
    ]);
    expect(index.keys, ['b', 'a']);
    expect(indexByNaturalKey(null), isEmpty);
  });
}
