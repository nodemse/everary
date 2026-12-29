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

/// Raccourcit un long paragraphe en gardant ce qui entoure la première citation.
List<VersePart> excerptAroundCitation(List<VersePart> parts, {int before = 160, int after = 260}) {
  final index = parts.indexWhere((part) => part.cited);
  if (index < 0) return parts;
  final result = <VersePart>[];

  // Avant : on remonte depuis la citation
  var left = before;
  for (var i = index - 1; i >= 0; i--) {
    final text = parts[i].text;
    if (text.length <= left) {
      result.insert(0, parts[i]);
      left -= text.length;
    } else {
      final cut = text.indexOf(' ', text.length - left);
      result.insert(0, (text: '…${cut < 0 ? '' : text.substring(cut)}', cited: parts[i].cited));
      break;
    }
  }
  result.add(parts[index]);

  var right = after;
  for (var i = index + 1; i < parts.length; i++) {
    final text = parts[i].text;
    if (parts[i].cited || text.length <= right) {
      result.add(parts[i]);
      right -= text.length;
      if (right < 0) right = 0;
    } else {
      final cut = text.lastIndexOf(' ', right);
      result.add((text: '${cut < 0 ? '' : text.substring(0, cut)}…', cited: false));
      break;
    }
  }
  return result;
}
