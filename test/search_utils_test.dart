import 'package:everary/core/utils/search_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('découpe la saisie, apostrophe courbe comprise', () {
    expect(searchTerms('  L’amour, de Dieu ! '), ['l', 'amour', 'de', 'dieu']);
    expect(searchTerms('aim* * '), ['aim*']);
  });

  test('adapte le mot à la langue', () {
    expect(normalizeSearchWord('Ọmọ', 230), 'omo');
    expect(normalizeSearchWord('Ọmọ', 1), 'ọmọ');
    expect(romajiToKana('kekkon'), 'kekkon'); // « n » seul n’est pas lisible : saisie inchangée
    expect(romajiToKana('gakkou'), 'がっこう');
  });

  test('découpe une écriture sans espaces de toutes les façons', () {
    expect(segmentations('abc', {'a', 'b', 'c', 'ab'}), [
      ['ab', 'c'],
      ['a', 'b', 'c'],
    ]);
    expect(segmentations('abd', {'a', 'b'}), isEmpty);
  });

  test('occurrences et expression exacte', () {
    final positions = {
      'de': {1, 7},
      'dieu': {2, 9},
      'amour': {0},
    };
    final spans = findSpans([
      [
        ['de'],
      ],
      [
        ['dieu'],
      ],
    ], positions)!;
    expect(phraseSpans(spans), [(start: 1, length: 2)]);
    expect(
      findSpans([
        [
          ['de', 'dieu'],
        ],
      ], positions),
      [
        [(start: 1, length: 2)],
      ],
    );
    expect(
      findSpans([
        [
          ['rien'],
        ],
      ], positions),
      isNull,
    );
  });
}
