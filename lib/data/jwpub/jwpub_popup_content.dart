import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:html/parser.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/translate_api.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/jwpub/verse_formatting.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Traduction à la demande d'un extrait (bouton « Traduire » du dialog).
Future<Map<String, dynamic>> translateExtractHtml(String html, String sourceLang, String targetLang) async {
  if (!await hasInternetConnection(context: GlobalKeyService.mainPageKey.currentContext)) {
    return {'translatedText': ''};
  }
  final Map<String, dynamic> translation = await fetchTranslation(html, sourceLang: sourceLang, targetLang: targetLang);
  return {'translatedText': translation['translated_text'] ?? ''};
}

/// Lien document : jwpub://p/F:1102021202/   |   jwpub://p/F:1201141/7   |   jwpub://p/F:1201141/7-9
class JwpubDocLink {
  final String languageSymbol;
  final int mepsDocumentId;
  final int? startParagraph;
  final int? endParagraph;

  const JwpubDocLink(this.languageSymbol, this.mepsDocumentId, this.startParagraph, this.endParagraph);

  static JwpubDocLink? parse(String link) {
    if (link.contains('\$')) return null; // liens multiples = extraits
    final m = RegExp(r'^(?:jwpub://)?p/([A-Za-z]+):(\d+)(?:/(?:(\d+)(?:-(\d+))?)?)?(?::.*)?$').firstMatch(link.trim());
    if (m == null) return null; // jwpub://p/wol/..., jwpub://p/jworg/... : pas concernés
    final start = int.tryParse(m.group(3) ?? '');
    return JwpubDocLink(m.group(1)!, int.parse(m.group(2)!), start, int.tryParse(m.group(4) ?? '') ?? start);
  }
}

/// Lien WOL réécrit : jwpub://p/wol/d/r30/lp-f/1102021202#p=7
/// Extrait le mepsDocumentId et le paragraphe cible (fragment #p= ou #h=).
class JwpubWolDocLink {
  final int mepsDocumentId;
  final int? paragraph;

  const JwpubWolDocLink(this.mepsDocumentId, this.paragraph);

  static JwpubWolDocLink? parse(String link) {
    if (!link.contains('/wol/d')) return null;
    // Format : jwpub://p/wol/d/r30/lp-f/<mepsDocumentId>[#p=<paragraph>]
    // ou /wol/dsp/... (double-spacing)
    final pathAndFragment = link.split('#');
    final path = pathAndFragment.first;
    final fragment = pathAndFragment.length > 1 ? pathAndFragment[1] : null;

    final m = RegExp(r'/wol/d(?:sp)?/[^/]+/[^/]+/(\d+)').firstMatch(path);
    if (m == null) return null;

    int? paragraph;
    if (fragment != null) {
      final pMatch = RegExp(r'(?:^|[&])(?:p|h)=(\d+)').firstMatch(fragment);
      if (pMatch != null) paragraph = int.tryParse(pMatch.group(1)!);
    }

    return JwpubWolDocLink(int.parse(m.group(1)!), paragraph);
  }
}

/// Lien vers un document SANS extrait : jamais de dialogue.
///  - page principale + même langue + document dans la publication : changement de page (ou juste le paragraphe)
///  - sinon (autre langue, document hors publication, clic depuis un extrait) : nouvelle DocumentPage
Future<void> _openJwpubDocumentLink(
  BuildContext context,
  Publication currentPublication,
  JwpubDocLink l, {
  required bool inDialog,
  required bool sameLang,
  required bool allowInternalJump,
  required Function(int page, int? start, int? end, String? article) jumpToPage,
  Future<void> Function()? onBeforeOpenPage,
  Future<void> Function()? onAfterOpenPage,
}) async {
  // Pour les publications normales (pas le texte du jour), chercher dans documentsManager
  // Le texte du jour (allowInternalJump = false) ouvre TOUJOURS une nouvelle page de document :
  // sa page ne peut pas afficher les autres documents de la publication.
  if (allowInternalJump && !inDialog && sameLang && currentPublication.documentsManager != null) {
    final index = currentPublication.documentsManager!.getIndexFromMepsDocumentId(l.mepsDocumentId);
    if (index != -1) {
      await jumpToPage(index, l.startParagraph, l.endParagraph, 'page-center');
      return;
    }
  }

  final langId = MepsLanguages.fromSymbol(l.languageSymbol)?.languageId ?? currentPublication.mepsLanguage.languageId;
  await onBeforeOpenPage?.call();
  if (!context.mounted) return;
  await showDocumentPage(
    context,
    l.mepsDocumentId,
    langId,
    startParagraphId: l.startParagraph,
    endParagraphId: l.endParagraph,
    launchInWeb: false,
  );
  await onAfterOpenPage?.call();
}

/// Image d'une publication citée pour la WebView, SANS attendre le réseau :
/// le fichier du cache s'il existe, sinon l'URL https (la WebView la charge elle-même)
/// et le cache se remplit en arrière-plan. Attendre le téléchargement bloquait l'ouverture
/// des extraits dont la couverture n'était pas encore en cache (chargement infini).
String _imageForWebView(String url) {
  final cached = TilesCacheDatabase().getCachedImage(url);
  if (cached != null) return cached.file.path;
  unawaited(TilesCacheDatabase().getOrDownloadImage(url));
  return url;
}

