import 'package:html/dom.dart';
import 'package:html/parser.dart';

/// Un morceau de paragraphe ; [cited] : lien biblique qui contient le verset cherché.
typedef VersePart = ({String text, bool cited});

final RegExp _bibleLink = RegExp(r'^jwpub://b/[^/]+/(\d+):(\d+):(\d+)(?:-(\d+):(\d+):(\d+))?');

/// Le lien [href] cite-t-il le verset donné ?
bool linkCitesVerse(String href, int book, int chapter, int verse) {
  final match = _bibleLink.firstMatch(href);
  if (match == null) return false;
  int position(int b, int c, int v) => b * 1000000 + c * 1000 + v;
  int group(int i, int fallback) => int.tryParse(match[i] ?? '') ?? fallback;
  final first = position(group(1, 0), group(2, 0), group(3, 0));
  final last = position(group(4, group(1, 0)), group(5, group(2, 0)), group(6, group(3, 0)));
  final wanted = position(book, chapter, verse);
  return wanted >= first && wanted <= last;
}

/// Découpe le paragraphe [html] en isolant, en entier, les liens qui citent le verset.
List<VersePart> splitByCitation(String html, int book, int chapter, int verse) {
  final parts = <VersePart>[];
  void walk(Node node, bool cited) {
    if (node is Text) {
      if (node.data.isNotEmpty) parts.add((text: node.data, cited: cited));
      return;
    }
    final inCitation = cited ||
        (node is Element && node.localName == 'a' && linkCitesVerse(node.attributes['href'] ?? '', book, chapter, verse));
    for (final child in node.nodes) {
      walk(child, inCitation);
    }
  }

  walk(parseFragment(html), false);
  return parts;
}
