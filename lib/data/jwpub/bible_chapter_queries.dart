import 'package:flutter/foundation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:material_ui/material_ui.dart' hide Element;
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/jwpub/bible_verse_queries.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/block_range.dart';
import 'package:everary/data/repositories/publication_repository.dart';

// ============================================================================
// DIALOG DE BASE : aperçu du chapitre, infos des versets, notes de bas de page
// Tout est récupéré par requêtes GROUPÉES sur le chapitre (et non verset par verset).
// ============================================================================

/// Bornes d'un chapitre dans la Bible : le numéro d'un verset se déduit de son BibleVerseId.
class _ChapterIds {
  final int firstId; // BibleVerseId du verset 1
  final int lastId;
  final int? firstCitationId;
  final int? lastCitationId;

  _ChapterIds(
    this.firstId,
    this.lastId,
    this.firstCitationId,
    this.lastCitationId,
  );

  int? numberOf(int id) =>
      (id >= firstId && id <= lastId) ? id - firstId + 1 : null;
}

String _nwtTypeKey(Publication bible) =>
    bible.keySymbol.contains('nwt') ? 'NWTR' : 'NWT';

Future<_ChapterIds?> _getChapterIds(
  Database db,
  Publication bible,
  int book,
  int chapter,
) async {
  final List<Map<String, dynamic>> rows = await db.rawQuery(
    '''
    SELECT FirstVerseId, LastVerseId, FirstBibleCitationId, LastBibleCitationId
    FROM BibleChapter
    WHERE BookNumber = ? AND ChapterNumber = ?
  ''',
    [book, chapter],
  );

  if (rows.isEmpty) return null;

  int firstId = rows.first['FirstVerseId'] as int;
  final int lastId = rows.first['LastVerseId'] as int;

  // Un seul appel : l'id du verset 1 (la suscription d'un psaume le précède)
  final segments = await BibleCluesInfo().getBibleVerseId(book, chapter, 1);
  final int id1 = segments[_nwtTypeKey(bible)]?['end'] ?? -1;
  if (id1 >= firstId && id1 <= lastId) {
    firstId = id1;
  }

  return _ChapterIds(
    firstId,
    lastId,
    rows.first['FirstBibleCitationId'] as int?,
    rows.first['LastBibleCitationId'] as int?,
  );
}

// Table des chapitres de la Bible (id de verset -> livre / chapitre / verset), mise en cache
final Map<String, List<List<int>>> _bibleChaptersCache = {};

Future<List<List<int>>> _getBibleChapters(
  Database db,
  Publication bible,
) async {
  final String key = '${bible.keySymbol}-${bible.mepsLanguage.languageId}';
  final cached = _bibleChaptersCache[key];
  if (cached != null) return cached;

  final rows = await db.rawQuery(
    'SELECT FirstVerseId, LastVerseId, BookNumber, ChapterNumber FROM BibleChapter ORDER BY FirstVerseId',
  );
  final List<List<int>> chapters = rows
      .map(
        (r) => [
          r['FirstVerseId'] as int,
          r['LastVerseId'] as int,
          r['BookNumber'] as int,
          r['ChapterNumber'] as int,
        ],
      )
      .toList();

  _bibleChaptersCache[key] = chapters;
  return chapters;
}

/// Infos du dialog de base pour un chapitre de Bible, en UN appel :
///  - 'outline'  : racines de l'aperçu (BibleOutlineEntry sans parent) qui couvrent le chapitre, avec leur arbre HTML
///  - 'verses'   : uniquement les versets qui ont des commentaires, des médias, des notes de bas de page ou des renvois
///  - 'className', 'chapter' : pour l'affichage
/// Le guide de recherche est volontairement absent (voir [fetchChapterGuideInfo] et [fetchVerseGuide]).
Future<Map<String, dynamic>> fetchChapterInfo(
  BuildContext context,
  Publication bible,
  int index,
) async {
  final Map<String, dynamic> result = {
    'className': '',
    'chapter': '',
    'outlineTitle': null,
    'outlineClassName': null,
    'outlineDocument': null,
    'outline': <Map<String, dynamic>>[],
    'verses': <Map<String, dynamic>>[],
    // Titre du chapitre (BibleBook.ChapterDisplayTitle) + ses commentaires de paragraphe (ParagraphCommentary)
    'chapterTitle': null,
    'titleCommentary': <Map<String, dynamic>>[],
    'titleFootnotes': <Map<String, dynamic>>[],
    // Renvois du chapitre classés (récits parallèles, citations, compléments) : voir _fetchChapterMarginalGroups
    'marginalGroups': <Map<String, dynamic>>[],
  };

  try {
    final manager = bible.documentsManager;
    if (manager == null || index < 0 || index >= manager.documents.length) {
      return result;
    }

    final doc = manager.documents[index];
    final int? book = doc.bookNumber;
    final int? chapter = doc.chapterNumberBible;
    if (book == null || chapter == null) return result;

    final Database db = manager.database;
    final String langCode = bible.mepsLanguage.primaryIetfCode ?? '';
    String fmt(int n) => formatNumber(n, localeCode: langCode);

    result['className'] =
        "bibleCitation pub-${bible.keySymbol} jwac showRuby ml-${bible.mepsLanguage.symbol} ms-${bible.mepsLanguage.script.internalName} dir-${bible.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar";
    result['chapter'] = fmt(chapter);

    final _ChapterIds? ids = await _getChapterIds(db, bible, book, chapter);

    final titleFuture = _fetchChapterTitleInfo(
      context,
      bible,
      db,
      book,
      chapter,
      doc.mepsDocumentId,
    );
    final marginalFuture = ids == null
        ? Future.value(<Map<String, dynamic>>[])
        : _fetchChapterMarginalGroups(db, bible, ids);
    final outlineFuture = _fetchChapterOutline(db, bible, book, chapter);
    if (ids == null) {
      final Map<String, dynamic> outlineData = await outlineFuture;
      result['outline'] = outlineData['roots'];
      result['outlineTitle'] = outlineData['title'];
      result['outlineClassName'] = outlineData['className'];
      result['outlineDocument'] = outlineData['document'];
      final titleData = await titleFuture;
      result['chapterTitle'] = titleData['title'];
      result['titleCommentary'] = titleData['commentary'];
      result['titleFootnotes'] = titleData['footnotes'];
      result['marginalGroups'] = await marginalFuture;
      return result;
    }

    // Requêtes lancées ensemble
    final commentariesFuture = _fetchChapterCommentaries(
      context,
      bible,
      db,
      ids,
    );
    final mediasFuture = _fetchChapterMedias(bible, db, ids);
    final notesFuture = _fetchChapterNotes(db, bible, ids);

    final Map<String, dynamic> outlineData = await outlineFuture;
    result['outline'] = outlineData['roots'];
    result['outlineTitle'] = outlineData['title'];
    result['outlineClassName'] = outlineData['className'];
    result['outlineDocument'] = outlineData['document'];
    final titleData = await titleFuture;
    result['chapterTitle'] = titleData['title'];
    result['titleCommentary'] = titleData['commentary'];
    result['titleFootnotes'] = titleData['footnotes'];
    result['marginalGroups'] = await marginalFuture;
    final commentaries = await commentariesFuture;
    final medias = await mediasFuture;
    final notes = await notesFuture;

    final Map<int, Map<String, dynamic>> byNumber = {};

    void add(Map<int, List<Map<String, dynamic>>> source, String key) {
      source.forEach((verseId, items) {
        final int? number = ids.numberOf(verseId);
        if (number == null || items.isEmpty) return;
        final verse = byNumber.putIfAbsent(
          number,
          () => <String, dynamic>{
            'number': number,
            'label': '${fmt(chapter)}:${fmt(number)}',
            'commentary': <Map<String, dynamic>>[],
            'medias': <Map<String, dynamic>>[],
            'footnotes': <Map<String, dynamic>>[],
          },
        );
        verse[key] = items;
      });
    }

    add(commentaries, 'commentary');
    add(medias, 'medias');
    add(notes, 'footnotes');

    final List<int> numbers = byNumber.keys.toList()..sort();
    result['verses'] = numbers.map((n) => byNumber[n]!).toList();
  } catch (e) {
    AppLogger.logger.e(
      'Erreur lors de la récupération des infos du chapitre',
      error: e,
    );
  }

  return result;
}

