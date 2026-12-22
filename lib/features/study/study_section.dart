import 'package:material_ui/material_ui.dart';

import 'package:everary/features/study/study_stats_page.dart';
import 'package:everary/features/study/meeting_prep_page.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/study/memorize_page.dart';
import 'package:everary/features/study/reading_plan_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Outils d'étude de la page « Personnel ».
class StudySection extends StatelessWidget {
  const StudySection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EverarySectionTitle(i18n().study_section),
        EveraryTile(title: i18n().rp_title, subtitle: i18n().rp_subtitle, icon: JwIcons.bible, onTap: () => showPage(const ReadingPlanPage())),
        EveraryTile(title: i18n().mem_title, subtitle: i18n().mem_subtitle, icon: JwIcons.star, onTap: () => showPage(const MemorizePage())),
        EveraryTile(title: i18n().col_title, subtitle: i18n().col_subtitle, icon: JwIcons.folder, onTap: () => showPage(const CollectionsPage())),
        EveraryTile(title: i18n().prep_title, subtitle: i18n().prep_subtitle, icon: JwIcons.calendar_week, onTap: () => showPage(const MeetingPrepPage())),
        EveraryTile(title: i18n().stats_title, subtitle: i18n().stats_subtitle, icon: JwIcons.chart_graph, onTap: () => showPage(const StudyStatsPage())),
      ],
    );
  }
}
