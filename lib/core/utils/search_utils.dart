/// Recherche dans une publication, selon les mêmes règles que JW Library.
library;

/// Les mots cherchés : en minuscules, coupés aux espaces et aux apostrophes (droite ou courbe),
/// sans ponctuation autour. Un « * » final demande les mots qui commencent ainsi.
List<String> searchTerms(String query) => [
  for (final part in query.toLowerCase().split(RegExp(r"[\s'’]+")))
    if (_clean(part) case final word when word.isNotEmpty && word != '*') word,
];

String _clean(String word) =>
    word.replaceAll(RegExp(r'^[^\p{L}\p{N}\p{M}]+|[^\p{L}\p{N}\p{M}*]+$', unicode: true), '');

/// Vrai si chaque mot cherché figure parmi les occurrences (`terms` : les rangs des mots cherchés).
bool hasAllTerms(Iterable<Map<String, dynamic>> hits, int termCount) =>
    {for (final hit in hits) ...hit['terms'] as Set<int>}.length == termCount;

/// Les suites de mots consécutifs qui forment l'expression exacte.
List<List<Map<String, dynamic>>> phraseMatches(List<Map<String, dynamic>> hits, int termCount) {
  final sorted = [...hits]..sort((a, b) => (a['index'] as int).compareTo(b['index'] as int));
  final matches = <List<Map<String, dynamic>>>[];
  for (var i = 0; i + termCount <= sorted.length; i++) {
    final first = sorted[i]['index'] as int;
    var found = true;
    for (var j = 0; found && j < termCount; j++) {
      found = sorted[i + j]['index'] == first + j && (sorted[i + j]['terms'] as Set<int>).contains(j);
    }
    if (found) {
      matches.add(sorted.sublist(i, i + termCount));
      i += termCount - 1;
    }
  }
  return matches;
}
