import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import 'bible_refs.dart';
import 'models.dart';

/// Résout (livre, chapitre, verset début, chapitre fin, verset fin) -> plage de BibleVerseId (NWTR).
typedef VerseIdResolver = Future<({int first, int last})?> Function(int book, int chapter, int verse, int chapterEnd, int verseEnd);

class ParagraphPos {
  final int pid, begin, end; // octets UTF-8 dans le HTML final ; fin exclue
  const ParagraphPos(this.pid, this.begin, this.end);
}

class FootnoteOut {
  final int index; // 1..n dans le document
  final int paragraphOrdinal;
  final String html; // <div class="fcc fn-ref">…</div>
  const FootnoteOut(this.index, this.paragraphOrdinal, this.html);
}

class QuestionOut {
  final int index, paragraphOrdinal, targetOrdinal, targetLabel;
  final String html;
  const QuestionOut(this.index, this.paragraphOrdinal, this.targetOrdinal, this.targetLabel, this.html);
}

class CitationOut {
  final int block, element, paragraphOrdinal, sortPosition;
  final String link; // jwpub://b/NWTR/…
  final int firstVerseId, lastVerseId;
  const CitationOut(this.block, this.element, this.paragraphOrdinal, this.sortPosition, this.link, this.firstVerseId, this.lastVerseId);
}

class MediaUse {
  final String fileName;
  final String alt;
  final String captionText;
  final String? captionHtml; // <p>…</p> de la légende
  final int? paragraphOrdinal;
  const MediaUse(this.fileName, this.alt, this.captionText, this.captionHtml, this.paragraphOrdinal);
}

class ProcessedDocument {
  final String html;
  final String title;
  final List<ParagraphPos> paragraphs;
  final List<FootnoteOut> footnotes;
  final List<QuestionOut> questions;
  final List<CitationOut> citations;
  final List<MediaUse> media;
  final List<String> otherLinks; // liens http(s) et jwpub://p/… (comptés pour HasLinks)
  final List<BuildIssue> issues;
  const ProcessedDocument(this.html, this.title, this.paragraphs, this.footnotes, this.questions, this.citations, this.media, this.otherLinks, this.issues);
}

const _blockTags = {'p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6'};

String _letters(int i) {
  // a..z, puis aa, bb, cc… (a=1)
  const abc = 'abcdefghijklmnopqrstuvwxyz';
  final c = abc[(i - 1) % 26];
  return c * (((i - 1) ~/ 26) + 1);
}

String _fix(String s) => s.replaceAll('&nbsp;', '\u00a0');

/// Transforme l'HTML brut de l'éditeur en HTML « jwpub » + toutes les lignes annexes à insérer en base.
class HtmlProcessor {
  final BibleRefParser? bibleParser;
  final Map<String, MediaFile> media;
  final String bibleVersion;
  final VerseIdResolver? resolveVerse;

  HtmlProcessor({this.bibleParser, this.media = const {}, this.bibleVersion = 'NWTR', this.resolveVerse});

  /// Transforme seulement les références bibliques du texte en liens (aperçu dans l'éditeur).
  String autoLinkOnly(String rawHtml) {
    if (bibleParser == null) return rawHtml;
    final frag = html_parser.parseFragment(rawHtml);
    _autoLinkBible(frag);
    return _fix(frag.outerHtml);
  }

