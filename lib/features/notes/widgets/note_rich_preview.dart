// À placer dans : lib/features/notes/widgets/note_rich_preview.dart
//
// Aperçu « fidèle » d'une note à texte riche (format '<!--jwrich-->' + HTML écrit par NoteView.js).
//
// Rendu : gras / italique / souligné / couleur / alignement / retraits, listes à puces, numérotées et
// à cocher, citations, tableaux, liens (colorés), images.
//
// Mise en page (mode `fitToHeight`, utilisé dans la grille) :
//   - les blocs sont mesurés un par un avec un TextPainter ;
//   - un texte trop long est coupé à la dernière ligne qui rentre (avec « … ») ;
//   - une image est affichée SI la place restante le permet (hauteur adaptée), sinon elle est coupée,
//     et tout ce qui suit aussi ;
//   - un tableau affiche les lignes qui rentrent.
// Hors `fitToHeight` (liste) : tout est affiché, les images ont une hauteur fixe.
//
// IMAGES : la note ne contient que <img data-file="uuid.jpg"> ; le fichier est lu dans
// PathService().userDataDirectory (comme le handler getNoteImage de la WebView). Les anciennes images
// base64 (src="data:image/...") et https fonctionnent aussi.

import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';
import 'dart:typed_data';

import 'package:everary/app/services/system/path_service.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/utils/note_rich_text.dart';
import 'package:everary/core/utils/string_utils.dart';

/// Résolution des images de note : `data-file` -> fichier du dossier userData.
class NoteImages {
  /// Optionnel : remplace la résolution par défaut (PathService().userDataDirectory).
  static File? Function(String fileName)? fileResolver;

  static File? resolve(String dataFile) {
    final name = dataFile.split(RegExp(r'[\\/]')).last; // basename : pas de ../
    if (name.isEmpty) return null;
    final custom = fileResolver;
    if (custom != null) return custom(name);
    return File('${PathService().userDataDirectory.path}${Platform.pathSeparator}$name');
  }
}

// ---------------------------------------------------------------------------
// Modèle
// ---------------------------------------------------------------------------

class _Run {
  final String text;
  final bool bold, italic, underline;
  final Color? color;
  final String? href;

  /// Icône de la police JW (le texte est le caractère de la police).
  final bool icon;

  const _Run(this.text,
      {this.bold = false, this.italic = false, this.underline = false, this.color, this.href, this.icon = false});

  _Run withText(String t) =>
      _Run(t, bold: bold, italic: italic, underline: underline, color: color, href: href, icon: icon);
}

enum _Kind { text, blank, image, table }

class _Block {
  final _Kind kind;
  final List<_Run> runs;
  final TextAlign align;
  final double indent;
  final String? marker;
  final bool quote;
  final String? file;
  final String? src;
  final List<List<List<_Run>>> rows;

  _Block._(this.kind,
      {this.runs = const [],
      this.align = TextAlign.start,
      this.indent = 0,
      this.marker,
      this.quote = false,
      this.file,
      this.src,
      this.rows = const []});

  factory _Block.text(List<_Run> runs, TextAlign align, double indent, String? marker, bool quote) =>
      _Block._(_Kind.text, runs: runs, align: align, indent: indent, marker: marker, quote: quote);

  factory _Block.blank() => _Block._(_Kind.blank);

  factory _Block.image(String? file, String? src) => _Block._(_Kind.image, file: file, src: src);

  factory _Block.table(List<List<List<_Run>>> rows) => _Block._(_Kind.table, rows: rows);

  Uint8List? _bytes;
  bool _bytesDone = false;

  /// Image base64 intégrée (anciennes notes), décodée une seule fois.
  Uint8List? get bytes {
    if (_bytesDone) return _bytes;
    _bytesDone = true;
    final s = src;
    if (s != null && s.startsWith('data:')) {
      try {
        _bytes = base64Decode(s.substring(s.indexOf(',') + 1));
      } catch (_) {
        _bytes = null;
      }
    }
    return _bytes;
  }
}

class _ListCtx {
  final bool ordered;
  final bool check;
  int n = 0;
  _ListCtx(this.ordered, this.check);
}

// ---------------------------------------------------------------------------
// Parser HTML (le HTML des notes est déjà assaini : balises limitées, attributs en "...")
// ---------------------------------------------------------------------------