/// Une entrée de BibleOutlineEntry (le texte vient du <p> de son Content).
class _OutlineEntry {
  final int id;
  final int? parentId;
  final int level;
  final int? entryClass;
  final int beginChapter;
  final int beginVerse;
  final int endChapter;
  final int endVerse;
  String paragraphHtml = ''; // <p ...>...</p> de l'entrée
  String paragraphInner = ''; // contenu du <p>

  _OutlineEntry(
    this.id,
    this.parentId,
    this.level,
    this.entryClass,
    this.beginChapter,
    this.beginVerse,
    this.endChapter,
    this.endVerse,
  );
}

/// Aperçu / vue d'ensemble du chapitre.
///
/// Le Content de chaque entrée contient son propre <p> enveloppé dans des <ul>/<li> vides : on récupère le <p>
/// et on RECONSTRUIT l'arbre, enfants dans leur parent :
///   <ul class="outline"><li class="L1 chapterNo"><ul>
///     <li class="L2"><p>…</p><ul><li class="L3"><p>…</p></li></ul></li>
///   </ul></li></ul>
///
/// Entrées sans parent (racines) qui recouvrent le chapitre :
///  - Class 115 : le HTML est affiché tel quel (le niveau 1 lui-même n'est pas dans le HTML)
///  - Class 114 : seul le niveau 1 est affiché, en lien ; ses enfants s'ouvrent dans une fenêtre
/// Plusieurs racines sont possibles pour un même chapitre.
///
/// 'title' : titre du document d'aperçu (« Vue d'ensemble de Matthieu », « Genèse - Aperçu »...), via BibleBook.
Future<Map<String, dynamic>> _fetchChapterOutline(
  Database db,
  Publication bible,
  int book,
  int chapter,
) async {
  final Map<String, dynamic> result = {
    'title': null,
    'className': null,
    'roots': <Map<String, dynamic>>[],
    // Document d'aperçu (emplacement des surlignages) : mepsDocumentId, langue, publication, surlignages enregistrés
    'document': null,
  };

  try {
    if (!await checkIfTableExists(db, 'BibleOutlineEntry')) return result;

    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT
        BibleOutlineEntryId,
        ParentBibleOutlineEntryId,
        Level,
        Class,
        BeginChapterNumber,
        BeginVerseNumber,
        EndChapterNumber,
        EndVerseNumber,
        Content
      FROM BibleOutlineEntry
      WHERE Book = ?
      ORDER BY BibleOutlineEntryId
    ''',
      [book],
    );

    final Map<int, _OutlineEntry> entries = {};
    final Map<int, dynamic> contents = {};
    final Map<int, List<int>> childIds = {};
    final List<int> rootIds = [];

    for (final row in rows) {
      final int id = row['BibleOutlineEntryId'] as int;
      final int? parentId = row['ParentBibleOutlineEntryId'] as int?;
      final int beginChapter = row['BeginChapterNumber'] as int? ?? chapter;

      entries[id] = _OutlineEntry(
        id,
        parentId,
        row['Level'] as int? ?? 1,
        row['Class'] as int?,
        beginChapter,
        row['BeginVerseNumber'] as int? ?? 0,
        row['EndChapterNumber'] as int? ?? beginChapter,
        row['EndVerseNumber'] as int? ?? 0,
      );
      contents[id] = row['Content'];

      if (parentId == null) {
        rootIds.add(id);
      } else {
        (childIds[parentId] ??= []).add(id);
      }
    }

    // Racines qui recouvrent le chapitre
    final List<_OutlineEntry> roots = rootIds
        .map((id) => entries[id]!)
        .where((e) => e.beginChapter <= chapter && e.endChapter >= chapter)
        .toList();

    if (roots.isEmpty) return result;

    // Le <p> d'une entrée (décodé seulement pour les entrées utiles)
    void loadParagraph(_OutlineEntry entry) {
      final dynamic raw = contents[entry.id];
      if (raw == null) return;

      final String html = decodeBlobContent(raw as Uint8List, bible.hash!);
      final Element? paragraph = parse(html).querySelector('p');
      if (paragraph != null) {
        entry.paragraphHtml = paragraph.outerHtml;
        entry.paragraphInner = paragraph.innerHtml;
      }
    }

    // <li> des enfants d'une entrée, récursivement.
    // Seules les entrées (niveaux 2, 3...) qui recouvrent le chapitre affiché sont gardées : l'aperçu d'un livre
    // contient celles de tous ses chapitres.
    // [flattenLevel2] : le niveau 2 s'il n'est qu'un n° de chapitre (sans verset) n'est pas affiché, ses enfants sont remontés.
    String buildItems(int parentId, {bool flattenLevel2 = false, bool filterByChapter = true}) {
      final StringBuffer buffer = StringBuffer();
      for (final kidId in childIds[parentId] ?? const <int>[]) {
        final _OutlineEntry kid = entries[kidId]!;
        if (filterByChapter && (kid.beginChapter > chapter || kid.endChapter < chapter)) continue;

        // Niveau 2 « simple n° de chapitre » (sans verset) : non affiché, ses enfants sont remontés.
        // Un niveau 2 avec versets (ex. Genèse 3 : « Le péché originel (1-13) ») est un vrai titre : il reste.
        if (flattenLevel2 && kid.level == 2 && kid.beginVerse <= 0) {
          buffer.write(buildItems(kidId, flattenLevel2: true, filterByChapter: filterByChapter));
          continue;
        }

        loadParagraph(kid);
        final String sub = buildItems(kidId, flattenLevel2: flattenLevel2, filterByChapter: filterByChapter);
        buffer.write(
          '<li class="L${kid.level}">${kid.paragraphHtml}${sub.isEmpty ? '' : '<ul>$sub</ul>'}</li>',
        );
      }
      return buffer.toString();
    }

    String buildList(int parentId, {bool flattenLevel2 = false, bool filterByChapter = true}) {
      final String items = buildItems(parentId, flattenLevel2: flattenLevel2, filterByChapter: filterByChapter);
      return items.isEmpty ? '' : '<ul>$items</ul>';
    }

    final List<Map<String, dynamic>> outlineRoots = [];

    for (final root in roots) {
      final bool inline = root.entryClass == 115;
      // Class 115 (affiché dans le dialog de base) : seulement ce qui concerne le chapitre.
      // Autre (114) : la fenêtre ouverte par la racine montre TOUTE la section (ex. « 1:18 – 3:17 »).
      final String childrenList = buildList(root.id, flattenLevel2: inline, filterByChapter: inline);
      final bool hasChildren = childrenList.isNotEmpty;

      // Class 115 : sans enfants il n'y a rien à afficher
      if (root.entryClass == 115 && !hasChildren) continue;

      loadParagraph(root);

      // Titre du niveau 1 : absent quand il n'est que le n° du chapitre (ex. Genèse 3 : « 3 »)
      final bool rootIsOnlyNumber = RegExp(r'^\s*\d+\s*$').hasMatch(
        root.paragraphInner.replaceAll(RegExp(r'<[^>]*>'), ''),
      );

      // Où aller quand on touche la racine (verset de début dans CE chapitre)
      final int jumpBegin =
          (root.beginChapter < chapter || root.beginVerse <= 0)
          ? 1
          : root.beginVerse;
      final int jumpEnd =
          (root.endChapter > chapter || root.endVerse < jumpBegin)
          ? jumpBegin
          : root.endVerse;

      outlineRoots.add({
        'id': root.id,
        'class': root.entryClass,
        'text': root.paragraphInner,
        'hasChildren': hasChildren,
        // Class 115 : titre du niveau 1, puis les points du niveau 3 (le niveau 2, n° du chapitre, n'est pas affiché)
        'tree': !hasChildren
            ? ''
            : inline
            ? '<ul class="outline">'
                  '${rootIsOnlyNumber ? '' : '<li class="L1">${root.paragraphHtml}</li>'}'
                  '<li class="L1 chapterNo">$childrenList</li></ul>'
            : '<ul class="outline"><li class="L1 chapterNo">$childrenList</li></ul>',
        'jumpBegin': jumpBegin,
        'jumpEnd': jumpEnd,
      });
    }

    result['roots'] = outlineRoots;

    // Titre du document d'aperçu (et sa classe, pour le style)
    if (outlineRoots.isNotEmpty) {
      try {
        final titleRows = await db.rawQuery(
          '''
          SELECT d.Title, d.Class, d.MepsDocumentId
          FROM BibleBook b
          JOIN Document d ON d.DocumentId = COALESCE(b.OutlineDocumentId, b.OverviewDocumentId)
          WHERE b.BibleBookId = ?
        ''',
          [book],
        );

        if (titleRows.isNotEmpty) {
          // Les paragraphes de l'aperçu (<p data-pid>) sont ceux du Document d'aperçu : c'est son emplacement
          // que les surlignages utilisent (le même que dans l'aperçu du livre).
          final int? outlineDocId = titleRows.first['MepsDocumentId'] as int?;
          if (outlineDocId != null) {
            final List<BlockRange> blockRanges = await UserdataDatabase()
                .getBlockRangesFromDocumentId(
                  outlineDocId,
                  bible.mepsLanguage.languageId,
                );
            result['document'] = {
              'mepsDocumentId': outlineDocId,
              'mepsLanguageId': bible.mepsLanguage.languageId,
              'keySymbol': bible.keySymbol,
              'issueTagNumber': bible.issueTagNumber,
              'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
              // Notes posées sur l'aperçu (icône dans la marge, comme dans un extrait)
              'notes': await UserdataDatabase().getNotesFromDocumentId(
                outlineDocId,
                bible.mepsLanguage.languageId,
              ),
            };
          }

          final String? title = titleRows.first['Title'] as String?;
          if (title != null && title.trim().isNotEmpty) {
            result['title'] = title.trim();
          }
          result['className'] =
              "document pub-${bible.keySymbol} docClass-${titleRows.first['Class']} docId-${titleRows.first['MepsDocumentId']} jwac showRuby ml-${bible.mepsLanguage.symbol} ms-${bible.mepsLanguage.script.internalName} dir-${bible.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar";
        }
      } catch (e) {
        debugPrint('Chapitre : titre de l\'aperçu : $e');
      }
    }
  } catch (e) {
    AppLogger.logger.e(
      'Erreur lors de la récupération de l\'aperçu du chapitre',
      error: e,
    );
  }

  return result;
}

/// Titre du chapitre (BibleBook.ChapterDisplayTitle) et commentaires attachés au paragraphe du titre
/// (ParagraphCommentary / ParagraphCommentaryMap : commentaire d'un PARAGRAPHE, pas d'un verset).
/// Le titre est le paragraphe 1 du document du chapitre (<h1 data-pid="1">).
Future<Map<String, dynamic>> _fetchChapterTitleInfo(
  BuildContext context,
  Publication bible,
  Database db,
  int book,
  int chapter,
  int mepsDocumentId,
) async {
  final Map<String, dynamic> out = {
    'title': null,
    'commentary': <Map<String, dynamic>>[],
    'footnotes': <Map<String, dynamic>>[],
  };

  // Le titre du livre (<header><h1 data-pid="1">) n'existe que dans le PREMIER chapitre du livre : les autres chapitres
  // n'ont pas ce paragraphe, donc ni commentaire de paragraphe ni note de bas de page de titre.
  if (chapter != 1) {
    try {
      if (await checkIfTableExists(db, 'BibleBook') &&
          await checkIfColumnsExists(db, 'BibleBook', [
            'ChapterDisplayTitle',
          ])) {
        final rows = await db.rawQuery(
          'SELECT ChapterDisplayTitle FROM BibleBook WHERE BibleBookId = ?',
          [book],
        );
        final String? title = rows.isNotEmpty
            ? rows.first['ChapterDisplayTitle'] as String?
            : null;
        if (title != null && title.trim().isNotEmpty) {
          out['title'] = title.trim();
        }
      }
    } catch (_) {}
    return out;
  }

  // Notes de bas de page du titre (comme <span data-fnid="1" class="fn">a</span> dans le <h1>) : elles sont rattachées
  // au document (Footnote.DocumentId) et non à un verset, comme le fait fetchFootnote pour une note de page.
  try {
    List<Map<String, dynamic>> fnRows;
    try {
      fnRows = await db.rawQuery(
        '''
        SELECT Footnote.FootnoteIndex, Footnote.Content
        FROM Footnote
        INNER JOIN Document ON Footnote.DocumentId = Document.DocumentId
        WHERE Document.MepsDocumentId = ? AND Footnote.ParagraphOrdinal = 1
        ORDER BY Footnote.FootnoteIndex
      ''',
        [mepsDocumentId],
      );
    } catch (_) {
      // Pas de colonne ParagraphOrdinal : toutes les notes rattachées au document (hors versets)
      fnRows = await db.rawQuery(
        '''
        SELECT Footnote.FootnoteIndex, Footnote.Content
        FROM Footnote
        INNER JOIN Document ON Footnote.DocumentId = Document.DocumentId
        WHERE Document.MepsDocumentId = ?
        ORDER BY Footnote.FootnoteIndex
      ''',
        [mepsDocumentId],
      );
    }

    for (final row in fnRows) {
      if (row['Content'] == null) continue;
      final String html = decodeBlobContent(
        row['Content'] as Uint8List,
        bible.hash!,
      );
      final Document fnDoc = parse(html);
      final String text = (fnDoc.body?.text ?? '').trim();
      (out['footnotes'] as List<Map<String, dynamic>>).add({
        'type': 'footnote',
        'footnoteIndex': row['FootnoteIndex'],
        'content': text,
        'html': (fnDoc.body?.innerHtml ?? '').trim(),
      });
    }
  } catch (e) {
    debugPrint('Chapitre : notes de bas de page du titre : $e');
  }

  try {
    if (await checkIfTableExists(db, 'BibleBook') &&
        await checkIfColumnsExists(db, 'BibleBook', ['ChapterDisplayTitle'])) {
      final rows = await db.rawQuery(
        'SELECT ChapterDisplayTitle FROM BibleBook WHERE BibleBookId = ?',
        [book],
      );
      final String? title = rows.isNotEmpty
          ? rows.first['ChapterDisplayTitle'] as String?
          : null;
      if (title != null && title.trim().isNotEmpty) out['title'] = title.trim();
    }

    if (!await checkIfTableExists(db, 'ParagraphCommentary') ||
        !await checkIfTableExists(db, 'ParagraphCommentaryMap')) {
      return out;
    }

    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT DISTINCT
        pc.ParagraphCommentaryId,
        pc.Content,
        pc.CommentaryMepsDocumentId,
        pc.BeginParagraphOrdinal,
        pc.EndParagraphOrdinal
      FROM ParagraphCommentary pc
      INNER JOIN ParagraphCommentaryMap pcm ON pcm.ParagraphCommentaryId = pc.ParagraphCommentaryId
      WHERE pcm.MepsDocumentId = ? AND pcm.BeginParagraphOrdinal <= 1 AND pcm.EndParagraphOrdinal >= 1
      ORDER BY pc.ParagraphCommentaryId
    ''',
      [mepsDocumentId],
    );

    final notesController = context.read<NotesController>();

    for (final row in rows) {
      final dynamic rawContent = row['Content'];
      final int? commentaryDocId = row['CommentaryMepsDocumentId'] as int?;
      final int? first = row['BeginParagraphOrdinal'] as int?;
      final int? last = row['EndParagraphOrdinal'] as int?;
      if (rawContent == null ||
          commentaryDocId == null ||
          first == null ||
          last == null) {
        continue;
      }

      final String html = decodeBlobContent(
        rawContent as Uint8List,
        bible.hash!,
      );
      final List<BlockRange> blockRanges = await UserdataDatabase()
          .getBlockRangesFromDocumentId(
            commentaryDocId,
            bible.mepsLanguage.languageId,
            startParagraph: first,
            endParagraph: last,
          );

      // Même forme que les commentaires de versets : le JS les affiche avec le même rendu
      (out['commentary'] as List<Map<String, dynamic>>).add({
        'type': 'commentary',
        'content': html,
        'className': "scriptureIndexLink dialog-reading dialog-sidebar",
        'subtitle': bible.mepsLanguage.vernacularName,
        'imageUrl': bible.imageSqr,
        'mepsDocumentId': commentaryDocId,
        'mepsLanguageId': bible.mepsLanguage.languageId,
        'startParagraphId': first,
        'endParagraphId': last,
        'keySymbol': bible.keySymbol,
        'issueTagNumber': bible.issueTagNumber,
        'publicationTitle': bible.getTitle(),
        'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
        'notes': notesController
            .getNotesByItem(
              mepsDocumentId: commentaryDocId,
              mepsLanguageId: bible.mepsLanguage.languageId,
              firstBlockIdentifier: first,
              lastBlockIdentifier: last,
            )
            .map((n) => n.toMap())
            .toList(),
      });
    }
  } catch (e) {
    debugPrint('Chapitre : titre / commentaires de paragraphe : $e');
  }

  return out;
}

