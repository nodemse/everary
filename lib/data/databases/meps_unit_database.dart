import 'package:sqflite/sqflite.dart';
import 'package:synchronized/synchronized.dart';

import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/data/meps/meps_languages.dart';

class MepsunitDatabase {
  // Un seul accès à la fois depuis cette classe (évite les appels simultanés)
  static final Lock _lock = Lock();

  /// Réessaie si la base est verrouillée (SQLITE_BUSY)
  static Future<T> _withRetry<T>(Future<T> Function() action, {int tries = 6}) async {
    for (var i = 0; i < tries; i++) {
      try {
        return await action();
      } on DatabaseException catch (e) {
        final isLocked = e.toString().contains('database is locked') ||
            e.toString().contains('SQLITE_BUSY');
        if (!isLocked || i == tries - 1) rethrow;
        await Future.delayed(Duration(milliseconds: 250 * (i + 1)));
      }
    }
    throw StateError('unreachable');
  }

  static Future<void> loadBibleCluesInfo(String mepsLanguageSymbol) {
    return _lock.synchronized(() async {
      final language = MepsLanguages.fromSymbol(mepsLanguageSymbol);
      if (language == null) {
        AppLogger.logger.w('Aucune BibleCluesInfo pour la langue $mepsLanguageSymbol');
        return;
      }

      final mepsFilePath = getMepsUnitDatabasePath();
      if (mepsFilePath.isEmpty) return;

      Database? db;
      try {
        final Database opened =
            await _withRetry(() => openReadOnlyDatabase(mepsFilePath, singleInstance: false));
        db = opened;

        final result = await _withRetry(() => opened.rawQuery("""
          SELECT
            BibleCluesInfoId,
            ChapterVerseSeparator,
            Separator,
            RangeSeparator,
            NonconsecutiveChapterListSeparator,
            SuperscriptionTextFull,
            SuperscriptionTextAbbreviation
          FROM BibleCluesInfo
          WHERE BibleInfoId = 2 AND LanguageId = ?
        """, [language.languageId]));

        if (result.isEmpty) {
          AppLogger.logger.w('Aucune BibleCluesInfo pour la langue $mepsLanguageSymbol');
          return;
        }

        final result2 = await _withRetry(() => opened.rawQuery("""
          SELECT DISTINCT
            BibleBookName.*,
            BibleBookInfo.IsSingleChapter,
            BibleBookInfo.HasSuperscriptions
          FROM BibleBookName
          INNER JOIN BibleBookInfo ON BibleBookName.BookNumber = BibleBookInfo.BookNumber
          WHERE BibleBookName.BibleCluesInfoId = ?
        """, [result.first['BibleCluesInfoId']]));

        final bibleBookNames =
            result2.map((book) => BibleBookName.fromJson(book)).toList();
        BibleCluesInfo().fromJson(result.first, bibleBookNames);
      } catch (e, stackTrace) {
        AppLogger.logger.e(
          'Erreur lors de la récupération des informations de la Bible',
          error: e,
          stackTrace: stackTrace,
        );
      } finally {
        try {
          await db?.close();
        } catch (_) {}
      }
    });
  }
}