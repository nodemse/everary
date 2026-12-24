import 'package:collection/collection.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/utils/format_utils.dart';

class BibleCluesInfo {
  static final BibleCluesInfo _instance = BibleCluesInfo._internal();
  factory BibleCluesInfo() => _instance;
  BibleCluesInfo._internal();

  List<BibleBookName> bibleBookNames = [];
  String chapterVerseSeparator = ':';
  String separator = ',';
  String rangeSeparator = '-';
  String nonConsecutiveRangeSeparator = ';';
  String superscriptionFullText = 'superscription';
  String superscriptionAbbreviationText = 'Sup';

  void fromJson(Map<String, dynamic> json, List<BibleBookName> bibleBookNames) {
    this.bibleBookNames = bibleBookNames;
    chapterVerseSeparator = json['ChapterVerseSeparator'] ?? ':';
    separator = json['Separator'] ?? ',';
    rangeSeparator = json['RangeSeparator'] ?? '-';
    nonConsecutiveRangeSeparator = json['NonconsecutiveChapterListSeparator'] ?? ';';
    superscriptionFullText = json['SuperscriptionTextFull'] ?? 'superscription';
    superscriptionAbbreviationText = json['SuperscriptionTextAbbreviation'] ?? 'Sup';
  }

  BibleBookName? getBook(String bookName) {
    // Cherche le livre correspondant dans BibleCluesInfo
    return bibleBookNames.firstWhereOrNull(
            (b) => b.standardBookName.toLowerCase() == bookName.toLowerCase() ||
            b.standardBookAbbreviation.toLowerCase() == bookName.toLowerCase() ||
            b.officialBookAbbreviation.toLowerCase() == bookName.toLowerCase() ||
            b.standardSingularBookName.toLowerCase() == bookName.toLowerCase() ||
            b.standardSingularBookAbbreviation.toLowerCase() == bookName.toLowerCase() ||
            b.officialSingularBookAbbreviation.toLowerCase() == bookName.toLowerCase() ||
            b.standardPluralBookName.toLowerCase() == bookName.toLowerCase() ||
            b.standardPluralBookAbbreviation.toLowerCase() == bookName.toLowerCase() ||
            b.officialPluralBookAbbreviation.toLowerCase() == bookName.toLowerCase()
    );
  }

  String updateBookName(String bookName) {
    return bibleBookNames.firstWhere((b) => b.standardBookName.toLowerCase() == bookName.toLowerCase()).standardBookName;
  }

  String getVerse(int book, int chapter, int verse, {String? localeCode, String type = 'standardBookName'}) {
    return getVerses(book, chapter, verse, book, chapter, verse, type: type);
  }

  String getVerses(int book1, int chapter1, int verse1, int book2, int chapter2, int verse2, {String type = 'standardBookName'}) {
    // Récupération des infos des livres
    BibleBookName bookName1 = bibleBookNames.elementAt(book1 - 1);
    String name1 = type == 'standardBookName' ? bookName1.standardBookName : type == 'standardBookAbbreviation' ? bookName1.standardBookAbbreviation : bookName1.officialBookAbbreviation;

    // Déterminer si on doit afficher le chapitre pour le livre 1
    // On ne l'affiche pas si c'est un livre à chapitre unique (isSingleChapter == true)
    bool showChapter1 = !(bookName1.isSingleChapter);

    // Formatage des chiffres
    final String formattedChapter1 = formatNumber(chapter1, format: '0');
    final String formattedChapter2 = formatNumber(chapter2, format: '0');

    String formatVerseText(int v) {
      if (v == 0) return superscriptionFullText;
      return formatNumber(v, format: '0');
    }

    String formattedVerse1Text = formatVerseText(verse1);
    String formattedVerse2Text = formatVerseText(verse2);

    // Helper pour construire la partie "Chapitre:Verset" ou juste "Verset"
    String buildRef(bool showChap, String chap, String verse) {
      return showChap ? '$chap$chapterVerseSeparator$verse' : verse;
    }

    // CAS 1 : Livres différents
    if (book1 != book2) {
      BibleBookName bookName2 = bibleBookNames.elementAt(book2 - 1);
      String name2 = type == 'standardBookName' ? bookName2.standardBookName : type == 'standardBookAbbreviation' ? bookName2.standardBookAbbreviation : bookName2.officialBookAbbreviation;
      bool showChapter2 = !(bookName2.isSingleChapter);

      String ref1 = buildRef(showChapter1, formattedChapter1, formattedVerse1Text);
      String ref2 = buildRef(showChapter2, formattedChapter2, formattedVerse2Text);

      return '$name1 $ref1 $nonConsecutiveRangeSeparator $name2 $ref2';
    }

    // CAS 2 : Même livre, chapitres différents
    else if (chapter1 != chapter2) {
      return '$name1 $formattedChapter1$chapterVerseSeparator$formattedVerse1Text $nonConsecutiveRangeSeparator $formattedChapter2$chapterVerseSeparator$formattedVerse2Text';
    }

    // CAS 3 : Même livre, même chapitre, versets différents
    else if (verse1 != verse2) {
      String refBase = showChapter1 ? '$name1 $formattedChapter1$chapterVerseSeparator$formattedVerse1Text' : '$name1 $formattedVerse1Text';

      String sep = (verse2 - verse1).abs() == 1 ? '$separator ' : rangeSeparator;
      return '$refBase$sep$formattedVerse2Text';
    }

    // CAS 4 : Tout est identique (un seul verset)
    return '$name1 ${buildRef(showChapter1, formattedChapter1, formattedVerse1Text)}';
  }

