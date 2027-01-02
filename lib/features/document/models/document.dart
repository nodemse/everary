import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'dart:typed_data';

import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/online/jworg_service.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/features/document/models/multimedia.dart';

class Document {
  late Database database;
  Publication publication;
  int documentId;
  int mepsDocumentId;
  String classType;
  int type;
  int? sectionNumber;
  int? chapterNumber;
  String title;
  String displayTitle;
  String? titleRich;
  String? tocTitle;
  String? tocTitleRich;
  String? contextTitle;
  String? contextTitleRich;
  String? featureTitle;
  String? featureTitleRich;
  String? subtitle;
  String? subtitleRich;
  String? featureSubtitle;
  String? featureSubtitleRich;
  Uint8List? content;
  int? firstFootnoteId;
  int? lastFootnoteId;
  int? firstBibleCitationId;
  int? lastBibleCitationId;
  int paragraphCount;
  bool hasMediaLinks;
  bool hasLinks;
  int? firstPageNumber;
  int? lastPageNumber;
  int contentLength;
  String? preferredPresentation;
  String? contentReworkedDate;
  bool hasPronunciationGuide;

  /* Bible fields */
  int? bookNumber;
  int? chapterNumberBible;
  Uint8List? chapterContent;
  Uint8List? preContent;
  Uint8List? postContent;
  int? firstVerseId;
  int? lastVerseId;

  List<Multimedia> multimedias;
  List<Map<String, dynamic>> svgs = [];
  List<Map<String, dynamic>> inputFields = [];

  bool hasAlreadyBeenRead = false;
  /// Surlignages / champs de saisie déjà chargés. Distinct de [hasAlreadyBeenRead] : celui-ci passe à true dès que la page est
  /// affichée (changePageAt), parfois AVANT la demande des surlignages (document en ligne ouvert depuis l'historique) ;
  /// ils n'étaient alors jamais chargés la première fois.
  bool userdataLoaded = false;

  String? imagePath;

  /// Chemin WOL (/wol/d/...) quand la publication est lue en ligne (aucune base locale).
  String? onlinePath;
  bool get isOnline => onlinePath != null;
  MepsLanguage get mepsLanguage => publication.mepsLanguage;

  Document({
    Database? database,
    required this.publication,
    required this.documentId,
    required this.mepsDocumentId,
    this.classType = '0',
    this.type = 0,
    this.sectionNumber,
    this.chapterNumber,
    this.title = '',
    this.displayTitle = '',
    this.titleRich,
    this.tocTitle = '',
    this.tocTitleRich,
    this.contextTitle,
    this.contextTitleRich,
    this.featureTitle,
    this.featureTitleRich,
    this.subtitle,
    this.subtitleRich,
    this.featureSubtitle,
    this.featureSubtitleRich,
    this.content,
    this.firstFootnoteId,
    this.lastFootnoteId,
    this.firstBibleCitationId,
    this.lastBibleCitationId,
    this.paragraphCount = 0,
    this.hasMediaLinks = false,
    this.hasLinks = false,
    this.firstPageNumber,
    this.lastPageNumber,
    this.contentLength = 0,
    this.preferredPresentation,
    this.contentReworkedDate,
    this.hasPronunciationGuide = false,
    this.multimedias = const [],
    this.bookNumber,
    this.chapterNumberBible,
    this.chapterContent,
    this.preContent,
    this.postContent,
    this.firstVerseId,
    this.lastVerseId,

    this.imagePath,
    this.onlinePath,
  }) {
    if (database != null) this.database = database;
  }

  /// Document lu en ligne : pas de base de données, le contenu vient de WOL.
  factory Document.online({
    required Publication publication,
    required int index,
    required int mepsDocumentId,
    required String onlinePath,
    String title = '',
    int? bookNumber,
    int? chapterNumber,
  }) {
    return Document(
      publication: publication,
      documentId: index,
      mepsDocumentId: mepsDocumentId,
      title: title,
      displayTitle: title,
      bookNumber: bookNumber,
      chapterNumber: chapterNumber,
      chapterNumberBible: chapterNumber,
      onlinePath: onlinePath,
    );
  }