Future<Map<String, dynamic>?> fetchExtractPublication(
  BuildContext context,
  String type,
  Publication currentPublication,
  Publication? extractPublication,
  int? initMepsDocumentId,
  String link,
  Function(int page, int? start, int? end, String? article) jumpToPage,
  Function(int first, int last, {String? articleId}) jumpToBlockId, {
  bool previewOnly = false,
  bool inDialog = false, // clic depuis un extrait de publication (dialog)
  int? dialogMepsLanguageId, // langue de l'extrait affiché dans le dialog
  Future<void> Function()? onBeforeOpenPage,
  Future<void> Function()? onAfterOpenPage,
}) async {
  // ── Liens jwpub://p/<LANG>:<docId>[/<paragraphes>] ──
  final docLink = previewOnly ? null : JwpubDocLink.parse(link);
  bool sameLang = false;

  if (docLink != null) {
    final String ctxLang = (inDialog
            ? MepsLanguages.fromId(dialogMepsLanguageId)?.symbol
            : currentPublication.mepsLanguage.symbol) ??
        '';
    // Pour le texte du jour, documentsManager peut exister mais avec selectedDocumentId = -1
    // (car initMepsDocumentId était null). On vérifie que l'accès est sûr.
    final dm = currentPublication.documentsManager;
    final int? ctxDocId = inDialog
        ? initMepsDocumentId
        : (dm != null && dm.selectedDocumentId >= 0 && dm.documents.isNotEmpty)
            ? dm.getCurrentDocument().mepsDocumentId
            : null;

    sameLang = ctxLang.isNotEmpty && ctxLang.toLowerCase() == docLink.languageSymbol.toLowerCase();

    // Même document (page principale OU extrait) : aucun dialogue, aucune ouverture : on centre le paragraphe
    if (sameLang && ctxDocId == docLink.mepsDocumentId) {
      if (docLink.startParagraph != null) {
        unawaited(Future.sync(() => jumpToBlockId(
              docLink.startParagraph!,
              docLink.endParagraph ?? docLink.startParagraph!,
              articleId: inDialog ? 'containerDialog' : 'page-center',
            )));
      }
      return null;
    }
  }

  Publication current = extractPublication ?? currentPublication;
  // Toujours attendre l'initialisation (partagée, sans effet si déjà faite) : un 2e appel simultané
  // (aperçu d'un paragraphe + clic sur un lien) utilisait sinon la base avant son ouverture.
  current.documentsManager ??= DocumentsManager(publication: current, initMepsDocumentId: initMepsDocumentId);
  await current.documentsManager!.initializeDatabaseAndData();

  Database database = current.documentsManager!.database;

  String newLink = link.replaceAll('jwpub://', '');
  List<String> links = newLink.split("\$");

  List<Map<String, dynamic>> response = await database.rawQuery('''
    SELECT
      Extract.*,
      RefPublication.*
    FROM Extract
    LEFT JOIN RefPublication ON Extract.RefPublicationId = RefPublication.RefPublicationId
    WHERE Extract.Link IN (${links.map((link) => "'$link'").join(',')})
  ''');

  if (response.isNotEmpty) {
    List<Map<String, dynamic>> extracts = [];

    // Publication ouverte en langue des signes (documents avec vidéo) : l'extrait propose le SVG « vidéo »
    // à la place du texte, avec un bouton pour basculer entre le SVG et le texte.
    bool isSignLanguagePublication = false;
    try {
      isSignLanguagePublication = (await SignLanguageRepository.getDocumentVideos(currentPublication)).isNotEmpty;
    } catch (_) {}

    for (var extract in response) {
      int issueTagNumber = int.parse(extract['IssueTagNumber']);
      String keySymbol = issueTagNumber != 0 ? extract['Symbol'] : extract['UniqueEnglishSymbol'];
      int mepsLanguageIndex = extract['MepsLanguageIndex'];

      Publication? refPub = await CatalogDatabase().searchPub(keySymbol, issueTagNumber, mepsLanguageIndex);

      var doc = parse(extract['Caption']);
      String caption = doc.querySelector('.etitle')?.text ?? '';

      String image = refPub?.imageSqr ?? refPub?.networkImageSqr ?? '';
      if (image.isNotEmpty) {
        if(image.startsWith('https')) {
          image = _imageForWebView(image);
        }
      }

      if (refPub == null || refPub.imageSqr == null || image.isEmpty) {
        String iconName = PublicationCategory.all.firstWhere((element) => element.type == extract['PublicationType']).iconStyleClass;
        image = 'icon:$iconName';
      }

      StringBuffer htmlBuffer = StringBuffer();
      htmlBuffer.write('<div class="extract-publication">');

      /// Décoder le contenu
      final decodedHtml = decodeBlobContent(extract['Content'] as Uint8List, current.hash!);
      htmlBuffer.write(decodedHtml);

      // La traduction n'est plus faite ici (elle bloquait l'ouverture du dialog) :
      // on affiche l'original tout de suite, la traduction est demandée via le bouton « Traduire »
      // (handler 'translateExtract' -> translateExtractHtml).
      final bool canTranslate = extractPublication != null &&
          extractPublication.mepsLanguage.symbol != currentPublication.mepsLanguage.symbol;

      htmlBuffer.write('</div>');

      String finalHtml = htmlBuffer.toString();
      finalHtml = processImagesHtmlWithPublication(refPub, finalHtml);

      int? extractMepsDocumentId = extract['RefMepsDocumentId'];
      int? firstParagraphId = extract['RefBeginParagraphOrdinal'];
      int? lastParagraphId = extract['RefEndParagraphOrdinal'];

      // Si une des valeurs est nulle, on essaie de les extraire depuis la référence
      if (extractMepsDocumentId == null || firstParagraphId == null || lastParagraphId == null) {
        final regex = RegExp(r'[A-Z]+:(\d+)(?:/(\d+)-(\d+))?');
        final match = regex.firstMatch(newLink);

        if (match != null) {
          extractMepsDocumentId ??= int.tryParse(match.group(1)!);
          firstParagraphId ??= int.tryParse(match.group(2) ?? '');
          lastParagraphId ??= int.tryParse(match.group(3) ?? '');
        }
      }

      List<BlockRange> blockRanges = [];
      if (extractMepsDocumentId != null) {
        blockRanges = await UserdataDatabase().getBlockRangesFromDocumentId(extractMepsDocumentId, extract['MepsLanguageIndex'], startParagraph: firstParagraphId, endParagraph: lastParagraphId);
      }

      final bool extractHasVideoFlag = isSignLanguagePublication &&
          extract['ExtractId'] is int &&
          await SignLanguageRepository.extractHasVideo(current, extract['ExtractId'] as int);

      dynamic article = {
        'type': 'publication',
        'content': finalHtml,
        'className': "publicationCitation pub-${extract['UndatedSymbol']} docId-$extractMepsDocumentId docClass-${extract['RefMepsDocumentClass']} jwac ml-${refPub?.mepsLanguage.symbol ?? current.mepsLanguage.symbol} ms-${refPub?.mepsLanguage.script.internalName ?? current.mepsLanguage.script.internalName} dir-${refPub?.mepsLanguage.isRtl ?? current.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar",
        'canTranslate': canTranslate,
        'isSignLanguage': isSignLanguagePublication && extractHasVideoFlag,
        'signLanguagePresentation': currentPublication.userVideoPresentation ?? 'video',
        'extractId': extract['ExtractId'],
        'sourceKeySymbol': current.keySymbol,
        'sourceIssueTagNumber': current.issueTagNumber,
        'sourceMepsLanguageId': current.mepsLanguage.languageId,
        if (canTranslate) ...{
          'originalHtml': decodedHtml,
          'sourceLang': extractPublication.mepsLanguage.primaryIetfCode,
          'targetLang': currentPublication.mepsLanguage.primaryIetfCode,
          'translationLabel': '${currentPublication.mepsLanguage.vernacularName} - Traduction Automatique',
        },
        'showImage': refPub != null && refPub.isDownloadedNotifier.value,
        'imageUrl': image,
        'titleText': caption,
        'publicationPath': refPub?.path ?? '',
        'subtitleText': refPub == null ? extract['ShortTitle'] : refPub.getShortTitle(),
        'mepsLanguageId': extract['MepsLanguageIndex'],
        'keySymbol': extract['UndatedSymbol'] ?? refPub?.keySymbol ?? '',
        'issueTagNumber': extract['IssueTagNumber'] ?? refPub?.issueTagNumber ?? '',
        'mepsDocumentId': extractMepsDocumentId ?? -1,
        'startParagraphId': firstParagraphId,
        'endParagraphId': lastParagraphId,
        'blockRanges': blockRanges.map((blockRange) => blockRange.toMap()).toList(),
        'notes': context.read<NotesController>().getNotesByItem(mepsDocumentId: extractMepsDocumentId, mepsLanguageId: extract['MepsLanguageIndex'], firstBlockIdentifier: firstParagraphId, lastBlockIdentifier: lastParagraphId).map((n) => n.toMap()).toList()
      };

      // Ajouter l'élément document à la liste versesItems
      extracts.add(article);
    }

    return {
      'extractsPublications': extracts,
    };
  }
  else {
    // Aperçu (infos d'un paragraphe) : pas d'extrait trouvé -> on ne navigue surtout pas
    if (previewOnly) return null;

    // Lien document sans extrait : navigation faite côté Dart, SANS dialogue.
    // On n'attend pas la navigation (sinon le loader du dialogue apparaît après 180 ms) : réponse null tout de suite.
    if (docLink != null) {
      unawaited(_openJwpubDocumentLink(
        context,
        currentPublication,
        docLink,
        inDialog: inDialog,
        sameLang: sameLang,
        allowInternalJump: type != 'daily',
        jumpToPage: jumpToPage,
        onBeforeOpenPage: onBeforeOpenPage,
        onAfterOpenPage: onAfterOpenPage,
      ).catchError((e) => debugPrint('[fetchExtractPublication] Error in _openJwpubDocumentLink: $e')));
      return null;
    }

    // Lien WOL réécrit (jwpub://p/wol/d/...) : navigation vers le document si dans la publication
    final wolLink = JwpubWolDocLink.parse(link);
    if (wolLink != null) {
      final mepsDocumentId = wolLink.mepsDocumentId;
      final paragraph = wolLink.paragraph;

      // Page principale : document dans la publication -> changePage
      if (!inDialog && currentPublication.documentsManager!.documents.any((doc) => doc.mepsDocumentId == mepsDocumentId)) {
        if (mepsDocumentId != initMepsDocumentId) {
          final index = currentPublication.documentsManager!.getIndexFromMepsDocumentId(mepsDocumentId);
          unawaited(jumpToPage(index, paragraph, paragraph, 'page-center'));
        } else if (paragraph != null) {
          jumpToBlockId(paragraph, paragraph, articleId: 'page-center');
        }
        return null;
      }

      // Depuis un dialog ou document hors publication : nouvelle page
      await onBeforeOpenPage?.call();
      if (!context.mounted) return null;
      await showDocumentPage(
        context,
        mepsDocumentId,
        currentPublication.mepsLanguage.languageId,
        startParagraphId: paragraph,
        endParagraphId: paragraph,
        launchInWeb: false,
      );
      await onAfterOpenPage?.call();
      return null;
    }

    List<String> parts = newLink.split('/');

    int mepsDocumentId = int.parse(parts[1].split(':')[1]);

    String lastPart = parts.last.split(':')[0]; // Ignore tout après ":"
    int? startParagraph;
    int? endParagraph;

    if (lastPart.contains('-')) {
      List<String> paragraphParts = lastPart.split('-');
      startParagraph = int.tryParse(paragraphParts[0]);
      endParagraph = int.tryParse(paragraphParts[1]);
    }
    else if (RegExp(r'^\d+$').hasMatch(lastPart)) {
      startParagraph = int.tryParse(lastPart);
      endParagraph = startParagraph;
    }

    if (type == 'document') {
      // Cas 1 : On est dans un extrait de publication (dialog)
      if (extractPublication != null) {
        // Si c'est le même document que celui déjà ouvert dans le dialog, on scrolle juste au paragraphe
        if (mepsDocumentId == initMepsDocumentId && startParagraph != null) {
          jumpToBlockId(startParagraph, endParagraph ?? startParagraph, articleId: 'containerDialog');
        } else {
          // Sinon, jumpToPage ne peut pas changer la page de extractPublication -> on ouvre la page du document
          await showDocumentPage(
            context,
            mepsDocumentId,
            extractPublication.mepsLanguage.languageId,
            startParagraphId: startParagraph,
            endParagraphId: endParagraph,
            launchInWeb: false,
          );
        }
      }
      // Cas 2 : Navigation classique dans la publication principale (currentPublication)
      else if (currentPublication.documentsManager!.documents.any((doc) => doc.mepsDocumentId == mepsDocumentId)) {
        if (mepsDocumentId != initMepsDocumentId) {
          int index = currentPublication.documentsManager!.getIndexFromMepsDocumentId(mepsDocumentId);
          await jumpToPage(index, startParagraph, endParagraph, 'page-center');
        } else if (startParagraph != null) {
          jumpToBlockId(startParagraph, endParagraph ?? startParagraph, articleId: 'page-center');
        }
      } else {
        await showDocumentPage(
          context,
          mepsDocumentId,
          currentPublication.mepsLanguage.languageId,
          startParagraphId: startParagraph,
          endParagraphId: endParagraph,
          launchInWeb: false,
        );
      }
    }
    else {
      await showDocumentPage(context, mepsDocumentId, current.mepsLanguage.languageId, startParagraphId: startParagraph, endParagraphId: endParagraph, launchInWeb: false);
    }

    return null;
  }
}

