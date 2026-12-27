import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:html/parser.dart';

import 'package:everary/core/logging/app_logger.dart';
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
  int _documentTermCount = 0;
  int _verseTermCount = 0;

  PublicationSearchController(this.publication);

  Future<void> searchDocuments(String query, int searchScope, {bool newSearch = false}) async {
    if (newSearch) {
      _documents.clear();
    }
    
    final terms = searchTerms(query);
    nbWordResultsInDocuments = 0;
    documents.clear();

    if (_documents.isEmpty) {
      _documentTermCount = terms.length;
      _documents.addAll(await searchWordInDocuments(terms));
    }

    if (searchScope == 0 || _documentTermCount == 1) {
      documents = List<Map<String, dynamic>>.from(_documents);
    } 
    else {
      List<Map<String, dynamic>> filteredDocs = [];

      for (var doc in _documents) {
        final List<dynamic> allParas = doc['paragraphs'];
        List<Map<String, dynamic>> validParagraphs = [];
        int totalExpressionsInDoc = 0;

        for (var para in allParas) {
          final wordsInPara = List<Map<String, dynamic>>.from(para['words'] as List);

          if (searchScope == 1) {
            // Tous les mots cherchés dans le même paragraphe
            if (hasAllTerms(wordsInPara, _documentTermCount)) {
              validParagraphs.add(para);
              totalExpressionsInDoc += wordsInPara.length;
            }
          } else if (searchScope == 2) {
            // Expression exacte
            final matches = phraseMatches(wordsInPara, _documentTermCount);
            if (matches.isNotEmpty) {
              validParagraphs.add({...para, 'words': matches.expand((m) => m).toList()});
              totalExpressionsInDoc += matches.length;
            }
          }
        }

        if (validParagraphs.isNotEmpty) {
          filteredDocs.add({
            ...doc,
            'paragraphs': validParagraphs,
            'occurrences': totalExpressionsInDoc,
          });
        }
      }
      documents = filteredDocs;
    }

    for (var doc in documents) {
      nbWordResultsInDocuments += doc['occurrences'] as int;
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

  Future<List<Map<String, dynamic>>> searchWordInDocuments(List<String> queryWords) async {
    if (queryWords.isEmpty) return [];
    final terms = await expandSearchTerms(publication.documentsManager!.database, queryWords, 'SearchIndexDocument');
    wordsSelectedDocument = terms?.keys.toList() ?? [];
    if (terms == null) return [];

    final placeholders = List.filled(terms.length, '?').join(', ');

    final sqlQuery = '''
      SELECT TextUnitIndices, PositionalList, PositionalListIndex, Word.Word as WordValue
      FROM SearchIndexDocument
      JOIN Word ON SearchIndexDocument.WordId = Word.WordId
      WHERE Word.Word IN ($placeholders)
    ''';

    final searchResults = await publication.documentsManager!.database.rawQuery(sqlQuery, wordsSelectedDocument);

    if (searchResults.isEmpty) return [];

    final commonDocIds = _unitsWithAllTerms(searchResults, terms, queryWords.length);
    if (commonDocIds.isEmpty) return [];

    // Map : DocID -> List of { index, word }
    final Map<int, List<Map<String, dynamic>>> aggregatedData = {};
    final Map<int, int> aggregatedOccurrences = {};

    for (var row in searchResults) {
      final currentDocIds = getTextUnitIds(row['TextUnitIndices'] as Uint8List);
      final occs = getOccurrenceByDocument(row['PositionalListIndex'] as Uint8List);
      final pos = getPositionsInDocument(row['PositionalList'] as Uint8List);
      final String wordValue = row['WordValue'] as String;

      int posOffset = 0;
      for (int i = 0; i < currentDocIds.length; i++) {
        final docId = currentDocIds[i];
        final count = occs[i];
        
        if (commonDocIds.contains(docId)) {
          aggregatedOccurrences[docId] = (aggregatedOccurrences[docId] ?? 0) + count;
          final list = aggregatedData.putIfAbsent(docId, () => []);
          for (int j = 0; j < count; j++) {
            list.add({
              'index': pos[posOffset + j],
              'word': wordValue,
              'terms': terms[wordValue]!,
            });
          }
        }
        posOffset += count;
      }
    }

    final finalDocIds = commonDocIds.toList();
    final docsList = await getDocuments(finalDocIds);
    final Map<int, Map<String, dynamic>> docsMap = {
      for (var d in docsList) d['DocumentId'] as int: d
    };

    final paragraphsList = await getParagraphsMap(finalDocIds);
    final Map<int, List<Map<String, dynamic>>> paragraphsByDoc = {};
    for (var p in paragraphsList) {
      (paragraphsByDoc[p['DocumentId'] as int] ??= []).add(p);
    }

    final List<Map<String, dynamic>> finalDocs = [];

    for (final docId in finalDocIds) {
      final doc = docsMap[docId];
      if (doc == null) continue;

      final allPositions = getWordsPositionsAndParagraphId(doc['TextPositions']);
      final allLengths = getWordsLengths(doc['TextLengths']);
      //final allScopeParagraphData = getScopeParagraghData(doc['ScopeParagraphData']);
      final Map<int, Map<String, dynamic>> docParagraphs = {};

      // On utilise aggregatedData[docId] qui contient maintenant le mot
      for (var hit in aggregatedData[docId]!) {
        int wordIdx = hit['index'];
        String wordValue = hit['word'];

        if (wordIdx >= allPositions.length) continue;

        final posInfo = allPositions[wordIdx];
        final paraId = posInfo['paragraphId'];
        if (paraId == null) continue;
        
        final docParas = paragraphsByDoc[docId];
        final paraInfo = docParas?.firstWhereOrNull((p) => p['ParagraphIndex'] == paraId);

        if (paraInfo != null) {
          docParagraphs.putIfAbsent(paraId, () => {
            'paragraphId': paraId,
            'begin': paraInfo['BeginPosition'],
            'end': paraInfo['EndPosition'],
            'words': [],
          });

          (docParagraphs[paraId]!['words'] as List).add({
            'index': wordIdx,
            'word': wordValue, // On le transmet au paragraphe
            'terms': hit['terms'],
            'startHighlight': posInfo['startPosition'],
            'endHighlight': (posInfo['startPosition'] as int) + allLengths[wordIdx],
          });
        }
      }

      finalDocs.add({
        'documentId': docId,
        'mepsDocumentId': doc['MepsDocumentId'],
        'title': doc['Title'],
        'occurrences': aggregatedOccurrences[docId],
        'paragraphs': docParagraphs.values.toList(),
      });
    }

    return finalDocs;
  }

  /* VERSETS DE LA BIBLE */
  Future<void> searchBibleVerses(String query, bool isExactMatch, {bool newSearch = false}) async {
    if (newSearch) {
      _verses.clear();
    }

    final terms = searchTerms(query);
    nbWordResultsInVerses = 0;
    verses.clear();

    if (versesRanking.isEmpty) {
      await findRankingBlob();
    }

    if (_verses.isEmpty) {
      _verseTermCount = terms.length;
      _verses.addAll(await searchWordInBibleVerses(terms));
    }

    if (!isExactMatch || _verseTermCount == 1) {
      verses = List<Map<String, dynamic>>.from(_verses);
    } 
    else {
      final List<Map<String, dynamic>> matchingVerses = [];
      for (final verse in _verses) {
        final matches = phraseMatches(List<Map<String, dynamic>>.from(verse['words']), _verseTermCount);
        if (matches.isNotEmpty) {
          matchingVerses.add({
            ...verse,
            'occurrences': matches.length, // Le nombre d'expressions
            'words': matches.expand((m) => m).toList(), // Seuls les mots de l'expression sont surlignés
          });
        }
      }
      verses = matchingVerses;
    }

    // Calcul du total global basé sur le nombre d'expressions trouvées
    for (var verse in verses) {
      nbWordResultsInVerses += verse['occurrences'] as int;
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

  Future<List<Map<String, dynamic>>> searchWordInBibleVerses(List<String> queryWords) async {
  if (queryWords.isEmpty) return [];
  final terms = await expandSearchTerms(publication.documentsManager!.database, queryWords, 'SearchIndexBibleVerse');
  wordsSelectedVerse = terms?.keys.toList() ?? [];
  if (terms == null) return [];

  final placeholders = List.filled(terms.length, '?').join(', ');

  // 1. On récupère les positions ET le texte du mot (WordValue)
  final searchResults = await publication.documentsManager!.database.rawQuery('''
    SELECT TextUnitIndices, PositionalList, PositionalListIndex, Word.Word as WordValue
    FROM SearchIndexBibleVerse
    JOIN Word ON SearchIndexBibleVerse.WordId = Word.WordId
    WHERE Word.Word IN ($placeholders)
  ''', wordsSelectedVerse);

  // Si on n'a pas trouvé tous les mots de la requête, on arrête
  if (searchResults.isEmpty) return [];

  // 2. Seuls les versets qui contiennent tous les mots cherchés
  final commonBibleVerseIds = _unitsWithAllTerms(searchResults, terms, queryWords.length);
  if (commonBibleVerseIds.isEmpty) return [];

  // 3. Agrégation des données par ID de verset
  // Map : BibleVerseId -> List of { index, word }
  final Map<int, List<Map<String, dynamic>>> aggregatedData = {};
  final Map<int, int> aggregatedOccurrences = {};

  for (var row in searchResults) {
    final currentDocIds = getTextUnitIds(row['TextUnitIndices'] as Uint8List);
    final occs = getOccurrenceByDocument(row['PositionalListIndex'] as Uint8List);
    final pos = getPositionsInDocument(row['PositionalList'] as Uint8List);
    final String wordValue = row['WordValue'] as String;

    int posOffset = 0;
    for (int i = 0; i < currentDocIds.length; i++) {
      final docId = currentDocIds[i];
      final count = occs[i];
      
      if (commonBibleVerseIds.contains(docId)) {
        aggregatedOccurrences[docId] = (aggregatedOccurrences[docId] ?? 0) + count;
        
        final list = aggregatedData.putIfAbsent(docId, () => []);
        for (int j = 0; j < count; j++) {
          list.add({
            'index': pos[posOffset + j],
            'word': wordValue,
            'terms': terms[wordValue]!,
          });
        }
      }
      posOffset += count;
    }
  }

  final finalBibleVerseIds = commonBibleVerseIds.toList();
  
  // 4. Récupération des contenus des versets
  final bibleVerseList = await getVerses(finalBibleVerseIds);
  final Map<int, Map<String, dynamic>> bibleVerseMap = {
    for (var d in bibleVerseList) d['BibleVerseId'] as int: d
  };

  final List<Map<String, dynamic>> finalBibleVerses = [];

  for (final bibleVerseId in finalBibleVerseIds) {
    final bibleVerse = bibleVerseMap[bibleVerseId];
    if (bibleVerse == null) continue;

    final allPositions = getWordsPositionsAndParagraphId(bibleVerse['TextPositions']);
    final allLengths = getWordsLengths(bibleVerse['TextLengths']);

    // Décodage du contenu HTML et parsing des références (Livre, Chapitre, Verset)
    String verseHtml = decodeBlobContent(bibleVerse['Content'], publication.hash!);
    List<PositionAdjustment> adjustments = bibleVerse['AdjustmentInfo'] == null 
        ? [] 
        : getAdjustmentsInfo(bibleVerse['AdjustmentInfo']);

    RegExp regExp = RegExp(r'id="v(\d+)-(\d+)-(\d+)"');
    Match? match = regExp.firstMatch(verseHtml);

    int bookNumber = 0, chapterNumber = 0, verseNumber = 0;

    if (match != null) {
      bookNumber = int.parse(match.group(1)!);
      chapterNumber = int.parse(match.group(2)!);
      verseNumber = int.parse(match.group(3)!);
    } 
    else {
      continue;
    }

    String verseText = parse(verseHtml).body?.text ?? '';
    
    final verseEntry = {
      'verseId': bibleVerseId,
      'bookNumber': bookNumber,
      'chapterNumber': chapterNumber,
      'verseNumber': verseNumber,
      'verse': verseText,
      'occurrences': aggregatedOccurrences[bibleVerseId],
      'words': []
    };

    // 5. Mapping des positions de surbrillance
    final List<Map<String, dynamic>> hits = aggregatedData[bibleVerseId]!;
    for (var hit in hits) {
      int wordIdx = hit['index'];

      if (wordIdx >= allPositions.length) continue;

      final posInfo = allPositions[wordIdx];
      
      // Ajustement de la position (gestion des caractères spéciaux/HTML)
      int start = adjustPosition(posInfo['startPosition']!, adjustments);
      int end = start + allLengths[wordIdx];

      (verseEntry['words'] as List).add({
        'index': wordIdx,
        'word': hit['word'],
        'terms': hit['terms'],
        'startHighlight': start,
        'endHighlight': end,
      });
    }

    finalBibleVerses.add(verseEntry);
  }

  return finalBibleVerses;
}

  /// Les documents (ou versets) qui contiennent, pour chaque mot saisi, l'un des mots qui y répondent.
  Set<int> _unitsWithAllTerms(List<Map<String, dynamic>> rows, Map<String, Set<int>> terms, int termCount) {
    final units = List.generate(termCount, (_) => <int>{});
    for (final row in rows) {
      final ids = getTextUnitIds(row['TextUnitIndices'] as Uint8List);
      for (final term in terms[row['WordValue'] as String]!) {
        units[term].addAll(ids);
      }
    }
    return units.reduce((common, ids) => common.intersection(ids));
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

  List<int> getScopeParagraghData(Uint8List scopeParagraphDataBytes) {
    final scopeParagraphDataList = <int>[];
    int index = 0;

    while (index < scopeParagraphDataBytes.length) {
      final tempValue = [0];
      index += decodeVLQ(scopeParagraphDataBytes, index, tempValue);
      scopeParagraphDataList.add(tempValue[0]);
    }

    return scopeParagraphDataList;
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

  int adjustPosition(int originalPosition, List<PositionAdjustment> adjustments) {
    int adjustedPosition = originalPosition;

    for (final adj in adjustments) {
      if (adj.position < adjustedPosition) {
        if (adj.type == AdjustmentType.delete) {
          adjustedPosition -= adj.length;
        }
        else if (adj.type == AdjustmentType.insert) {
          adjustedPosition += adj.length;
        }
      }
    }

    return adjustedPosition;
  }
}
