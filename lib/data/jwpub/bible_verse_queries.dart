import 'package:flutter/foundation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/jwpub/jwpub_popup_content.dart';
import 'package:material_ui/material_ui.dart' hide Element;
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/controllers/block_ranges_controller.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/jwpub/verse_formatting.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/data/repositories/publication_repository.dart';

Future<Map<String, dynamic>> fetchVerses(Map<String, dynamic> payload, Publication publication) async {
  final String clickedHref = payload['clicked'];
  final List<String> otherHrefs = List<String>.from(payload['others'] ?? []);
  final List<String> allLinks = [clickedHref, ...otherHrefs];

  // Helper interne pour parser les URLs de type bible
  Map<String, int> parse(String href) {
    final parts = href.split('/').last.split('-');
    final sP = parts.first.split(':');
    final eP = parts.last.split(':');
    return {
      'b1': int.parse(sP[0]), 'c1': int.parse(sP[1]), 'v1': int.parse(sP[2]),
      'b2': int.parse(eP[0]), 'c2': int.parse(eP[1]), 'v2': int.parse(eP[2]),
    };
  }

  // 1. ANALYSE DU LIEN PRINCIPAL (pour les métadonnées de la modale)
  final m = parse(clickedHref);
  final String titleLarge = BibleCluesInfo().getVerses(m['b1']!, m['c1']!, m['v1']!, m['b2']!, m['c2']!, m['v2']!, type: 'standardBookName');
  final String titleMedium = BibleCluesInfo().getVerses(m['b1']!, m['c1']!, m['v1']!, m['b2']!, m['c2']!, m['v2']!, type: 'standardBookAbbreviation');
  final String titleSmall = BibleCluesInfo().getVerses(m['b1']!, m['c1']!, m['v1']!, m['b2']!, m['c2']!, m['v2']!, type: 'officialBookAbbreviation');

  // 2. PRÉ-CALCUL DES SEGMENTS (On le fait une seule fois pour toutes les bibles)
  final List<Map<String, dynamic>> preparedLinks = [];
  for (String link in allLinks) {
    final v = parse(link);
    final segments = await BibleCluesInfo().getBibleVerseId(v['b1']!, v['c1']!, v['v1']!, book2: v['b2'], chapter2: v['c2'], verse2: v['v2']);
    final display = BibleCluesInfo().getVerses(v['b1']!, v['c1']!, v['v1']!, v['b2']!, v['c2']!, v['v2']!, type: 'standardBookName');
    preparedLinks.add({'coords': v, 'segments': segments, 'display': display});
  }

  final context = GlobalKeyService.mainPageKey.currentContext!;
  List<Note> notes = [];

  try {
    final bibles = PublicationRepository().getOrderBibles();
    
    final versesDataResults = await Future.wait(bibles.map((bible) async {
      Database? bibleDb = bible.documentsManager?.database ?? await openReadOnlyDatabase(bible.databasePath!);
      final String typeKey = bible.keySymbol.contains('nwt') ? 'NWTR' : 'NWT';
      final String langCode = bible.mepsLanguage.primaryIetfCode ?? '';
      // Sections brutes : le HTML (verset principal / versets voisins) est construit côté JS (DocumentView.js)
      final List<Map<String, dynamic>> sections = [];

      String image = bible.imageSqr ?? '';
      if (bible.imageSqr == null || image.isEmpty) {
        String iconName =  bible.category.iconStyleClass;
        image = 'icon:$iconName';
      }

      // Bible en langue des signes : le placeholder remplace le texte seulement si le verset existe dans
      // VideoMarkerBibleVerseLocation (BibleVerseId → VideoMarkerId). Sinon : affichage classique du texte.
      // Pas de placeholder dans les aperçus d'info-bulle.
      // Verset signé : le texte reste disponible, la boîte propose de basculer entre la vidéo (SVG) et le texte.
      bool signedVerse = false;
      if (payload['preview'] != true && await SignLanguageRepository.isSignLanguageBible(bible, bibleDb)) {
        bool hasVideo = false;
        for (final linkData in preparedLinks) {
          final seg = linkData['segments'][typeKey] ?? {'start': -1, 'end': -1};
          if (await SignLanguageRepository.verseRangeHasVideo(bibleDb, seg['start'] ?? -1, seg['end'] ?? -1)) {
            hasVideo = true;
            break;
          }
        }

        signedVerse = hasVideo;
      }

      bool isVerseExisting = false;
      List<BlockRange> blockRanges = [];

      for (int i = 0; i < preparedLinks.length; i++) {
        final linkData = preparedLinks[i];
        final coords = linkData['coords'] as Map<String, int>;
        final segment = linkData['segments'][typeKey] ?? {'start': -1, 'end': -1};

        // Extraction des notes (uniquement sur la première bible de la liste pour éviter les doublons)
        if (bibles.indexOf(bible) == 0) {
          notes.addAll(context.read<NotesController>().getNotesByItem(
            firstBookNumber: coords['b1']!, lastBookNumber: coords['b1']!,
            firstChapterNumber: coords['c1']!, lastChapterNumber: coords['c2']!,
            firstBlockIdentifier: coords['v1']!, lastBlockIdentifier: coords['v2']!,
          ));
        }

        if (segment['start'] != -1 || segment['end'] != -1) {
          bool hasPara = await checkIfColumnsExists(bibleDb, 'BibleVerse', ['BeginParagraphOrdinal']);
          String col = hasPara ? ', BeginParagraphOrdinal' : '';

          final List<Map<String, dynamic>> dbResults = await bibleDb.rawQuery(
            "SELECT Label, Content $col FROM BibleVerse WHERE BibleVerseId BETWEEN ? AND ? ORDER BY BibleVerseId",
            [segment['start'], segment['end']]
          );

          if (dbResults.isNotEmpty) {
            isVerseExisting = true;
            final StringBuffer sectionBuffer = StringBuffer();

            for (final row in dbResults) {
              String label = row['Label'] ?? '';
              if (label.isNotEmpty) {
                label = label.replaceAllMapped(clRegex, (m) => '<span class="cl"><strong>${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</strong> </span>')
                             .replaceAllMapped(vlRegex, (m) => '<span class="vl">${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</span>');
              }
              sectionBuffer.write(label);
              if (row['Content'] != null) {
                var decodedHtml = decodeBlobContent(row['Content'] as Uint8List, bible.hash!);

                // Expression régulière pour repérer un span de verset -0
                final v0RegExp = RegExp(r'<span id="[^"]+-0" class="v">(.*?)<\/span>');

                // On remplace le span -0 par son contenu enveloppé dans <p class="sw">
                if (v0RegExp.hasMatch(decodedHtml)) {
                  decodedHtml = decodedHtml.replaceAllMapped(v0RegExp, (match) {
                    final innerContent = match.group(1);
                    return '<p class="sw">$innerContent</p>';
                  });
                }

                sectionBuffer.write(decodedHtml);

                if (i == 0 && payload['preview'] != true) {
                  SecondaryDisplayService.setVerse(titleLarge, decodedHtml);
                }
              }
            }

            sections.add({
              'index': i,
              'display': linkData['display'],
              'html': sectionBuffer.toString(),
            });
          }
        }
        
            // Récupération des blockRanges pour le surlignage
            blockRanges.addAll(await UserdataDatabase().getBlockRangesFromChapterNumber(
              coords['b1']!, coords['c1']!, coords['c2']!, bible.keySymbol, bible.mepsLanguage.languageId, 
              startVerse: coords['v1']!, endVerse: coords['v2']!
            ));
          }

          return {
            'type': 'verse',
            'isVerseExisting': isVerseExisting || signedVerse,
            'isSignLanguage': signedVerse,
            'signLanguagePresentation': bible.userVideoPresentation ?? 'video',
            // Le HTML final est assemblé dans DocumentView.js (applyVerseSections) à partir de 'sections'
            'content': '',
            'sections': sections,
            'multipleLinks': allLinks.length > 1,
            'className': isVerseExisting ? "bibleCitation pub-${bible.keySymbol} jwac ml-${bible.mepsLanguage.symbol} ms-${bible.mepsLanguage.script.internalName} dir-${bible.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar" : "document jwac dialog-reading dialog-sidebar",
            'imageUrl': image,
            'bibleTitle': bible.shortTitle,
            'languageText': bible.mepsLanguage.vernacularName,
            'audio': {},
            'keySymbol': bible.keySymbol,
            'mepsLanguageId': bible.mepsLanguage.languageId,
            // Coordonnées explicites (livre / chapitre / versets) : le clic sur le SVG ou l'en-tête d'un verset signé
            // doit ouvrir le bon livre (sans elles, la page retombait sur Genèse)
            'bookNumber': m['b1'],
            'chapterNumber': m['c1'],
            'firstVerseNumber': m['v1'],
            'lastVerseNumber': m['v2'],
            'firstBookNumber': m['b1'],
            'lastBookNumber': m['b2'],
            'firstChapterNumber': m['c1'],
            'lastChapterNumber': m['c2'],
            'display': bibles.length > 1 ? WebViewSettingsService().versesInParallel ? bibles.indexOf(bible) == 0 ? 'left' : bibles.indexOf(bible) == 1 ? 'right' : 'full' : 'full' : 'full',
            'blockRanges': blockRanges.map((br) => br.toMap()).toList()
          };
        }
      )
    );

    return {
      'verses': versesDataResults,
      'title': titleLarge,
      'allTitles': { 'large': titleLarge, 'medium': titleMedium, 'small': titleSmall },
      'firstBookNumber': m['b1'], 'lastBookNumber': m['b2'],
      'firstChapterNumber': m['c1'], 'lastChapterNumber': m['c2'],
      'firstVerseNumber': m['v1'], 'lastVerseNumber': m['v2'],
      'notes': notes.map((n) => n.toMap()).toList(),
    };
  } 
  catch (e) {
    AppLogger.logger.e('Erreur lors de la récupération des versets', error: e);
    return {'verses': [], 'title': titleLarge};
  }
}

