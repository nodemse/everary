/// Un livre biblique et tous les noms acceptés (complet, abréviations, pluriel…).
class BibleBookRef {
  final int number; // 1..66
  final List<String> names;
  const BibleBookRef(this.number, this.names);
}

class BibleRefMatch {
  final int start, end;
  final int book, chapter, verse, chapterEnd, verseEnd;
  final String text;
  const BibleRefMatch(this.start, this.end, this.book, this.chapter, this.verse, this.chapterEnd, this.verseEnd, this.text);

  /// `43:17:17-43:17:17` (format des liens `jwpub://b/NWTR/…`).
  String get coordinates => '$book:$chapter:$verse-$book:$chapterEnd:$verseEnd';
}

/// Détecte « Jean 17:17 », « Mal. 2:13-16 », « 1 Corinthiens 13:4, 5 » (premier verset) dans un texte.
class BibleRefParser {
  final Map<String, int> _byName = {};
  late final RegExp _re;

  BibleRefParser(List<BibleBookRef> books) {
    for (final b in books) {
      for (final n in b.names) {
        final k = _norm(n);
        if (k.isNotEmpty) _byName.putIfAbsent(k, () => b.number);
      }
    }
    final names = _byName.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    final alt = names.map((n) => RegExp.escape(n).replaceAll(r'\ ', r'[\s\u00a0\u202f]+')).join('|');
    _re = RegExp(
      '(?<![\\p{L}\\p{N}])($alt)\\.?[\\s\\u00a0\\u202f]*(\\d{1,3})[\\s\\u00a0\\u202f]*:[\\s\\u00a0\\u202f]*(\\d{1,3})'
      '(?:[\\s\\u00a0\\u202f]*[-–][\\s\\u00a0\\u202f]*(?:(\\d{1,3})[\\s\\u00a0\\u202f]*:[\\s\\u00a0\\u202f]*)?(\\d{1,3}))?',
      caseSensitive: false,
      unicode: true,
    );
  }

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s\u00a0\u202f]+'), ' ').replaceAll(RegExp(r'\.$'), '').trim();

  bool get isEmpty => _byName.isEmpty;

  List<BibleRefMatch> find(String text) {
    if (_byName.isEmpty) return const [];
    final out = <BibleRefMatch>[];
    for (final m in _re.allMatches(text)) {
      final book = _byName[_norm(m.group(1)!)];
      if (book == null) continue;
      final ch = int.parse(m.group(2)!);
      final v = int.parse(m.group(3)!);
      var ch2 = ch;
      var v2 = v;
      if (m.group(5) != null) {
        v2 = int.parse(m.group(5)!);
        if (m.group(4) != null) ch2 = int.parse(m.group(4)!);
      }
      if (ch2 == ch && v2 < v) continue; // « 3:16-2 » : pas une plage valide
      out.add(BibleRefMatch(m.start, m.end, book, ch, v, ch2, v2, m.group(0)!));
    }
    return out;
  }
}

/// Lit `jwpub://b/NWTR/43:17:17-43:17:17` -> (livre, chapitre, verset, chapitre fin, verset fin).
({int book, int chapter, int verse, int chapterEnd, int verseEnd})? parseBibleHref(String href) {
  final m = RegExp(r'^jwpub://b/[^/]+/(\d+):(\d+):(\d+)(?:-(\d+):(\d+):(\d+))?$').firstMatch(href);
  if (m == null) return null;
  final b = int.parse(m.group(1)!);
  final c = int.parse(m.group(2)!);
  final v = int.parse(m.group(3)!);
  return (
    book: b,
    chapter: c,
    verse: v,
    chapterEnd: m.group(5) != null ? int.parse(m.group(5)!) : c,
    verseEnd: m.group(6) != null ? int.parse(m.group(6)!) : v,
  );
}
