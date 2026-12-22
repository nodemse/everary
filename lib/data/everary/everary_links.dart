import 'package:everary/features/study/reading_plan.dart';
import 'package:everary/features/study/reading_plan_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Liens internes « everary://… » portés par les notifications.
abstract final class EveraryLinks {
  static const String scheme = 'everary://';
  static const String reading = '${scheme}reading';

  static Future<void> open(String link) async {
    if (link != reading) return;
    final plan = await ReadingPlan.current();
    if (plan == null) {
      showPage(const ReadingPlanPage());
      return;
    }
    showPage(ReadingPlanDetailPage(guid: plan.item.guid));
    final next = plan.nextDay;
    if (next != null) await plan.openDay(next);
  }
}