Future<List<Map<String, dynamic>>> fetchVerseCommentaries(
    BuildContext context, Publication publication, int verseId, bool showLabel) async {
  debugPrint('fetchVerseCommentaries: START verseId=$verseId');
  final db = publication.documentsManager!.database;

  try {
    bool hasCommentaryTable = await checkIfTableExists(db, 'VerseCommentary');
    bool hasCommentaryMepsDocumentIdColumn = hasCommentaryTable 
        ? await checkIfColumnsExists(db, 'VerseCommentary', ['CommentaryMepsDocumentId']) 
        : false;

    if (hasCommentaryTable && hasCommentaryMepsDocumentIdColumn) {
      final List<Map<String, dynamic>> response = await db.rawQuery('''
        SELECT
          Label, 
          Content, 
          CommentaryMepsDocumentId,
          BeginParagraphOrdinal,
          EndParagraphOrdinal
        FROM VerseCommentary
        INNER JOIN VerseCommentaryMap ON VerseCommentary.VerseCommentaryId = VerseCommentaryMap.VerseCommentaryId
        WHERE VerseCommentaryMap.BibleVerseId = ?
      ''', [verseId]);

      if (response.isNotEmpty) {
        // On utilise Future.wait pour résoudre tous les maps asynchrones
        return await Future.wait(response.map((commentary) async {
          String htmlContent = '';
          if (showLabel) {
            htmlContent += commentary['Label'] ?? '';
          }

          final decodedHtml = decodeBlobContent(
            commentary['Content'] as Uint8List,
            publication.hash!,
          );
          htmlContent += decodedHtml;

          final mepsDocumentId = commentary['CommentaryMepsDocumentId'] as int;
          final mepsLanguageId = publication.mepsLanguage.languageId;
          final firstParagraphId = commentary['BeginParagraphOrdinal'] as int;
          final lastParagraphId = commentary['EndParagraphOrdinal'] as int;

          List<BlockRange> blockRanges = [];
          if (commentary['CommentaryMepsDocumentId'] != null) {
            // Correction ici : utilisation de mepsDocumentId au lieu de extractMepsDocumentId
            blockRanges = await UserdataDatabase().getBlockRangesFromDocumentId(
              mepsDocumentId, 
              mepsLanguageId, 
              startParagraph: firstParagraphId, 
              endParagraph: lastParagraphId
            );
          }

          return {
            'type': 'commentary',
            'content': htmlContent,
            'className': "scriptureIndexLink dialog-reading dialog-sidebar",
            'subtitle': publication.mepsLanguage.vernacularName,
            'imageUrl': publication.imageSqr,
            'mepsDocumentId': mepsDocumentId,
            'mepsLanguageId': mepsLanguageId,
            'startParagraphId': firstParagraphId,
            'endParagraphId': lastParagraphId,
            'keySymbol': publication.keySymbol,
            'issueTagNumber': publication.issueTagNumber,
            'publicationTitle': publication.getTitle(),
            'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
            'notes': context.read<NotesController>().getNotesByItem(
              mepsDocumentId: mepsDocumentId, 
              mepsLanguageId: mepsLanguageId, 
              firstBlockIdentifier: firstParagraphId, 
              lastBlockIdentifier: lastParagraphId
            ).map((n) => n.toMap()).toList()
          };
        }).toList());
      }
    }
  } catch (e) {
    debugPrint('fetchVerseCommentaries: ERROR $e');
  }

  debugPrint('fetchVerseCommentaries: DONE');
  return [];
}

