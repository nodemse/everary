import 'dart:io';
import 'dart:typed_data';

import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/features/publication_editor/models/editor_project.dart';

/// Implémentation de [SqlExecutor] au-dessus de sqflite.
/// Pas de transaction explicite : journal et synchro coupés à l'ouverture (la base est jetable, reconstruite à chaque génération).
class SqfliteExecutor implements SqlExecutor {
  final Database db;
  SqfliteExecutor(this.db);

  static Future<SqfliteExecutor> open(String path) async {
    final db = await openDatabase(path, singleInstance: false);
    await db.rawQuery('PRAGMA journal_mode=OFF');
    await db.rawQuery('PRAGMA synchronous=OFF');
    return SqfliteExecutor(db);
  }

  @override
  Future<void> execute(String sql, [List<Object?> args = const []]) => db.execute(sql, args);
  @override
  Future<int> insert(String sql, [List<Object?> args = const []]) => db.rawInsert(sql, args);
  @override
  Future<void> begin() async {}
  @override
  Future<void> commit() async {}
  @override
  Future<void> close() => db.close();
}

/// Noms de livres bibliques de la langue de l'application (BibleCluesInfo), sinon repli français.
BibleRefParser buildBibleParser() {
  final names = BibleCluesInfo().bibleBookNames;
  if (names.isEmpty) return BibleRefParser(kFrenchBibleBooks);
  return BibleRefParser([
    for (final b in names)
      BibleBookRef(b.bookNumber, [
        b.standardBookName, b.standardBookAbbreviation, b.officialBookAbbreviation,
        b.standardSingularBookName, b.standardSingularBookAbbreviation, b.officialSingularBookAbbreviation,
        b.standardPluralBookName, b.standardPluralBookAbbreviation,
      ].where((s) => s.trim().isNotEmpty).toList()),
    // On garde aussi les noms français : l'auteur peut écrire dans une autre langue que celle de l'app
    ...kFrenchBibleBooks,
  ]);
}

Future<({int first, int last})?> _resolveVerse(int book, int chapter, int verse, int chapterEnd, int verseEnd) async {
  try {
    final seg = await BibleCluesInfo().getBibleVerseId(book, chapter, verse, book2: book, chapter2: chapterEnd, verse2: verseEnd);
    final nwtr = seg['NWTR'];
    if (nwtr == null || (nwtr['start'] ?? 0) == 0) return null;
    return (first: nwtr['start']!, last: nwtr['end']!);
  } catch (e) {
    AppLogger.logger.w('Résolution du verset $book:$chapter:$verse impossible : $e');
    return null;
  }
}

/// Génère le .jwpub d'un projet. Le résultat est écrit dans le dossier temporaire de l'app.
Future<({File file, BuildResult result})> buildProjectJwpub(EditorProject project) async {
  final media = await project.loadMedia();
  final work = Directory(p.join(PathService().tempDirectory.path, 'jwpub_build_${project.id}'));
  if (work.existsSync()) work.deleteSync(recursive: true);
  try {
    final builder = JwpubBuilder(
      openDb: SqfliteExecutor.open,
      workDir: work,
      bibleParser: buildBibleParser(),
      resolveVerse: _resolveVerse,
    );
    final result = await builder.build(project.meta, project.docs, media);
    final out = File(p.join(PathService().tempDirectory.path, result.fileName));
    await out.writeAsBytes(Uint8List.fromList(result.jwpub), flush: true);
    return (file: out, result: result);
  } finally {
    if (work.existsSync()) work.deleteSync(recursive: true);
  }
}
