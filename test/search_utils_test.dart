import 'package:everary/core/utils/search_utils.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> hit(int index, Set<int> terms) => {'index': index, 'terms': terms};

void main() {
  test('découpe la saisie, apostrophe courbe comprise', () {
    expect(searchTerms('  L’amour, de Dieu ! '), ['l', 'amour', 'de', 'dieu']);
    expect(searchTerms('aim* * '), ['aim*']);
  });

  test('expression exacte et mots d’un même paragraphe', () {
    final hits = [hit(4, {1}), hit(3, {0}), hit(9, {0}), hit(12, {1})];
    expect(phraseMatches(hits, 2).length, 1);
    expect(hasAllTerms(hits, 2), isTrue);
    expect(hasAllTerms([hit(3, {0})], 2), isFalse);
    // un mot saisi deux fois
    expect(phraseMatches([hit(1, {0, 1}), hit(2, {0, 1})], 2).length, 1);
  });
}