Future<Map<String, dynamic>?> fetchGuideVerse(BuildContext context, String guideVerseId) async {
  Publication? guideVersePub = PublicationRepository().getPublicationWithMepsLanguageId(
    'rsg',
    0,
    EverarySettings().libraryLanguage.value.languageId,
  );
  if (guideVersePub == null) return null;

  Database? guideVersePubDb;
  if (guideVersePub.documentsManager == null) {
    guideVersePubDb = await openReadOnlyDatabase(guideVersePub.databasePath!);
  } else {
    guideVersePubDb = guideVersePub.documentsManager!.database;
  }

  // -- Récupération brute des extraits --
  List<Map<String, dynamic>> response = await guideVersePubDb.rawQuery('''
    SELECT 
      Extract.*,
      RefPublication.*
    FROM Extract
    LEFT JOIN RefPublication 
      ON Extract.RefPublicationId = RefPublication.RefPublicationId
    WHERE ExtractId = $guideVerseId
  ''');

  if (response.isEmpty) return null;

  // --------------------------------------------------------------------
  // 1) Construire les listes pour lancer UNE SEULE recherche
  // --------------------------------------------------------------------
  List<String> keySymbols = [];
  List<int> issueTagNumbers = [];
  List<int> languageIndexes = [];

  for (var extract in response) {
    int issueTagNumber = int.tryParse(extract['IssueTagNumber'].toString()) ?? 0;
    String keySymbol = extract['UniqueEnglishSymbol'];
    int mepsLanguageIndex = extract['MepsLanguageIndex'];

    keySymbols.add(keySymbol);
    issueTagNumbers.add(issueTagNumber);
    languageIndexes.add(mepsLanguageIndex);
  }

  // --------------------------------------------------------------------
  // 2) Effectuer une seule recherche multi-publications
  // --------------------------------------------------------------------
  List<Publication> pubs = await CatalogDatabase().searchPubs(
    keySymbols,
    issueTagNumbers,
    languageIndexes,
  );

  // Indexation pour lookup rapide
  Map<String, Publication> pubsByKey = {};
  for (var p in pubs) {
    final key = "${p.keySymbol}_${p.issueTagNumber}_${p.mepsLanguage.languageId}";
    pubsByKey[key] = p;
  }

  // --------------------------------------------------------------------
  // 3) Construire les items à retourner
  // --------------------------------------------------------------------
  List<Map<String, dynamic>> extractItems = [];

  for (var extract in response) {
    int issueTagNumber = int.tryParse(extract['IssueTagNumber'].toString()) ?? 0;
    String keySymbol = extract['UniqueEnglishSymbol'];
    int mepsLanguageIndex = extract['MepsLanguageIndex'];

    final lookupKey = "${keySymbol}_${issueTagNumber}_$mepsLanguageIndex";
    Publication? refPub = pubsByKey[lookupKey];

    // Caption
    var doc = parse(extract['Caption']);
    String caption = doc.querySelector('.etitle')?.text ?? '';

    // Image
    String image = refPub?.imageSqr ?? refPub?.networkImageSqr ?? '';
      if (image.isNotEmpty) {
        if(image.startsWith('https')) {
          image = _imageForWebView(image);
        }
      }

      if (refPub == null || refPub.imageSqr == null || image.isEmpty) {
        String iconName = PublicationCategory.all.firstWhere((element) => element.type == extract['PublicationType']).iconStyleClass;
        image = 'icon:$iconName';
      }

    // Décodage contenu
    final decodedHtml = decodeBlobContent(
      extract['Content'] as Uint8List,
      guideVersePub.hash!,
    );

    // BlockRanges + Notes
    int? extractMepsDocumentId = extract['RefMepsDocumentId'];
    int? firstParagraphId = extract['RefBeginParagraphOrdinal'];
    int? lastParagraphId = extract['RefEndParagraphOrdinal'];

    List<BlockRange> blockRanges = [];
    List<Map<String, dynamic>> notes = [];

    if (extractMepsDocumentId != null) {
      blockRanges = await UserdataDatabase().getBlockRangesFromDocumentId(
        extractMepsDocumentId,
        mepsLanguageIndex,
        startParagraph: firstParagraphId,
        endParagraph: lastParagraphId,
      );

      notes = await UserdataDatabase().getNotesFromDocumentId(
        extractMepsDocumentId,
        mepsLanguageIndex,
        startParagraph: firstParagraphId,
        endParagraph: lastParagraphId,
      );
    }

    extractItems.add({
      'type': 'publication',
      'content': decodedHtml,
      'className': "publicationCitation pub-${extract['UndatedSymbol']} docId-$extractMepsDocumentId docClass-${extract['RefMepsDocumentClass']} jwac showRuby ml-${refPub?.mepsLanguage.symbol} ms-${refPub?.mepsLanguage.script.internalName} dir-${refPub?.mepsLanguage.isRtl ?? false ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar",
      'titleText': caption,
      'imageUrl': image,
      'mepsDocumentId': extractMepsDocumentId ?? -1,
      'mepsLanguageId': mepsLanguageIndex,
      'startParagraphId': firstParagraphId,
      'endParagraphId': lastParagraphId,
      'subtitleText': refPub?.getShortTitle() ?? extract['ShortTitle'],
      'blockRanges': blockRanges,
      'notes': notes,
    });
  }

  return {
    'items': extractItems,
  };
}