/// Commentaires (notes d'étude) de tous les versets du chapitre.
Future<Map<int, List<Map<String, dynamic>>>> _fetchChapterCommentaries(
  BuildContext context,
  Publication bible,
  Database db,
  _ChapterIds ids,
) async {
  final Map<int, List<Map<String, dynamic>>> out = {};

  try {
    if (!await checkIfTableExists(db, 'VerseCommentary') ||
        !await checkIfColumnsExists(db, 'VerseCommentary', [
          'CommentaryMepsDocumentId',
        ])) {
      return out;
    }

    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT
        VerseCommentaryMap.BibleVerseId,
        VerseCommentary.Content,
        VerseCommentary.CommentaryMepsDocumentId,
        VerseCommentary.BeginParagraphOrdinal,
        VerseCommentary.EndParagraphOrdinal
      FROM VerseCommentary
      INNER JOIN VerseCommentaryMap ON VerseCommentary.VerseCommentaryId = VerseCommentaryMap.VerseCommentaryId
      WHERE VerseCommentaryMap.BibleVerseId BETWEEN ? AND ?
      ORDER BY VerseCommentaryMap.BibleVerseId, VerseCommentary.VerseCommentaryId
    ''',
      [ids.firstId, ids.lastId],
    );

    final notesController = context.read<NotesController>();
    final Map<String, Future<List<BlockRange>>> rangesCache = {};

    final futures = rows.map((row) async {
      final int? verseId = row['BibleVerseId'] as int?;
      final dynamic rawContent = row['Content'];
      final int? mepsDocumentId = row['CommentaryMepsDocumentId'] as int?;
      final int? firstParagraphId = row['BeginParagraphOrdinal'] as int?;
      final int? lastParagraphId = row['EndParagraphOrdinal'] as int?;

      if (verseId == null ||
          rawContent == null ||
          mepsDocumentId == null ||
          firstParagraphId == null ||
          lastParagraphId == null) {
        return null;
      }

      final String html = decodeBlobContent(
        rawContent as Uint8List,
        bible.hash!,
      );

      // Le même passage n'est demandé qu'une fois à la base des surlignages
      final String rangeKey =
          '$mepsDocumentId-$firstParagraphId-$lastParagraphId';
      final List<BlockRange> blockRanges = await (rangesCache[rangeKey] ??=
          UserdataDatabase().getBlockRangesFromDocumentId(
            mepsDocumentId,
            bible.mepsLanguage.languageId,
            startParagraph: firstParagraphId,
            endParagraph: lastParagraphId,
          ));

      return MapEntry<int, Map<String, dynamic>>(verseId, {
        'type': 'commentary',
        'content': html,
        'className': "scriptureIndexLink dialog-reading dialog-sidebar",
        'subtitle': bible.mepsLanguage.vernacularName,
        'imageUrl': bible.imageSqr,
        'mepsDocumentId': mepsDocumentId,
        'mepsLanguageId': bible.mepsLanguage.languageId,
        'startParagraphId': firstParagraphId,
        'endParagraphId': lastParagraphId,
        'keySymbol': bible.keySymbol,
        'issueTagNumber': bible.issueTagNumber,
        'publicationTitle': bible.getTitle(),
        'blockRanges': blockRanges.map((br) => br.toMap()).toList(),
        'notes': notesController
            .getNotesByItem(
              mepsDocumentId: mepsDocumentId,
              mepsLanguageId: bible.mepsLanguage.languageId,
              firstBlockIdentifier: firstParagraphId,
              lastBlockIdentifier: lastParagraphId,
            )
            .map((n) => n.toMap())
            .toList(),
      });
    }).toList();

    for (final entry in await Future.wait(futures)) {
      if (entry == null) continue;
      (out[entry.key] ??= []).add(entry.value);
    }
  } catch (e) {
    debugPrint('Chapitre : commentaires : $e');
  }

  return out;
}

/// Médias (images liées aux versets) de tout le chapitre.
Future<Map<int, List<Map<String, dynamic>>>> _fetchChapterMedias(
  Publication bible,
  Database db,
  _ChapterIds ids,
) async {
  final Map<int, List<Map<String, dynamic>>> out = {};

  try {
    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT
        VMM.BibleVerseId,
        M.FilePath,
        M.Label,
        M.Caption,
        M1.FilePath AS LinkFilePath,
        M1.CategoryType,
        M1.KeySymbol,
        M1.Track,
        M1.MepsDocumentId,
        M1.MepsLanguageIndex,
        M1.IssueTagNumber
      FROM Multimedia M
      JOIN VerseMultimediaMap VMM ON M.MultimediaId = VMM.MultimediaId
      LEFT JOIN Multimedia M1 ON M.LinkMultimediaId = M1.MultimediaId
      WHERE M.CategoryType = 10 AND VMM.BibleVerseId BETWEEN ? AND ?
      ORDER BY VMM.BibleVerseId, M.MultimediaId
    ''',
      [ids.firstId, ids.lastId],
    );

    for (final multimedia in rows) {
      final int? verseId = multimedia['BibleVerseId'] as int?;
      if (verseId == null) continue;

      final bool isVideo =
          multimedia['CategoryType'] != null &&
          multimedia['CategoryType'] == -1;

      String href;
      String linkHref;

      if (isVideo) {
        final params = <String, String>{
          if (multimedia['MepsDocumentId'] != null)
            'docid': multimedia['MepsDocumentId'].toString(),
          if (multimedia['KeySymbol'] != null &&
              multimedia['KeySymbol'].toString().isNotEmpty)
            'pub': multimedia['KeySymbol'].toString(),
          if (multimedia['IssueTagNumber'] != null &&
              multimedia['IssueTagNumber'] != 0)
            'issue': multimedia['IssueTagNumber'].toString(),
          if (multimedia['Track'] != null)
            'track': multimedia['Track'].toString(),
          if (multimedia['MepsLanguageIndex'] != null)
            'langId': multimedia['MepsLanguageIndex'].toString(),
        };

        final query = params.entries
            .map(
              (e) =>
                  '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
            )
            .join('&');

        href = 'webpubdl://?$query';
        linkHref = 'webpubdl://?${multimedia['LinkFilePath']}';
      } else {
        href = 'jwpub-media://${multimedia['FilePath']}';
        linkHref = 'jwpub-media://${multimedia['LinkFilePath']}';
      }

      final String imagePath = normalizeMediaUri(
        bible.getFullPath(multimedia['FilePath'] as String?),
      );

      (out[verseId] ??= []).add({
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
      });
    }
  } catch (e) {
    debugPrint('Chapitre : médias : $e');
  }

  return out;
}