  Future<Map<String, Map<String, int>>> getBibleVerseId(
    int book1, int chapter1, int verse1, 
    {int? book2, int? chapter2, int? verse2}
  ) async {
    final mepsPath = getMepsUnitDatabasePath();
    final Database db = await openReadOnlyDatabase(mepsPath, singleInstance: false);

    final Map<String, Map<String, int>> bibleSegments = {
      'NWT': {'start': 0, 'end': 0},
      'NWTR': {'start': 0, 'end': 0},
    };

    final int endBook = book2 ?? book1;
    final int endChapter = chapter2 ?? chapter1;
    final int endVerse = verse2 ?? verse1;

    try {
      final List<Map<String, dynamic>> rangeData = await db.rawQuery("""
        SELECT 
          bi.Name, br.BookNumber, br.ChapterNumber, br.FirstBibleVerseId, br.FirstOrdinal,
          (SELECT COUNT(*) FROM BibleSuperscriptionLocation bsl 
          WHERE bsl.BookNumber = br.BookNumber AND bsl.ChapterNumber = br.ChapterNumber) as HasSup
        FROM BibleRange br
        INNER JOIN BibleInfo bi ON br.BibleInfoId = bi.BibleInfoId
        WHERE bi.Name IN ('NWTR', 'NWT') 
        AND ((br.BookNumber = ? AND br.ChapterNumber = ?) OR (br.BookNumber = ? AND br.ChapterNumber = ?))
      """, [book1, chapter1, endBook, endChapter]);

      for (var type in ['NWT', 'NWTR']) {
        final typeChapters = rangeData.where((e) => e['Name'] == type).toList();
        if (typeChapters.isEmpty) continue;

        final startData = typeChapters.firstWhere((e) => e['BookNumber'] == book1 && e['ChapterNumber'] == chapter1);
        final endData = typeChapters.firstWhere((e) => e['BookNumber'] == endBook && e['ChapterNumber'] == endChapter);

        final bool startHasSup = startData['HasSup'] > 0;
        final int firstBibleVerseId = startData['FirstBibleVerseId'];

        // --- CALCUL ID DÉBUT ---
        int startId;
        // Si verse1 == 0 OU si verse1 == 1 dans un chapitre avec suscription, 
        // on inclut la suscription en partant de FirstBibleVerseId
        if (verse1 == 0 || (verse1 == 1 && startHasSup)) {
          startId = firstBibleVerseId;
        } else if (startHasSup) {
          // Pour les versets 2, 3, etc., on applique le décalage de +1 de la suscription
          startId = firstBibleVerseId + verse1;
        } else {
          // Chapitre standard sans suscription
          startId = firstBibleVerseId + (verse1 - startData['FirstOrdinal'] as int);
        }

        // --- CALCUL ID FIN ---
        int endId;
        final int endFirstBibleVerseId = endData['FirstBibleVerseId'];
        final bool endHasSup = endData['HasSup'] > 0;

        if (endVerse == 0) {
          endId = endFirstBibleVerseId;
        } else if (endHasSup) {
          endId = endFirstBibleVerseId + endVerse;
        } else {
          endId = endFirstBibleVerseId + (endVerse - endData['FirstOrdinal'] as int);
        }

        bibleSegments[type] = {
          'start': startId,
          'end': endId,
        };
      }
    } finally {
      await db.close();
    }

    return bibleSegments;
  }

