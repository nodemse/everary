import 'dart:typed_data';

import 'package:html/parser.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/scope_paragraphs.dart';
import 'package:everary/core/utils/search_utils.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/publication/controllers/search_words.dart';
import 'package:everary/features/publication/models/position_adjustment.dart';

class PublicationSearchController {
  final Publication publication;
  final List<Map<String, dynamic>> _documents = [];
  final List<Map<String, dynamic>> _verses = [];
  int nbWordResultsInDocuments = 0;
  int nbWordResultsInVerses = 0;
  List<Map<String, dynamic>> documents = [];
  List<Map<String, dynamic>> verses = [];
  List<int> versesRanking = [];

  List<String> wordsSelectedDocument = [];
  List<String> wordsSelectedVerse = [];

  PublicationSearchController(this.publication);

  Future<void> searchDocuments(String query, int searchScope, {bool newSearch = false}) async {
    if (newSearch) {
      _documents.clear();
    }
    nbWordResultsInDocuments = 0;
    documents.clear();

    if (_documents.isEmpty) {
      _documents.addAll(await searchWordInDocuments(searchTerms(query)));
    }

    for (final doc in _documents) {
      final paragraphs = <Map<String, dynamic>>[];
      var occurrences = 0;
      for (final para in doc['paragraphs'] as List<Map<String, dynamic>>) {
        final words = para['words'] as List<Map<String, dynamic>>;
        var spans = para['spans'] as List<List<SearchSpan>>;
        var shown = words;
        if (searchScope == 1) {
          // Tous les mots saisis dans le même paragraphe
          if (spans.any((term) => term.isEmpty)) continue;
        } else if (searchScope == 2) {
          // Expression exacte
          final phrases = phraseSpans(spans);
          if (phrases.isEmpty) continue;
          shown = [
            for (final word in words)
              if (phrases.any((p) => word['index'] >= p.start && word['index'] < p.start + p.length)) word,
          ];
          spans = [phrases];
        }
        occurrences += spans.fold<int>(0, (sum, term) => sum + term.length);
        paragraphs.add({...para, 'words': shown});
      }
      if (paragraphs.isNotEmpty) {
        documents.add({...doc, 'paragraphs': paragraphs, 'occurrences': occurrences});
        nbWordResultsInDocuments += occurrences;
      }
    }
    documents.sort((a, b) => b['occurrences'].compareTo(a['occurrences']));
  }

  /* DOCUMENTS */
  Future<List<Map<String, dynamic>>> getDocuments(List<int> textUnitIds) async {
    if (textUnitIds.isEmpty) return [];
    final ids = textUnitIds.join(',');
    return await publication.documentsManager!.database.rawQuery('''
      SELECT DocumentId, Title, MepsDocumentId, TextPositions, TextLengths, ScopeParagraphData
      FROM Document
      JOIN TextUnit ON Document.DocumentId = TextUnit.Id
      JOIN SearchTextRangeDocument ON TextUnit.Id = SearchTextRangeDocument.TextUnitId
      WHERE TextUnit.Type = 'Document' AND TextUnit.Id IN ($ids)
    ''');
  }

  Future<List<Map<String, dynamic>>> getParagraphsMap(List<int> documentIds) async {
    if (documentIds.isEmpty) return [];
    return await publication.documentsManager!.database.rawQuery('''
      SELECT DocumentId, ParagraphIndex, BeginPosition, EndPosition
      FROM DocumentParagraph
      WHERE DocumentId IN (${documentIds.join(',')})
    ''');
  }

