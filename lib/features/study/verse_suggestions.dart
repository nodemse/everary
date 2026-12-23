import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/features/study/memorize_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Nombre de versets, en tête du classement, parmi lesquels on pioche.
const int _pool = 200;

/// Identifiants des versets les plus cités, du plus cité au moins cité (deux octets chacun).
List<int> rankedVerseIds(Uint8List blob, int count) => [
  for (var i = 0; i + 1 < blob.length && i < count * 2; i += 2) blob[i] + (blob[i + 1] << 8),
];

/// Les versets les plus cités d'après le classement fourni avec la Bible (vide sans Bible téléchargée).
Future<List<BibleRef>> mostQuotedVerses({int count = _pool}) async {
  final publication = BibleRef.bible();
  if (publication == null) return [];
  Database? opened;
  try {
    final database = publication.documentsManager?.database ??
        (opened = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false));
    final ranking = await database.rawQuery("SELECT RankingData FROM BibleVerseRanking WHERE Keyword = '<default>'");
    if (ranking.isEmpty) return [];
    final result = <BibleRef>[];
    for (final id in rankedVerseIds(ranking.first['RankingData'] as Uint8List, count)) {
      final chapters = await database.rawQuery(
        'SELECT BookNumber, ChapterNumber, FirstVerseId FROM BibleChapter WHERE ? BETWEEN FirstVerseId AND LastVerseId',
        [id],
      );
      final verses = await database.rawQuery('SELECT Label FROM BibleVerse WHERE BibleVerseId = ?', [id]);
      if (chapters.isEmpty || verses.isEmpty) continue;
      final label = '${verses.first['Label'] ?? ''}';
      // Le premier verset porte le numéro du chapitre ; une suscription n'a pas de numéro
      final verse = label.contains('"cl"') ? 1 : int.tryParse(label.replaceAll(RegExp(r'<[^>]*>|\s'), ''));
      if (verse == null) continue;
      result.add(BibleRef(chapters.first['BookNumber'] as int, chapters.first['ChapterNumber'] as int, verse, verse));
    }
    return result;
  } catch (e) {
    AppLogger.logger.w('Versets les plus cités : $e');
    return [];
  } finally {
    await opened?.close();
  }
}

/// Quelques versets très connus à apprendre, tirés au sort parmi les plus cités.
class VerseSuggestions extends StatefulWidget {
  const VerseSuggestions({super.key, required this.known});

  /// Références déjà dans la mémorisation.
  final Set<String> known;

  @override
  State<VerseSuggestions> createState() => _VerseSuggestionsState();
}

class _VerseSuggestionsState extends State<VerseSuggestions> {
  List<BibleRef> _ranked = [];
  List<({BibleRef ref, String text})> _picks = [];

  @override
  void initState() {
    super.initState();
    _shuffle();
  }

  Future<void> _shuffle() async {
    if (_ranked.isEmpty) _ranked = await mostQuotedVerses();
    final candidates = _ranked.where((r) => !widget.known.contains(r.key)).toList()..shuffle(Random());
    final picks = <({BibleRef ref, String text})>[];
    for (final ref in candidates.take(4)) {
      picks.add((ref: ref, text: await ref.text()));
    }
    if (mounted) setState(() => _picks = picks);
  }

  @override
  Widget build(BuildContext context) {
    final picks = _picks.where((p) => !widget.known.contains(p.ref.key)).toList();
    if (_ranked.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EverarySectionTitle(
          i18n().mem_suggestions,
          trailing: TextButton(onPressed: _shuffle, child: Text(i18n().mem_other)),
        ),
        for (final pick in picks)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s4),
            child: ListTile(
              title: Text(pick.ref.label, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(pick.text, maxLines: 2, overflow: TextOverflow.ellipsis),
              onTap: () => pick.ref.open(),
              trailing: IconButton(
                icon: const Icon(JwIcons.plus),
                tooltip: i18n().mem_add,
                onPressed: () => addMemoryCard(pick.ref),
              ),
            ),
          ),
      ],
    );
  }
}
