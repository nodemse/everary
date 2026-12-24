import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Cantiques du document d'étude [documentId] (lus dans la publication téléchargée), chacun ouvrable.
class StudySongs extends StatefulWidget {
  const StudySongs({super.key, required this.publication, required this.documentId, this.title});

  final Publication publication;
  final int documentId;

  /// Affiché seulement si des cantiques sont trouvés.
  final String? title;

  @override
  State<StudySongs> createState() => _StudySongsState();
}

class _StudySongsState extends State<StudySongs> {
  List<({String label, int documentId})> _songs = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant StudySongs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.documentId != widget.documentId) _load();
  }

  Future<void> _load() async {
    final path = widget.publication.databasePath;
    final documentId = widget.documentId;
    var songs = <({String label, int documentId})>[];
    Database? database;
    try {
      if (path != null) {
        database = await openReadOnlyDatabase(path, singleInstance: false);
        final rows = await database.rawQuery('''
          SELECT e.Caption, e.RefMepsDocumentId
          FROM Document d
          INNER JOIN DocumentExtract de ON de.DocumentId = d.DocumentId
          INNER JOIN Extract e ON e.ExtractId = de.ExtractId
          INNER JOIN RefPublication rp ON rp.RefPublicationId = e.RefPublicationId
          WHERE d.MepsDocumentId = ? AND rp.Symbol LIKE 'sjj%'
          ORDER BY de.BeginParagraphOrdinal
        ''', [documentId]);
        final seen = <int>{};
        songs = [
          for (final row in rows)
            if (row['RefMepsDocumentId'] is int && seen.add(row['RefMepsDocumentId'] as int))
              (label: '${row['Caption'] ?? ''}'.replaceAll(RegExp(r'<[^>]*>'), '').trim(), documentId: row['RefMepsDocumentId'] as int),
        ];
      }
    } catch (e) {
      AppLogger.logger.w('Cantiques de la semaine : $e');
    } finally {
      await database?.close();
    }
    if (mounted && documentId == widget.documentId) setState(() => _songs = songs);
  }

  @override
  Widget build(BuildContext context) {
    if (_songs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.title != null) Text(widget.title!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s4,
        children: [
          for (final song in _songs)
            ActionChip(
              avatar: const Icon(JwIcons.music, size: 18),
              label: Text(song.label),
              onPressed: () => showDocumentPage(context, song.documentId, widget.publication.mepsLanguage.languageId),
            ),
        ],
          ),
        ],
      ),
    );
  }
}