  Future<List<Map<String, dynamic>>> searchWordInDocuments(List<String> typed) async {
    final search = await _searchIndex(typed, 'SearchIndexDocument');
    wordsSelectedDocument = search?.words ?? [];
    if (search == null) return [];

    final ids = search.units.keys.toList();
    final docsList = await getDocuments(ids);
    final paragraphsList = await getParagraphsMap(ids);
    final paragraphsByDoc = <int, Map<int, Map<String, dynamic>>>{};
    for (final p in paragraphsList) {
      (paragraphsByDoc[p['DocumentId'] as int] ??= {})[p['ParagraphIndex'] as int] = p;
    }

    final results = <Map<String, dynamic>>[];
    for (final doc in docsList) {
      final docId = doc['DocumentId'] as int;
      final unit = search.units[docId]!;
      final positions = getWordsPositionsAndParagraphId(doc['TextPositions']);
      final lengths = getWordsLengths(doc['TextLengths']);
      final paragraphs = <int, Map<String, dynamic>>{};
      // Comme JW Library, « le même paragraphe » se lit dans ScopeParagraphData
      final scopeData = doc['ScopeParagraphData'] as Uint8List?;
      final scope = scopeData == null || scopeData.isEmpty ? null : ScopeParagraphs(scopeData);

      for (var term = 0; term < unit.spans.length; term++) {
        for (final span in unit.spans[term]) {
          for (var index = span.start; index < span.start + span.length; index++) {
            if (index >= positions.length) continue;
            final paragraphId = positions[index]['paragraphId']!;
            final info = paragraphsByDoc[docId]?[paragraphId];
            if (info == null) continue;
            final paragraph = paragraphs[scope?.paragraphOf(index) ?? paragraphId] ??= {
              'paragraphId': paragraphId,
              'begin': info['BeginPosition'],
              'end': info['EndPosition'],
              'words': <Map<String, dynamic>>[],
              'spans': List.generate(unit.spans.length, (_) => <SearchSpan>[]),
            };
            if (index == span.start) (paragraph['spans'] as List<List<SearchSpan>>)[term].add(span);
            final words = paragraph['words'] as List<Map<String, dynamic>>;
            if (words.any((w) => w['index'] == index)) continue;
            words.add({
              'index': index,
              'startHighlight': positions[index]['startPosition'],
              'endHighlight': positions[index]['startPosition']! + lengths[index],
            });
          }
        }
      }
      for (final paragraph in paragraphs.values) {
        (paragraph['words'] as List<Map<String, dynamic>>).sort((a, b) => a['index'].compareTo(b['index']));
      }

      results.add({
        'documentId': docId,
        'mepsDocumentId': doc['MepsDocumentId'],
        'title': doc['Title'],
        'paragraphs': paragraphs.values.toList()..sort((a, b) => a['paragraphId'].compareTo(b['paragraphId'])),
      });
    }
    return results;
  }

  /* VERSETS DE LA BIBLE */
  Future<void> searchBibleVerses(String query, bool isExactMatch, {bool newSearch = false}) async {
    if (newSearch) {
      _verses.clear();
    }
    nbWordResultsInVerses = 0;
    verses.clear();

    if (versesRanking.isEmpty) {
      await findRankingBlob();
    }

    if (_verses.isEmpty) {
      _verses.addAll(await searchWordInBibleVerses(searchTerms(query)));
    }

    for (final verse in _verses) {
      final spans = verse['spans'] as List<List<SearchSpan>>;
      final words = verse['words'] as List<Map<String, dynamic>>;
      if (!isExactMatch) {
        final occurrences = spans.fold<int>(0, (sum, term) => sum + term.length);
        verses.add({...verse, 'occurrences': occurrences});
        nbWordResultsInVerses += occurrences;
        continue;
      }
      final phrases = phraseSpans(spans);
      if (phrases.isEmpty) continue;
      verses.add({
        ...verse,
        'occurrences': phrases.length, // Le nombre d'expressions
        'words': [
          for (final word in words)
            if (phrases.any((p) => word['index'] >= p.start && word['index'] < p.start + p.length)) word,
        ],
      });
      nbWordResultsInVerses += phrases.length;
    }
  }

  Future<List<Map<String, dynamic>>> getVerses(List<int> bibleVerseIds) async {
    final searchResults = await publication.documentsManager!.database.rawQuery('''
      SELECT BibleVerseId, Content, AdjustmentInfo, TextPositions, TextLengths
      FROM BibleVerse
      LEFT JOIN SearchTextRangeBibleVerse ON BibleVerse.BibleVerseId = SearchTextRangeBibleVerse.TextUnitId
      WHERE BibleVerseId IN (${bibleVerseIds.join(',')});
    ''');

    return searchResults.isNotEmpty ? searchResults : [];
  }

