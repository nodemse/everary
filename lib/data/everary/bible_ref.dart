import 'dart:typed_data';

import 'package:html/parser.dart' as html_parser;
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/shared/actions/note_webview_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Référence biblique (un chapitre, un verset ou une plage dans un même chapitre).
class BibleRef {
  const BibleRef(this.book, this.chapter, [this.verse, this.lastVerse]);

  final int book;
  final int chapter;
  final int? verse;
  final int? lastVerse;

  static final RegExp _pattern = RegExp(r'^(.+?)\s*(\d+)(?:\s*[:.]\s*(\d+)(?:\s*[-–]\s*(\d+))?)?$');

  /// Lit « Jean 3:16 », « Jn 3:16-18 » ou « Psaume 23 » dans la langue de la bibliothèque.
  static BibleRef? parse(String input) {
    final match = _pattern.firstMatch(input.trim().replaceAll('\u00a0', ' '));
    if (match == null) return null;
    final name = match.group(1)!.trim();
    final info = BibleCluesInfo();
    final book = info.getBook(name) ?? info.getBook(name.replaceAll(RegExp(r'\.$'), '')) ?? info.getBook('$name.');
    if (book == null) return null;
    var chapter = int.parse(match.group(2)!);
    var verse = int.tryParse(match.group(3) ?? '');
    // Livre d'un seul chapitre : « Jude 4 » désigne un verset
    if (book.isSingleChapter && verse == null) {
      verse = chapter;
      chapter = 1;
    }
    return BibleRef(book.bookNumber, chapter, verse, int.tryParse(match.group(4) ?? '') ?? verse);
  }

  static BibleRef? fromKey(String key) {
    final parts = key.split(':').map(int.tryParse).toList();
    if (parts.length < 2 || parts[0] == null || parts[1] == null) return null;
    return BibleRef(parts[0]!, parts[1]!, parts.length > 2 ? parts[2] : null, parts.length > 3 ? parts[3] : null);
  }

  /// Forme stockée, indépendante de la langue.
  String get key => [book, chapter, ?verse, ?lastVerse].join(':');

  String get label {
    try {
      final info = BibleCluesInfo();
      if (verse == null) {
        final name = info.bibleBookNames[book - 1].standardBookName;
        return '$name $chapter';
      }
      return info.getVerses(book, chapter, verse!, book, chapter, lastVerse ?? verse!);
    } catch (_) {
      return '$book $chapter${verse == null ? '' : ':$verse'}';
    }
  }

  static Publication? bible() => PublicationRepository().getLookUpBible() ?? findDownloadedBible();

  /// Texte brut des versets dans la Bible de consultation ('' si aucune Bible téléchargée).
  Future<String> text() async {
    final publication = bible();
    if (publication == null) return '';
    Database? opened;
    final buffer = StringBuffer();
    try {
      final segments = await BibleCluesInfo().getBibleVerseId(
        book, chapter, verse ?? 1, book2: book, chapter2: chapter, verse2: lastVerse ?? verse ?? 200);
      final segment = segments[publication.keySymbol.contains('nwt') ? 'NWTR' : 'NWT'] ?? const <String, int>{};
      final start = segment['start'] ?? -1;
      final end = segment['end'] ?? -1;
      if (start < 0 || end < 0) return '';
      final database = publication.documentsManager?.database ??
          (opened = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false));
      final rows = await database.rawQuery(
          'SELECT Content FROM BibleVerse WHERE BibleVerseId BETWEEN ? AND ? ORDER BY BibleVerseId', [start, end]);
      for (final row in rows) {
        if (row['Content'] == null) continue;
        final fragment = html_parser.parseFragment(decodeBlobContent(row['Content'] as Uint8List, publication.hash!));
        for (final element in fragment.querySelectorAll('a.fn, a.b, a.m, sup')) {
          element.remove();
        }
        buffer.write('${fragment.text} ');
      }
    } catch (e) {
      AppLogger.logger.e('BibleRef.text: $e');
    } finally {
      await opened?.close();
    }
    return buffer.toString().replaceAll(RegExp(r'[\s\u00a0]+'), ' ').trim();
  }

  /// Ouvre le chapitre, sur les versets visés. false si aucune Bible n'est disponible.
  Future<bool> open() async {
    final publication = bible();
    if (publication == null) return false;
    await showPageBibleChapter(publication, book, chapter, firstVerse: verse, lastVerse: lastVerse ?? verse);
    return true;
  }
}
