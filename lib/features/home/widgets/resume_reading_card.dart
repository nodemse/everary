import 'package:everary/features/settings/personalization.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/home/widgets/favorite_document_cover.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/features/home/widgets/whats_new_item_widget.dart';
import 'package:everary/features/home/widgets/whats_new_section.dart' show kWhatsNewMaxWidth;
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Section de l'accueil : la dernière lecture, présentée comme une publication (couverture et titres).
class ResumeReadingSection extends StatefulWidget {
  const ResumeReadingSection({super.key});

  @override
  State<ResumeReadingSection> createState() => _ResumeReadingSectionState();
}

class _ResumeReadingSectionState extends State<ResumeReadingSection> {
  List<Map<String, dynamic>> _history = const [];

  @override
  void initState() {
    super.initState();
    HistoryDatabase.changes.addListener(_load);
    // La base s'ouvre pendant le démarrage : nouvelle tentative quand le catalogue est prêt
    CatalogDatabase().ready.addListener(_load);
    _load();
    Future.delayed(const Duration(milliseconds: 500), _load);
  }

  @override
  void dispose() {
    HistoryDatabase.changes.removeListener(_load);
    CatalogDatabase().ready.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    try {
      final history = await HistoryDatabase().loadAllHistory(null);
      if (mounted) setState(() => _history = history.take(10).toList());
    } catch (_) {
      // Base pas encore ouverte : le rappel suivant affichera la section
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = _history.take(Personalization.resumeCount);
    if (recent.isEmpty) return const SizedBox.shrink();
    final double padding = AppDimensions.getContentPadding();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => showPage(const HistoryPage()),
            child: HomeSectionTitleRow(text: i18n().resume_title),
          ),
          const SizedBox(height: AppSpacing.s4),
          for (final last in recent) HistoryFeedItem(key: ValueKey('${last['HistoryId']}|${last['LastVisited']}'), item: last),
        ],
      ),
    );
  }
}

/// « Tout voir » : l'historique complet, présenté comme les Nouveautés.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Map<String, dynamic>>? _history;

  @override
  void initState() {
    super.initState();
    HistoryDatabase.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    HistoryDatabase.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    var history = <Map<String, dynamic>>[];
    try {
      history = await HistoryDatabase().loadAllHistory(null);
    } catch (_) {}
    if (mounted) setState(() => _history = history);
  }

  @override
  Widget build(BuildContext context) {
    return SearchablePage(title: i18n().action_history, body: _buildList);
  }

  Widget _buildList(BuildContext context, String query) {
    final all = _history;
    if (all == null) return getLoadingWidget(Theme.of(context).primaryColor);
    final history = query.isEmpty
        ? all
        : [
            for (final item in all)
              if (normalize('${item['DisplayTitle'] ?? ''} ${item['PublicationTitle'] ?? ''} ${item['PublicationIssueTitle'] ?? ''}').contains(query)) item,
          ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kWhatsNewMaxWidth),
        child: ListView.builder(
          padding: EdgeInsets.all(AppDimensions.getContentPadding()),
          itemCount: history.length,
          itemBuilder: (context, index) {
            final item = history[index];
            return Directionality(
              key: ValueKey('${item['HistoryId']}|${item['LastVisited']}'),
              textDirection: item['IsRTL'] == 1 ? TextDirection.rtl : TextDirection.ltr,
              child: HistoryFeedItem(item: item),
            );
          },
        ),
      ),
    );
  }
}

/// Une lecture de l'historique : la ligne des Nouveautés (image, menu, nuage), qui rouvre
/// à l'endroit où l'on s'était arrêté.
class HistoryFeedItem extends StatefulWidget {
  const HistoryFeedItem({super.key, required this.item});

  final Map<String, dynamic> item;

  @override
  State<HistoryFeedItem> createState() => _HistoryFeedItemState();
}

class _HistoryFeedItemState extends State<HistoryFeedItem> {
  Publication? _publication;
  Media? _media;
  /// Image propre au document (publication téléchargée), comme dans les favoris.
  String? _documentImage;

  @override
  void initState() {
    super.initState();
    CatalogDatabase().ready.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    CatalogDatabase().ready.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final last = widget.item;
    Publication? publication;
    Media? media;
    String? documentImage;
    try {
      if (last['Type'] == 'video' || last['Type'] == 'audio') {
        media = await MediatorDatabase().getMediaItem(
          keySymbol: last['KeySymbol'] as String?,
          track: last['Track'] as int?,
          documentId: last['DocumentId'] as int?,
          issueTagNumber: last['IssueTagNumber'] as int?,
          mepsLanguage: last['MepsLanguageId'] as int?,
          isVideo: last['Type'] == 'video',
        );
      } else if (last['KeySymbol'] != null) {
        publication = await CatalogDatabase().searchPub(last['KeySymbol'] as String, (last['IssueTagNumber'] as int?) ?? 0, last['MepsLanguageId'] as int);
        final documentId = last['DocumentId'] as int?;
        if (last['Type'] == 'document' && publication != null && documentId != null) {
          documentImage = await resolveDocumentImagePath(publication, documentId);
        }
      }
    } catch (_) {
      // Sans catalogue, la ligne garde son icône
    }
    if (mounted) {
      setState(() {
        _publication = publication;
        _media = media;
        _documentImage = documentImage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = widget.item;
    final visited = DateTime.tryParse('${last['LastVisited'] ?? ''}');
    final String ago = visited == null ? '' : timeAgo(visited);
    void open() => HistoryDatabase.openHistoryItem(context, last);

    final media = _media;
    if (media != null) return WhatsNewMediaItem(media: media, ago: ago, onTap: open, fallbackImage: last['ImageUrl'] as String?);

    final String publicationTitle = '${last['PublicationIssueTitle'] ?? ''}'.isNotEmpty
        ? '${last['PublicationIssueTitle']}'
        : '${last['PublicationTitle'] ?? ''}';
    final bool isDocument = last['Type'] == 'document';

    return WhatsNewItemWidget(
      ago: ago,
      onTap: open,
      item: WhatsNewItem(
        contextTitle: publicationTitle.toUpperCase(),
        title: '${last['DisplayTitle'] ?? ''}',
        description: '',
        timestamp: '${last['LastVisited'] ?? ''}',
        languageSymbol: '${last['LanguageSymbol'] ?? ''}',
        keySymbol: isDocument ? '${last['KeySymbol'] ?? ''}' : '',
        issueTagNumber: (last['IssueTagNumber'] as int?) ?? 0,
        mepsDocumentId: isDocument ? last['DocumentId'] as int? : null,
        type: isDocument ? 'PublicationArticle' : '',
        imageNameFragment: '',
        imageOverride: _documentImage ?? _publication?.imageSqr ?? (last['ImageUrl'] as String?) ?? '',
      ),
    );
  }
}