class _NoteParser {
  static final Map<String, List<_Block>> _cache = {};

  static List<_Block> parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final hit = _cache[raw];
    if (hit != null) return hit;
    if (_cache.length > 400) _cache.clear();
    final blocks = isRichNoteContent(raw)
        ? _RichParser(raw.substring(kRichNoteMarker.length)).run()
        : _plain(raw);
    return _cache[raw] = _finish(blocks);
  }

  static List<_Block> _plain(String raw) => raw
      .split('\n')
      .map((l) => l.trim().isEmpty
          ? _Block.blank()
          : _Block.text([_Run(l)], TextAlign.start, 0, null, false))
      .toList();

  /// Retire les lignes vides au début / à la fin et fusionne les lignes vides consécutives.
  static List<_Block> _finish(List<_Block> src) {
    final out = <_Block>[];
    for (final b in src) {
      if (b.kind == _Kind.blank && (out.isEmpty || out.last.kind == _Kind.blank)) continue;
      out.add(b);
    }
    while (out.isNotEmpty && out.last.kind == _Kind.blank) {
      out.removeLast();
    }
    return out;
  }
}

class _RichParser {
  _RichParser(this.html);

  final String html;
  final blocks = <_Block>[];
  var runs = <_Run>[];

  int bold = 0, italic = 0, underline = 0, quote = 0;
  final spanColors = <Color?>[];
  final spanIcons = <bool>[];
  final hrefs = <String>[];
  final aligns = <TextAlign>[TextAlign.start];
  final indents = <double>[0];
  final lists = <_ListCtx>[];
  String? marker;

  bool inTable = false;
  var rows = <List<List<_Run>>>[];
  var row = <List<_Run>>[];

