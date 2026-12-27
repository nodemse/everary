import 'package:sqflite/sqflite.dart';

/// Pour chaque mot de l'index à chercher, les rangs des mots saisis auxquels il répond.
/// Renvoie null si un mot saisi est absent : comme JW Library, il n'y a alors aucun résultat.
/// Un mot terminé par « * » vaut pour les 16 mots les plus fréquents qui commencent ainsi.
Future<Map<String, Set<int>>?> expandSearchTerms(Database db, List<String> terms, String indexTable) async {
  final words = <String, Set<int>>{};
  for (var i = 0; i < terms.length; i++) {
    final term = terms[i];
    final wildcard = term.endsWith('*');
    final text = wildcard ? term.substring(0, term.length - 1) : term;
    final rows = await db.rawQuery(
      '''
      SELECT Word.Word AS Word FROM Word
      JOIN $indexTable ON $indexTable.WordId = Word.WordId
      WHERE ${wildcard ? "Word.Word LIKE ? ESCAPE '!'" : 'Word.Word = ?'}
      ORDER BY $indexTable.WordOccurrenceCount DESC
      LIMIT ${wildcard ? 16 : 1}
      ''',
      [wildcard ? '${text.replaceAll(RegExp('[!%_]'), '')}%' : text],
    );
    if (rows.isEmpty) return null;
    for (final row in rows) {
      (words[row['Word'] as String] ??= {}).add(i);
    }
  }
  return words;
}
