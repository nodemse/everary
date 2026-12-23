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
    if (link != reading) return;
    final plan = await ReadingPlan.current();
    final personal = await PersonalReading.load();
    // La plus récemment utilisée des deux lectures
    if (personal != null &&
        (plan == null || (personal.item.lastModified ?? '').compareTo(plan.item.lastModified ?? '') > 0)) {
      showPage(const ReadingPlanPage());
      await personal.next.open();
      return;
    }
    if (plan == null) {
      showPage(const ReadingPlanPage());
      return;
    }
    showPage(ReadingPlanDetailPage(guid: plan.item.guid));
    final next = plan.nextDay;
    if (next != null) await plan.openDay(next);
  }
}
