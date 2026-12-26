import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/features/predication/pages/agenda_page.dart';
import 'package:everary/features/study/reading_plan.dart';
import 'package:everary/features/study/reading_plan_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Liens internes « everary://… » portés par les notifications.
abstract final class EveraryLinks {
  static const String scheme = 'everary://';
  static const String reading = '${scheme}reading';
  static const String agenda = '${scheme}agenda';

  static Future<void> open(String link) async {
    if (link == agenda) {
      showPage(const AgendaPage());
      return;
    }
    if (link == reading) await _continueReading();
  }

  /// Ouvre directement le texte biblique là où la lecture doit continuer.
  static Future<void> _continueReading() async {
    // Démarrage à froid depuis la notification : la Bible se charge après l'interface
    final deadline = DateTime.now().add(const Duration(seconds: 30));
    while (BibleRef.bible() == null && DateTime.now().isBefore(deadline)) {
      await Future.delayed(const Duration(milliseconds: 300));
    }
    final plan = await ReadingPlan.current();
    final personal = await PersonalReading.load();
    // La plus récemment utilisée des deux lectures
    if (personal != null &&
        (plan == null || (personal.item.lastModified ?? '').compareTo(plan.item.lastModified ?? '') > 0)) {
      if (!await personal.next.open()) showPage(const ReadingPlanPage());
      return;
    }
    if (plan != null) {
      final next = plan.nextDay;
      if (next == null || !await plan.openDay(next)) showPage(ReadingPlanDetailPage(guid: plan.item.guid));
      return;
    }
    // Sans programme : le dernier chapitre lu
    final last = (await HistoryDatabase().loadAllHistory(null))
        .where((h) => h['Type'] == 'chapter' && h['BookNumber'] != null && h['ChapterNumber'] != null)
        .firstOrNull;
    if (last != null && await BibleRef(last['BookNumber'] as int, last['ChapterNumber'] as int).open()) return;
    showPage(const ReadingPlanPage());
  }
}