  factory Document.fromMap(
    Database database,
    Publication publication,
    Map<String, dynamic> map,
  ) {
    return Document(
      database: database,
      publication: publication,
      documentId: map['DocumentId'] ?? 0,
      mepsDocumentId: map['MepsDocumentId'] ?? 0,
      classType: map['Class'] ?? '0',
      type: map['Type'] ?? 0,
      sectionNumber: map['SectionNumber'],
      chapterNumber: map['ChapterNumber'],
      title: map['Title'],
      displayTitle: map['DisplayTitle'] ?? '',
      titleRich: map['TitleRich'],
      tocTitle: map['TocTitle'],
      tocTitleRich: map['TocTitleRich'],
      contextTitle: map['ContextTitle'],
      contextTitleRich: map['ContextTitleRich'],
      featureTitle: map['FeatureTitle'],
      featureTitleRich: map['FeatureTitleRich'],
      subtitle: map['Subtitle'],
      subtitleRich: map['SubtitleRich'],
      featureSubtitle: map['FeatureSubtitle'],
      featureSubtitleRich: map['FeatureSubtitleRich'],
      content: map['Content'],
      firstFootnoteId: map['FirstFootnoteId'],
      lastFootnoteId: map['LastFootnoteId'],
      firstBibleCitationId: map['FirstBibleCitationId'],
      lastBibleCitationId: map['LastBibleCitationId'],
      paragraphCount: map['ParagraphCount'] ?? 0,
      hasMediaLinks: map['HasMediaLinks'] == 1 ? true : false,
      hasLinks: map['HasLinks'] == 1 ? true : false,
      firstPageNumber: map['FirstPageNumber'],
      lastPageNumber: map['LastPageNumber'],
      contentLength: map['ContentLength'] ?? 0,
      preferredPresentation: map['PreferredPresentation'],
      contentReworkedDate: map['ContentReworkedDate'],
      hasPronunciationGuide: map['HasPronunciationGuide'] == 1 ? true : false,

      /* Bible fields */
      bookNumber: map['BookNumber'],
      chapterNumberBible: map['ChapterNumber'],
      chapterContent: map['ChapterContent'],
      preContent: map['PreContent'],
      postContent: map['PostContent'],
      firstVerseId: map['FirstVerseId'],
      lastVerseId: map['LastVerseId'],

      imagePath: map['FilePath'],
    );
  }

  Future<void> changePageAt(
    int? startBlockIdentifier,
    int? endBlockIdentifier, {
    // false pour les alertes d'information jw.org : elles ne doivent jamais apparaître dans l'historique.
    bool recordHistory = true,
  }) async {
    if (!recordHistory) {
      if (!hasAlreadyBeenRead && !isOnline) await fetchMedias();
      hasAlreadyBeenRead = true;
      return;
    }
    if (isBibleChapter()) {
      if (!hasAlreadyBeenRead) {
        if (!isOnline) await fetchMedias();
      }
      HistoryDatabase().insertBibleChapter(
        getDisplayTitle(),
        publication,
        bookNumber!,
        chapterNumberBible!,
        startBlockIdentifier,
        endBlockIdentifier,
      );
    } else {
      if (!hasAlreadyBeenRead) {
        if (!isOnline) await fetchMedias();
      }
      // Document en ligne : le vrai titre (et le vrai numéro MEPS d'un article) n'arrivent qu'avec la page.
      // On l'attend avant d'écrire dans l'historique, sinon la 1re ouverture enregistre un titre vide / provisoire.
      if (isOnline) await _resolveOnlineIdentity();
      HistoryDatabase().insertDocument(
        title.isNotEmpty ? title : getDisplayTitle(),
        publication,
        mepsDocumentId,
        startBlockIdentifier,
        endBlockIdentifier,
        // Article jw.org : on garde son lien pour pouvoir le rouvrir depuis l'historique
        articleLink: onlinePath == null ? null : JwOrgClient.parseArticlePagePath(onlinePath!)?.toString(),
      );
    }

    hasAlreadyBeenRead = true;
  }