Future<List<Map<String, dynamic>>> fetchVerseMedias(
    BuildContext context,
    Publication publication,
    int verseId,
    ) async {
  debugPrint('fetchVerseMedias: START verseId=$verseId');
  try {
    final response = await publication.documentsManager!.database.rawQuery('''
      SELECT 
          M.MultimediaId,
          M.FilePath,
          M.Label,
          M.Caption,
          M.LinkMultimediaId,
		      M1.FilePath AS LinkFilePath,
          M1.CategoryType,
          M1.KeySymbol,
          M1.Track,
          M1.MepsDocumentId,
          M1.MepsLanguageIndex,
          M1.IssueTagNumber
      FROM 
          Multimedia M
      JOIN 
          VerseMultimediaMap VMM ON M.MultimediaId = VMM.MultimediaId
      LEFT JOIN 
          Multimedia M1 ON M.LinkMultimediaId = M1.MultimediaId
      WHERE 
          VMM.BibleVerseId = ? AND M.CategoryType = 10;
    ''', [verseId]);

    if (response.isNotEmpty) {
      return response.map((multimedia) {
        final bool isVideo =
            multimedia['CategoryType'] != null && multimedia['CategoryType'] == -1;

        String href;
        String linkHref;

        if (isVideo) {
          final params = <String, String>{
            if (multimedia['MepsDocumentId'] != null)
              'docid': multimedia['MepsDocumentId'].toString(),
            if (multimedia['KeySymbol'] != null && multimedia['KeySymbol'].toString().isNotEmpty)
              'pub': multimedia['KeySymbol'].toString(),
            if (multimedia['IssueTagNumber'] != null && multimedia['IssueTagNumber'] != 0)
              'issue': multimedia['IssueTagNumber'].toString(),
            if (multimedia['Track'] != null)
              'track': multimedia['Track'].toString(),
            if (multimedia['MepsLanguageIndex'] != null)
              'langId': multimedia['MepsLanguageIndex'].toString(),
          };

          // Encode proprement chaque clé/valeur et joindre avec ;
          final query = params.entries
              .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
              .join('&');

          href = 'webpubdl://?$query';
          linkHref = 'webpubdl://?${multimedia['LinkFilePath']}';
        }
        else {
          href = 'jwpub-media://${multimedia['FilePath']}';
          linkHref = 'jwpub-media://${multimedia['LinkFilePath']}';
        }

        // Utilisation de la nouvelle fonction commune pour normaliser le chemin selon macOS ou les autres OS
        String imagePath = publication.getFullPath(multimedia['FilePath'] as String?);
        imagePath = normalizeMediaUri(imagePath);

        return {
          'type': 'medias',
          'imagePath': imagePath,
          'label': multimedia['Label'],
          'caption': multimedia['Caption'],
          'isVideo': isVideo,
          'href': href,
          'linkHref': linkHref,
          'keySymbol': multimedia['KeySymbol'],
          'track': multimedia['Track'],
          'mepsDocumentId': multimedia['MepsDocumentId'],
          'mepsLanguageIndex': multimedia['MepsLanguageIndex'],
          'issueTagNumber': multimedia['IssueTagNumber'],
        };
      }).toList();
    }
  } catch (e, stack) {
    debugPrint('fetchVerseMedias: ERROR $e\n$stack');
  }

  // Retourne une liste vide si aucun média trouvé ou en cas d'erreur
  debugPrint('fetchVerseMedias: DONE');
  return [];
}

