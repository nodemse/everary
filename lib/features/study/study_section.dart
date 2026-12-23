import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/study/meeting_prep_page.dart';
import 'package:everary/features/study/memorize_page.dart';
import 'package:everary/features/study/reading_plan.dart';
import 'package:everary/features/study/reading_plan_page.dart';
import 'package:everary/features/study/study_stats_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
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

  @override
  void initState() {
    super.initState();
    EveraryStore.instance.addListener(_load);
    HistoryDatabase.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    EveraryStore.instance.removeListener(_load);
    HistoryDatabase.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final recent = <_Recent>[];
    try {
      final history = await HistoryDatabase().loadAllHistory(null);
      final last = history.where((e) => const {'chapter', 'document'}.contains(e['Type'])).firstOrNull;
      if (last != null) {
        recent.add((
          title: '${last['DisplayTitle'] ?? ''}',
          subtitle: i18n().resume_title,
          icon: last['Type'] == 'chapter' ? JwIcons.bible : JwIcons.document,
          open: () => HistoryDatabase.openHistoryItem(context, last),
        ));
      }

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

      final collections = await EveraryStore.instance.list(EveraryTypes.collection);
      if (collections.isNotEmpty) {
        final collection = collections.reduce((a, b) => (a.lastModified ?? '').compareTo(b.lastModified ?? '') >= 0 ? a : b);
        recent.add((
          title: collection.text('name'),
          subtitle: i18n().col_title,
          icon: JwIcons.folder,
          open: () => showPage(const CollectionsPage()),
        ));
      }
    } catch (_) {}
    if (mounted) setState(() => _recent = recent);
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
          EveraryTile(title: i18n().mem_title, subtitle: i18n().mem_subtitle, icon: JwIcons.star, onTap: () => showPage(const MemorizePage())),
          EveraryTile(title: i18n().col_title, subtitle: i18n().col_subtitle, icon: JwIcons.folder, onTap: () => showPage(const CollectionsPage())),
          EveraryTile(title: i18n().prep_title, subtitle: i18n().prep_subtitle, icon: JwIcons.calendar_week, onTap: () => showPage(const MeetingPrepPage())),
          EveraryTile(title: i18n().stats_title, subtitle: i18n().stats_subtitle, icon: JwIcons.chart_graph, onTap: () => showPage(const StudyStatsPage())),
        ],
      ),
    );
  }
}
