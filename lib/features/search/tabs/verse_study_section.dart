import 'package:material_ui/material_ui.dart';
import 'package:html/parser.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/jwpub/verse_study_queries.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Notes d'étude et guide de recherche du verset cherché, en tête de l'onglet « Versets ».
class VerseStudySection extends StatefulWidget {
  const VerseStudySection({super.key, required this.reference});

  final BibleRef reference;

  @override
  State<VerseStudySection> createState() => _VerseStudySectionState();
}

class _VerseStudySectionState extends State<VerseStudySection> {
  late final Future<Map<String, dynamic>?> _study = fetchVerseStudy(context, {
    'bookNumber': widget.reference.book,
    'chapterNumber': widget.reference.chapter,
    'firstVerse': widget.reference.verse,
    'lastVerse': widget.reference.lastVerse,
  });

  late final Future<String> _text = widget.reference.text();

  /// Le verset lui-même ; le toucher l'ouvre dans la Bible.
  Widget _verse() => FutureBuilder<String>(
        future: _text,
        builder: (context, snapshot) => ListTile(
          title: Text(widget.reference.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          subtitle: (snapshot.data ?? '').isEmpty ? null : Text(snapshot.data!, style: const TextStyle(fontSize: 15, height: 1.4)),
          onTap: () => widget.reference.open(),
        ),
      );

  static String _plain(Object? html) => (parseFragment('${html ?? ''}').text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

  Widget _entry(Map entry, {required String title, String subtitle = ''}) => ListTile(
        title: Text(title, maxLines: 6, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
        subtitle: subtitle.isEmpty ? null : Text(subtitle, style: const TextStyle(fontSize: 12)),
        onTap: () {
          final document = entry['mepsDocumentId'] as int?;
          final language = entry['mepsLanguageId'] as int?;
          if (document == null || document < 0 || language == null) return;
          showDocumentPage(context, document, language,
              startParagraphId: entry['startParagraphId'] as int?, endParagraphId: entry['endParagraphId'] as int?);
        },
      );

  Widget _group(String title, List<Widget> children) => children.isEmpty
      ? const SizedBox.shrink()
      : ExpansionTile(
          title: Text('$title (${children.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          children: children,
        );

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: _study,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(padding: EdgeInsets.all(AppSpacing.s16), child: LinearProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null) return _verse();
          final commentary = (data['commentary'] as List).cast<Map>();
          final guide = [for (final group in data['guide'] as List) ...((group as Map)['items'] as List).cast<Map>()];
          return Column(
            children: [
              _verse(),
              _group(i18n().label_commentary, [
                for (final note in commentary) _entry(note, title: _plain(note['content']), subtitle: '${note['publicationTitle'] ?? ''}'),
              ]),
              _group(i18n().label_research_guide, [
                for (final item in guide) _entry(item, title: _plain(item['titleText']), subtitle: _plain(item['subtitleText'])),
              ]),
              if (guide.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
                  child: Text(i18n().message_download_research_guide, style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          );
        },
      );
}
