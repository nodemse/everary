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

// ── Adaptation à la langue ──────────────────────────────────────────────────

/// Écritures sans espaces entre les mots : la saisie est découpée avec les mots de la publication.
const unsegmentedScripts = {'CAMBODIAN', 'THAI', 'JAPANESE', 'CHINESE', 'LAOTIAN', 'MYANMAR', 'TIBETAN'};

/// Met un mot saisi sous la forme de l'index (`languageId` : langue MEPS de la publication).
String normalizeSearchWord(String word, int languageId, {bool unsegmented = false}) {
  var result = word.toLowerCase().replaceAll(RegExp('[′·ʹ\u00ad]'), '');
  if (languageId == 7) result = romajiToKana(result);
  if (const {2, 184, 230}.contains(languageId)) result = _strip(result, _dotBelow, '\u0323');
  if (languageId == 6) result = _strip(result, _lineBelow, '\u0331');
  if (languageId == 2) result = result.replaceAll('ë', 'e').replaceAll('ï', 'i');
  return unsegmented ? result.replaceAll('\u200b', '') : result;
}

const _dotBelow = {
  'a': 'ạ', 'ă': 'ặ', 'â': 'ậ', 'b': 'ḅ', 'd': 'ḍ', 'e': 'ẹ', 'ê': 'ệ', 'h': 'ḥ', 'i': 'ị', 'k': 'ḳ', 'l': 'ḷ',
  'm': 'ṃ', 'n': 'ṇ', 'o': 'ọ', 'ô': 'ộ', 'ơ': 'ợ', 'r': 'ṛ', 's': 'ṣ', 't': 'ṭ', 'u': 'ụ', 'ư': 'ự', 'v': 'ṿ',
  'w': 'ẉ', 'y': 'ỵ', 'z': 'ẓ',
};
const _lineBelow = {
  'b': 'ḇ', 'd': 'ḏ', 'h': 'ẖ', 'k': 'ḵ', 'l': 'ḻ', 'n': 'ṉ', 'r': 'ṟ', 't': 'ṯ', 'z': 'ẕ',
};

/// Retire un signe placé sous les lettres, qu'il soit combiné ou inclus dans la lettre.
String _strip(String word, Map<String, String> composed, String mark) {
  var result = word.replaceAll(mark, '');
  for (final entry in composed.entries) {
    result = result.replaceAll(entry.value, entry.key);
  }
  return result;
}

// Japonais écrit en lettres latines → hiragana.
final Map<String, String> _kana = () {
  const vowels = ['a', 'i', 'u', 'e', 'o'];
  final table = <String, String>{};
  void row(String consonant, String kana) {
    final syllables = kana.split(' ');
    for (var i = 0; i < syllables.length; i++) {
      if (syllables[i] != '-') table['$consonant${vowels[i]}'] = syllables[i];
    }
  }

  row('', '- い う え お');
  row('k', 'か き く け こ');
  row('s', 'さ し す せ そ');
  row('t', 'た ち つ て と');
  row('n', 'な に ぬ ね の');
  row('h', 'は ひ ふ へ ほ');
  row('m', 'ま み む め も');
  row('y', 'や い ゆ いぇ よ');
  row('r', 'ら り る れ ろ');
  row('w', 'わ うぃ う うぇ を');
  row('g', 'が ぎ ぐ げ ご');
  row('z', 'ざ じ ず ぜ ぞ');
  row('d', 'だ ぢ づ で ど');
  row('b', 'ば び ぶ べ ぼ');
  row('p', 'ぱ ぴ ぷ ぺ ぽ');
  row('f', 'ふぁ ふぃ ふ ふぇ ふぉ');
  row('v', 'ヴぁ ヴぃ ヴ ヴぇ ヴぉ');
  row('j', 'じゃ じ じゅ じぇ じょ');
  row('sh', 'しゃ し しゅ しぇ しょ');
  row('ch', 'ちゃ ち ちゅ ちぇ ちょ');
  row('ts', 'つぁ つぃ つ つぇ つぉ');
  row('l', 'ぁ ぃ ぅ ぇ ぉ');
  const small = ['ゃ', 'ぃ', 'ゅ', 'ぇ', 'ょ'];
  const palatal = {
    'ky': 'き', 'sy': 'し', 'ty': 'ち', 'ny': 'に', 'hy': 'ひ', 'fy': 'ふ', 'my': 'み', 'ry': 'り',
    'gy': 'ぎ', 'zy': 'じ', 'dy': 'ぢ', 'by': 'び', 'py': 'ぴ', 'vy': 'ヴ', 'th': 'て', 'dh': 'で', 'ly': '',
  };
  for (final entry in palatal.entries) {
    row(entry.key, [for (final sign in small) '${entry.value}$sign'].join(' '));
  }
  // « syi » s'écrit sans petite voyelle
  table['syi'] = 'し';
  table['nn'] = 'ん';
  table['ltu'] = 'っ';
  for (var digit = 0; digit < 10; digit++) {
    table['$digit'] = '$digit';
  }
  return table;
}();