  /// Charge (ou réutilise le cache de) la page WOL / jw.org de ce document et reprend son titre officiel.
  Future<void> _resolveOnlineIdentity() async {
    try {
      final dm = publication.documentsManager;
      if (dm == null) return;
      final int index = dm.documents.indexOf(this);
      if (index == -1) return;
      final page = await dm.loadOnlinePage(index);
      if (page.title.isNotEmpty) {
        title = page.title;
        displayTitle = page.title;
      }
    } catch (_) {
      // Hors ligne / page introuvable : on garde le titre provisoire
    }
  }

  Future<void> fetchMedias() async {
    if (isOnline) return;
    try {
      bool hasSuppressZoom = await checkIfColumnsExists(
        database,
        'Multimedia',
        ['SuppressZoom'],
      );
      bool hasLinkMultimediaId = await checkIfColumnsExists(
        database,
        'Multimedia',
        ['LinkMultimediaId'],
      );

      // Construction dynamique de la jointure pour éviter les erreurs si la colonne n'existe pas
      String linkJoin = hasLinkMultimediaId
          ? 'LEFT JOIN Multimedia M1 ON m.LinkMultimediaId = M1.MultimediaId'
          : '';

      String linkSelect = hasLinkMultimediaId
          ? ', M1.FilePath AS LinkFilePath'
          : '';

      // Récupérer les données de la base
      List<Map<String, dynamic>> response = await database.rawQuery(
        '''
          SELECT m.*, dm.BeginParagraphOrdinal, dm.EndParagraphOrdinal $linkSelect
          FROM Multimedia m
          INNER JOIN DocumentMultimedia dm ON dm.MultimediaId = m.MultimediaId
          INNER JOIN Document d ON d.DocumentId = dm.DocumentId
          $linkJoin
          WHERE m.MimeType IN ('image/jpeg', 'video/mp4')
            AND m.CategoryType != 9 
            AND m.CategoryType != 10
            ${hasSuppressZoom ? 'AND m.SuppressZoom = 0' : ''}
            AND d.MepsDocumentId = ?
          GROUP BY m.MultimediaId
      ''',
        [mepsDocumentId],
      );

      List<Multimedia> medias = response
          .map((e) => Multimedia.fromMap(e))
          .toList();

      // Modification de la fonction de tri ici
      medias.sort((a, b) {
        final aBegin = a.beginParagraphOrdinal;
        final bBegin = b.beginParagraphOrdinal;

        // 1. Gérer les nulls en premier
        if (aBegin == null && bBegin != null) {
          return -1; // 'a' vient avant 'b'
        }
        if (aBegin != null && bBegin == null) {
          return 1; // 'a' vient après 'b'
        }

        // 2. Si les deux sont null, trier par MultimediaId
        if (aBegin == null && bBegin == null) {
          // Supposant que MultimediaId est une propriété de type int ou comparable
          return a.id!.compareTo(b.id!);
        }

        // 3. Sinon (si les deux sont non-null), trier par BeginParagraphOrdinal
        // L'ordre par défaut est ascendant
        return aBegin!.compareTo(bBegin!);
      });

      multimedias = medias;
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des médias');
    }
  }

  Future<void> fetchSvgs() async {
    if (isOnline) return;
    try {
      // Récupérer les données de la base
      List<Map<String, dynamic>> response = await database.rawQuery(
        '''
        SELECT DISTINCT Multimedia.*
        FROM Document
        INNER JOIN DocumentMultimedia ON Document.DocumentId = DocumentMultimedia.DocumentId
        INNER JOIN Multimedia ON DocumentMultimedia.MultimediaId = Multimedia.MultimediaId
        WHERE Document.DocumentId = ? AND Multimedia.MimeType = 'image/svg+xml'
      ''',
        [documentId],
      );

      svgs = response;
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération des SVGs');
    }
  }

