import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/jwpub/bible_chapter_queries.dart';
import 'package:everary/data/jwpub/bible_verse_queries.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';

/// Nombre maximal de versets étudiés d'un coup (une longue plage resterait illisible).
const int _maxVerses = 12;

/// Données des onglets de la fenêtre d'un verset : notes d'étude, renvois, guide de recherche,
/// médias, notes de bas de page, autres traductions et notes personnelles.
///
/// [request] : {keySymbol, mepsLanguageId, bookNumber, chapterNumber, firstVerse, lastVerse}.
/// Renvoie null si aucune Bible téléchargée ne permet de répondre.
Future<Map<String, dynamic>?> fetchVerseStudy(BuildContext context, Map<String, dynamic> request) async {
  int? number(String key) => int.tryParse(request[key]?.toString() ?? '');

  final book = number('bookNumber');
  final chapter = number('chapterNumber');
  final first = number('firstVerse');
  if (book == null || chapter == null || first == null) return null;
  final requestedLast = number('lastVerse') ?? first;
  final last = requestedLast < first ? first : requestedLast.clamp(first, first + _maxVerses - 1);

  final symbol = request['keySymbol']?.toString();
  final language = number('mepsLanguageId');
  final Publication? bible = PublicationRepository()
          .getAllBibles()
          .where((p) => p.isDownloadedNotifier.value && p.keySymbol == symbol && p.mepsLanguage.languageId == language)
          .firstOrNull ??
      BibleRef.bible();
  if (bible == null || !bible.isDownloadedNotifier.value) return null;

  try {
    if (bible.documentsManager == null) {
      bible.documentsManager = DocumentsManager(publication: bible);
      await bible.documentsManager!.initializeDatabaseAndData();
    }
    final database = bible.documentsManager!.database;
    if (!context.mounted) return null;

    Future<List<Map<String, dynamic>>> guarded(Future<List<Map<String, dynamic>>> Function() query) async {
      try {
        return await query();
      } catch (e) {
        AppLogger.logger.w('Onglets du verset : $e');
        return [];
      }
    }

    final commentary = <Map<String, dynamic>>[];
    final medias = <Map<String, dynamic>>[];
    final guide = <Map<String, dynamic>>[];
    final footnotes = <Map<String, dynamic>>[];
    final versions = <Map<String, dynamic>>[];
    final refs = <Map<String, dynamic>>[];
    final single = first == last;

    for (var verse = first; verse <= last; verse++) {
      final segments = await BibleCluesInfo().getBibleVerseId(book, chapter, verse);
      final verseId = segments[bible.keySymbol.contains('nwt') ? 'NWTR' : 'NWT']?['end'] ?? 0;
      if (verseId <= 0 || !context.mounted) continue;

      commentary.addAll(await guarded(() => fetchVerseCommentaries(context, bible, verseId, !single)));
      if (!context.mounted) return null;
      medias.addAll(await guarded(() => fetchVerseMedias(context, bible, verseId)));
      if (!context.mounted) return null;
      guide.addAll(await guarded(() => fetchVerseResearchGuide(context, bible, verseId, !single)));
      if (!context.mounted) return null;
      footnotes.addAll(await guarded(() => fetchVerseFootnotes(context, bible, book, chapter, verse, verseId)));
      if (!context.mounted) return null;
      if (single) {
        versions.addAll(await guarded(() => fetchOtherVersesVersions(context, bible, book, chapter, verse, segments)));
      }

      final marginal = await fetchSingleVerseMarginalRefs(database, bible, book, chapter, verse);
      if (marginal.isNotEmpty) {
        refs.add({'title': BibleCluesInfo().getVerse(book, chapter, verse), 'refs': marginal});
      }
    }

    if (!context.mounted) return null;
    return {
      'title': BibleCluesInfo().getVerses(book, chapter, first, book, chapter, last),
      'commentary': commentary,
      'medias': medias,
      'guide': guide,
      'footnotes': footnotes,
      'versions': versions,
      'refs': refs,
      'notes': context
          .read<NotesController>()
          .getNotesByItem(
            firstBookNumber: book,
            lastBookNumber: book,
            firstChapterNumber: chapter,
            lastChapterNumber: chapter,
            firstBlockIdentifier: first,
            lastBlockIdentifier: last,
          )
          .map((n) => n.toMap())
          .toList(),
    };
  } catch (e, stack) {
    AppLogger.logger.e('fetchVerseStudy', error: e, stackTrace: stack);
    return null;
  }
}
