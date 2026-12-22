import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/backup/auto_backup_page.dart';
import 'package:everary/features/predication/pages/agenda_page.dart';
import 'package:everary/features/predication/pages/letter_and_qr_page.dart';
import 'package:everary/features/predication/pages/preaching_timer_page.dart';
import 'package:everary/features/predication/pages/presentations_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart';
import 'package:everary/features/search/pages/search_page.dart';
import 'package:everary/features/settings/pages/lock_page.dart';
import 'package:everary/features/settings/pages/settings_page.dart';
import 'package:everary/features/settings/pages/themes_page.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/study/meeting_prep_page.dart';
import 'package:everary/features/study/memorize_page.dart';
import 'package:everary/features/study/reading_plan_page.dart';
import 'package:everary/features/study/study_stats_page.dart';
import 'package:everary/features/workship/pages/assembly_notes_page.dart';
import 'package:everary/features/workship/pages/assignments_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Fonctions accessibles par leur nom.
List<({String label, IconData icon, Widget Function() page})> _features() => [
  (label: i18n().rp_title, icon: JwIcons.bible, page: () => const ReadingPlanPage()),
  (label: i18n().mem_title, icon: JwIcons.star, page: () => const MemorizePage()),
  (label: i18n().col_title, icon: JwIcons.folder, page: () => const CollectionsPage()),
  (label: i18n().prep_title, icon: JwIcons.calendar_week, page: () => const MeetingPrepPage()),
  (label: i18n().stats_title, icon: JwIcons.chart_graph, page: () => const StudyStatsPage()),
  (label: i18n().tm_title, icon: JwIcons.stopwatch, page: () => const PreachingTimerPage()),
  (label: i18n().ag_title, icon: JwIcons.calendar, page: () => const AgendaPage()),
  (label: i18n().pr_title, icon: JwIcons.persons, page: () => const PresentationsPage()),
  (label: i18n().predication_territories_menu_title, icon: JwIcons.home, page: () => const TerritoryPage()),
  (label: i18n().predication_letters_menu_title, icon: JwIcons.envelope, page: () => const LettersAndQrPage()),
  (label: i18n().as_title, icon: JwIcons.microphone, page: () => const AssignmentsPage()),
  (label: i18n().an_title, icon: JwIcons.arena, page: () => const AssemblyNotesPage()),
  (label: i18n().theme_label, icon: JwIcons.gear, page: () => const ThemesPage()),
  (label: i18n().lock_title, icon: JwIcons.lock, page: () => const LockPage()),
  (label: i18n().bk_title, icon: JwIcons.arrow_circular_left_clock, page: () => const AutoBackupPage()),
  (label: i18n().action_settings, icon: JwIcons.gear, page: () => const SettingsPage()),
];

String _plain(String value) {
  const from = 'àâäéèêëîïôöùûüç';
  const to = 'aaaeeeeiioouuuc';
  var result = value.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    result = result.replaceAll(from[i], to[i]);
  }
  return result;
}

bool _open = false;

/// Recherche rapide (Ctrl+K) : un verset, une publication ou une fonction.
Future<void> showQuickSearch(BuildContext context) async {
  if (_open) return;
  _open = true;
  final action = await showDialog<VoidCallback>(context: context, builder: (_) => const _QuickSearch());
  _open = false;
  action?.call();
}

class _QuickSearch extends StatefulWidget {
  const _QuickSearch();

  @override
  State<_QuickSearch> createState() => _QuickSearchState();
}

class _QuickSearchState extends State<_QuickSearch> {
  String _query = '';

  List<({String title, IconData icon, VoidCallback run})> get _results {
    final query = _plain(_query.trim());
    final results = <({String title, IconData icon, VoidCallback run})>[];
    final ref = BibleRef.parse(_query);
    if (ref != null) {
      results.add((title: '${i18n().qs_verse} : ${ref.label}', icon: JwIcons.bible, run: ref.open));
    }
    for (final feature in _features()) {
      if (_plain(feature.label).contains(query)) {
        results.add((title: feature.label, icon: feature.icon, run: () => showPage(feature.page())));
      }
    }
    if (query.length > 1) {
      final publications = PublicationRepository()
          .getAllDownloadedPublications()
          .where((Publication p) => _plain('${p.getTitle()} ${p.keySymbol}').contains(query))
          .take(15);
      final rootContext = Navigator.of(context, rootNavigator: true).context;
      for (final publication in publications) {
        results.add((title: publication.getTitle(), icon: publication.category.icon, run: () => publication.showMenu(rootContext)));
      }
      results.add((
        title: i18n().qs_everywhere(_query.trim()),
        icon: JwIcons.magnifying_glass,
        run: () => showPage(SearchPage(query: _query.trim())),
      ));
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s12),
              child: TextField(
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(hintText: i18n().qs_hint, prefixIcon: const Icon(JwIcons.magnifying_glass)),
                onChanged: (value) => setState(() => _query = value),
                onSubmitted: (_) {
                  if (results.isNotEmpty) Navigator.pop(context, results.first.run);
                },
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final result in results)
                    ListTile(leading: Icon(result.icon), title: Text(result.title), onTap: () => Navigator.pop(context, result.run)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
