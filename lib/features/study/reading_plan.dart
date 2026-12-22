import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/i18n/i18n.dart';

const List<int> bibleChapterCounts = [
  50, 40, 27, 36, 34, 24, 21, 4, 31, 24, 22, 25, 29, 36, 10, 13, 10, 42, 150, 31, 12, 8, 66, 52, 5, 48, 12, 14, 3, 9,
  1, 4, 7, 3, 3, 3, 2, 14, 4, 28, 16, 24, 21, 28, 16, 16, 13, 6, 6, 4, 4, 5, 3, 6, 4, 3, 1, 13, 5, 5, 3, 5, 1, 1, 1, 22,
];

List<int> _range(int from, int to) => [for (var b = from; b <= to; b++) b];

const List<int> _chronologicalBooks = [
  1, 18, 2, 3, 4, 5, 6, 7, 8, 9, 10, 19, 13, 11, 22, 20, 21, 14, 12, 32, 29, 30, 28, 23, 33, 34, 35, 36, 24, 25, 31, 26,
  27, 15, 17, 37, 38, 16, 39, 40, 41, 42, 43, 44, 59, 48, 52, 53, 46, 47, 45, 49, 51, 57, 50, 54, 56, 60, 58, 55, 61,
  65, 66, 62, 63, 64,
];

/// Programmes intégrés : livres lus dans l'ordre et durée en jours.
final Map<String, ({List<int> books, int days})> builtInPlans = {
  'canonical': (books: _range(1, 66), days: 365),
  'chrono': (books: _chronologicalBooks, days: 365),
  'nt': (books: _range(40, 66), days: 180),
  'gospels': (books: _range(40, 43), days: 30),
  'wisdom': (books: [19, 20], days: 90),
};

String builtInPlanName(String id) => switch (id) {
  'canonical' => i18n().rp_canonical,
  'chrono' => i18n().rp_chrono,
  'nt' => i18n().rp_nt,
  'gospels' => i18n().rp_gospels,
  'wisdom' => i18n().rp_wisdom,
  _ => i18n().rp_custom,
};

class ReadingPlan {
  ReadingPlan(this.item);
  final EveraryItem item;

  String get name => item.text('name');
  bool get active => item.status == 1;
  List<int> get books => item.list<num>('books').map((e) => e.toInt()).toList();
  int get days => item.integer('days', 1);
  Set<int> get done => item.list<num>('done').map((e) => e.toInt()).toSet();

  late final List<({int book, int chapter})> _chapters = [
    for (final book in books)
      for (var chapter = 1; chapter <= bibleChapterCounts[book - 1]; chapter++) (book: book, chapter: chapter),
  ];

  /// Chapitres à lire le jour [day] (à partir de 0).
  List<({int book, int chapter})> chaptersOf(int day) =>
      _chapters.sublist(day * _chapters.length ~/ days, (day + 1) * _chapters.length ~/ days);

  String label(int day) {
    final names = BibleCluesInfo().bibleBookNames;
    final groups = <({int book, int first, int last})>[];
    for (final c in chaptersOf(day)) {
      if (groups.isNotEmpty && groups.last.book == c.book) {
        groups.last = (book: c.book, first: groups.last.first, last: c.chapter);
      } else {
        groups.add((book: c.book, first: c.chapter, last: c.chapter));
      }
    }
    return groups.map((g) {
      final name = names.length >= g.book ? names[g.book - 1].standardBookName : '${g.book}';
      if (bibleChapterCounts[g.book - 1] == 1) return name;
      return g.first == g.last ? '$name ${g.first}' : '$name ${g.first}-${g.last}';
    }).join(', ');
  }

  /// Premier jour non lu ; null quand le plan est terminé.
  int? get nextDay {
    final read = done;
    for (var day = 0; day < days; day++) {
      if (!read.contains(day)) return day;
    }
    return null;
  }

  /// Jours d'avance (positif) ou de retard (négatif) par rapport au calendrier.
  int get balance {
    final start = item.dateTime ?? DateTime.now();
    final now = DateTime.now();
    final elapsed = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    return done.length - elapsed.clamp(0, days);
  }

  Future<void> toggle(int day, [bool? value]) async {
    final read = done;
    if (value ?? !read.contains(day)) {
      read.add(day);
    } else {
      read.remove(day);
    }
    item.data['done'] = read.toList()..sort();
    await EveraryStore.instance.save(item);
  }

  Future<bool> openDay(int day) {
    final first = chaptersOf(day).first;
    return BibleRef(first.book, first.chapter).open();
  }

  static Future<List<ReadingPlan>> all() async =>
      (await EveraryStore.instance.list(EveraryTypes.readingPlan)).map(ReadingPlan.new).toList();

  static Future<ReadingPlan?> current() async {
    final plans = await all();
    return plans.where((p) => p.active).firstOrNull ?? plans.firstOrNull;
  }

  Future<void> activate() async {
    for (final plan in await all()) {
      final status = plan.item.guid == item.guid ? 1 : 0;
      if (plan.item.status != status) {
        plan.item.status = status;
        await EveraryStore.instance.save(plan.item);
      }
    }
    item.status = 1;
  }

  static Future<ReadingPlan> create({required String name, required List<int> books, required int days, required String start}) async {
    final plan = ReadingPlan(
      EveraryItem(
        type: EveraryTypes.readingPlan,
        date: start,
        data: {'name': name, 'books': books, 'days': days, 'done': <int>[]},
      ),
    );
    await EveraryStore.instance.save(plan.item);
    await plan.activate();
    return plan;
  }
}