Future<Map<String, dynamic>> fetchFootnote(BuildContext context, Publication publication, String footNoteId, {String? bibleVerseId}) async {
  List<Map<String, dynamic>> response = [];

  List<BlockRange> blockRanges = [];
  List<Note> notes = [];

  if(bibleVerseId != null) {
    response = await publication.documentsManager!.database.rawQuery(
        '''
          SELECT * FROM Footnote WHERE BibleVerseId = ? AND FootnoteIndex = ?
        ''',
        [bibleVerseId, footNoteId]);

  }
  else if(publication.documentsManager!.getCurrentDocument().chapterNumberBible != null) {
    response = await publication.documentsManager!.database.rawQuery(
        '''
          SELECT Footnote.* FROM Footnote
          INNER JOIN Document ON Footnote.DocumentId = Document.DocumentId
          WHERE Document.MepsDocumentId = ? AND Footnote.FootnoteIndex = ?
        ''',
        [publication.documentsManager!.getCurrentDocument().mepsDocumentId, footNoteId]);
  }
  else {
    response = await publication.documentsManager!.database.rawQuery(
      '''
        SELECT Footnote.* FROM Footnote 
        INNER JOIN Document ON Footnote.DocumentId = Document.DocumentId
        WHERE Document.MepsDocumentId = ? AND Footnote.FootnoteIndex = ?
      ''',
      [publication.documentsManager!.getCurrentDocument().mepsDocumentId, footNoteId]);
  }

  if (response.isNotEmpty) {
    final footNote = response.first;

    /// Décoder le contenu
    final decodedHtml = decodeBlobContent(footNote['Content'] as Uint8List, publication.hash!);

    // 1. Parser le HTML
    var document = parse(decodedHtml);

    // 2. Chercher le premier élément qui contient un data-pid
    // On cherche soit la balise <p>, soit n'importe quel élément avec l'attribut
    var paragraphElement = document.querySelector('[data-pid]');

    // 3. Récupérer la valeur et la convertir en int
    int? firstParagraphId;
    if (paragraphElement != null) {
      String? pidString = paragraphElement.attributes['data-pid'];
      firstParagraphId = pidString != null ? int.tryParse(pidString) : null;
    }

    blockRanges = await UserdataDatabase().getBlockRangesFromDocumentId(
      publication.documentsManager!.getCurrentDocument().mepsDocumentId,
      publication.mepsLanguage.languageId,
      startParagraph: firstParagraphId,
      endParagraph: firstParagraphId,
    );

    notes = context.read<NotesController>().getNotesByItem(
      mepsDocumentId: publication.documentsManager!.getCurrentDocument().mepsDocumentId,
      mepsLanguageId: publication.mepsLanguage.languageId,
      firstBlockIdentifier: firstParagraphId,
      lastBlockIdentifier: firstParagraphId,
    );

    return {
      'type': 'footnote',
      'content': decodedHtml,
      'className': "document pub-${publication.keySymbol} docId-${publication.documentsManager!.getCurrentDocument().mepsDocumentId} docClass-13 jwac showRuby ml-${publication.mepsLanguage.symbol} ms-${publication.mepsLanguage.script.internalName} dir-${publication.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar",
      'blockRanges': blockRanges.map((blockRange) => blockRange.toMap()).toList(),
      'notes': notes.map((n) => n.toMap()).toList(),
    };
  }
  return {
    'type': 'footnote',
    'content': '',
    'className': 'dialog-reading dialog-sidebar',
  };
}

