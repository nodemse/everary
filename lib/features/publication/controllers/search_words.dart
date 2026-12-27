import 'package:sqflite/sqflite.dart';

import 'package:everary/core/utils/search_utils.dart';

/// Pour chaque mot saisi, les expressions de l'index qui y répondent.
/// Renvoie null si un mot saisi est absent : comme JW Library, il n'y a alors aucun résultat.
/// Un mot terminé par « * » vaut pour les 16 mots les plus fréquents qui commencent ainsi ;
/// dans une écriture sans espaces, la saisie est découpée en mots de toutes les façons possibles.
Future<List<List<List<String>>>?> expandSearchTerms(
  Database db,
  List<String> typed,
  String indexTable, {
  int languageId = -1,
  bool unsegmented = false,
}) async {
  Future<List<String>> find(String where, Object argument, int limit) async {
    final rows = await db.rawQuery(
      '''
      SELECT Word.Word AS Word FROM Word
      JOIN $indexTable ON $indexTable.WordId = Word.WordId
      WHERE $where
      ORDER BY $indexTable.WordOccurrenceCount DESC
      LIMIT $limit
      ''',
      [argument],
    );
    return [for (final row in rows) row['Word'] as String];
  }

  final terms = <List<List<String>>>[];
  for (final input in typed) {
    final wildcard = input.endsWith('*');
    final text = normalizeSearchWord(
      wildcard ? input.substring(0, input.length - 1) : input,
      languageId,
      unsegmented: unsegmented,
    );
    final List<List<String>> alternatives;
    if (wildcard) {
      final prefix = '${text.replaceAll(RegExp('[!%_]'), '')}%';
      alternatives = [for (final word in await find('Word.Word LIKE ?', prefix, 16)) [word]];
    } else if (unsegmented) {
      // Les mots de l'index contenus dans la saisie, puis toutes les façons de la recomposer.
      final parts = <String>{
        for (var start = 0; start < text.length; start++)
          for (var end = start + 1; end <= text.length && end - start <= 24; end++) text.substring(start, end),
      }.toList();
      final known = <String>{};
      for (var i = 0; i < parts.length; i += 500) {
        final chunk = parts.sublist(i, i + 500 > parts.length ? parts.length : i + 500);
        final rows = await db.rawQuery(
          'SELECT Word.Word AS Word FROM Word JOIN $indexTable ON $indexTable.WordId = Word.WordId '
          'WHERE Word.Word IN (${List.filled(chunk.length, '?').join(',')})',
          chunk,
        );
        known.addAll([for (final row in rows) row['Word'] as String]);
      }
      alternatives = segmentations(text, known);
    } else {
      alternatives = [for (final word in await find('Word.Word = ?', text, 1)) [word]];
    }
    if (alternatives.isEmpty) return null;
    terms.add(alternatives);
  }
  return terms;
}
