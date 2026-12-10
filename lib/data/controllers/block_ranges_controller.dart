import 'package:material_ui/material_ui.dart';

import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/data/models/userdata/location.dart';
import 'package:everary/features/daily_text/models/dated_text.dart';
import 'package:everary/features/document/models/document.dart';

class BlockRangesController extends ChangeNotifier {
  List<BlockRange> blockRanges = [];

  void loadBlockRanges(List<BlockRange> blockRangesToAddOrUpdate) {
    // Set : test d'appartenance en O(1) au lieu de `contains` en O(n) dans une
    // boucle (O(n²) sur les documents très annotés). Même égalité que `contains`.
    final existing = blockRanges.toSet();
    final toAdd = <BlockRange>[];

    for (final range in blockRangesToAddOrUpdate) {
      if (existing.add(range)) toAdd.add(range);
    }

    if (toAdd.isNotEmpty) {
      blockRanges = [...blockRanges, ...toAdd];
      notifyListeners();
    }
  }

  Future<void> addBlockRanges(String userMarkGuid, int styleIndex, int colorIndex, List<dynamic> blockRangesParagraphs, {Document? document, DatedText? datedText, Location? location}) async {
    List<BlockRange> newBlockRanges = await UserdataDatabase().addBlockRanges(
      userMarkGuid,
      styleIndex,
      colorIndex,
      blockRangesParagraphs,
      document: document,
      datedText: datedText,
      location: location,
    );

    final Set<String> existingGuids = blockRanges.map((b) => b.userMarkGuid).toSet();

    final List<BlockRange> rangesToAdd = [];

    for (final blockRange in newBlockRanges) {
      if (!existingGuids.contains(blockRange.userMarkGuid)) {
        rangesToAdd.add(blockRange);
      }
    }

    if (rangesToAdd.isNotEmpty) {
      blockRanges = [...blockRanges, ...rangesToAdd];
      notifyListeners();
    }
  }

  Future<void> removeBlockRange(String userMarkGuid) async {
    await UserdataDatabase().removeBlockRangeWithGuid(userMarkGuid);

    final before = blockRanges.length;
    blockRanges.removeWhere((b) => b.userMarkGuid == userMarkGuid);

    if (blockRanges.length != before) notifyListeners();
  }

  Future<void> changeBlockRangeStyle(String userMarkGuid, int styleIndex, int colorIndex) async {
    await UserdataDatabase().changeBlockRangeStyleWithGuid(userMarkGuid, styleIndex, colorIndex);

    final index = blockRanges.indexWhere((n) => n.userMarkGuid == userMarkGuid);
    if (index != -1) {
      blockRanges[index] = blockRanges[index].copyWith(colorIndex: colorIndex, styleIndex: styleIndex);
      notifyListeners();
    }
  }

  List<BlockRange> getBlockRangesByDocument({Document? document, DatedText? datedText}) {
    if(document != null) {
      if(document.isBibleChapter()) {
        return blockRanges.where((n) => n.location.keySymbol == document.publication.keySymbol && n.location.mepsLanguageId == document.mepsLanguage.languageId && n.location.bookNumber == document.bookNumber && n.location.chapterNumber == document.chapterNumberBible).toList();
      }
      else {
        return blockRanges.where((n) => n.location.mepsLanguageId == document.mepsLanguage.languageId && n.location.mepsDocumentId == document.mepsDocumentId).toList();
      }
    }
    else if(datedText != null) {
      return blockRanges.where((n) => n.location.mepsLanguageId == datedText.mepsLanguageId && n.location.mepsDocumentId == datedText.mepsDocumentId).toList();
    }
    return [];
  }

  void clearAll() {
    if (blockRanges.isNotEmpty) {
      blockRanges = [];
      notifyListeners();
    }
  }
}

/// Localisation cible envoyée par le JS quand le surlignage / la note se fait dans un dialog
/// (extrait de publication, verset de la Bible...) et non sur le document ouvert.
/// Retourne null si le JS n'en fournit pas : le document / texte du jour courant est alors utilisé.
Location? locationFromJs(dynamic raw) {
  if (raw is! Map) return null;
  int? asInt(dynamic v) => v == null ? null : (v is int ? v : int.tryParse(v.toString()));
  final keySymbol = raw['keySymbol']?.toString();
  final bookNumber = asInt(raw['bookNumber']);
  final chapterNumber = asInt(raw['chapterNumber']);
  final mepsDocumentId = asInt(raw['mepsDocumentId']);
  final isBibleChapter = bookNumber != null && chapterNumber != null;
  if (!isBibleChapter && mepsDocumentId == null) return null;
  return Location(
    type: 0,
    bookNumber: isBibleChapter ? bookNumber : null,
    chapterNumber: isBibleChapter ? chapterNumber : null,
    mepsDocumentId: isBibleChapter ? null : mepsDocumentId,
    mepsLanguageId: asInt(raw['mepsLanguageId']),
    issueTagNumber: asInt(raw['issueTagNumber']),
    keySymbol: keySymbol,
  );
}

/// Filtre les surlignages d'une localisation (utilisé par l'annulation dans les dialogs).
extension BlockRangesByLocation on BlockRangesController {
  List<BlockRange> getBlockRangesByLocation(Location l) {
    return blockRanges.where((n) {
      if (l.bookNumber != null && l.chapterNumber != null) {
        return n.location.keySymbol == l.keySymbol && n.location.mepsLanguageId == l.mepsLanguageId && n.location.bookNumber == l.bookNumber && n.location.chapterNumber == l.chapterNumber;
      }
      return n.location.mepsLanguageId == l.mepsLanguageId && n.location.mepsDocumentId == l.mepsDocumentId;
    }).toList();
  }
}