  Future<List<Map<String, dynamic>>> searchWordInBibleVerses(List<String> typed) async {
    final search = await _searchIndex(typed, 'SearchIndexBibleVerse');
    wordsSelectedVerse = search?.words ?? [];
    if (search == null) return [];

    final results = <Map<String, dynamic>>[];
    for (final bibleVerse in await getVerses(search.units.keys.toList())) {
      final bibleVerseId = bibleVerse['BibleVerseId'] as int;
      final unit = search.units[bibleVerseId]!;
      final positions = getWordsPositionsAndParagraphId(bibleVerse['TextPositions']);
      final lengths = getWordsLengths(bibleVerse['TextLengths']);

      // Décodage du contenu HTML et lecture de la référence (livre, chapitre, verset)
      final verseHtml = decodeBlobContent(bibleVerse['Content'], publication.hash!);
      final adjustments = bibleVerse['AdjustmentInfo'] == null
          ? <PositionAdjustment>[]
          : getAdjustmentsInfo(bibleVerse['AdjustmentInfo']);
      final match = RegExp(r'id="v(\d+)-(\d+)-(\d+)"').firstMatch(verseHtml);
      if (match == null) continue;

      final words = <int, Map<String, dynamic>>{};
      for (final span in unit.spans.expand((term) => term)) {
        for (var index = span.start; index < span.start + span.length; index++) {
          if (index >= positions.length) continue;
          // Ajustement de la position (caractères spéciaux et balises)
          final start = adjustPosition(positions[index]['startPosition']!, adjustments);
          words[index] = {'index': index, 'startHighlight': start, 'endHighlight': start + lengths[index]};
        }
      }

      results.add({
        'verseId': bibleVerseId,
        'bookNumber': int.parse(match.group(1)!),
        'chapterNumber': int.parse(match.group(2)!),
        'verseNumber': int.parse(match.group(3)!),
        'verse': parse(verseHtml).body?.text ?? '',
        'spans': unit.spans,
        'words': words.values.toList()..sort((a, b) => a['index'].compareTo(b['index'])),
      });
    }
    return results;
  }

  /// Les articles (ou versets) qui contiennent tous les mots saisis, avec leurs occurrences,
  /// et les mots de l'index à mettre en évidence.
  Future<({List<String> words, Map<int, ({List<List<SearchSpan>> spans})> units})?> _searchIndex(
    List<String> typed,
    String indexTable,
  ) async {
    if (typed.isEmpty) return null;
    final db = publication.documentsManager!.database;
    final terms = await expandSearchTerms(
      db,
      typed,
      indexTable,
      languageId: publication.mepsLanguage.languageId,
      unsegmented: unsegmentedScripts.contains(publication.mepsLanguage.script.internalName),
    );
    if (terms == null) return null;

    final words = {for (final term in terms) for (final phrase in term) ...phrase}.toList();
    final rows = await db.rawQuery(
      '''
      SELECT TextUnitIndices, PositionalList, PositionalListIndex, Word.Word AS WordValue
      FROM $indexTable
      JOIN Word ON $indexTable.WordId = Word.WordId
      WHERE Word.Word IN (${List.filled(words.length, '?').join(',')})
      ''',
      words,
    );

    // unité → mot → rangs
    final positions = <int, Map<String, Set<int>>>{};
    for (final row in rows) {
      final ids = getTextUnitIds(row['TextUnitIndices'] as Uint8List);
      final counts = getOccurrenceByDocument(row['PositionalListIndex'] as Uint8List);
      final ranks = getPositionsInDocument(row['PositionalList'] as Uint8List);
      var offset = 0;
      for (var i = 0; i < ids.length; i++) {
        (positions[ids[i]] ??= {})[row['WordValue'] as String] = ranks.sublist(offset, offset + counts[i]).toSet();
        offset += counts[i];
      }
    }

    final units = <int, ({List<List<SearchSpan>> spans})>{};
    for (final entry in positions.entries) {
      final spans = findSpans(terms, entry.value);
      if (spans != null) units[entry.key] = (spans: spans);
    }
    return units.isEmpty ? null : (words: words, units: units);
  }