  /// Opération inverse de [getBibleVerseId] : retrouve (livre, chapitre, verset) à partir d'un BibleVerseId.
  /// [type] : 'NWTR' ou 'NWT' (numérotation MEPS). Retourne null si l'identifiant est introuvable.
  /// Le verset 0 correspond à la suscription d'un chapitre qui en a une.
  Future<({int book, int chapter, int verse})?> getVerseCoordinates(int bibleVerseId, {String type = 'NWTR'}) async {
    final mepsPath = getMepsUnitDatabasePath();
    final Database db = await openReadOnlyDatabase(mepsPath, singleInstance: false);

    try {
      final List<Map<String, dynamic>> rows = await db.rawQuery("""
        SELECT
          br.BookNumber, br.ChapterNumber, br.FirstBibleVerseId, br.FirstOrdinal,
          (SELECT COUNT(*) FROM BibleSuperscriptionLocation bsl
           WHERE bsl.BookNumber = br.BookNumber AND bsl.ChapterNumber = br.ChapterNumber) AS HasSup
        FROM BibleRange br
        INNER JOIN BibleInfo bi ON br.BibleInfoId = bi.BibleInfoId
        WHERE bi.Name = ? AND br.FirstBibleVerseId <= ?
        ORDER BY br.FirstBibleVerseId DESC
        LIMIT 1
      """, [type, bibleVerseId]);

      if (rows.isEmpty) return null;

      final row = rows.first;
      final int firstId = row['FirstBibleVerseId'] as int;
      final int firstOrdinal = (row['FirstOrdinal'] as int?) ?? 1;
      final bool hasSup = (row['HasSup'] as int? ?? 0) > 0;

      final int verse = hasSup ? bibleVerseId - firstId : bibleVerseId - firstId + firstOrdinal;
      if (verse < 0) return null;

      return (book: row['BookNumber'] as int, chapter: row['ChapterNumber'] as int, verse: verse);
    } finally {
      await db.close();
    }
  }
}

class BibleBookName {
  final int bookNumber;
  final String standardBookName;
  final String standardBookAbbreviation;
  final String officialBookAbbreviation;
  final String standardSingularBookName;
  final String standardSingularBookAbbreviation;
  final String officialSingularBookAbbreviation;
  final String standardPluralBookName;
  final String standardPluralBookAbbreviation;
  final String officialPluralBookAbbreviation;
  final bool isSingleChapter;
  final bool hasSuperscriptions;

  BibleBookName({
    required this.bookNumber,
    required this.standardBookName,
    required this.standardBookAbbreviation,
    required this.officialBookAbbreviation,
    required this.standardSingularBookName,
    required this.standardSingularBookAbbreviation,
    required this.officialSingularBookAbbreviation,
    required this.standardPluralBookName,
    required this.standardPluralBookAbbreviation,
    required this.officialPluralBookAbbreviation,
    required this.isSingleChapter,
    required this.hasSuperscriptions,
  });

  // Méthode pour désérialiser un BibleBookName à partir du JSON
  factory BibleBookName.fromJson(Map<String, dynamic> json) {
    return BibleBookName(
      bookNumber: json['BookNumber'],
      standardBookName: json['StandardBookName'],
      standardBookAbbreviation: json['StandardBookAbbreviation'],
      officialBookAbbreviation: json['OfficialBookAbbreviation'],
      standardSingularBookName: json['StandardSingularBookName'],
      standardSingularBookAbbreviation: json['StandardSingularBookAbbreviation'],
      officialSingularBookAbbreviation: json['OfficialSingularBookAbbreviation'],
      standardPluralBookName: json['StandardPluralBookName'],
      standardPluralBookAbbreviation: json['StandardPluralBookAbbreviation'],
      officialPluralBookAbbreviation: json['OfficialPluralBookAbbreviation'],
      isSingleChapter: json['IsSingleChapter'] == 1,
      hasSuperscriptions: json['HasSuperscriptions'] == 1
    );
  }
}