Future<Map<String, dynamic>> fetchVersesReference(BuildContext context, Publication bible, String versesReferenceId) async {
  List<Map<String, dynamic>> response = await bible.documentsManager!.database.rawQuery(
      '''
      SELECT 
        BibleChapter.BookNumber, 
        BibleChapter.ChapterNumber,
        (BibleVerse.BibleVerseId - BibleChapter.FirstVerseId + 1) AS VerseNumber,
        BibleVerse.BibleVerseId,
        BibleVerse.Label,
        BibleVerse.Content
      FROM BibleCitation
      LEFT JOIN Document ON BibleCitation.DocumentId = Document.DocumentId
      LEFT JOIN BibleVerse ON BibleCitation.FirstBibleVerseId = BibleVerse.BibleVerseId
      LEFT JOIN BibleChapter ON BibleVerse.BibleVerseId BETWEEN BibleChapter.FirstVerseId AND BibleChapter.LastVerseId
      WHERE Document.MepsDocumentId = ? AND BlockNumber = ?;
      ''',
      [bible.documentsManager!.getCurrentDocument().mepsDocumentId, versesReferenceId]);

  if (response.isNotEmpty) {
    List<Map<String, dynamic>> verseReferences = [];

    // Process each verse in the response
    for (var verse in response) {
      int book = verse['BookNumber'];
      int chapter = verse['ChapterNumber'];
      int verseNumber = verse['VerseNumber'];

      final String langCode = bible.mepsLanguage.primaryIetfCode ?? '';

      String verseDisplay = BibleCluesInfo().getVerses(book, chapter, verseNumber, book, chapter, verseNumber);

      final StringBuffer htmlBuffer = StringBuffer();
      String label = verse['Label'] ?? '';
      if(label.isNotEmpty) {
        label = label.replaceAllMapped(clRegex, (m) =>
        '<span class="cl"><strong>${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</strong> </span>'
        ).replaceAllMapped(vlRegex, (m) =>
        '<span class="vl">${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</span>'
        );
      }
      htmlBuffer.write(label);
      if (verse['Content'] != null) {
        String decoded = decodeBlobContent(verse['Content'] as Uint8List, bible.hash!);
        if (label.isEmpty) {
          final pid = verse['BeginParagraphOrdinal'];
          htmlBuffer.write('<p id="p$pid" data-pid="$pid" class="sw">$decoded</p>');
        }
        else {
          htmlBuffer.write(decoded);
        }
      }

      final blockRanges = await UserdataDatabase().getBlockRangesFromChapterNumber(
          book, chapter, chapter, bible.keySymbol, bible.mepsLanguage.languageId,
          startVerse: verseNumber, endVerse: verseNumber
      );

      verseReferences.add({
        'type': 'verse-references',
        'content': htmlBuffer.toString(),
        'className': "bibleCitation pub-${bible.keySymbol} jwac showRuby ml-${bible.mepsLanguage.symbol} ms-${bible.mepsLanguage.script.internalName} dir-${bible.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar",
        'imageUrl': bible.imageSqr,
        'verseTitleDisplay': verseDisplay,
        'languageText': bible.mepsLanguage.vernacularName,
        'keySymbol': bible.keySymbol,
        'bookNumber': verse['BookNumber'],
        'chapterNumber': verse['ChapterNumber'],
        'firstVerseNumber': verse['VerseNumber'],
        'lastVerseNumber': verse['VerseNumber'],
        'mepsLanguageId': bible.mepsLanguage.languageId,
        'verse': verse['ElementNumber'],
        'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
        'notes': context.read<NotesController>().getNotesByItem(
            firstBookNumber: verse['BookNumber'], lastBookNumber: verse['BookNumber'],
            firstChapterNumber: verse['ChapterNumber'], lastChapterNumber: verse['ChapterNumber'],
            firstBlockIdentifier: verse['VerseNumber'], lastBlockIdentifier: verse['VerseNumber']
        ).map((n) => n.toMap()).toList(),
      });
    }

    return {
      'verseReferences': verseReferences,
    };
  }
  return {
    'verseReferences': [],
  };
}