  void sortVerses(int type) {
    if(type == 0) {
      verses.sort((a, b) => a['verseId'].compareTo(b['verseId']));
    }
    else if(type == 1) {
      if (versesRanking.isNotEmpty && versesRanking.isNotEmpty) {
        verses.sort((verse1, verse2) {
          final int verseId1 = verse1['verseId'];
          final int verseId2 = verse2['verseId'];

          int rank1 = (verseId1 < versesRanking.length && versesRanking.elementAt(verseId1) != -1) ? versesRanking.elementAt(verseId1) : 999999;
          int rank2 = (verseId2 < versesRanking.length && versesRanking.elementAt(verseId2) != -1) ? versesRanking.elementAt(verseId2) : 999999;

          return rank1.compareTo(rank2);
        });
      } else {
        verses.sort((a, b) => a['verseId'].compareTo(b['verseId']));
      }
    }
    else if(type == 2) {
      verses.sort((a, b) => b['occurrences'].compareTo(a['occurrences']));
    }
  }

  Future<void> findRankingBlob() async {
    List<Map<String, dynamic>> rankingResult = await publication.documentsManager!.database.rawQuery('''
      SELECT RankingData FROM BibleVerseRanking WHERE Keyword = '<default>';
    ''');

    List<Map<String, dynamic>> countResult = await publication.documentsManager!.database.rawQuery('''
      SELECT COUNT(*) FROM BibleVerse;
    ''');

    Uint8List versesRankingBlob = rankingResult.isNotEmpty ? rankingResult.first['RankingData'] as Uint8List : Uint8List(0);
    int nbMaxVerses = countResult.isNotEmpty ? countResult.first['COUNT(*)'] as int : 0;

    getVersesRanking(versesRankingBlob, nbMaxVerses);
  }

  void getVersesRanking(Uint8List versesRankingBlob, int nbMaxVerses) {
    if (versesRankingBlob.length % 2 != 0 || versesRankingBlob.length != nbMaxVerses * 2) {
      AppLogger.logger.e('Erreur: Taille BLOB/nb versets incohérente.');
      versesRanking = List.filled(nbMaxVerses + 1, 999999);
      return;
    }

    versesRanking = List.filled(nbMaxVerses + 1, 999999);
    int index = 0;
    int nbRanking = 0;

    while (index < versesRankingBlob.length) {
      int byte0 = versesRankingBlob[index++] & 0xFF;
      int byte1 = versesRankingBlob[index++] & 0xFF;
      int verseId = byte0 + (byte1 << 8);

      if (verseId >= versesRanking.length) {
        AppLogger.logger.e('Erreur: VerseId trop grand: $verseId');
        break;
      }

      versesRanking[verseId] = nbRanking++;
    }
  }

  List<int> getTextUnitIds(Uint8List bytes) {
    final textUnitIds = <int>[];
    int sum = 0;
    for (int byte in bytesVLQToIntList(bytes)) {
      sum += byte;
      textUnitIds.add(sum);
    }
    return textUnitIds;
  }

  List<int> getOccurrenceByDocument(Uint8List bytes) => bytesVLQToIntList(bytes);

  List<int> getPositionsInDocument(Uint8List bytes) => bytesVLQToIntList(bytes);

  List<Map<String, int>> getWordsPositionsAndParagraphId(Uint8List positionBytes) {
    final positionList = <Map<String, int>>[];
    int currentPosition = 0;
    int index = 0;

    while (index < positionBytes.length) {
      final tempValue = [0];
      index += decodeVLQ(positionBytes, index, tempValue);
      currentPosition += tempValue[0];
      positionList.add({
        "startPosition": currentPosition & 0xFFFF,
        "paragraphId": ((currentPosition >> 16) & 0xFFFF)+1
      });
    }

    return positionList;
  }

