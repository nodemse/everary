import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/app/services/config/settings_service.dart';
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
import 'package:everary/shared/widgets/empty_message.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

typedef _Recent = ({String title, String subtitle, IconData icon, VoidCallback open});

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
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: InkWell(
            onTap: () => showPage(const StudyPage()),
            child: Row(
              children: [
                Flexible(
                  child: Text(i18n().study_section, style: tabSectionTitleStyle(context)),
                ),
                const SizedBox(width: AppSpacing.s8),
                Icon(JwIcons.chevron_right, color: tabSectionChevronColor(context), size: 24),
              ],
            ),
          ),
        ),
        if (!_loaded) TileSkeletons(box: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : 46),
        if (_loaded && _recent.isEmpty) buildEmptyMessage(context, JwIcons.bible, i18n().study_empty),
        for (final item in _recent)
          EveraryTile(dense: true, padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8), title: item.title, subtitle: item.subtitle, icon: item.icon, onTap: item.open),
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
          EveraryTile(title: i18n().rp_title, subtitle: i18n().rp_subtitle, icon: JwIcons.bible, onTap: () => showPage(const ReadingPlanPage())),
          EveraryTile(title: i18n().plan_title, subtitle: i18n().plan_subtitle, icon: JwIcons.checklist, onTap: () => showPage(const CollectionsPage(plans: true))),
          EveraryTile(title: i18n().mem_title, subtitle: i18n().mem_subtitle, icon: JwIcons.star, onTap: () => showPage(const MemorizePage())),
          EveraryTile(title: i18n().stats_title, subtitle: i18n().stats_subtitle, icon: JwIcons.chart_graph, onTap: () => showPage(const StudyStatsPage())),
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: InkWell(
                onTap: () => showPage(const CollectionsPage()),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(i18n().col_title, style: tabSectionTitleStyle(context))),
                    const SizedBox(width: AppSpacing.s8),
                    Icon(JwIcons.chevron_right, color: tabSectionChevronColor(context), size: 24),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: i18n().col_new,
              icon: Icon(JwIcons.plus, color: Theme.of(context).primaryColor, size: 25),
              onPressed: () => createCollection(context),
            ),
          ],
        ),
        if (!_loaded) TileSkeletons(box: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : 46, count: 1),
        if (_loaded && _collections.isEmpty)
          buildEmptyMessage(context, JwIcons.checklist, i18n().col_empty)
        else
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s8),
            child: Wrap(spacing: 6, runSpacing: 6, children: [for (final collection in _collections.take(10)) CollectionChip(collection)]),
          ),
      ],
    );
  }
}