  Future<void> loadUserdata() async {
    if (userdataLoaded) {
      return;
    }

    List<dynamic> results;
    final context = GlobalKeyService.mainPageKey.currentContext!;

    List<BlockRange> blockRanges = [];

    if (isBibleChapter()) {
      results = await Future.wait([
        UserdataDatabase().getBlockRangesFromChapterNumber(
          bookNumber!,
          chapterNumberBible!,
          chapterNumberBible!,
          publication.keySymbol,
          mepsLanguage.languageId,
        ),
      ]);

      blockRanges = results[0];
    } else {
      results = await Future.wait([
        UserdataDatabase().getBlockRangesFromDocumentId(
          mepsDocumentId,
          mepsLanguage.languageId,
        ),
        UserdataDatabase().getInputFieldsFromDocumentId(mepsDocumentId),
      ]);

      blockRanges = results[0];
      inputFields = results[1];
    }

    context.read<BlockRangesController>().loadBlockRanges(blockRanges);
    userdataLoaded = true;
  }

  List<Uint8List> getChapterContent() {
    List<Uint8List> content = [];

    void addToContent(dynamic data) {
      if (data != null) {
        content.add(data);
      }
    }

    addToContent(preContent);
    addToContent(chapterContent);
    addToContent(postContent);

    return content;
  }

  String share({int? id, hide = false}) {
    String uri = '';

    // Article de JW Documents : le lien est celui de docs.jw.org
    if (publication.keySymbol == 'jwdocs') {
      final link = jwDocsShareLink(mepsDocumentId, publication.mepsLanguage.symbol);
      if (link != null) {
        if (!hide) SharePlus.instance.share(ShareParams(uri: Uri.parse(link)));
        return link;
      }
    }

    if (isBibleChapter()) {
      final int bookNum = bookNumber!;
      final int chapterNum = chapterNumberBible!;
      final int verseNum = id ?? 0;

      final String chapterStr = chapterNum.toString().padLeft(3, '0');
      final String verseStr = verseNum.toString().padLeft(3, '0');
      final String bookStr = bookNum.toString().padLeft(2, '0');

      final String bibleParam = id != null
          ? '$bookNum$chapterStr$verseStr'
          : '$bookStr${chapterStr}000-$bookStr${chapterStr}999';

      uri = JwOrgUri.bibleChapter(
        wtlocale: publication.mepsLanguage.symbol,
        pub: publication.keySymbol,
        bible: bibleParam,
      ).toString();
    } else {
      uri = JwOrgUri.document(
        wtlocale: publication.mepsLanguage.symbol,
        docid: mepsDocumentId,
        par: id?.toString(),
      ).toString();
    }

    if (!hide) {
      SharePlus.instance.share(
        ShareParams(title: title, uri: Uri.tryParse(uri)),
      );
    }

    return uri;
  }

  String getDisplayTitle() {
    return isBibleChapter()
        ? '$displayTitle ${formatNumber(chapterNumberBible ?? 0, localeCode: publication.mepsLanguage.primaryIetfCode)}'
        : displayTitle.isNotEmpty
        ? displayTitle.trim()
        : title;
  }

  String? getImagePath() {
    return publication.getFullPath(imagePath).isEmpty
        ? null
        : publication.getFullPath(imagePath);
  }

  bool isBibleChapter() {
    return bookNumber != null && chapterNumberBible != null;
  }

  Future<void> updateOrInsertInputFieldValue(String tag, String value) async {
    bool updated = false;

    for (var field in inputFields) {
      if (field['TextTag'] == tag) {
        field['Value'] = value;
        updated = true;
        break;
      }
    }

    if (!updated) {
      inputFields.add({'TextTag': tag, 'Value': value});
    }

    await UserdataDatabase().updateOrInsertInputField(this, tag, value);
  }

  /// Boutons radio décochés : leurs champs sont supprimés, comme dans JW Library.
  Future<void> deleteInputFields(List<String> tags) async {
    inputFields.removeWhere((field) => tags.contains(field['TextTag']));
    await UserdataDatabase().deleteInputFields(this, tags);
  }
}