  // 1 = « / » ; 2 = nom ; 3 = attributs ; 4 = texte ; sinon commentaire ou « < » isolé
  static final _tok = RegExp(r'<!--[\s\S]*?-->|<(/?)([a-zA-Z][a-zA-Z0-9]*)([^>]*)>|([^<]+)|<');
  static final _entity = RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);');

  List<_Block> run() {
    for (final m in _tok.allMatches(html)) {
      final text = m.group(4);
      if (text != null) {
        _text(text);
        continue;
      }
      final tag = m.group(2);
      if (tag == null) {
        if (m.group(0) == '<') _text('<');
        continue;
      }
      if (m.group(1) == '/') {
        _close(tag.toLowerCase());
      } else {
        _open(tag.toLowerCase(), m.group(3) ?? '');
      }
    }
    _flush();
    return blocks;
  }

  // ---- utilitaires ----

  String _decode(String s) => s.replaceAllMapped(_entity, (m) {
        final e = m[1]!;
        switch (e) {
          case 'nbsp':
            return ' ';
          case 'lt':
            return '<';
          case 'gt':
            return '>';
          case 'quot':
            return '"';
          case 'amp':
            return '&';
          case 'apos':
            return "'";
        }
        if (e.startsWith('#')) {
          try {
            final code = e.startsWith('#x') || e.startsWith('#X')
                ? int.parse(e.substring(2), radix: 16)
                : int.parse(e.substring(1));
            return String.fromCharCode(code);
          } catch (_) {}
        }
        return m[0]!;
      });

  String? _attr(String attrs, String name) {
    final m = RegExp('(?:^|\\s)$name\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')', caseSensitive: false).firstMatch(attrs);
    return m == null ? null : (m[1] ?? m[2]);
  }

  String? _styleProp(String attrs, String prop) {
    final st = _attr(attrs, 'style');
    if (st == null) return null;
    final m = RegExp('(?:^|;)\\s*$prop\\s*:\\s*([^;]+)', caseSensitive: false).firstMatch(st);
    return m?[1]?.trim();
  }

  Color? _color(String? v) {
    if (v == null) return null;
    v = v.trim().toLowerCase();
    if (v.startsWith('#')) {
      var h = v.substring(1);
      if (h.length == 3) h = h.split('').map((c) => '$c$c').join();
      if (h.length == 6) h = 'ff$h';
      if (h.length != 8) return null;
      final n = int.tryParse(h, radix: 16);
      return n == null ? null : Color(n);
    }
    final m = RegExp(r'^rgba?\(\s*(\d+)[\s,]+(\d+)[\s,]+(\d+)').firstMatch(v);
    if (m != null) {
      return Color.fromARGB(255, int.parse(m[1]!).clamp(0, 255).toInt(), int.parse(m[2]!).clamp(0, 255).toInt(), int.parse(m[3]!).clamp(0, 255).toInt());
    }
    return null;
  }

  _Run _run(String t) {
    Color? col;
    for (final c in spanColors.reversed) {
      if (c != null) {
        col = c;
        break;
      }
    }
    return _Run(t,
        bold: bold > 0,
        italic: italic > 0,
        underline: underline > 0,
        color: col,
        href: hrefs.isEmpty || hrefs.last.isEmpty ? null : hrefs.last,
        icon: spanIcons.contains(true));
  }

  void _text(String raw) {
    final t = _decode(raw).replaceAll('\n', ' ').replaceAll('\u200b', '');
    if (t.isEmpty) return;
    if (t.trim().isEmpty && runs.isEmpty) return;
    runs.add(_run(t));
  }

  // ---- balises ----

  static const _blockTags = {'div', 'p', 'blockquote', 'ul', 'ol', 'li'};

  void _open(String tag, String attrs) {
    switch (tag) {
      case 'br':
        runs.add(_run('\n'));
        break;
      case 'b':
      case 'strong':
        bold++;
        break;
      case 'i':
      case 'em':
        italic++;
        break;
      case 'u':
        underline++;
        break;
      case 'a':
        hrefs.add(_attr(attrs, 'href') ?? '');
        break;
      case 'span':
      case 'font':
        spanColors.add(_color(_styleProp(attrs, 'color') ?? _attr(attrs, 'color')));
        spanIcons.add(attrs.contains('ne-icon'));
        break;
      case 'table':
        _flush();
        inTable = true;
        rows = [];
        row = [];
        break;
      case 'tr':
        row = [];
        break;
      case 'td':
        runs = [];
        break;
      case 'img':
        if (!inTable) {
          _flush();
          blocks.add(_Block.image(_attr(attrs, 'data-file'), _attr(attrs, 'src')));
        }
        break;
      default:
        if (_blockTags.contains(tag)) _openBlock(tag, attrs);
    }
  }

  void _openBlock(String tag, String attrs) {
    _flush();
    if (tag == 'ul' || tag == 'ol') lists.add(_ListCtx(tag == 'ol', attrs.contains('ne-checklist')));
    if (tag == 'blockquote') quote++;
    if (tag == 'li') {
      if (lists.isEmpty) {
        marker = '•';
      } else {
        final c = lists.last;
        if (c.ordered) {
          marker = '${++c.n}.';
        } else if (c.check) {
          marker = attrs.contains('data-checked="true"') ? '☑' : '☐';
        } else {
          marker = '•';
        }
      }
    }

    var align = aligns.last;
    switch (_styleProp(attrs, 'text-align')) {
      case 'left':
        align = TextAlign.left;
        break;
      case 'center':
        align = TextAlign.center;
        break;
      case 'right':
        align = TextAlign.right;
        break;
      case 'justify':
        align = TextAlign.justify;
        break;
    }
    aligns.add(align);

    var indent = indents.last;
    final ml = RegExp(r'^(\d+(?:\.\d+)?)px').firstMatch(_styleProp(attrs, 'margin-left') ?? '');
    if (ml != null) indent += (double.parse(ml[1]!) * 0.5).clamp(0, 120).toDouble();
    indents.add(indent);
  }

  void _close(String tag) {
    switch (tag) {
      case 'b':
      case 'strong':
        if (bold > 0) bold--;
        break;
      case 'i':
      case 'em':
        if (italic > 0) italic--;
        break;
      case 'u':
        if (underline > 0) underline--;
        break;
      case 'a':
        if (hrefs.isNotEmpty) hrefs.removeLast();
        break;
      case 'span':
      case 'font':
        if (spanColors.isNotEmpty) spanColors.removeLast();
        if (spanIcons.isNotEmpty) spanIcons.removeLast();
        break;
      case 'td':
        row.add(runs);
        runs = [];
        break;
      case 'tr':
        rows.add(row);
        row = [];
        break;
      case 'table':
        inTable = false;
        if (rows.isNotEmpty) blocks.add(_Block.table(rows));
        rows = [];
        break;
      default:
        if (_blockTags.contains(tag)) {
          _flush();
          if (aligns.length > 1) aligns.removeLast();
          if (indents.length > 1) indents.removeLast();
          if ((tag == 'ul' || tag == 'ol') && lists.isNotEmpty) lists.removeLast();
          if (tag == 'blockquote' && quote > 0) quote--;
        }
    }
  }

  // ---- blocs ----

  void _flush() {
    if (inTable) {
      // dans une cellule : les blocs deviennent des retours à la ligne
      if (runs.isNotEmpty && !runs.last.text.endsWith('\n')) runs.add(_run('\n'));
      return;
    }
    final visible = runs.any((r) => r.text.trim().isNotEmpty);
    if (!visible) {
      if (marker != null) {
        blocks.add(_Block.text([const _Run(' ')], aligns.last, _indent(), marker, quote > 0));
      } else if (runs.isNotEmpty) {
        blocks.add(_Block.blank());
      }
      runs = [];
      marker = null;
      return;
    }
    final out = _trimEnd(runs);
    blocks.add(_Block.text(out, aligns.last, _indent(), marker, quote > 0));
    runs = [];
    marker = null;
  }

  double _indent() => indents.last + (lists.length > 1 ? (lists.length - 1) * 14.0 : 0);
}