/// Renvoie la saisie telle quelle si elle n'est pas entièrement lisible en japonais.
String romajiToKana(String text) {
  final result = StringBuffer();
  var i = 0;
  while (i < text.length) {
    // Consonne doublée : petit « tsu »
    if (i + 1 < text.length && text[i] == text[i + 1] && !'aiueon'.contains(text[i])) {
      result.write('っ');
      i++;
      continue;
    }
    var length = 3;
    while (length > 0 && !(i + length <= text.length && _kana.containsKey(text.substring(i, i + length)))) {
      length--;
    }
    if (length == 0) return text;
    result.write(_kana[text.substring(i, i + length)]);
    i += length;
  }
  return result.toString();
}

/// Toutes les façons de découper `text` en mots connus (au plus `limit`).
List<List<String>> segmentations(String text, Set<String> words, {int limit = 32}) {
  final memo = <int, List<List<String>>>{};
  List<List<String>> from(int start) => memo[start] ??= () {
    if (start == text.length) return [<String>[]];
    final found = <List<String>>[];
    for (var end = text.length; end > start && found.length < limit; end--) {
      final word = text.substring(start, end);
      if (!words.contains(word)) continue;
      for (final rest in from(end)) {
        if (found.length == limit) break;
        found.add([word, ...rest]);
      }
    }
    return found;
  }();
  return text.isEmpty ? [] : from(0);
}

// ── Correspondances dans un article ou un verset ────────────────────────────

/// Une occurrence d'un mot saisi : `length` mots de l'index à partir du rang `start`.
typedef SearchSpan = ({int start, int length});

/// Pour chaque mot saisi (une liste d'expressions possibles), ses occurrences d'après le rang
/// des mots. Null si l'un d'eux est absent.
List<List<SearchSpan>>? findSpans(List<List<List<String>>> terms, Map<String, Set<int>> positions) {
  final result = <List<SearchSpan>>[];
  for (final alternatives in terms) {
    final spans = <SearchSpan>{};
    for (final phrase in alternatives) {
      for (final start in positions[phrase.first] ?? const <int>{}) {
        var found = true;
        for (var k = 1; found && k < phrase.length; k++) {
          found = positions[phrase[k]]?.contains(start + k) ?? false;
        }
        if (found) spans.add((start: start, length: phrase.length));
      }
    }
    if (spans.isEmpty) return null;
    result.add(spans.toList()..sort((a, b) => a.start.compareTo(b.start)));
  }
  return result;
}

/// Les expressions exactes : les mots saisis à la suite les uns des autres.
List<SearchSpan> phraseSpans(List<List<SearchSpan>> spans) {
  final phrases = <SearchSpan>[];
  var after = 0;
  for (final first in spans.first) {
    if (first.start < after) continue;
    var ends = {first.start + first.length};
    for (var i = 1; i < spans.length && ends.isNotEmpty; i++) {
      ends = {
        for (final span in spans[i])
          if (ends.contains(span.start)) span.start + span.length,
      };
    }
    if (ends.isEmpty) continue;
    after = ends.first;
    phrases.add((start: first.start, length: after - first.start));
  }
  return phrases;
}

/// Le texte d'un paragraphe tel que l'index le compte. Dans certains articles (aperçus de livres),
/// plusieurs blocs portent le même numéro : ils se suivent dans l'index. `slice` est le premier.
String paragraphBlocks(String documentHtml, int paragraphId, String slice) {
  final blocks = RegExp(
    '<(p|h[1-6])\\b[^>]*\\bdata-pid="$paragraphId"[^>]*>.*?</\\1>',
    dotAll: true,
  ).allMatches(documentHtml).toList();
  return blocks.length < 2 ? slice : blocks.map((block) => block[0]!).join();
}