Future<Map<String, dynamic>?> fetchCommentaries(BuildContext context, Publication publication, String link, Function(int) jumpToPage, Function(int, int, {String articleId}) jumpToBlockId, {bool previewOnly = false}) async {
  final Map<String, dynamic> resultData = {'items': []};

  try {
    final parts = link.split(r'$p');
    final mainPart = parts[0].replaceAll('jwpub://c/', '');
    final mainSegments = mainPart.split('/');

    final repo = PublicationRepository();

    final bible = (publication.isStudyBible() ? publication : null) ??
        repo.getStudyBible(publication.mepsLanguage) ??
        repo.getLookUpBible();
    if (bible == null) return null;

    Database? db;
    bool mustCloseDb = false;
    if (bible.documentsManager?.database != null) {
      db = bible.documentsManager!.database;
    } else if (bible.databasePath != null) {
      db = await openReadOnlyDatabase(bible.databasePath!, singleInstance: false);
      mustCloseDb = true;
    }
    if (db == null) return null;

    // --- LOGIQUE DE PARSING DES RÉFÉRENCES ---
    final langAndBook = mainSegments[0].split(':');
    final int bookDocId = int.parse(langAndBook[1]);
    final String reference = mainSegments[1];

    int firstChapter, firstVerse, lastVerse;
    bool isRange = reference.contains('-');

    if (isRange) {
      final rangeParts = reference.split('-');
      firstChapter = int.parse(rangeParts[0].split(':')[0]);
      firstVerse = int.parse(rangeParts[0].split(':')[1]);
      lastVerse = int.parse(rangeParts[1].split(':')[1]);
    } 
    else {
      final singleParts = reference.split(':');
      firstChapter = int.parse(singleParts[0]);
      firstVerse = int.parse(singleParts[1]);
      lastVerse = firstVerse;
    }

    try {
      // CAS : Navigation directe (Plage de versets dans la Bible ouverte)
      if (!previewOnly && parts.length == 1 && isRange && bible.isBible()) {
        final currentDocument = bible.documentsManager!.getCurrentDocument();
        if (bible.documentsManager!.documents.any((doc) => doc.mepsDocumentId == bookDocId && doc.chapterNumberBible == firstChapter)) {
          if (currentDocument != bible.documentsManager!.documents.firstWhereOrNull((doc) => doc.mepsDocumentId == bookDocId && doc.chapterNumberBible == firstChapter)) {
            int index = bible.documentsManager!.getIndexFromBookMepsDocumentIdAndChapterNumber(bookDocId, firstChapter);
            await jumpToPage(index);
          }
          await Future.delayed(Duration(milliseconds: 200));
          jumpToBlockId(firstVerse, lastVerse, articleId: 'page-center');
          return null;
        }
      }

            // 1. Récupération du verset et de son ID technique
      final verseResponse = await db.rawQuery('''
        SELECT v.BibleVerseId, v.Label, v.Content, c.BookNumber
        FROM BibleVerse v
        INNER JOIN BibleChapter c ON c.ChapterNumber = ?
        INNER JOIN Document d ON c.BookNumber = d.ChapterNumber
        WHERE d.MepsDocumentId = ?
          AND v.BibleVerseId = (c.FirstVerseId + ? - (c.FirstVerseId - (SELECT LastVerseId FROM BibleChapter WHERE BibleChapterId = c.BibleChapterId - 1)));
      ''', [firstChapter, bookDocId, firstVerse]);
 
      final int bibleVerseId = verseResponse.first['BibleVerseId'] as int;
      final int bookNumber = verseResponse.first['BookNumber'] as int? ?? 0;

      // --- CONSTRUCTION DU CONTENU (Modale) ---
      final List<Map<String, dynamic>> commentaries = [];

      if (parts.length > 1) {
        // CAS B : Lien spécifique avec paragraphe ($p)
        final commentarySegments = parts[1].split('/');
        final int commDocId = int.parse(commentarySegments[1].split(':')[1]);
        final paragraphs = commentarySegments[2].split(':').first.split('-');
        final int startP = int.parse(paragraphs[0]);
        final int endP = int.parse(paragraphs.length > 1 ? paragraphs[1] : paragraphs[0]);

        final commRes = await db.rawQuery('''
          SELECT Content, CommentaryMepsDocumentId, BeginParagraphOrdinal, EndParagraphOrdinal FROM VerseCommentary
          WHERE CommentaryMepsDocumentId = ? AND EndParagraphOrdinal >= ? AND BeginParagraphOrdinal <= ?
        ''', [commDocId, startP, endP]);
        
        for (var row in commRes) {
          final mepsDocumentId = row['CommentaryMepsDocumentId'] as int;
          final firstParagraphId = row['BeginParagraphOrdinal'] as int;
          final lastParagraphId = row['EndParagraphOrdinal'] as int;

          Map<String, dynamic> commentary = await _formatCommentaryRow(context, row['Content'] as Uint8List, bible.hash ?? '', startP, endP, bible.mepsLanguage.languageId, mepsDocumentId, firstParagraphId, lastParagraphId);
          commentaries.add(commentary);
        }
      } 
      else {
        // NOUVEAU CAS : Lien simple -> On utilise la table de jointure VerseCommentaryMap
        final commRes = await db.rawQuery('''
          SELECT vc.Content, vc.CommentaryMepsDocumentId, vc.BeginParagraphOrdinal, vc.EndParagraphOrdinal
          FROM VerseCommentary vc
          INNER JOIN VerseCommentaryMap vcm ON vc.VerseCommentaryId = vcm.VerseCommentaryId
          WHERE vcm.BibleVerseId = ?
        ''', [bibleVerseId]);

        for (var row in commRes) {
          final mepsDocumentId = row['CommentaryMepsDocumentId'] as int;
          final firstParagraphId = row['BeginParagraphOrdinal'] as int;
          final lastParagraphId = row['EndParagraphOrdinal'] as int;

          Map<String, dynamic> commentary = await _formatCommentaryRow(context, row['Content'] as Uint8List, bible.hash ?? '', null, null, bible.mepsLanguage.languageId, mepsDocumentId, firstParagraphId, lastParagraphId);
          commentaries.add(commentary);
        }
      }

      // Préparation du HTML du verset
      String verseHtml = formatVerseHtml(verseResponse.first, bible);

      final blockRanges = await UserdataDatabase().getBlockRangesFromChapterNumber(
          bookNumber, firstChapter, firstChapter, bible.keySymbol, bible.mepsLanguage.languageId,
          startVerse: firstVerse, endVerse: firstVerse
      );

      return {
        'type': 'commentary',
        'commentaries': commentaries,
        'imageUrl': bible.imageSqr,
        'verseTitleDiaplay': BibleCluesInfo().getVerse(bookNumber, firstChapter, firstVerse),
        'bibleTitle': bible.mepsLanguage.vernacularName,
        'keySymbol': bible.keySymbol,
        'bookNumber': bookNumber,
        'chapterNumber': firstChapter,
        'verseNumber': firstVerse,
        'mepsLanguageId': bible.mepsLanguage.languageId,
        'verseContent': verseHtml,
        'verseClassName': "bibleCitation pub-${bible.keySymbol} jwac showRuby ml-${bible.mepsLanguage.symbol} ms-${bible.mepsLanguage.script.internalName} dir-${bible.mepsLanguage.isRtl ? 'rtl' : 'ltr'}",
        'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
        'notes': context.read<NotesController>().getNotesByItem(
            firstBookNumber: bookNumber, lastBookNumber: bookNumber,
            firstChapterNumber: firstChapter, lastChapterNumber: firstChapter,
            firstBlockIdentifier: firstVerse, lastBlockIdentifier: firstVerse
        ).map((n) => n.toMap()).toList(),
      };

    } finally {
      if (mustCloseDb) await db.close();
    }
  } catch (e) {
    print('Error: $e');
    return resultData;
  }
}

