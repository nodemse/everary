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
    // Le catalogue local ne connaît que la clé sans langue
    final both = indexByNaturalKey([
      {'naturalKey': 'pub-imc_F_8_AUDIO', 'languageAgnosticNaturalKey': 'pub-imc_8_AUDIO'},
    ]);
    expect(both['pub-imc_8_AUDIO'], isNotNull);
    expect(both['pub-imc_F_8_AUDIO'], isNotNull);
  });
}