/// Retire les retours à la ligne / espaces de fin d'une suite de runs.
List<_Run> _trimEnd(List<_Run> src) {
  final out = List<_Run>.from(src);
  while (out.isNotEmpty && out.last.text.trim().isEmpty) {
    out.removeLast();
  }
  if (out.isNotEmpty) {
    out[out.length - 1] = out.last.withText(out.last.text.replaceFirst(RegExp(r'\s+$'), ''));
  }
  return out;
}

// ---------------------------------------------------------------------------
// Runs -> TextSpan (avec surlignage de la recherche)
// ---------------------------------------------------------------------------

List<InlineSpan> _spansOf(
  List<_Run> runs, {
  required FontWeight boldWeight,
  required Color linkColor,
  Color? hlBg,
  Color? hlFg,
  String? nq,
}) {
  final out = <InlineSpan>[];
  for (final r in runs) {
    if (r.text.isEmpty) continue;
    if (r.icon) {
      out.add(TextSpan(
        text: r.text,
        style: TextStyle(fontFamily: 'jw-icons-all', color: r.color, fontWeight: FontWeight.normal, fontStyle: FontStyle.normal),
      ));
      continue;
    }
    final linked = r.href != null;
    final st = TextStyle(
      fontWeight: r.bold ? boldWeight : null,
      fontStyle: r.italic ? FontStyle.italic : null,
      decoration: r.underline ? TextDecoration.underline : null,
      color: linked ? linkColor : r.color,
    );

    if (nq == null || nq.isEmpty) {
      out.add(TextSpan(text: r.text, style: st));
      continue;
    }
    final nt = normalize(r.text);
    if (nt.length != r.text.length) {
      out.add(TextSpan(text: r.text, style: st));
      continue;
    }
    final hl = st.merge(TextStyle(backgroundColor: hlBg, color: hlFg));
    var pos = 0;
    while (true) {
      final i = nt.indexOf(nq, pos);
      if (i < 0) break;
      if (i > pos) out.add(TextSpan(text: r.text.substring(pos, i), style: st));
      out.add(TextSpan(text: r.text.substring(i, i + nq.length), style: hl));
      pos = i + nq.length;
    }
    if (pos < r.text.length) out.add(TextSpan(text: r.text.substring(pos), style: st));
  }
  return out;
}

// ---------------------------------------------------------------------------
// Titre : une ligne, avec son style (gras, italique, couleur, alignement)
// ---------------------------------------------------------------------------

class NoteRichTitle extends StatelessWidget {
  final String? title;
  final TextStyle style;
  final TextStyle? highlightStyle;
  final String? highlightQuery;

  const NoteRichTitle({
    super.key,
    required this.title,
    required this.style,
    this.highlightStyle,
    this.highlightQuery,
  });