  Future<ProcessedDocument> process(String rawHtml, {String docTitle = ''}) async {
    final issues = <BuildIssue>[];
    final frag = html_parser.parseFragment(rawHtml);

    _stripEditorArtefacts(frag);
    _normalizeImages(frag, docTitle, issues);
    _rebuildFootnotes(frag, docTitle, issues);
    if (bibleParser != null) _autoLinkBible(frag);

    // -- Identifiants de paragraphes ---------------------------------------------------------------------
    var pid = 0;
    final pidEls = <Element>[];
    void walk(Node n, bool underPid) {
      for (final c in n.nodes.toList()) {
        if (c is! Element) continue;
        final isPid = !underPid && (_blockTags.contains(c.localName) || (c.localName == 'div' && c.classes.contains('gen-field')));
        if (isPid) {
          pid++;
          c.attributes['id'] = 'p$pid';
          c.attributes['data-pid'] = '$pid';
          pidEls.add(c);
        } else if (c.attributes['id'] != null && RegExp(r'^p\d+$').hasMatch(c.attributes['id']!)) {
          c.attributes.remove('id');
          c.attributes.remove('data-pid');
        }
        walk(c, underPid || isPid);
      }
    }

    walk(frag, false);

    int pidOf(Element e) {
      Element? x = e;
      while (x != null) {
        final p = x.attributes['data-pid'];
        if (p != null) return int.parse(p);
        x = x.parent;
      }
      return 0;
    }

    // -- Paragraphes numérotés + questions ---------------------------------------------------------------
    var pnum = 0;
    final numToPid = <int, int>{};
    for (final p in frag.querySelectorAll('p')) {
      final pn = p.querySelector('span.parNum');
      if (pn != null) {
        pnum++;
        pn.attributes['data-pnum'] = '$pnum';
        numToPid[pnum] = pidOf(p);
        p.attributes.remove('data-rel-pid');
      }
    }
    final questions = <QuestionOut>[];
    final relMap = <int, List<int>>{};
    var qi = 0;
    for (final q in frag.querySelectorAll('p.qu')) {
      final m = RegExp(r'^\s*(\d+)\s*(?:[-–]\s*(\d+))?\s*\.').firstMatch(q.text);
      if (m == null) {
        issues.add(BuildIssue(docTitle, 'Question sans numéro (« 1. Texte… ») : elle ne sera pas reliée à un paragraphe.'));
        continue;
      }
      final a = int.parse(m.group(1)!);
      final b = m.group(2) != null ? int.parse(m.group(2)!) : a;
      final target = numToPid[a];
      if (target == null) {
        issues.add(BuildIssue(docTitle, 'La question « ${m.group(0)!.trim()} » ne correspond à aucun paragraphe numéroté.'));
        continue;
      }
      qi++;
      for (var n = a; n <= b; n++) {
        final t = numToPid[n];
        if (t != null) relMap.putIfAbsent(t, () => []).add(pidOf(q));
      }
      questions.add(QuestionOut(qi, pidOf(q), target, a, ''));
    }
    for (final e in relMap.entries) {
      frag.querySelector('[data-pid="${e.key}"]')?.attributes['data-rel-pid'] = '[${e.value.join(',')}]';
    }
    final questionsFinal = [
      for (final q in questions)
        QuestionOut(q.index, q.paragraphOrdinal, q.targetOrdinal, q.targetLabel, _fix(frag.querySelector('[data-pid="${q.paragraphOrdinal}"]')!.outerHtml)),
    ];

    // -- Citations bibliques + autres liens --------------------------------------------------------------
    final citations = <CitationOut>[];
    final otherLinks = <String>[];
    var block = 0, element = 0, lastBlockPid = -1;
    var plainOffset = 0;
    final offsets = <Element, int>{};
    void offs(Node n) {
      for (final c in n.nodes) {
        if (c is Text) {
          plainOffset += c.text.length;
        } else if (c is Element) {
          if (c.localName == 'a') offsets[c] = plainOffset;
          offs(c);
        }
      }
    }

    offs(frag);
    for (final a in frag.querySelectorAll('a')) {
      final href = a.attributes['href'] ?? '';
      if (a.classes.contains('b') && href.startsWith('jwpub://b/')) {
        final c = parseBibleHref(href);
        if (c == null) {
          issues.add(BuildIssue(docTitle, 'Lien biblique illisible : $href'));
          continue;
        }
        final p = pidOf(a);
        if (p != lastBlockPid) {
          block++;
          element = 0;
          lastBlockPid = p;
        }
        element++;
        a.attributes['data-bid'] = '$block-$element';
        int first = 0, last = 0;
        if (resolveVerse != null) {
          final ids = await resolveVerse!(c.book, c.chapter, c.verse, c.chapterEnd, c.verseEnd);
          if (ids == null) {
            issues.add(BuildIssue(docTitle, 'Verset introuvable : « ${a.text} » ($href).'));
          } else {
            first = ids.first;
            last = ids.last;
          }
        }
        citations.add(CitationOut(block, element, p, offsets[a] ?? 0, href, first, last));
      } else if (href.startsWith('jwpub://') || href.startsWith('http')) {
        otherLinks.add(href);
      }
    }

    // -- Médias ------------------------------------------------------------------------------------------
    final mediaUses = <MediaUse>[];
    for (final img in frag.querySelectorAll('img')) {
      final src = img.attributes['src'] ?? '';
      final name = src.replaceFirst('jwpub-media://', '');
      final fig = _closest(img, 'figure');
      final cap = fig?.querySelector('figcaption p');
      mediaUses.add(
        MediaUse(name, img.attributes['alt'] ?? '', cap?.text.trim() ?? '', cap == null ? null : _fix(cap.outerHtml), cap == null ? null : pidOf(cap)),
      );
    }

    // -- Notes de bas de page (contenu final) ------------------------------------------------------------
    final footnotes = <FootnoteOut>[];
    for (final call in frag.querySelectorAll('span.fn[data-fnid]')) {
      final idx = int.parse(call.attributes['data-fnid']!);
      final fnRef = frag.querySelector('div.fn-ref[data-fnid="$idx"]');
      if (fnRef == null) continue;
      final clone = fnRef.clone(true);
      clone.querySelectorAll('a.fn-symbol').forEach((e) => e.remove());
      clone.classes.add('fcc');
      clone.querySelectorAll('p').forEach((p) {
        final h = p.innerHtml;
        p.innerHtml = h.replaceFirst(RegExp(r'^\s+'), '');
      });
      footnotes.add(FootnoteOut(idx, pidOf(call), _fix(clone.outerHtml)));
    }

    // -- Sérialisation + positions d'octets --------------------------------------------------------------
    final out = _fix(frag.outerHtml);
    final positions = <ParagraphPos>[];
    var cursor = 0;
    for (final e in pidEls) {
      final s = _fix(e.outerHtml);
      final i = out.indexOf(s, cursor);
      if (i < 0) {
        issues.add(BuildIssue(docTitle, 'Position du paragraphe ${e.attributes['data-pid']} introuvable (HTML non sérialisable ?).', error: true));
        continue;
      }
      positions.add(
        ParagraphPos(int.parse(e.attributes['data-pid']!), utf8.encode(out.substring(0, i)).length, utf8.encode(out.substring(0, i + s.length)).length),
      );
      cursor = i + s.length;
    }

    final h1 = frag.querySelector('h1');
    return ProcessedDocument(out, (h1?.text ?? '').trim(), positions, footnotes, questionsFinal, citations, mediaUses, otherLinks, issues);
  }