// --- HELPERS POUR LA CLARTÉ ---

Future<Map<String, dynamic>> _formatCommentaryRow(BuildContext context, Uint8List content, String hash, int? startP, int? endP, int mepsLanguageId, int? extractMepsDocumentId, int firstParagraphId, int lastParagraphId) async {
  final fullHtml = decodeBlobContent(content, hash);
  final buffer = StringBuffer();

  if(startP != null && endP != null) {
    final document = parse(fullHtml);
    
    for (var p in document.querySelectorAll('p')) {
      final pid = int.tryParse(p.attributes['data-pid'] ?? '');
      if (pid != null && pid >= startP && pid <= endP) {
        buffer.write(p.outerHtml);
      }
    }
  }

  List<BlockRange> blockRanges = [];
  if (extractMepsDocumentId != null) {
    blockRanges = await UserdataDatabase().getBlockRangesFromDocumentId(extractMepsDocumentId, mepsLanguageId, startParagraph: firstParagraphId, endParagraph: lastParagraphId);
  }
  
  return {
    'type': 'commentary',
    'content': buffer.isEmpty ? fullHtml : buffer.toString(),
    'className': "scriptureIndexLink dialog-reading dialog-sidebar",
    'mepsDocumentId': extractMepsDocumentId,
    'mepsLanguageId': mepsLanguageId,
    'startParagraphId': firstParagraphId,
    'endParagraphId': lastParagraphId,
    'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
    'notes': context.read<NotesController>().getNotesByItem(mepsDocumentId: extractMepsDocumentId, mepsLanguageId: mepsLanguageId, firstBlockIdentifier: firstParagraphId, lastBlockIdentifier: lastParagraphId).map((n) => n.toMap()).toList()
  };
}

String processImagesHtmlWithPublication(Publication? publication, String htmlContent) {
  // Vérification de sécurité pour éviter les erreurs si la publication est nulle
  if (publication != null && publication.isDownloadedNotifier.value) {
    // Utilisation de la fonction partagée globale pour normaliser l'URI de l'image
    String uri = normalizeMediaUri(publication.path!);
    return htmlContent.replaceAll('jwpub-media:/', uri);
  }

  // Retourne le HTML original si aucune modification n'est nécessaire
  return htmlContent;
}