Future<List<Map<String, dynamic>>> fetchOtherVersesVersions(
    BuildContext context,
    Publication publication,
    int book,
    int chapter,
    int verse,
    Map<String, Map<String, int>> bibleSegments
) async {
  debugPrint('fetchOtherVersesVersions: START book=$book chapter=$chapter verse=$verse');
  try {
    List<Map<String, dynamic>> versesTranslations = [];
    
    for (var bible in PublicationRepository().getOrderBibles()) {
      bool isVerseExisting = true;
      Database? bibleDb;
      if (bible.documentsManager == null) {
        bibleDb = await openReadOnlyDatabase(bible.databasePath!, singleInstance: false);
      } else {
        bibleDb = bible.documentsManager!.database;
      }

      String image = bible.imageSqr ?? '';
      if (bible.imageSqr == null || image.isEmpty) {
        String iconName =  bible.category.iconStyleClass;
        image = 'icon:$iconName';
      }

      final String typeKey = bible.keySymbol.contains('nwt') ? 'NWTR' : 'NWT';
      
      // Récupération de la plage d'IDs (start et end)
      final segment = bibleSegments[typeKey] ?? {'start': 0, 'end': 0};
      final int startId = segment['start'] ?? 0;
      final int endId = segment['end'] ?? startId; // Si pas de 'end', on prend 'start'

      // Verset signé (présent dans VideoMarkerBibleVerseLocation) : on garde le texte et on propose la bascule SVG / texte
      final bool signedVerse = await SignLanguageRepository.isSignLanguageBible(bible, bibleDb) &&
          await SignLanguageRepository.verseRangeHasVideo(bibleDb, startId, endId);

      // Requête pour récupérer TOUS les enregistrements de la plage (ex: superscription + verset)
      List<Map<String, dynamic>> results = await bibleDb.rawQuery("""
        SELECT *
        FROM BibleVerse
        WHERE BibleVerseId BETWEEN ? AND ?
        ORDER BY BibleVerseId ASC
      """, [startId, endId]);

      if (bible.documentsManager == null) {
        await bibleDb.close(); // Ajout du await par sécurité pour la fermeture
      }

      final StringBuffer htmlBuffer = StringBuffer();
      List<BlockRange> blockRanges = [];

      // Si aucun résultat, on passe à la bible suivante
      if (results.isEmpty) {
        isVerseExisting = false;
      }
      else {
        final String langCode = bible.mepsLanguage.primaryIetfCode ?? '';

        // 1. Construction du HTML global en bouclant sur TOUS les résultats (superscription + verset)
        for (final row in results) {
          String label = row['Label'] ?? '';
          if (label.isNotEmpty) {
            label = label.replaceAllMapped(clRegex, (m) =>
                '<span class="cl"><strong>${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</strong> </span>'
            ).replaceAllMapped(vlRegex, (m) =>
                '<span class="vl">${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</span>'
            );
          }
          htmlBuffer.write(label);

          if (row['Content'] != null) {
            String decoded = decodeBlobContent(row['Content'] as Uint8List, bible.hash!);
            
            // Vérification de la présence de la colonne BeginParagraphOrdinal de manière sécurisée
            final hasParaColumn = row.containsKey('BeginParagraphOrdinal');
            
            if (label.isEmpty && hasParaColumn && row['BeginParagraphOrdinal'] != null) {
              final pid = row['BeginParagraphOrdinal'];
              htmlBuffer.write('<p id="p$pid" data-pid="$pid" class="sw">$decoded</p>');
            } else {
              htmlBuffer.write(decoded);
            }
          }
        }

        blockRanges = await UserdataDatabase().getBlockRangesFromChapterNumber(
            book, chapter, chapter, bible.keySymbol, bible.mepsLanguage.languageId,
            startVerse: verse, endVerse: verse
        );
      }

      versesTranslations.add({
        'type': 'verse',
        'isVerseExisting': isVerseExisting || signedVerse,
        'isSignLanguage': signedVerse,
        'signLanguagePresentation': bible.userVideoPresentation ?? 'video',
        'content': htmlBuffer.toString(), // Contient la superscription + le verset
        'className': "bibleCitation pub-${bible.keySymbol} jwac showRuby ml-${bible.mepsLanguage.symbol} ms-${bible.mepsLanguage.script.internalName} dir-${bible.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar",
        'subtitle': bible.mepsLanguage.vernacularName,
        'imageUrl': image,
        'publicationTitle': bible.shortTitle,
        'keySymbol': bible.keySymbol,
        'bookNumber': book,
        'chapterNumber': chapter,
        'firstVerseNumber': verse,
        'lastVerseNumber': verse,
        'audio': {},
        'mepsLanguageId': bible.mepsLanguage.languageId,
        'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
        'notes': context.read<NotesController>().getNotesByItem(
            firstBookNumber: book, lastBookNumber: book,
            firstChapterNumber: chapter, lastChapterNumber: chapter,
            firstBlockIdentifier: verse, lastBlockIdentifier: verse
        ).map((n) => n.toMap()).toList(),
      });
    }
    debugPrint('fetchOtherVersesVersions: DONE count=${versesTranslations.length}');
    return versesTranslations;
  }
  catch (e) {
    debugPrint('fetchOtherVersesVersions: ERROR $e');
  }

  return [];
}