/// Plage de versets [premier, dernier] (BibleVerseId) -> [livre1, chapitre1, verset1, livre2, chapitre2, verset2].
/// La plage peut s'étendre sur plusieurs versets, voire plusieurs chapitres (BibleCitation.FirstBibleVerseId != LastBibleVerseId).
List<int>? _locateRange(
  List<int>? Function(int) locate,
  int firstVerseId,
  int lastVerseId,
) {
  final s = locate(firstVerseId);
  if (s == null) return null;
  final e = lastVerseId == firstVerseId ? s : (locate(lastVerseId) ?? s);
  return [s[0], s[1], s[2], e[0], e[1], e[2]];
}

/// Liens d'un renvoi à partir de ses plages [livre1, chap1, verset1, livre2, chap2, verset2].
/// Plusieurs plages qui se suivent dans un même chapitre (5:3 puis 4-6) sont fusionnées en un seul lien (5:3-6).
/// Le texte (tiret, séparateur, plage sur plusieurs chapitres...) est produit par BibleCluesInfo().getVerses.
List<Map<String, dynamic>> _buildMarginalRefs(
  List<List<int>> cited,
  Publication bible,
  String langCode,
) {
  cited.sort((a, b) {
    for (int i = 0; i < 6; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return 0;
  });

  bool singleChapter(List<int> c) => c[0] == c[3] && c[1] == c[4];

  final List<Map<String, dynamic>> refs = [];
  int i = 0;
  while (i < cited.length) {
    final first = cited[i];
    int last = i;
    while (last + 1 < cited.length &&
        singleChapter(first) &&
        singleChapter(cited[last]) &&
        singleChapter(cited[last + 1]) &&
        cited[last + 1][0] == first[0] &&
        cited[last + 1][1] == first[1] &&
        cited[last + 1][2] <= cited[last][5] + 1) {
      last++;
    }

    // Fin de la plage fusionnée (au cas où deux plages se chevauchent, on garde la plus lointaine)
    List<int> end = cited[i];
    for (int k = i + 1; k <= last; k++) {
      if (cited[k][5] > end[5]) end = cited[k];
    }

    refs.add({
      'text': BibleCluesInfo().getVerses(
        first[0],
        first[1],
        first[2],
        end[3],
        end[4],
        end[5],
        type: 'officialBookAbbreviation',
      ),
      'href':
          'jwpub://b/${bible.keySymbol}/${first[0]}:${first[1]}:${first[2]}-${end[3]}:${end[4]}:${end[5]}',
    });

    i = last + 1;
  }
  return refs;
}

/// Notes de bas de page et renvois (références marginales) de tout le chapitre.
/// Un renvoi = {type: 'marginal', marginalSymbol, refs: [{text, href}]} ; les versets cités consécutifs
/// sont regroupés (« Mc 13:1, 2 »), chaque groupe est un lien qui ouvre le dialogue des versets.
Future<Map<int, List<Map<String, dynamic>>>> _fetchChapterNotes(
  Database db,
  Publication bible,
  _ChapterIds ids,
) async {
  final Map<int, List<Map<String, dynamic>>> out = {};
  final String langCode = bible.mepsLanguage.primaryIetfCode ?? '';

  // --- Notes de bas de page ---
  try {
    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT BibleVerseId, FootnoteIndex, Content
      FROM Footnote
      WHERE BibleVerseId BETWEEN ? AND ?
      ORDER BY BibleVerseId, FootnoteIndex
    ''',
      [ids.firstId, ids.lastId],
    );

    for (final row in rows) {
      final int? verseId = row['BibleVerseId'] as int?;
      if (verseId == null || row['Content'] == null) continue;

      final String html = decodeBlobContent(
        row['Content'] as Uint8List,
        bible.hash!,
      );
      final Document doc = parse(html);
      final String text = (doc.body?.text ?? doc.text ?? '').trim();

      (out[verseId] ??= []).add({
        'type': 'footnote',
        'footnoteIndex': row['FootnoteIndex'],
        'content': text,
        'html': (doc.body?.innerHtml ?? '').trim(),
      });
    }
  } catch (e) {
    debugPrint('Chapitre : notes de bas de page : $e');
  }

  // --- Renvois ---
  try {
    if (ids.firstCitationId == null || ids.lastCitationId == null) return out;

    final List<Map<String, dynamic>> citations = await db.rawQuery(
      '''
      SELECT BibleCitationId, BlockNumber, ElementNumber, BibleVerseId, FirstBibleVerseId, LastBibleVerseId
      FROM BibleCitation
      WHERE BibleCitationId BETWEEN ? AND ?
      ORDER BY BibleCitationId
    ''',
      [ids.firstCitationId, ids.lastCitationId],
    );

    if (citations.isEmpty) return out;

    // Regroupement par renvoi (même logique que l'index marginal d'origine : on compte les blocs du chapitre)
    final List<Map<String, dynamic>> groups =
        []; // {verseId, index, cited: [[premierVersetId, dernierVersetId]]}
    int currentBlock = -1;
    int markerIndex = 0;

    for (final citation in citations) {
      final int blockNo = citation['BlockNumber'] as int;
      final int elementNo = citation['ElementNumber'] as int;
      final int verseId = citation['BibleVerseId'] as int;
      final int? cited = citation['FirstBibleVerseId'] as int?;
      final int? citedLast =
          citation['LastBibleVerseId']
              as int?; // renvoi sur plusieurs versets : Last != First

      final bool newGroup;
      if (currentBlock == -1) {
        currentBlock = blockNo;
        markerIndex = 1;
        newGroup = true;
      } else if (blockNo != currentBlock || elementNo == 1) {
        currentBlock = blockNo;
        markerIndex++;
        newGroup = true;
      } else {
        newGroup = false;
      }

      if (newGroup) {
        groups.add({
          'verseId': verseId,
          'index': markerIndex,
          'blockNumber': blockNo,
          'cited': <List<int>>[],
        });
      }
      if (cited != null) {
        (groups.last['cited'] as List<List<int>>).add([
          cited,
          (citedLast != null && citedLast >= cited) ? citedLast : cited,
        ]);
      }
    }

    // Lettres des renvois
    // Au-delà de la dernière lettre (z), on repart à « a », « b »...
    final int symbolCount = await _marginalSymbolCount(db);
    final List<int> indices = groups
        .map((g) => _wrapMarginalSymbolId(g['index'] as int, symbolCount))
        .toSet()
        .toList();
    final Map<int, String> symbols = {};
    for (int start = 0; start < indices.length; start += 500) {
      final chunk = indices.sublist(
        start,
        start + 500 > indices.length ? indices.length : start + 500,
      );
      final placeholders = List.filled(chunk.length, '?').join(',');
      final symbolRows = await db.rawQuery(
        'SELECT BibleMarginalSymbolId, Symbol FROM BibleMarginalSymbol WHERE BibleMarginalSymbolId IN ($placeholders)',
        chunk,
      );
      for (final r in symbolRows) {
        symbols[r['BibleMarginalSymbolId'] as int] = (r['Symbol'] ?? '')
            .toString();
      }
    }

    final List<List<int>> chapters = await _getBibleChapters(db, bible);

    // BibleVerseId -> [livre, chapitre, verset]
    List<int>? locate(int verseId) {
      for (final c in chapters) {
        if (verseId >= c[0] && verseId <= c[1]) {
          return [c[2], c[3], verseId - c[0] + 1];
        }
      }
      return null;
    }

    for (final group in groups) {
      final List<List<int>> cited = (group['cited'] as List<List<int>>)
          .map((r) => _locateRange(locate, r[0], r[1]))
          .whereType<List<int>>()
          .toList();

      if (cited.isEmpty) continue;

      final List<Map<String, dynamic>> refs = _buildMarginalRefs(
        cited,
        bible,
        langCode,
      );

      (out[group['verseId'] as int] ??= []).add({
        'type': 'marginal',
        'marginalSymbol':
            symbols[_wrapMarginalSymbolId(
              group['index'] as int,
              symbolCount,
            )] ??
            '',
        'blockNumber': group['blockNumber'],
        'refs': refs,
      });
    }
  } catch (e) {
    debugPrint('Chapitre : renvois : $e');
  }

  return out;
}

/// Renvois du chapitre classés par BibleCitation.MarginalClassification :
///  2 = récits parallèles, 3 = citations, 1 = compléments d'information (0 = non rattaché à un verset : ignoré).
/// Retour : [{classification, items: [{marginalSymbol, blockNumber, refs: [{text, href}]}]}] dans l'ordre 2, 3, 1,
/// seulement les classes non vides. Même regroupement par renvoi (lettre) que [_fetchChapterNotes].
Future<List<Map<String, dynamic>>> _fetchChapterMarginalGroups(
  Database db,
  Publication bible,
  _ChapterIds ids,
) async {
  final List<Map<String, dynamic>> out = [];

  try {
    if (ids.firstCitationId == null || ids.lastCitationId == null) return out;
    if (!await checkIfColumnsExists(db, 'BibleCitation', [
      'MarginalClassification',
    ])) {
      return out;
    }

    final String langCode = bible.mepsLanguage.primaryIetfCode ?? '';

    final List<Map<String, dynamic>> citations = await db.rawQuery(
      '''
      SELECT BibleCitationId, BlockNumber, ElementNumber, BibleVerseId, FirstBibleVerseId, LastBibleVerseId, MarginalClassification
      FROM BibleCitation
      WHERE BibleCitationId BETWEEN ? AND ?
      ORDER BY BibleCitationId
    ''',
      [ids.firstCitationId, ids.lastCitationId],
    );

    if (citations.isEmpty) return out;

    // Regroupement par renvoi (même logique que _fetchChapterNotes) ; chaque verset cité garde sa classe
    final List<Map<String, dynamic>> groups = []; // {index, blockNumber, cited: [[premierVersetId, dernierVersetId, classification]]}
    int currentBlock = -1;
    int markerIndex = 0;

    for (final citation in citations) {
      final int blockNo = citation['BlockNumber'] as int;
      final int elementNo = citation['ElementNumber'] as int;
      final int? cited = citation['FirstBibleVerseId'] as int?;
      final int? citedLast =
          citation['LastBibleVerseId']
              as int?; // renvoi sur plusieurs versets : Last != First
      final int classification =
          citation['MarginalClassification'] as int? ?? 0;

      final bool newGroup;
      if (currentBlock == -1) {
        currentBlock = blockNo;
        markerIndex = 1;
        newGroup = true;
      } else if (blockNo != currentBlock || elementNo == 1) {
        currentBlock = blockNo;
        markerIndex++;
        newGroup = true;
      } else {
        newGroup = false;
      }

      if (newGroup) {
        groups.add({
          'index': markerIndex,
          'blockNumber': blockNo,
          'cited': <List<int>>[],
        });
      }
      if (cited != null && classification >= 1 && classification <= 3) {
        (groups.last['cited'] as List<List<int>>).add([
          cited,
          (citedLast != null && citedLast >= cited) ? citedLast : cited,
          classification,
        ]);
      }
    }

    // Lettres des renvois
    final int symbolCount = await _marginalSymbolCount(db);
    final List<int> indices = groups
        .map((g) => _wrapMarginalSymbolId(g['index'] as int, symbolCount))
        .toSet()
        .toList();
    final Map<int, String> symbols = {};
    for (int start = 0; start < indices.length; start += 500) {
      final chunk = indices.sublist(
        start,
        start + 500 > indices.length ? indices.length : start + 500,
      );
      final placeholders = List.filled(chunk.length, '?').join(',');
      final symbolRows = await db.rawQuery(
        'SELECT BibleMarginalSymbolId, Symbol FROM BibleMarginalSymbol WHERE BibleMarginalSymbolId IN ($placeholders)',
        chunk,
      );
      for (final r in symbolRows) {
        symbols[r['BibleMarginalSymbolId'] as int] = (r['Symbol'] ?? '')
            .toString();
      }
    }

    final List<List<int>> chapters = await _getBibleChapters(db, bible);

    List<int>? locate(int verseId) {
      for (final c in chapters) {
        if (verseId >= c[0] && verseId <= c[1]) {
          return [c[2], c[3], verseId - c[0] + 1];
        }
      }
      return null;
    }

    final Map<int, List<Map<String, dynamic>>> byClass = {1: [], 2: [], 3: []};

    for (final group in groups) {
      final String symbol =
          symbols[_wrapMarginalSymbolId(group['index'] as int, symbolCount)] ??
          '';

      for (final classification in [2, 3, 1]) {
        final List<List<int>> cited = (group['cited'] as List<List<int>>)
            .where((c) => c[2] == classification)
            .map((c) => _locateRange(locate, c[0], c[1]))
            .whereType<List<int>>()
            .toList();

        if (cited.isEmpty) continue;

        final List<Map<String, dynamic>> refs = _buildMarginalRefs(
          cited,
          bible,
          langCode,
        );

        byClass[classification]!.add({
          'marginalSymbol': symbol,
          'blockNumber': group['blockNumber'],
          'refs': refs,
        });
      }
    }

    for (final classification in [2, 3, 1]) {
      if (byClass[classification]!.isNotEmpty) {
        out.add({
          'classification': classification,
          'items': byClass[classification],
        });
      }
    }
  } catch (e) {
    debugPrint('Chapitre : renvois classés : $e');
  }

  return out;
}

/// Phase 2 (en arrière-plan) : versets du chapitre qui ont un guide de recherche, et vidéos du guide
/// « Bonne nouvelle selon Jésus » (type 4, affichées comme médias).
/// Seules des requêtes d'existence : le contenu du guide n'est cherché qu'au clic ([fetchVerseGuide]).
Future<List<Map<String, dynamic>>> fetchChapterGuideInfo(
  BuildContext context,
  Publication bible,
  int index,
) async {
  try {
    final manager = bible.documentsManager;
    if (manager == null || index < 0 || index >= manager.documents.length) {
      return [];
    }

    final doc = manager.documents[index];
    final int? book = doc.bookNumber;
    final int? chapter = doc.chapterNumberBible;
    if (book == null || chapter == null) return [];

    final _ChapterIds? ids = await _getChapterIds(
      manager.database,
      bible,
      book,
      chapter,
    );
    if (ids == null) return [];

    final String langCode = bible.mepsLanguage.primaryIetfCode ?? '';
    String fmt(int n) => formatNumber(n, localeCode: langCode);

    final Map<int, Map<String, dynamic>> byNumber = {};
    Map<String, dynamic> verseEntry(int verseId) {
      final int number = ids.numberOf(verseId)!;
      return byNumber.putIfAbsent(
        number,
        () => <String, dynamic>{
          'number': number,
          'label': '${fmt(chapter)}:${fmt(number)}',
          'guide': false,
          'medias': <Map<String, dynamic>>[],
        },
      );
    }

    final publications = PublicationRepository()
        .getAllDownloadedPublications()
        .where(
          (pub) =>
              pub.hasCommentary &&
              !pub.isBible() &&
              pub.mepsLanguage.symbol == bible.mepsLanguage.symbol,
        );

    for (final publication in publications) {
      final bool mustClose = publication.documentsManager == null;
      Database? pubDb;

      try {
        pubDb =
            publication.documentsManager?.database ??
            await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);

        final rows = await pubDb.rawQuery(
          '''
          SELECT DISTINCT VerseCommentaryMap.BibleVerseId, VerseCommentary.CommentaryType
          FROM VerseCommentaryMap
          INNER JOIN VerseCommentary ON VerseCommentary.VerseCommentaryId = VerseCommentaryMap.VerseCommentaryId
          WHERE VerseCommentaryMap.BibleVerseId BETWEEN ? AND ?
        ''',
          [ids.firstId, ids.lastId],
        );

        bool hasType4 = false;
        for (final r in rows) {
          final int? verseId = r['BibleVerseId'] as int?;
          if (verseId == null || ids.numberOf(verseId) == null) continue;

          final int? type = r['CommentaryType'] as int?;
          if (type == 1) {
            verseEntry(verseId)['guide'] = true;
          } else if (type == 4) {
            hasType4 = true;
          }
        }

        // Guide « Bonne nouvelle selon Jésus » : une image + un lien vidéo par verset
        if (hasType4 && publication.path != null) {
          final imageRows = await pubDb.rawQuery(
            '''
            SELECT vcm.BibleVerseId, vc.Content, m.FilePath
            FROM VerseCommentaryMap vcm
            INNER JOIN VerseCommentary vc ON vc.VerseCommentaryId = vcm.VerseCommentaryId
            INNER JOIN Document d ON d.MepsDocumentId = vc.CommentaryMepsDocumentId
            INNER JOIN DocumentMultimedia dm ON dm.DocumentId = d.DocumentId
              AND dm.BeginParagraphOrdinal = vc.BeginParagraphOrdinal
              AND dm.EndParagraphOrdinal = vc.EndParagraphOrdinal
            INNER JOIN Multimedia m ON m.MultimediaId = dm.MultimediaId
            WHERE vc.CommentaryType = 4 AND vcm.BibleVerseId BETWEEN ? AND ?
            ORDER BY vcm.BibleVerseId
          ''',
            [ids.firstId, ids.lastId],
          );

          for (final row in imageRows) {
            final int? verseId = row['BibleVerseId'] as int?;
            if (verseId == null ||
                ids.numberOf(verseId) == null ||
                row['Content'] == null ||
                row['FilePath'] == null) {
              continue;
            }

            final Document contentDoc = parse(
              decodeBlobContent(row['Content'] as Uint8List, publication.hash!),
            );
            final Element? paragraph = contentDoc.querySelector('p');
            if (paragraph == null) continue;

            final String imagePath = normalizeMediaUri(
              p.join(publication.path!, row['FilePath'] as String),
            );

            (verseEntry(verseId)['medias'] as List<Map<String, dynamic>>).add({
              'type': 'medias',
              'imagePath': imagePath,
              'label': paragraph.innerHtml,
              'caption': null,
              'isVideo': true,
              'href': paragraph.querySelector('a')?.attributes['href'],
              'linkHref': null,
            });
          }
        }
      } catch (e) {
        debugPrint('Chapitre : guide (${publication.title}) : $e');
      } finally {
        if (mustClose) {
          await pubDb?.close();
        }
      }
    }

    final List<int> numbers = byNumber.keys.toList()..sort();
    return numbers.map((n) => byNumber[n]!).toList();
  } catch (e) {
    AppLogger.logger.e(
      'Erreur lors de la récupération des guides du chapitre',
      error: e,
    );
    return [];
  }
}

/// Contenu du guide de recherche d'un verset : appelé UNIQUEMENT au clic sur « Guide de recherche ».
Future<Map<String, dynamic>> fetchVerseGuide(
  BuildContext context,
  Publication bible,
  int index,
  int verse,
) async {
  final Map<String, dynamic> empty = {'guide': <Map<String, dynamic>>[]};

  try {
    final manager = bible.documentsManager;
    if (manager == null || index < 0 || index >= manager.documents.length) {
      return empty;
    }

    final doc = manager.documents[index];
    final int? book = doc.bookNumber;
    final int? chapter = doc.chapterNumberBible;
    if (book == null || chapter == null) return empty;

    final segments = await BibleCluesInfo().getBibleVerseId(
      book,
      chapter,
      verse,
    );
    final int verseId = segments[_nwtTypeKey(bible)]?['end'] ?? 0;
    if (verseId <= 0) return empty;

    final List<Map<String, dynamic>> groups = await fetchVerseResearchGuide(
      context,
      bible,
      verseId,
      false,
    );

    // Le guide « Bonne nouvelle selon Jésus » (type 4) est déjà affiché comme média
    return {'guide': groups.where((g) => g['commentaryType'] != 4).toList()};
  } catch (e) {
    AppLogger.logger.e(
      'Erreur lors de la récupération du guide de recherche',
      error: e,
    );
    return empty;
  }
}

/// Données du dialog de base d'un article :
///  - 'footnotes'       : notes de bas de page, chacune avec le paragraphe auquel elle appartient (ParagraphOrdinal)
///  - 'paragraphLabels' : ParagraphIndex -> ParagraphNumberLabel (DocumentParagraph) ; absent si le paragraphe n'est pas numéroté
///  - 'questions'       : ParagraphOrdinal d'une question -> paragraphe visé (table Question), pour les paragraphes « qu »
/// Le regroupement par paragraphe (notes de bas de page + notes de l'utilisateur) est fait côté JS.
/// Les notes de fin d'un article, chacune avec le paragraphe auquel elle se rapporte.
Future<List<Map<String, dynamic>>> documentEndnotes(Database db, int mepsDocumentId, String hash) async {
  try {
    final rows = await db.rawQuery(
      '''
      SELECT Endnote.Label, Endnote.Content, DocumentEndnote.ParagraphOrdinal
      FROM DocumentEndnote
      INNER JOIN Endnote ON Endnote.EndnoteId = DocumentEndnote.EndnoteId
      INNER JOIN Document ON Document.DocumentId = DocumentEndnote.DocumentId
      WHERE Document.MepsDocumentId = ?
      ORDER BY DocumentEndnote.ParagraphOrdinal, DocumentEndnote.EndnoteIndex
    ''',
      [mepsDocumentId],
    );
    return [
      for (final row in rows)
        if (row['Content'] != null)
          {
            'label': row['Label']?.toString() ?? '',
            'content': decodeBlobContent(row['Content'] as Uint8List, hash),
            'paragraphOrdinal': row['ParagraphOrdinal'],
          },
    ];
  } catch (_) {
    // Anciennes publications : pas de notes de fin
    return [];
  }
}

Future<Map<String, dynamic>> fetchDocumentFootnotes(
  Publication publication,
  int index,
) async {
  final Map<String, dynamic> result = {
    'className': '',
    'footnotes': <Map<String, dynamic>>[],
    'endnotes': <Map<String, dynamic>>[],
    'paragraphLabels': <String, String>{},
    'questions': <String, Map<String, dynamic>>{},
  };

  try {
    final manager = publication.documentsManager;
    if (manager == null || index < 0 || index >= manager.documents.length) {
      return result;
    }

    final doc = manager.documents[index];
    final Database db = manager.database;

    // --- Notes de bas de page (+ paragraphe) ---
    List<Map<String, dynamic>> rows;
    try {
      rows = await db.rawQuery(
        '''
        SELECT Footnote.FootnoteIndex, Footnote.Content, Footnote.ParagraphOrdinal
        FROM Footnote
        INNER JOIN Document ON Footnote.DocumentId = Document.DocumentId
        WHERE Document.MepsDocumentId = ?
        ORDER BY Footnote.FootnoteIndex
      ''',
        [doc.mepsDocumentId],
      );
    } catch (_) {
      // Anciennes publications : pas de colonne ParagraphOrdinal
      rows = await db.rawQuery(
        '''
        SELECT Footnote.FootnoteIndex, Footnote.Content, NULL AS ParagraphOrdinal
        FROM Footnote
        INNER JOIN Document ON Footnote.DocumentId = Document.DocumentId
        WHERE Document.MepsDocumentId = ?
        ORDER BY Footnote.FootnoteIndex
      ''',
        [doc.mepsDocumentId],
      );
    }

    final List<Map<String, dynamic>> footnotes = [];
    for (final row in rows) {
      if (row['Content'] == null) continue;
      footnotes.add({
        'footnoteIndex': row['FootnoteIndex'],
        'content': decodeBlobContent(
          row['Content'] as Uint8List,
          publication.hash!,
        ),
        'paragraphOrdinal': row['ParagraphOrdinal'],
      });
    }
    result['footnotes'] = footnotes;
    result['endnotes'] = await documentEndnotes(db, doc.mepsDocumentId, publication.hash!);

    // --- Numéros des paragraphes (null = paragraphe non numéroté : on n'affiche pas de numéro) ---
    try {
      final labelRows = await db.rawQuery(
        '''
        SELECT DocumentParagraph.ParagraphIndex, DocumentParagraph.ParagraphNumberLabel
        FROM DocumentParagraph
        INNER JOIN Document ON DocumentParagraph.DocumentId = Document.DocumentId
        WHERE Document.MepsDocumentId = ? AND DocumentParagraph.ParagraphNumberLabel IS NOT NULL
      ''',
        [doc.mepsDocumentId],
      );

      final Map<String, String> labels = {};
      for (final r in labelRows) {
        final label = r['ParagraphNumberLabel']?.toString().trim() ?? '';
        if (r['ParagraphIndex'] != null && label.isNotEmpty) {
          labels[r['ParagraphIndex'].toString()] = label;
        }
      }
      result['paragraphLabels'] = labels;
    } catch (e) {
      debugPrint('Document : numéros de paragraphes : $e');
    }

    // --- Questions : paragraphe « qu » -> numéro du paragraphe visé ---
    try {
      final questionRows = await db.rawQuery(
        '''
        SELECT Question.ParagraphOrdinal, Question.TargetParagraphOrdinal, Question.TargetParagraphNumberLabel, Question.Content
        FROM Question
        INNER JOIN Document ON Question.DocumentId = Document.DocumentId
        WHERE Document.MepsDocumentId = ?
      ''',
        [doc.mepsDocumentId],
      );

      final Map<String, Map<String, dynamic>> questions = {};
      for (final r in questionRows) {
        if (r['ParagraphOrdinal'] == null) continue;
        final label = r['TargetParagraphNumberLabel']?.toString().trim() ?? '';

        // Texte de la question (affiché tout en haut des infos du paragraphe)
        String? content;
        try {
          if (r['Content'] != null) {
            content = decodeBlobContent(
              r['Content'] as Uint8List,
              publication.hash!,
            );
          }
        } catch (e) {
          debugPrint('Document : contenu de la question : $e');
        }

        questions[r['ParagraphOrdinal'].toString()] = {
          'targetOrdinal': r['TargetParagraphOrdinal'],
          'targetLabel': label.isEmpty ? null : label,
          'content': content,
        };
      }
      result['questions'] = questions;
    } catch (e) {
      debugPrint('Document : questions : $e');
    }

    result['className'] =
        "document pub-${publication.keySymbol} docId-${doc.mepsDocumentId} docClass-13 jwac showRuby ml-${publication.mepsLanguage.symbol} ms-${publication.mepsLanguage.script.internalName} dir-${publication.mepsLanguage.isRtl ? 'rtl' : 'ltr'} dialog-reading dialog-sidebar";
  } catch (e) {
    AppLogger.logger.e(
      'Erreur lors de la récupération des notes de bas de page du document',
      error: e,
    );
  }

  return result;
}

/// Nombre de lettres de renvoi disponibles (a-z = 26 dans BibleMarginalSymbol). Au-delà, on repart de « a ».
Future<int> _marginalSymbolCount(dynamic db) async {
  try {
    final rows = await db.rawQuery(
      'SELECT MAX(BibleMarginalSymbolId) AS m FROM BibleMarginalSymbol',
    );
    final m = rows.isNotEmpty ? rows.first['m'] : null;
    if (m is int && m > 0) return m;
  } catch (_) {}
  return 26;
}

/// 1..N -> 1..N, puis N+1 -> 1 (a), N+2 -> 2 (b), etc.
int _wrapMarginalSymbolId(int index, int count) => ((index - 1) % count) + 1;

/// Renvois marginaux d'un seul verset, au format [{text, href}] (dialog d'un verset).
Future<List<Map<String, dynamic>>> fetchSingleVerseMarginalRefs(
  Database db,
  Publication bible,
  int book,
  int chapter,
  int verse,
) async {
  try {
    final ids = await _getChapterIds(db, bible, book, chapter);
    if (ids == null || ids.firstCitationId == null || ids.lastCitationId == null) return [];
    if (!await checkIfColumnsExists(db, 'BibleCitation', ['MarginalClassification'])) return [];

    final rows = await db.rawQuery(
      '''
      SELECT FirstBibleVerseId, LastBibleVerseId
      FROM BibleCitation
      WHERE BibleCitationId BETWEEN ? AND ? AND BlockNumber = ? AND MarginalClassification BETWEEN 1 AND 3
      ORDER BY BibleCitationId
    ''',
      [ids.firstCitationId, ids.lastCitationId, verse],
    );
    if (rows.isEmpty) return [];

    final chapters = await _getBibleChapters(db, bible);
    List<int>? locate(int id) {
      for (final row in chapters) {
        if (id >= row[0] && id <= row[1]) return [row[2], row[3], id - row[0] + 1];
      }
      return null;
    }

    final cited = <List<int>>[];
    for (final row in rows) {
      final first = row['FirstBibleVerseId'] as int?;
      if (first == null) continue;
      final from = locate(first);
      final to = locate(row['LastBibleVerseId'] as int? ?? first);
      if (from != null && to != null) cited.add([...from, ...to]);
    }
    return _buildMarginalRefs(cited, bible, bible.mepsLanguage.primaryIetfCode ?? '');
  } catch (e) {
    debugPrint('Verset : renvois : $e');
    return [];
  }
}