  // ------------------------------------------------------------------------------------------------------

  Element? _closest(Element e, String tag) {
    Element? x = e;
    while (x != null) {
      if (x.localName == tag) return x;
      x = x.parent;
    }
    return null;
  }

  void _stripEditorArtefacts(DocumentFragment frag) {
    frag.querySelectorAll('[data-editor-ui]').forEach((e) => e.remove());
    for (final e in frag.querySelectorAll('*')) {
      for (final a in ['contenteditable', 'spellcheck', 'draggable', 'tabindex']) {
        e.attributes.remove(a);
      }
      e.attributes.removeWhere((k, v) => (k as String).startsWith('data-editor'));
      final cls = e.classes.where((c) => c.startsWith('ed-')).toList();
      cls.forEach(e.classes.remove);
      if (e.attributes['class'] != null && e.classes.isEmpty) e.attributes.remove('class');
    }
    // textarea de réponse : toujours vide dans la publication
    frag.querySelectorAll('textarea').forEach((t) => t.text = '');
    _removeZeroWidth(frag);
  }

  void _removeZeroWidth(Node n) {
    for (final c in n.nodes) {
      if (c is Text) {
        c.text = c.text.replaceAll('\u200b', '');
      } else {
        _removeZeroWidth(c);
      }
    }
  }

