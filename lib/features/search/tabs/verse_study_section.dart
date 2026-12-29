import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:html/parser.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/jwpub/verse_study_queries.dart';
import 'package:everary/features/search/tabs/verse_cards.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Le verset cherché, ses notes d'étude et le guide de recherche, en tête de l'onglet « Versets ».
class VerseStudySection extends StatefulWidget {
  const VerseStudySection({super.key, required this.reference});

  final BibleRef reference;

  @override
  State<VerseStudySection> createState() => _VerseStudySectionState();
}

class _VerseStudySectionState extends State<VerseStudySection> {
  static const int _guidePreview = 4;

  late final Future<Map<String, dynamic>?> _study = fetchVerseStudy(context, {
    'bookNumber': widget.reference.book,
    'chapterNumber': widget.reference.chapter,
    'firstVerse': widget.reference.verse,
    'lastVerse': widget.reference.lastVerse,
  });

  late final Future<String> _text = widget.reference.text();
  final Set<int> _openNotes = {};
  bool _wholeGuide = false;

  /// Le verset lui-même, avec ce qu'on en fait le plus souvent.
  Widget _verse() => FutureBuilder<String>(
        future: _text,
        builder: (context, snapshot) {
          final text = snapshot.data ?? '';
          final shared = text.isEmpty ? widget.reference.label : '$text\n— ${widget.reference.label}';
          return VerseCard(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16, AppSpacing.s8, AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.reference.label,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Theme.of(context).primaryColor)),
                if (text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s8, right: AppSpacing.s8),
                    child: SelectableText(text, style: const TextStyle(fontSize: 17, height: 1.5)),
                  ),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => widget.reference.open(),
                      icon: const Icon(JwIcons.bible, size: 18),
                      label: Text(i18n().action_open),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: i18n().action_copy,
                      icon: const Icon(JwIcons.document_stack, size: 20),
                      onPressed: () => Clipboard.setData(ClipboardData(text: shared)),
                    ),
                    IconButton(
                      tooltip: i18n().action_share,
                      icon: const Icon(JwIcons.share, size: 20),
                      onPressed: () => SharePlus.instance.share(ShareParams(text: shared)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );

  static String _plain(Object? html) => (parseFragment('${html ?? ''}').text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

  void _openEntry(Map entry) {
    final document = entry['mepsDocumentId'] as int?;
    final language = entry['mepsLanguageId'] as int?;
    if (document == null || document < 0 || language == null) return;
    showDocumentPage(context, document, language,
        startParagraphId: entry['startParagraphId'] as int?, endParagraphId: entry['endParagraphId'] as int?);
  }

  /// Une note d'étude : quelques lignes, dépliables.
  Widget _note(int index, Map note) {
    final open = _openNotes.contains(index);
    final text = _plain(note['content']);
    return VerseCard(
      onTap: () => _openEntry(note),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VerseSource(title: '${note['publicationTitle'] ?? ''}', image: VerseSource.fromUrl(note['imageUrl'], JwIcons.bible)),
          const SizedBox(height: AppSpacing.s10),
          Text(text,
              maxLines: open ? null : 5,
              overflow: open ? null : TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, height: 1.45)),
          if (text.length > 220)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => setState(() => open ? _openNotes.remove(index) : _openNotes.add(index)),
                child: Text(open ? i18n().action_collapse : i18n().map_see_more),
              ),
            ),
        ],
      ),
    );
  }

  Widget _reference(Map item) {
    final excerpt = _plain(item['titleText']);
    final publication = _plain(item['subtitleText']);
    return VerseCard(
      onTap: () => _openEntry(item),
      child: VerseSource(title: excerpt, subtitle: publication, image: VerseSource.fromUrl(item['imageUrl'], JwIcons.book_stack)),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: _study,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final commentary = (data?['commentary'] as List? ?? const []).cast<Map>();
          final guide = [for (final group in data?['guide'] as List? ?? const []) ...((group as Map)['items'] as List).cast<Map>()];
          final done = snapshot.connectionState == ConnectionState.done;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _verse(),
              if (!done) const Padding(padding: EdgeInsets.all(AppSpacing.s16), child: LinearProgressIndicator()),
              if (commentary.isNotEmpty) ...[
                VerseSectionTitle(i18n().label_commentary, count: commentary.length),
                for (final (index, note) in commentary.indexed) _note(index, note),
              ],
              if (guide.isNotEmpty) ...[
                VerseSectionTitle(i18n().label_research_guide, count: guide.length),
                for (final item in _wholeGuide ? guide : guide.take(_guidePreview)) _reference(item),
                if (guide.length > _guidePreview)
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _wholeGuide = !_wholeGuide),
                      child: Text(_wholeGuide ? i18n().action_collapse : i18n().action_see_all),
                    ),
                  ),
              ],
              if (done && data != null && guide.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
                  child: Text(i18n().message_download_research_guide, style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          );
        },
      );
}
