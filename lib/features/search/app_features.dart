import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/backup/auto_backup_page.dart';
import 'package:everary/features/predication/pages/agenda_page.dart';
import 'package:everary/features/predication/pages/letter_and_qr_page.dart';
import 'package:everary/features/predication/pages/preaching_timer_page.dart';
import 'package:everary/features/predication/pages/presentations_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart';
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

/// Fonctions accessibles par leur nom.
List<({String label, IconData icon, Widget Function() page})> appFeatures() => [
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

String plainSearch(String value) {
  const from = 'àâäéèêëîïôöùûüç';
  const to = 'aaaeeeeiioouuuc';
  var result = value.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    result = result.replaceAll(from[i], to[i]);
  }
  return result;
}