  void _normalizeImages(DocumentFragment frag, String docTitle, List<BuildIssue> issues) {
    for (final img in frag.querySelectorAll('img')) {
      var src = img.attributes['src'] ?? '';
      if (src.startsWith('data:')) {
        issues.add(BuildIssue(docTitle, 'Image intégrée en base64 ignorée : importez-la via le bouton Image.', error: true));
        img.remove();
        continue;
      }
      if (!src.startsWith('jwpub-media://')) {
        final base = Uri.decodeFull(src.split('?').first.split('#').first).split('/').last;
        src = 'jwpub-media://$base';
      }
      img.attributes['src'] = src;
      final name = src.substring('jwpub-media://'.length);
      final m = media[name];
      if (m == null) {
        issues.add(BuildIssue(docTitle, 'Image « $name » introuvable dans la publication.', error: true));
        continue;
      }
      if (m.width != null) img.attributes['width'] = '${m.width}';
      if (m.height != null) img.attributes['height'] = '${m.height}';
      img.attributes.putIfAbsent('alt', () => '');
    }
  }

  /// Renumérote les appels de note (a, b, c…) dans l'ordre du texte et reconstruit le bloc final `groupFootnote`.
  void _rebuildFootnotes(DocumentFragment frag, String docTitle, List<BuildIssue> issues) {
    final oldBlocks = <String, Element>{};
    for (final b in frag.querySelectorAll('div.fn-ref')) {
      oldBlocks[b.attributes['data-fnid'] ?? ''] = b;
    }
    final calls = frag.querySelectorAll('span.fn[data-fnid]').where((e) => !e.classes.contains('tt')).toList();
    final newBlocks = <Element>[];
    var n = 0;
    for (final call in calls) {
      final old = oldBlocks[call.attributes['data-fnid']];
      final oldP = old?.querySelector('p');
      if (oldP == null) {
        issues.add(BuildIssue(docTitle, 'Appel de note sans texte de note : supprimé.'));
        call.remove();
        continue;
      }
      n++;
      call.attributes['data-fnid'] = '$n';
      call.nodes.clear();
      call.append(Text(_letters(n)));
      call.append(
        Element.tag('span')
          ..attributes['id'] = 'footnotesource$n'
          ..attributes['class'] = 'tt fn'
          ..attributes['data-rel-fnid'] = '$n',
      );
      final body = oldP.clone(true);
      body.querySelectorAll('a.fn-symbol').forEach((e) => e.remove());
      final blk = Element.tag('div')
        ..attributes['id'] = 'footnote$n'
        ..attributes['data-fnid'] = '$n'
        ..attributes['class'] = 'fn-ref';
      final p = Element.tag('p');
      p.append(
        Element.tag('a')
          ..attributes['href'] = '#footnotesource$n'
          ..attributes['class'] = 'fn-symbol'
          ..text = _letters(n),
      );
      p.append(Text(' '));
      for (final c in body.nodes.toList()) {
        p.append(c);
      }
      blk.append(p);
      newBlocks.add(blk);
    }
    frag.querySelectorAll('div.groupFootnote').forEach((e) => e.remove());
    frag.querySelectorAll('div.fn-ref').forEach((e) => e.remove());
    if (newBlocks.isNotEmpty) {
      final group = Element.tag('div')..attributes['class'] = 'groupFootnote';
      for (final b in newBlocks) {
        group.append(b);
      }
      frag.append(Text('\n'));
      frag.append(group);
      frag.append(Text('\n'));
    }
  }

  void _autoLinkBible(Node root) {
    final parser = bibleParser!;
    void visit(Node n) {
      for (final c in n.nodes.toList()) {
        if (c is Text) {
          final matches = parser.find(c.text);
          if (matches.isEmpty) continue;
          final parent = c.parent!;
          final idx = parent.nodes.indexOf(c);
          final repl = <Node>[];
          var last = 0;
          for (final m in matches) {
            if (m.start > last) repl.add(Text(c.text.substring(last, m.start)));
            repl.add(
              Element.tag('a')
                ..attributes['href'] = 'jwpub://b/$bibleVersion/${m.coordinates}'
                ..attributes['class'] = 'b'
                ..text = m.text,
            );
            last = m.end;
          }
          if (last < c.text.length) repl.add(Text(c.text.substring(last)));
          c.remove();
          for (var i = 0; i < repl.length; i++) {
            parent.nodes.insert(idx + i, repl[i]);
          }
        } else if (c is Element) {
          final t = c.localName;
          if (t == 'a' || t == 'textarea' || t == 'script' || t == 'style' || c.classes.contains('fn-symbol')) continue;
          visit(c);
        }
      }
    }

    visit(root);
  }
}