  List<int> getWordsLengths(Uint8List lengthBytes) {
    final lengthList = <int>[];
    int index = 0;

    while (index < lengthBytes.length) {
      final tempValue = [0];
      index += decodeVLQ(lengthBytes, index, tempValue);
      lengthList.add(tempValue[0]);
    }

    return lengthList;
  }

  int countUsedBits(int b) {
    int count = 0;
    while (b != 0) {
      count++;
      b >>= 1;
    }
    return count;
  }

  List<int> bytesVLQToIntList(Uint8List bytes) {
    final intList = <int>[];
    int curInt = 0;
    int bitCount = 0;

    for (int b in bytes) {
      final isLastByte = (b & 0x80) != 0;
      final sevenBits = b & 0x7F;

      curInt |= sevenBits << bitCount;
      bitCount += isLastByte ? countUsedBits(sevenBits) : 7;

      if (bitCount > 32) {
        throw ArgumentError("Dépassement VLQ de 32 bits.");
      }

      if (isLastByte) {
        intList.add(curInt);
        curInt = 0;
        bitCount = 0;
      }
    }

    if (bitCount != 0) {
      throw ArgumentError("Suite de bytes invalide : pas de terminaison.");
    }

    return intList;
  }

  int decodeVLQ(Uint8List byteArray, int startIndex, List<int> decodedValue) {
    decodedValue[0] = 0;
    int readIndex = 0;
    int shiftFactor = 0;

    while (true) {
      final currentByte = byteArray[startIndex + readIndex];

      if ((currentByte & 0x80) != 0) {
        decodedValue[0] += (currentByte & 0x7F) << (shiftFactor * 7);
        return readIndex + 1;
      }

      decodedValue[0] += currentByte << (shiftFactor * 7);
      readIndex++;
      shiftFactor++;
    }
  }

  List<PositionAdjustment> getAdjustmentsInfo(Uint8List data) {
    List<PositionAdjustment> adjustments = [];
    int currentIndex = 0;

    while (currentIndex < data.length) {
      final List<int> operationCodeHolder = [0];
      final int bytesForOp = decodeVariableLengthInt(data, currentIndex, operationCodeHolder);
      currentIndex += bytesForOp;

      final List<int> positionHolder = [0];
      final int bytesForPos = decodeVariableLengthInt(data, currentIndex, positionHolder);
      currentIndex += bytesForPos;

      final List<int> lengthHolder = [0];
      final int bytesForLen = decodeVariableLengthInt(data, currentIndex, lengthHolder);
      currentIndex += bytesForLen;

      final AdjustmentType type = (operationCodeHolder[0] == 0) ? AdjustmentType.delete : AdjustmentType.insert;

      adjustments.add(PositionAdjustment(
        type: type,
        position: positionHolder[0],
        length: lengthHolder[0],
      ));
    }

    return adjustments;
  }

  int decodeVariableLengthInt(List<int> buffer, int startIndex, List<int> resultHolder) {
    resultHolder[0] = 0;
    int currentOffset = 0;
    int shiftCount = 0;

    while (true) {
      int currentByte = buffer[startIndex + currentOffset];
      if ((currentByte & 128) == 0) {
        currentOffset++;
        resultHolder[0] = resultHolder[0] + (currentByte << (shiftCount * 7));
        shiftCount++;
      } else {
        int bytesRead = currentOffset + 1;
        resultHolder[0] = resultHolder[0] + ((currentByte & 127) << (shiftCount * 7));
        return bytesRead;
      }
    }
  }

  /// `TextPositions` compte dans le texte d'origine (numéro du verset et appels de notes compris) :
  /// on applique chaque correction située à cette position ou avant.
  int adjustPosition(int originalPosition, List<PositionAdjustment> adjustments) {
    var adjustedPosition = originalPosition;
    for (final adj in adjustments) {
      if (adj.position <= originalPosition) {
        adjustedPosition += adj.type == AdjustmentType.delete ? -adj.length : adj.length;
      }
    }
    return adjustedPosition;
  }
}