  @override
  Widget build(BuildContext context) {
    final blocks = _NoteParser.parse(title).where((b) => b.kind == _Kind.text).toList();
    if (blocks.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = DefaultTextStyle.of(context).style.merge(style);

    final runs = <_Run>[];
    for (final b in blocks) {
      if (runs.isNotEmpty) runs.add(const _Run(' '));
      runs.addAll(b.runs);
    }
    final nq = (highlightQuery == null || highlightQuery!.isEmpty) ? null : normalize(highlightQuery!);

    return SizedBox(
      width: double.infinity,
      child: RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: blocks.first.align,
        textScaler: MediaQuery.textScalerOf(context),
        text: TextSpan(
          style: base,
          children: _spansOf(
            runs,
            boldWeight: FontWeight.w800,
            linkColor: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight,
            hlBg: highlightStyle?.backgroundColor,
            hlFg: highlightStyle?.color,
            nq: nq,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Contenu
// ---------------------------------------------------------------------------

class NoteRichPreview extends StatelessWidget {
  final String? content;
  final TextStyle style;
  final TextStyle? highlightStyle;
  final String? highlightQuery;

  /// true : le contenu est ajusté à la hauteur disponible (coupe le texte / les images / les tableaux).
  /// À placer dans un `Expanded`. false : tout est affiché.
  final bool fitToHeight;

  const NoteRichPreview({
    super.key,
    required this.content,
    required this.style,
    this.highlightStyle,
    this.highlightQuery,
    this.fitToHeight = false,
  });

  static const double _gap = 3;
  static const double _markerW = 20;
  static const double _quoteW = 10;
  static const double _minImage = 48;
  static const double _gridImage = 88;
  static const double _listImage = 170;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final blocks = _NoteParser.parse(content);
      if (blocks.isEmpty) return const SizedBox.shrink();

      final fit = fitToHeight && c.maxHeight.isFinite;
      if (fit && c.maxHeight <= 0) return const SizedBox.shrink();

      final width = c.maxWidth.isFinite ? c.maxWidth : 300.0;
      final maxH = fit ? c.maxHeight : double.infinity;

      final isDark = Theme.of(context).brightness == Brightness.dark;
      final base = DefaultTextStyle.of(context).style.merge(style);
      final scaler = MediaQuery.textScalerOf(context);
      final dir = Directionality.of(context);
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final linkColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
      final lineColor = AppColors.greyC0C0C0.withValues(alpha: 0.7);
      final nq = (highlightQuery == null || highlightQuery!.isEmpty) ? null : normalize(highlightQuery!);

      InlineSpan spanFor(List<_Run> runs) => TextSpan(
            style: base,
            children: _spansOf(
              runs,
              boldWeight: FontWeight.w700,
              linkColor: linkColor,
              hlBg: highlightStyle?.backgroundColor,
              hlFg: highlightStyle?.color,
              nq: nq,
            ),
          );

      TextPainter measure(InlineSpan span, double w, TextAlign align, int? maxLines) {
        final p = TextPainter(
          text: span,
          textDirection: dir,
          textAlign: align,
          textScaler: scaler,
          maxLines: maxLines,
          ellipsis: maxLines == null ? null : '…',
        )..layout(maxWidth: w < 1 ? 1 : w);
        return p;
      }

      Widget rich(InlineSpan span, TextAlign align, int? maxLines) => RichText(
            text: span,
            textAlign: align,
            maxLines: maxLines,
            overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
            textScaler: scaler,
          );

      // ---------- blocs de texte ----------
      double textWidth(_Block b) =>
          width - b.indent - (b.marker != null ? _markerW : 0) - (b.quote ? _quoteW : 0);

      Widget textWidget(_Block b, InlineSpan span, int? maxLines) {
        Widget w = rich(span, b.align, maxLines);
        if (b.marker != null) {
          w = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: _markerW, child: Text(b.marker!, style: base)),
              Expanded(child: w),
            ],
          );
        }
        if (b.quote) {
          w = Container(
            padding: const EdgeInsetsDirectional.only(start: 8),
            decoration: BoxDecoration(
              border: BorderDirectional(start: BorderSide(color: lineColor, width: 2)),
            ),
            child: w,
          );
        }
        if (b.indent > 0) {
          w = Padding(padding: EdgeInsetsDirectional.only(start: b.indent), child: w);
        }
        return w;
      }

      // ---------- images ----------
      ImageProvider? providerFor(_Block b) {
        final f = b.file;
        if (f != null) {
          final file = NoteImages.resolve(f);
          if (file != null) return FileImage(file);
        }
        final bytes = b.bytes;
        if (bytes != null) return MemoryImage(bytes);
        final s = b.src;
        if (s != null && s.startsWith('https://')) return NetworkImage(s);
        return null;
      }

      Widget imageWidget(_Block b, double h) {
        final p = providerFor(b);
        final placeholder = Container(
          height: h,
          width: h,
          decoration: BoxDecoration(
            color: lineColor.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(4),
          ),
        );
        if (p == null) return Align(alignment: AlignmentDirectional.centerStart, child: placeholder);
        return SizedBox(
          height: h,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image(
                image: ResizeImage(p, height: (h * dpr).round()),
                height: h,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => placeholder,
              ),
            ),
          ),
        );
      }

      // ---------- tableaux ----------
      const cellPadH = 5.0, cellPadV = 3.0;

      Widget? tableWidget(_Block b, double room) {
        final cols = b.rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
        if (cols == 0) return null;
        final cellW = width / cols;
        final cellMaxLines = fit ? 2 : null;

        final rowsOut = <Widget>[];
        var used = 0.0;
        for (final r in b.rows) {
          final spans = r.map((cell) => spanFor(_trimEnd(cell))).toList();
          var h = 0.0;
          for (final s in spans) {
            final p = measure(s, cellW - 2 * cellPadH - 1, TextAlign.start, cellMaxLines);
            if (p.height > h) h = p.height;
            p.dispose();
          }
          h += 2 * cellPadV + 1;
          if (used + h > room) break;
          used += h;
          rowsOut.add(SizedBox(
            height: h,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(cols, (i) {
                if (i >= spans.length) return const Expanded(child: SizedBox.shrink());
                return Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: cellPadH, vertical: cellPadV),
                    decoration: BoxDecoration(border: Border.all(color: lineColor, width: 0.5)),
                    child: rich(spans[i], TextAlign.start, cellMaxLines),
                  ),
                );
              }),
            ),
          ));
        }
        if (rowsOut.isEmpty) return null;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rowsOut);
      }

      double tableHeight(Widget w) => w is Column
          ? w.children.fold<double>(0, (s, e) => s + ((e as SizedBox).height ?? 0))
          : 0;

      // ---------- assemblage ----------
      final children = <Widget>[];
      var used = 0.0;

      void add(Widget w, double h) {
        if (children.isNotEmpty) {
          children.add(const SizedBox(height: _gap));
          used += _gap;
        }
        children.add(w);
        used += h;
      }

      final blankH = (base.fontSize ?? 14) * 0.6;

      for (final b in blocks) {
        final room = maxH - used - (children.isEmpty ? 0 : _gap);
        if (fit && room <= 0) break;

        switch (b.kind) {
          case _Kind.blank:
            if (fit && blankH > room) break;
            add(SizedBox(height: blankH), blankH);
            continue;

          case _Kind.text:
            final span = spanFor(b.runs);
            final w = textWidth(b);
            final full = measure(span, w, b.align, null);
            final fullH = full.height;
            final lineH = full.preferredLineHeight;
            full.dispose();
            if (!fit || fullH <= room + 0.5) {
              add(textWidget(b, span, null), fullH);
              continue;
            }
            final lines = (room / lineH).floor();
            if (lines >= 1) {
              final cut = measure(span, w, b.align, lines);
              add(textWidget(b, span, lines), cut.height);
              cut.dispose();
            }
            break; // plus de place : on s'arrête là

          case _Kind.image:
            final h = fit ? (room < _gridImage ? room : _gridImage) : _listImage;
            if (fit && h < _minImage) break; // pas assez de place : image coupée
            add(imageWidget(b, h), h);
            continue;

          case _Kind.table:
            final t = tableWidget(b, room);
            if (t == null) break;
            add(t, tableHeight(t));
            continue;
        }
        break; // atteint seulement via un `break` du switch : on arrête d'ajouter des blocs
      }

      if (children.isEmpty) return const SizedBox.shrink();

      final column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );

      if (!fit) return column;

      return SizedBox(
        height: maxH,
        child: ClipRect(
          child: OverflowBox(
            alignment: AlignmentDirectional.topStart,
            minHeight: 0,
            maxHeight: double.infinity,
            child: column,
          ),
        ),
      );
    });
  }
}