Future<List<Map<String, dynamic>>> fetchVerseResearchGuide(BuildContext context, Publication bible, int verseId, bool showLabel) async {
  debugPrint('fetchVerseResearchGuide: START verseId=$verseId');
  // Récupération des publications avec commentaire
  List<Publication> publications = (PublicationRepository().getAllDownloadedPublications()).where((pub) => pub.hasCommentary).toList();
  debugPrint('fetchVerseResearchGuide: found ${publications.length} publications with commentary');

  Database? db;
  List<Map<String, dynamic>> verseCommentariesByPub = [];

  for (var publication in publications) {
    if (!publication.isBible() && publication.mepsLanguage.symbol == bible.mepsLanguage.symbol) {
      debugPrint('fetchVerseResearchGuide: checking ${publication.keySymbol} (${publication.title})...');
      try {
        // Ouvrir la base de données si nécessaire
        if (publication.documentsManager == null) {
          debugPrint('fetchVerseResearchGuide: opening database for ${publication.keySymbol}...');
          db = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
          debugPrint('fetchVerseResearchGuide: database opened for ${publication.keySymbol}');
        } else {
          db = publication.documentsManager!.database;
        }

        debugPrint('fetchVerseResearchGuide: querying ${publication.keySymbol}...');
        List<Map<String, dynamic>> response = await db.rawQuery('''
          SELECT
            CommentaryType,
            Label, 
            Content
          FROM VerseCommentary
          INNER JOIN VerseCommentaryMap ON VerseCommentary.VerseCommentaryId = VerseCommentaryMap.VerseCommentaryId
          WHERE VerseCommentaryMap.BibleVerseId = ?
        ''', [verseId]);
        debugPrint('fetchVerseResearchGuide: query done for ${publication.keySymbol}, found ${response.length} results');

        if (response.isEmpty) {
          debugPrint('fetchVerseResearchGuide: no results for ${publication.keySymbol}, skipping');
          if (publication.documentsManager == null) {
            await db.close();
          }
          continue;
        }

        Map<String, dynamic> commentary = response.first;
        debugPrint('fetchVerseResearchGuide: processing commentary type ${commentary['CommentaryType']} for ${publication.keySymbol}...');
        // ... Décodage du contenu HTML ...
        //String htmlContent = '';
        //if (showLabel) htmlContent += (commentary['Label'] as String?) ?? '';
        final decodedHtml = decodeBlobContent(
          commentary['Content'] as Uint8List,
          publication.hash!,
        );
        //htmlContent += decodedHtml;

        // Parcourir tous les éléments uniques pour l'extraction et la construction
        List<Map<String, dynamic>> extractItems = [];

        // Guide de La bonne nouvelle selon Jésus
        if(commentary['CommentaryType'] == 4) {
          List<Map<String, dynamic>> imageResponse = await db.rawQuery('''
            SELECT m.FilePath 
            FROM Multimedia m
            INNER JOIN DocumentMultimedia dm ON m.MultimediaId = dm.MultimediaId
            INNER JOIN Document d ON dm.DocumentId = d.DocumentId
            INNER JOIN VerseCommentary vc ON d.MepsDocumentId = vc.CommentaryMepsDocumentId AND dm.BeginParagraphOrdinal = vc.BeginParagraphOrdinal AND dm.EndParagraphOrdinal = vc.EndParagraphOrdinal
            INNER JOIN VerseCommentaryMap vcm ON vc.VerseCommentaryId = vcm.VerseCommentaryId
            WHERE vcm.BibleVerseId = ?;
          ''', [verseId]);

          // 1. Parser le HTML
          var document = parse(decodedHtml);
          
          // 2. Cibler l'élément (ici le paragraphe p)
          var pElement = document.querySelector('p');

          if (pElement != null) {
            // Extraction du lien href
            var linkElement = pElement.querySelector('a');
            String? href = linkElement?.attributes['href'];

            // Extraction du contenu pour le label (incluant les balises strong/em)
            // On récupère l'innerHtml pour garder le formatage souhaité
            String label = pElement.innerHtml;

            final imagePathRaw = publication.path != null ? p.join(publication.path!, imageResponse.first['FilePath']) : '';
            final imagePath = normalizeMediaUri(imagePathRaw);

            extractItems.add({
              'label': label,
              'imagePath': imagePath,
              'href': href,
            });
          }
        }
        // Guide de Recherche 2019
        else if(commentary['CommentaryType'] == 1) {
          debugPrint('fetchVerseResearchGuide: type 1 - parsing HTML...');
          final Document document = parse(decodedHtml);

          // Extraction des liens avec data-xtid
          final List<Element> elements = document.querySelectorAll('a');
          final List<Map<String, String>> xtidHrefList = elements
              .map((element) => {
            'xtid': element.attributes['data-xtid'] ?? '',
            'href': element.attributes['href'] ?? '',
          })
              .where((m) => m['xtid']!.isNotEmpty)
              .toList();
          debugPrint('fetchVerseResearchGuide: type 1 - found ${xtidHrefList.length} xtid links');

          // Suppression des doublons sur la clé 'xtid'
          final List<Map<String, String>> uniqueXtidHrefList = [];
          final Set<String> seenXtid = {};
          for (var item in xtidHrefList) {
            final xtid = item['xtid']!;
            if (!seenXtid.contains(xtid)) {
              seenXtid.add(xtid);
              uniqueXtidHrefList.add(item);
            }
          }

          if (uniqueXtidHrefList.isEmpty) {
            debugPrint('fetchVerseResearchGuide: type 1 - no unique xtids, skipping');
            continue;
          }
          debugPrint('fetchVerseResearchGuide: type 1 - ${uniqueXtidHrefList.length} unique xtids');

          // 1. Requête unique pour tous les extraits (xtid)
          final List<String> uniqueXtids = uniqueXtidHrefList.map((ref) => ref['xtid']!).toList();
          final String placeholders = List.filled(uniqueXtids.length, '?').join(', ');

          debugPrint('fetchVerseResearchGuide: type 1 - querying extracts...');
          List<Map<String, dynamic>> allResponseExtracts = await db.rawQuery('''
            SELECT
              Extract.*, 
              RefPublication.*
            FROM Extract
            INNER JOIN RefPublication ON Extract.RefPublicationId = RefPublication.RefPublicationId
            WHERE ExtractId IN ($placeholders)
          ''', uniqueXtids);
          debugPrint('fetchVerseResearchGuide: type 1 - found ${allResponseExtracts.length} extracts');

          if (allResponseExtracts.isEmpty) {
            debugPrint('fetchVerseResearchGuide: type 1 - no extracts, skipping');
            continue;
          }

          // Mapper les extraits par ExtractId pour un accès facile
          final Map<String, List<Map<String, dynamic>>> extractsByXtid = {};
          for (var extract in allResponseExtracts) {
            final xtid = extract['ExtractId'].toString();
            if (!extractsByXtid.containsKey(xtid)) {
              extractsByXtid[xtid] = [];
            }
            extractsByXtid[xtid]!.add(extract);
          }

          // --- DÉBUT DE L'OPTIMISATION AVEC searchPubs ---

          // 2. Collecter tous les arguments nécessaires pour chercher les Publications de référence (refPubs)
          final Set<String> pubKeySymbols = {};
          final List<int> pubIssueTagNumbers = [];
          final List<dynamic> pubLanguages = [];

          // On utilise l'ensemble des extraits trouvés (pas seulement ceux liés à un xtid unique)
          for (var extract in allResponseExtracts) {
            final String keySymbol = extract['UndatedSymbol']?.toString() ?? '';
            final int issueTagNumber = int.tryParse(extract['IssueTagNumber']?.toString() ?? '') ?? 0;
            final dynamic language = extract['MepsLanguageIndex'];

            // Pour ne pas surcharger la requête, on ajoute uniquement les couples uniques
            final String uniqueKey = '$keySymbol-$issueTagNumber-$language';

            if (!pubKeySymbols.contains(uniqueKey)) {
              pubKeySymbols.add(uniqueKey);
              pubIssueTagNumbers.add(issueTagNumber);
              pubLanguages.add(language);
            }
          }

          // 3. Appeler searchPubs une seule fois pour toutes les publications de référence
          debugPrint('fetchVerseResearchGuide: type 1 - searching ${pubKeySymbols.length} ref publications...');
          final List<Publication> refPubs = await CatalogDatabase().searchPubs(
              pubKeySymbols.map((e) => e.split('-')[0]).toList(), // Extraire KeySymbol
              pubIssueTagNumbers,
              pubLanguages.firstWhere((e) => true, orElse: () => null) // Supposition: la langue est la même pour l'ensemble des refPubs
          );
          debugPrint('fetchVerseResearchGuide: type 1 - found ${refPubs.length} ref publications');

          // 4. Mapper les publications de référence (refPubs) par leur identifiant unique
          final Map<String, Publication> refPubsMap = {};
          for (var refPub in refPubs) {
            final key = '${refPub.keySymbol}-${refPub.issueTagNumber}-${refPub.mepsLanguage.languageId}';
            refPubsMap[key] = refPub;
          }

          // --- FIN DE L'OPTIMISATION ---
          debugPrint('fetchVerseResearchGuide: type 1 - processing ${uniqueXtidHrefList.length} xtids...');

          for (var ref in uniqueXtidHrefList) {
            String? xtid = ref['xtid'];
            String? href = ref['href'];

            if(xtid != null && href != null && extractsByXtid.containsKey(xtid)) {

              List<Map<String, dynamic>> responseExtracts = extractsByXtid[xtid]!;

              for (var extract in responseExtracts) {
                int issueTagNumber = int.tryParse(extract['IssueTagNumber']?.toString() ?? '0') ?? 0;
                String keySymbol = issueTagNumber != 0 ? extract['UndatedSymbol'] : extract['UniqueEnglishSymbol'];
                int mepsLanguageIndex = extract['MepsLanguageIndex'];

                final String refKey = '$keySymbol-$issueTagNumber-$mepsLanguageIndex';
                Publication? refPub = refPubsMap[refKey]; // Accès rapide à la publication

                // Extraction du titre
                var doc = parse(extract['Caption']?.toString() ?? '');
                String caption = doc.querySelector('.etitle')?.text ?? '';

                // Gestion de l'image - on retourne l'URL directement, le WebView la chargera progressivement
                // (avant : téléchargement séquentiel qui bloquait le dialogue pendant 10+ secondes)
                String image = refPub?.imageSqr ?? refPub?.networkImageSqr ?? '';
                if (image.isEmpty) {
                  // Pas d'image : utiliser l'icône de la catégorie
                  String iconName = PublicationCategory.all.firstWhere((element) => element.type == extract['PublicationType'], orElse: () => PublicationCategory.all.first).iconStyleClass;
                  image = 'icon:$iconName';
                }
                // Note: si image est une URL https, elle sera chargée par le WebView
                
                /// Décoder le contenu
                String decodedHtml = decodeBlobContent(extract['Content'] as Uint8List, publication.hash!);
                decodedHtml = processImagesHtmlWithPublication(refPub, decodedHtml);

                int? extractMepsDocumentId = extract['RefMepsDocumentId'];
                int? firstParagraphId = extract['RefBeginParagraphOrdinal'];
                int? lastParagraphId = extract['RefEndParagraphOrdinal'];

                // Si une des valeurs est nulle, on essaie de les extraire depuis la référence
                if (extractMepsDocumentId == null || firstParagraphId == null || lastParagraphId == null) {
                  final regex = RegExp(r'[A-Z]+:(\d+)(?:/(\d+)-(\d+))?');
                  final match = regex.firstMatch(href);

                  if (match != null) {
                    extractMepsDocumentId ??= int.tryParse(match.group(1)!);
                    firstParagraphId ??= int.tryParse(match.group(2) ?? '');
                    lastParagraphId ??= int.tryParse(match.group(3) ?? '');
                  }
                }

                List<BlockRange> blockRanges = [];
                List<Note> notes = [];

                if (extractMepsDocumentId != null) {
                  blockRanges = await UserdataDatabase().getBlockRangesFromDocumentId(extractMepsDocumentId, extract['MepsLanguageIndex'], startParagraph: firstParagraphId, endParagraph: lastParagraphId);
                  context.read<BlockRangesController>().loadBlockRanges(blockRanges);
                  notes = context.read<NotesController>().getNotesByItem(mepsDocumentId: extractMepsDocumentId, mepsLanguageId: extract['MepsLanguageIndex'], firstBlockIdentifier: firstParagraphId, lastBlockIdentifier: lastParagraphId);
                }

                // Construction de l’article
                extractItems.add({
                  'content': decodedHtml,
                  'className': "publicationCitation pub-$keySymbol docId-$extractMepsDocumentId docClass-${extract['RefMepsDocumentClass']} jwac showRuby ml-${refPub?.mepsLanguage.symbol ?? publication.mepsLanguage.symbol} ms-${refPub?.mepsLanguage.script.internalName ?? publication.mepsLanguage.script.internalName} dir-${(refPub?.mepsLanguage.isRtl ?? publication.mepsLanguage.isRtl) ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar",
                  'titleText': caption,
                  'imageUrl': image,
                  'keySymbol': keySymbol,
                  'issueTagNumber': issueTagNumber,
                  'mepsDocumentId': extractMepsDocumentId ?? -1,
                  'mepsLanguageId': extract['MepsLanguageIndex'] as int,
                  'startParagraphId': firstParagraphId,
                  'endParagraphId': lastParagraphId,
                  'subtitleText': refPub?.getShortTitle() ?? extract['ShortTitle']?.toString() ?? '',
                  'publicationPath': refPub?.path ?? '',
                  'blockRanges': blockRanges.map((b) => b.toMap()).toList(),
                  'notes': notes.map((n) => n.toMap()).toList(),
                });
              }
            }
          }
        }

        if (extractItems.isNotEmpty) {
          verseCommentariesByPub.add({
            'type': 'guide',
            'commentaryType': commentary['CommentaryType'],
            'items': extractItems
          });
        }

        if (publication.documentsManager == null) {
          await db.close();
        }
        debugPrint('fetchVerseResearchGuide: finished ${publication.keySymbol}');
      }
      catch (e) {
        debugPrint('fetchVerseResearchGuide: ERROR in ${publication.keySymbol}: $e');
        if (publication.documentsManager == null) {
          await db?.close();
        }
      }
    }
  }

  debugPrint('fetchVerseResearchGuide: DONE count=${verseCommentariesByPub.length}');
  return verseCommentariesByPub;
}

