import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/data/models/userdata/bookmark.dart';

class DatedText {
  Database database;
  Publication publication;
  int datedTextId;
  int documentId;
  String link;
  int firstDateOffset;
  int lastDateOffset;
  int beginParagraphOrdinal;
  int endParagraphOrdinal;
  int mepsDocumentId;
  int mepsLanguageId;
  String classType;
  bool hasPronunciationGuide;
  Uint8List? content;

  List<Map<String, dynamic>> blockRanges = [];
  List<Map<String, dynamic>> bookmarks = [];

  bool hasAlreadyBeenRead = false;
  /// Surlignages déjà chargés (distinct de [hasAlreadyBeenRead], mis à true dès l'affichage de la page).
  bool userdataLoaded = false;

  DatedText({
    required this.database,
    required this.publication,
    required this.datedTextId,
    required this.documentId,
    required this.link,
    required this.firstDateOffset,
    required this.lastDateOffset,
    required this.beginParagraphOrdinal,
    required this.endParagraphOrdinal,
    required this.mepsDocumentId,
    required this.mepsLanguageId,
    this.classType = '0',
    this.hasPronunciationGuide = false,
    this.content,
  });

  factory DatedText.fromMap(Database database, Publication publication, Map<String, dynamic> map) {
    return DatedText(
      database: database,
      publication: publication,
      datedTextId: map['DatedTextId'] ?? 0,
      documentId: map['DocumentId'] ?? 0,
      link: map['Link'] ?? '',
      firstDateOffset: map['FirstDateOffset'] ?? 0,
      lastDateOffset: map['LastDateOffset'] ?? 0,
      beginParagraphOrdinal: map['BeginParagraphOrdinal'] ?? 0,
      endParagraphOrdinal: map['EndParagraphOrdinal'] ?? 0,
      mepsDocumentId: map['MepsDocumentId'] ?? 0,
      mepsLanguageId: map['MepsLanguageIndex'] ?? 0,
      classType: map['Class'] ?? '0',
      hasPronunciationGuide: map['HasPronunciationGuide'] == 1 ? true : false,
      content: map['Content'],
    );
  }

  Future<void> changePageAt() async {
    HistoryDatabase().insertDatedText(getTitle(), publication, firstDateOffset, lastDateOffset);
    hasAlreadyBeenRead = true;
  }

  Future<void> loadUserdata() async {
    if (userdataLoaded) {
      return;
    }

    List<dynamic> results;
    final context = GlobalKeyService.mainPageKey.currentContext!;

    List<BlockRange> blockRanges = [];

    results = await Future.wait([
      UserdataDatabase().getBlockRangesFromDocumentId(mepsDocumentId, mepsLanguageId, startParagraph: beginParagraphOrdinal, endParagraph: endParagraphOrdinal),
      UserdataDatabase().getBookmarksFromDocumentId(mepsDocumentId, mepsLanguageId),
    ]);

    blockRanges = results[0];
    bookmarks = results[1];

    context.read<BlockRangesController>().loadBlockRanges(blockRanges);
    userdataLoaded = true;
  }

  String share({int? id, hide = false}) {
    String uri = JwOrgUri.dailyText(
        wtlocale: publication.mepsLanguage.symbol,
        date: firstDateOffset.toString()
    ).toString();

    if(!hide) {
      SharePlus.instance.share(
        ShareParams(
          title: getTitle(),
          uri: Uri.tryParse(uri),
        ),
      );
    }

    return uri;
  }

  String getTitle() {
    String dateString = firstDateOffset.toString();

    // Parse la date depuis le format aaaammjj
    DateTime parsedDate = DateTime.parse(dateString);

    String locale = publication.mepsLanguage.getSafeLocale().languageCode;
    String formattedDate = DateFormat("d MMMM y", locale).format(parsedDate);

    return formattedDate;
  }

  /// « Vendredi 1er janvier », comme les cartes « Précédent / Suivant » de JW Library.
  String getWeekdayTitle() {
    final String locale = publication.mepsLanguage.getSafeLocale().languageCode;
    String date = DateFormat('EEEE d MMMM', locale).format(getDate());
    if (locale == 'fr' && getDate().day == 1) date = date.replaceFirst(' 1 ', ' 1er ');
    return date.isEmpty ? date : date[0].toUpperCase() + date.substring(1);
  }

  DateTime getDate() {
    return DateTime.parse(firstDateOffset.toString());
  }


  void addBookmark(Bookmark bookmark) {
    bookmarks.add({
      'Slot': bookmark.slot,
      'BlockType': bookmark.blockType,
      'BlockIdentifier': bookmark.blockIdentifier
    });
  }

  void removeBookmark(Bookmark bookmark) {
    bookmarks.removeWhere((item) =>
    item['Slot'] == bookmark.slot &&
        item['BlockType'] == bookmark.blockType &&
        item['BlockIdentifier'] == bookmark.blockIdentifier
    );
  }
}
