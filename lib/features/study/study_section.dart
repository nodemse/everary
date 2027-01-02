import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/study/memorize_page.dart';
import 'package:everary/features/study/reading_plan.dart';
import 'package:everary/features/study/reading_plan_page.dart';
import 'package:everary/features/study/study_stats_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/jw_card_grid.dart';

typedef _Recent = ({String title, String subtitle, IconData icon, VoidCallback open});

List<_Recent> get _studyTools => [
  (title: i18n().rp_title, subtitle: i18n().rp_subtitle, icon: JwIcons.bible, open: () => showPage(const ReadingPlanPage())),
  (title: i18n().plan_title, subtitle: i18n().plan_subtitle, icon: JwIcons.checklist, open: () => showPage(const CollectionsPage(plans: true))),
  (title: i18n().mem_title, subtitle: i18n().mem_subtitle, icon: JwIcons.star, open: () => showPage(const MemorizePage())),
  (title: i18n().stats_title, subtitle: i18n().stats_subtitle, icon: JwIcons.chart_graph, open: () => showPage(const StudyStatsPage())),
];

/// « Étude personnelle » sur la page Personnel : seulement ce qui a été vu ou fait en dernier.
class StudySection extends StatefulWidget {
  const StudySection({super.key});

  @override
  State<StudySection> createState() => _StudySectionState();
}

class _StudySectionState extends State<StudySection> {
  List<_Recent> _recent = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    EveraryStore.instance.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    EveraryStore.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final recent = <_Recent>[];
    try {
      final personal = await PersonalReading.load();
      if (personal != null) {
        recent.add((title: personal.next.label, subtitle: i18n().rp_personal, icon: JwIcons.bible, open: () => personal.next.open()));
      }

      final plan = await ReadingPlan.current();
      final next = plan?.todayLabel;
      if (plan != null && next != null) {
        recent.add((title: next, subtitle: plan.name, icon: JwIcons.bible_quote, open: () => showPage(ReadingPlanDetailPage(guid: plan.item.guid))));
      }

      final cards = await EveraryStore.instance.list(EveraryTypes.memoryCard);
      if (cards.isNotEmpty) {
        final card = cards.reduce((a, b) => (a.lastModified ?? '').compareTo(b.lastModified ?? '') >= 0 ? a : b);
        recent.add((
          title: BibleRef.fromKey(card.text('ref'))?.label ?? card.text('ref'),
          subtitle: i18n().mem_title,
          icon: JwIcons.star,
          open: () => showPage(const MemorizePage()),
        ));
      }

      final all = await EveraryStore.instance.list(EveraryTypes.collection);
      // Prochaine étape du plan d'étude personnel
      for (final studyPlan in all.where((c) => c.data['plan'] == true)) {
        final entries = await EveraryStore.instance.list(EveraryTypes.collectionEntry, parent: studyPlan.guid);
        final pending = entries.where((e) => e.data['done'] != true).firstOrNull;
        if (pending == null) continue;
        final title = pending.text('title');
        recent.add((
          title: title.isEmpty ? studyPlan.text('name') : title,
          subtitle: studyPlan.text('name'),
          icon: JwIcons.checklist,
          open: () => showPage(CollectionPage(guid: studyPlan.guid)),
        ));
        break;
      }

    } catch (_) {}
    if (mounted) {
      setState(() {
        _recent = recent;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Même en-tête que « Notes et Catégories »
        TabSectionHeader(title: i18n().study_section, onSeeAll: () => showPage(const StudyPage())),
        const SizedBox(height: AppSpacing.s8),
        JwCardGrid(
          children: [
            for (final tool in _studyTools) JwMenuCard(icon: tool.icon, title: tool.title, subtitle: tool.subtitle, onTap: tool.open),
          ],
        ),
        // En dessous : ce qui a été vu ou fait en dernier
        if (!_loaded) TileSkeletons(box: AppDimensions.thumbnailSize()),
        if (_recent.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s16),
          const Text('Reprendre', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.s8),
          JwCardGrid(
            children: [
              for (final item in _recent) JwMenuCard(icon: item.icon, title: item.title, subtitle: item.subtitle, onTap: item.open),
            ],
          ),
        ],
      ],
    );
  }
}

/// Tous les outils d'étude.
class StudyPage extends StatelessWidget {
  const StudyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().study_section,
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
        children: [
          for (final tool in _studyTools) EveraryTile(title: tool.title, subtitle: tool.subtitle, icon: tool.icon, onTap: tool.open),
        ],
      ),
    );
  }
}

/// « Collections d'étude » a sa propre section sur la page Personnel.
class CollectionsSection extends StatefulWidget {
  const CollectionsSection({super.key});

  @override
  State<CollectionsSection> createState() => _CollectionsSectionState();
}

class _CollectionsSectionState extends State<CollectionsSection> {
  List<EveraryItem> _collections = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    EveraryStore.instance.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    EveraryStore.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    var collections = <EveraryItem>[];
    try {
      final all = await EveraryStore.instance.list(EveraryTypes.collection);
      collections = all.where((c) => c.data['plan'] != true).toList()
        ..sort((a, b) => (b.lastModified ?? '').compareTo(a.lastModified ?? ''));
    } catch (_) {}
    if (mounted) {
      setState(() {
        _collections = collections;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Même en-tête que « Notes et Catégories », avec l'ajout direct
        TabSectionHeader(
          title: i18n().col_title,
          onSeeAll: () => showPage(const CollectionsPage()),
          actions: [
            IconButton(
              tooltip: i18n().col_new,
              icon: Icon(JwIcons.plus, color: Theme.of(context).primaryColor, size: 22),
              onPressed: () => createCollection(context),
            ),
          ],
        ),
        if (!_loaded) TileSkeletons(box: AppDimensions.thumbnailSize(), count: 1),
        if (_loaded && _collections.isEmpty)
          EmptySection(message: i18n().col_empty, label: i18n().col_new, icon: JwIcons.plus, onPressed: () => createCollection(context))
        else
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s8),
            child: Wrap(spacing: 6, runSpacing: 6, children: [for (final collection in _collections.take(10)) CollectionChip(collection)]),
          ),
      ],
    );
  }
}
