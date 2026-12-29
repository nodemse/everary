import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:html/parser.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/verse_links.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/features/search/tabs/verse_cards.dart';
import 'package:everary/features/search/tabs/verse_study_section.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class VersesSearchTab extends StatefulWidget {
  final SearchPageController model;

  const VersesSearchTab({super.key, required this.model});

  @override
  _VersesSearchTabState createState() => _VersesSearchTabState();
}

class _VersesSearchTabState extends State<VersesSearchTab> {
  late final BibleRef? _reference = BibleRef.parse(widget.model.query);

  /// Texte des paragraphes déjà décodés : le décodage d'un article entier est lent.
  final Map<String, String> _paragraphs = {};

  String _paragraphHtml(Map<String, dynamic> item, Publication publication) {
    final begin = item['BeginPosition'];
    final end = item['EndPosition'];
    if (begin == null || end == null || item['Content'] == null) return '';
    return _paragraphs.putIfAbsent('${publication.hash}:${item['DocumentId']}:$begin', () {
      try {
        return utf8.decode(decodeBlobParagraph(item['Content'], publication.hash!).sublist(begin, end));
      } catch (_) {
        return '';
      }
    });
  }

  /// Le paragraphe, avec en couleur le lien biblique qui cite le verset cherché.
  Widget _paragraph(String html, TextStyle style) {
    final reference = _reference;
    final verse = reference?.verse;
    if (reference == null || verse == null) return Text(parse(html).body?.text ?? '', style: style);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text.rich(
      TextSpan(children: [
        for (final part in excerptAroundCitation(splitByCitation(html, reference.book, reference.chapter, verse)))
          TextSpan(
            text: part.text,
            style: part.cited
                ? TextStyle(
                    backgroundColor: isDark ? const Color(0x66FFB300) : const Color(0x80FFD54F),
                    fontWeight: FontWeight.w600)
                : null,
          ),
      ]),
      style: style,
    );
  }

  /// Une citation : la publication, l'article et le passage qui cite le verset.
  Widget _result(Map<String, dynamic> item) {
    final publication = item['publication'] as Publication;
    final html = _paragraphHtml(item, publication);
    if (html.isEmpty) return const SizedBox.shrink();
    final image = item['FilePath'] != null
        ? Image.file(File('${publication.path}/${item['FilePath']}'), fit: BoxFit.cover)
        : ImageCachedWidget(imageUrl: publication.imageSqr, icon: publication.category.icon, width: 44, height: 44);
    return VerseCard(
      onTap: () => showDocumentPage(
        context,
        item['MepsDocumentId'],
        publication.mepsLanguage.languageId,
        startParagraphId: item['ParagraphOrdinal'],
        endParagraphId: item['ParagraphOrdinal'],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VerseSource(
            title: '${item['DocumentTitle'] ?? ''}',
            subtitle: '${publication.getTitle()} · ${publication.year}',
            image: image,
          ),
          const SizedBox(height: AppSpacing.s10),
          _paragraph(html, const TextStyle(fontSize: 15, height: 1.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reference = _reference;
    return FutureBuilder<List<Map<String, dynamic>>?>(
      future: widget.model.fetchVerses(),
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState == ConnectionState.waiting;
        final results = snapshot.data ?? const <Map<String, dynamic>>[];
        final study = reference?.verse != null;
        if (!study && waiting) return getLoadingWidget(Theme.of(context).primaryColor);
        if (!study && results.isEmpty) return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
        return CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s12)),
            if (study) SliverToBoxAdapter(child: VerseStudySection(reference: reference!)),
            if (waiting)
              const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(AppSpacing.s16), child: LinearProgressIndicator())),
            if (results.isNotEmpty) SliverToBoxAdapter(child: VerseSectionTitle(i18n().search_verse_cited, count: results.length)),
            SliverList.builder(itemCount: results.length, itemBuilder: (context, index) => _result(results[index])),
          ],
        );
      },
    );
  }
}
