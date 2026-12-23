import 'package:intl/intl.dart';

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

/// Programmes intégrés : livres lus dans l'ordre et durée proposée (modifiable).
final Map<String, ({List<int> books, int days})> builtInPlans = {
  'canonical': (books: _range(1, 66), days: 365),
  'chrono': (books: _chronologicalBooks, days: 365),
  'six_months': (books: _range(1, 66), days: 180),
  'two_years': (books: _range(1, 66), days: 730),
  'ninety': (books: _range(1, 66), days: 90),
  'hebrew': (books: _range(1, 39), days: 365),
  'nt': (books: _range(40, 66), days: 180),
  'gospels': (books: _range(40, 43), days: 30),
  'gospels_acts': (books: _range(40, 44), days: 60),
  'acts': (books: [44], days: 14),
  'paul': (books: _range(45, 58), days: 60),
  'letters': (books: _range(59, 65), days: 14),
  'revelation': (books: [66], days: 14),
  'genesis': (books: [1], days: 30),
  'pentateuch': (books: _range(1, 5), days: 60),
  'history': (books: _range(6, 17), days: 90),
  'kings': (books: _range(9, 14), days: 60),
  'job': (books: [18], days: 21),
  'psalms': (books: [19], days: 75),
  'proverbs': (books: [20], days: 31),
  'wisdom': (books: [19, 20], days: 90),
  'poetry': (books: _range(18, 22), days: 90),
  'major_prophets': (books: _range(23, 27), days: 60),
  'minor_prophets': (books: _range(28, 39), days: 30),
  'prophets': (books: _range(23, 39), days: 90),
};

String builtInPlanName(String id) => switch (id) {
  'canonical' => i18n().rp_canonical,
  'chrono' => i18n().rp_chrono,
  'six_months' => i18n().rp_six_months,
  'two_years' => i18n().rp_two_years,
  'ninety' => i18n().rp_ninety,
  'hebrew' => i18n().rp_hebrew,
  'nt' => i18n().rp_nt,
  'gospels' => i18n().rp_gospels,
  'gospels_acts' => i18n().rp_gospels_acts,
  'acts' => i18n().rp_acts,
  'paul' => i18n().rp_paul,
  'letters' => i18n().rp_letters,
  'revelation' => i18n().rp_revelation,
  'genesis' => i18n().rp_genesis,
  'pentateuch' => i18n().rp_pentateuch,
  'history' => i18n().rp_history,
  'kings' => i18n().rp_kings,
  'job' => i18n().rp_job,
  'psalms' => i18n().rp_psalms,
  'proverbs' => i18n().rp_proverbs,
  'wisdom' => i18n().rp_wisdom,
  'poetry' => i18n().rp_poetry,
  'major_prophets' => i18n().rp_major_prophets,
  'minor_prophets' => i18n().rp_minor_prophets,
  'prophets' => i18n().rp_prophets,
  _ => i18n().rp_custom,
};

/// Durée d'un plan d'après la quantité voulue : un nombre de jours, ou des chapitres par jour.
/// Jamais plus de jours que de chapitres.
int planDays(List<int> books, {required bool perDay, required int amount}) {
  final chapters = books.fold<int>(0, (sum, b) => sum + bibleChapterCounts[b - 1]);
  final value = amount < 1 ? 1 : amount;
  return (perDay ? (chapters / value).ceil() : value).clamp(1, chapters);
}

/// Lecture personnelle, sans calendrier : on repart toujours du verset qui suit le dernier lu.
class PersonalReading {
  PersonalReading(this.item);
  final EveraryItem item;

  static const String _guid = 'personal-reading';

  BibleRef get next => BibleRef(item.integer('book', 1), item.integer('chapter', 1), item.integer('verse', 1));

  static Future<PersonalReading?> load() async {
    final item = await EveraryStore.instance.get(_guid);
    return item == null ? null : PersonalReading(item);
  }

  /// La prochaine lecture commencera à [ref].
  static Future<void> startAt(BibleRef ref) async {
    final item = await EveraryStore.instance.get(_guid) ?? EveraryItem(guid: _guid, type: EveraryTypes.personalReading);
    item.date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    item.data.addAll({'book': ref.book, 'chapter': ref.chapter, 'verse': ref.verse ?? 1});
    await EveraryStore.instance.save(item);
  }

  /// Lecture terminée sur [last] : reprise au verset suivant, au chapitre suivant s'il le faut.
  static Future<BibleRef> finishAt(BibleRef last) async {
    var next = BibleRef(last.book, last.chapter, (last.verse ?? 1) + 1);
    try {
      final info = BibleCluesInfo();
      final segments = await info.getBibleVerseId(last.book, last.chapter, last.verse ?? 1);
      final id = segments['NWTR']?['start'] ?? 0;
      final following = id > 0 ? await info.getVerseCoordinates(id + 1) : null;
      if (following != null) next = BibleRef(following.book, following.chapter, following.verse < 1 ? 1 : following.verse);
    } catch (_) {}
    await startAt(next);
    return next;
  }
}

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

  /// Lecture du prochain jour ; null quand le plan est terminé.
  String? get todayLabel => nextDay == null ? null : label(nextDay!);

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