Future<List<Map<String, dynamic>>> fetchVerseFootnotes(
    BuildContext context,
    Publication publication,
    int book,
    int chapter,
    int verse,
    int verseId
) async {
  debugPrint('fetchVerseFootnotes: START verseId=$verseId');
  try {
    final db = publication.documentsManager!.database;

    // ==========================================
    // REQUÊTE 1 : Récupérer les notes de bas de page du verset
    // ==========================================
    List<Map<String, dynamic>> response1 = await db.rawQuery('''
      SELECT FootnoteIndex, Content
      FROM Footnote
      WHERE BibleVerseId = ?
    ''', [verseId]);

    List<Map<String, dynamic>> footnotesAndVerseReferences = [];

    if (response1.isNotEmpty) {
      for (var footnote in response1) {
        final decodedHtml = decodeBlobContent(
            footnote['Content'] as Uint8List,
            publication.hash!
        );
        Document doc = parse(decodedHtml);
        final String? textContent = doc.body?.text ?? doc.text;

        footnotesAndVerseReferences.add({
          'type': 'footnote',
          'footnoteIndex': footnote['FootnoteIndex'] as int,
          'content': textContent!.trim(),
        });
      }
    }

    // ==========================================
    // REQUÊTE 2 : Trouver les bornes des citations pour CE chapitre
    // ==========================================
    List<Map<String, dynamic>> chapterBounds = await db.rawQuery('''
      SELECT FirstBibleCitationId, LastBibleCitationId
      FROM BibleChapter
      WHERE BookNumber = ? AND ChapterNumber = ?
    ''', [book, chapter]);

    if (chapterBounds.isEmpty) return footnotesAndVerseReferences;

    final int firstCitationId = chapterBounds.first['FirstBibleCitationId'] as int;
    final int lastCitationId = chapterBounds.first['LastBibleCitationId'] as int;

    // ==========================================
    // REQUÊTE 3 : Récupérer toutes les citations du chapitre pour calculer l'index marginal
    // ==========================================
    List<Map<String, dynamic>> allCitationsInChapter = await db.rawQuery('''
      SELECT 
        BibleCitationId, 
        BlockNumber, 
        ElementNumber,
        BibleVerseId
      FROM BibleCitation
      WHERE BibleCitationId BETWEEN ? AND ?
      ORDER BY BibleCitationId ASC
    ''', [firstCitationId, lastCitationId]);

    // Listes et Maps pour stocker TOUTES les citations correspondantes au verset
    List<int> targetBlockNumbers = [];
    Map<int, int> blockToMarginalIndex = {}; 

    int currentBlockNumber = -1;
    int marginalIndexCounter = 0;

    for (var citation in allCitationsInChapter) {
      final blockNo = citation['BlockNumber'] as int;
      final elementNo = citation['ElementNumber'] as int;
      final vId = citation['BibleVerseId'] as int;

      // Détection d'un nouveau bloc / marginal
      if (currentBlockNumber == -1) {
        currentBlockNumber = blockNo;
        marginalIndexCounter = 1; 
      } else if (blockNo != currentBlockNumber || elementNo == 1) {
        currentBlockNumber = blockNo;
        marginalIndexCounter++; 
      }

      // Si cette citation correspond au verset recherché
      if (vId == verseId) {
        if (!targetBlockNumbers.contains(blockNo)) {
          targetBlockNumbers.add(blockNo);
        }
        blockToMarginalIndex[blockNo] = marginalIndexCounter;
      }
    }

    // ==========================================
    // REQUÊTE 4 : Récupérer les lettres (Symbols) associées aux blocs trouvés
    // ==========================================
    Map<int, String> computedSymbolsByBlock = {};
    
    if (targetBlockNumbers.isNotEmpty) {
      // Au-delà de la dernière lettre (z), on repart à « a », « b »...
      final int symbolCount = await _marginalSymbolCount(db);
      List<int> distinctMarginalIndices = targetBlockNumbers
          .map((bNo) => _wrapMarginalSymbolId(blockToMarginalIndex[bNo]!, symbolCount))
          .toSet()
          .toList();

      String placeholders = List.filled(distinctMarginalIndices.length, '?').join(',');

      List<Map<String, dynamic>> symbolsResult = await db.rawQuery('''
        SELECT BibleMarginalSymbolId, Symbol 
        FROM BibleMarginalSymbol 
        WHERE BibleMarginalSymbolId IN ($placeholders)
      ''', distinctMarginalIndices);

      Map<int, String> symbolIdToText = {
        for (var row in symbolsResult) 
          row['BibleMarginalSymbolId'] as int : row['Symbol'] ?? ''
      };

      for (var blockNo in targetBlockNumbers) {
        int mIndex = _wrapMarginalSymbolId(blockToMarginalIndex[blockNo]!, symbolCount);
        computedSymbolsByBlock[blockNo] = symbolIdToText[mIndex] ?? '';
      }
    }

    // ==========================================
    // REQUÊTE 5 : Charger les détails des versets pour TOUS les blocs trouvés
    // ==========================================
    if (targetBlockNumbers.isNotEmpty) {
      String blockPlaceholders = List.filled(targetBlockNumbers.length, '?').join(',');
      
      List<Map<String, dynamic>> response2 = await db.rawQuery('''
        SELECT 
          BibleChapter.BookNumber, 
          BibleChapter.ChapterNumber,
          (BibleVerse.BibleVerseId - BibleChapter.FirstVerseId + 1) AS VerseNumber,
          BibleCitation.BlockNumber,
          BibleVerse.Label,
          BibleVerse.Content,
          BibleVerse.BeginParagraphOrdinal
        FROM BibleCitation
        LEFT JOIN BibleVerse ON BibleCitation.FirstBibleVerseId = BibleVerse.BibleVerseId
        LEFT JOIN BibleChapter ON BibleVerse.BibleVerseId BETWEEN BibleChapter.FirstVerseId AND BibleChapter.LastVerseId
        WHERE BibleCitation.BibleVerseId = ? AND BibleCitation.BlockNumber IN ($blockPlaceholders)
        ORDER BY BibleCitation.BlockNumber ASC, VerseNumber ASC;
      ''', [verseId, ...targetBlockNumbers]);

      // Regroupement des lignes par BlockNumber
      Map<int, List<Map<String, dynamic>>> groupedCitations = {};
      for (var row in response2) {
        final blockNumber = row['BlockNumber'] as int;
        if (!groupedCitations.containsKey(blockNumber)) {
          groupedCitations[blockNumber] = [];
        }
        groupedCitations[blockNumber]!.add(row);
      }

      final String langCode = publication.mepsLanguage.primaryIetfCode ?? '';
      List<Map<String, dynamic>> tempVerseReferences = [];

      // On traite chaque bloc
      for (var entry in groupedCitations.entries) {
        final blockNumber = entry.key;
        final verses = entry.value;
        List<Map<String, dynamic>> versesList = [];

        for (var verse in verses) {
          final currentBookN = verse['BookNumber'] as int;
          final currentChapterN = verse['ChapterNumber'] as int;
          final currentVerseN = verse['VerseNumber'] as int;

          final StringBuffer htmlBuffer = StringBuffer();
          
          String label = verse['Label'] ?? '';
          if (label.isNotEmpty) {
            label = label.replaceAllMapped(clRegex, (m) =>
              '<span class="cl"><strong>${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</strong> </span>'
            ).replaceAllMapped(vlRegex, (m) =>
              '<span class="vl">${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</span>'
            );
          }
          
          htmlBuffer.write(label);
          
          if (verse['Content'] != null) {
            String decoded = decodeBlobContent(verse['Content'] as Uint8List, publication.hash!);
            if (label.isEmpty) {
              final pid = verse['BeginParagraphOrdinal'];
              htmlBuffer.write('<p id="p$pid" data-pid="$pid" class="sw">$decoded</p>');
            } else {
              htmlBuffer.write(decoded);
            }
          }

          final blockRanges = await UserdataDatabase().getBlockRangesFromChapterNumber(
              currentBookN, currentChapterN, currentChapterN, publication.keySymbol, publication.mepsLanguage.languageId,
              startVerse: currentVerseN, endVerse: currentVerseN
          );

          versesList.add({
            'keySymbol': publication.keySymbol,
            'mepsLanguageId': publication.mepsLanguage.languageId,
            'bookNumber': currentBookN,
            'chapterNumber': currentChapterN,
            'verseNumber': currentVerseN,
            'bookDisplay': BibleCluesInfo().getVerse(currentBookN, currentChapterN, currentVerseN, type: 'officialBookAbbreviation'),
            'bibleVerseDisplay': BibleCluesInfo().getVerse(currentBookN, currentChapterN, currentVerseN),
            'content': htmlBuffer.toString(), 
            'label': label,
            'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
            'notes': context.read<NotesController>().getNotesByItem(
                firstBookNumber: currentBookN, lastBookNumber: currentBookN,
                firstChapterNumber: currentChapterN, lastChapterNumber: currentChapterN,
                firstBlockIdentifier: currentVerseN, lastBlockIdentifier: currentVerseN
            ).map((n) => n.toMap()).toList(),
          });
        }

        // trier ici les livres de la bible par ordre chronologique
        versesList.sort((a, b) {
          final aBook = a['bookNumber'] as int;
          final bBook = b['bookNumber'] as int;

          // 1. Tri par numéro de livre (ex: 23 avant 24, Jr avant Éz...)
          final bookCompare = (aBook.compareTo(bBook));
          if (bookCompare != 0) return bookCompare;

          // 2. Tri par numéro de chapitre si c'est le même livre
          final chapterCompare = (a['chapterNumber'] as int).compareTo(b['chapterNumber'] as int);
          if (chapterCompare != 0) return chapterCompare;

          // 3. Tri par premier numéro de verset si le chapitre est identique
          return (a['verseNumber'] as int).compareTo(b['verseNumber'] as int);
        });

        final String currentMarginalSymbol = computedSymbolsByBlock[blockNumber] ?? '';

        footnotesAndVerseReferences.add({
          'type': 'verse-references',
          'className': "bibleCitation pub-${publication.keySymbol} jwac ml-${publication.mepsLanguage.symbol} ms-${publication.mepsLanguage.script.internalName} dir-${publication.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar",
          'subtitleText': publication.mepsLanguage.vernacularName,
          'imageUrl': publication.imageSqr,
          'keySymbol': publication.keySymbol,
          'mepsLanguageId': publication.mepsLanguage.languageId,
          'marginalSymbol': currentMarginalSymbol,
          'blockNumber': blockNumber,
          'verses': versesList,
        });
      }
    }

    debugPrint('fetchVerseFootnotes: DONE count=${footnotesAndVerseReferences.length}');
    return footnotesAndVerseReferences;
  }
  catch (e) {
    debugPrint('fetchVerseFootnotes: ERROR $e');
  }

  return [];
}

/// Nombre de lettres de renvoi disponibles (a-z = 26 dans BibleMarginalSymbol). Au-delà, on repart de « a ».
Future<int> _marginalSymbolCount(dynamic db) async {
  try {
    final rows = await db.rawQuery('SELECT MAX(BibleMarginalSymbolId) AS m FROM BibleMarginalSymbol');
    final m = rows.isNotEmpty ? rows.first['m'] : null;
    if (m is int && m > 0) return m;
  } catch (_) {}
  return 26;
}

/// 1..N -> 1..N, puis N+1 -> 1 (a), N+2 -> 2 (b), etc.
int _wrapMarginalSymbolId(int index, int count) => ((index - 1) % count) + 1;