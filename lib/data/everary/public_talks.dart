import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';

/// Discours publics programmés, un par semaine, gardés dans les données de l'utilisateur.
abstract final class PublicTalks {
  /// Lundi de la semaine de [date] : la clé sous laquelle le discours est rangé.
  static String weekKey(DateTime date) {
    final monday = DateTime(date.year, date.month, date.day - (date.weekday - 1));
    return monday.toIso8601String().substring(0, 10);
  }

  static Future<EveraryItem?> of(DateTime date) async {
    final week = weekKey(date);
    final items = await EveraryStore.instance.list(EveraryTypes.publicTalk, fromDate: week, toDate: week);
    return items.firstOrNull;
  }

  static Future<void> set(DateTime date, {required int mepsDocumentId, required String title}) async {
    final item = await of(date) ?? EveraryItem(type: EveraryTypes.publicTalk, date: weekKey(date));
    item.data = {'documentId': mepsDocumentId, 'title': title};
    await EveraryStore.instance.save(item);
  }

  static Future<void> remove(DateTime date) async {
    final item = await of(date);
    if (item != null) await EveraryStore.instance.delete(item.guid);
  }
}
