import 'package:flutter/services.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:everary/core/utils/note_rich_text.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Thème PDF avec la police de l'app (les polices PDF de base n'ont ni les apostrophes ni beaucoup d'accents).
Future<pw.ThemeData> everaryPdfTheme() async {
  Future<pw.Font> font(String name) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  return pw.ThemeData.withFont(
    base: await font('NotoSans-Regular'),
    bold: await font('NotoSans-Bold'),
    italic: await font('NotoSans-Italic'),
    boldItalic: await font('NotoSans-BoldItalic'),
  );
}

/// Document simple : titre, paragraphes et QR code optionnel.
/// Formats de page proposés.
const Map<String, PdfPageFormat> pdfFormats = {
  'A4': PdfPageFormat.a4,
  'A5': PdfPageFormat.a5,
  'A6': PdfPageFormat.a6,
  'Letter': PdfPageFormat.letter,
};

Future<Uint8List> buildTextPdf({
  required String body,
  String title = '',
  String header = '',
  String qrData = '',
  String qrLabel = '',
  String format = 'A4',
}) async {
  final pageFormat = pdfFormats[format] ?? PdfPageFormat.a4;
  // Marges, texte et QR réduits sur les petits formats
  final scale = switch (format) { 'A5' => 0.82, 'A6' => 0.68, _ => 1.0 };
  final document = pw.Document(theme: await everaryPdfTheme());
  document.addPage(
    pw.MultiPage(
      pageFormat: pageFormat,
      margin: pw.EdgeInsets.all(56 * scale * scale),
      build: (context) => [
        if (header.isNotEmpty) pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text(header)),
        if (header.isNotEmpty) pw.SizedBox(height: 24),
        if (title.isNotEmpty) pw.Text(title, style: pw.TextStyle(fontSize: 16 * scale, fontWeight: pw.FontWeight.bold)),
        if (title.isNotEmpty) pw.SizedBox(height: 16),
        for (final paragraph in body.split('\n'))
          paragraph.trim().isEmpty
              ? pw.SizedBox(height: 10)
              : pw.Paragraph(text: paragraph, style: pw.TextStyle(fontSize: 12 * scale, lineSpacing: 3 * scale), margin: const pw.EdgeInsets.only(bottom: 4)),
        if (qrData.isNotEmpty) ...[
          pw.SizedBox(height: 28),
          pw.Center(child: pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: qrData, width: 110 * scale, height: 110 * scale)),
          if (qrLabel.isNotEmpty) pw.SizedBox(height: 6),
          if (qrLabel.isNotEmpty) pw.Center(child: pw.Text(qrLabel, style: pw.TextStyle(fontSize: 10 * scale))),
        ],
      ],
    ),
  );
  return document.save();
}

/// Bloc d'un document : un passage, ou une note avec sa couleur et sa mise en forme.
typedef PdfBlock = ({String title, String text, int? color});

/// Document fait de blocs (export d'une collection).
Future<Uint8List> buildBlocksPdf({required String title, String description = '', required List<PdfBlock> blocks}) async {
  final document = pw.Document(theme: await everaryPdfTheme());
  document.addPage(
    pw.MultiPage(
      margin: const pw.EdgeInsets.all(56),
      build: (context) => [
        pw.Text(title, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 16),
        if (description.isNotEmpty) pw.Paragraph(text: description, style: const pw.TextStyle(fontSize: 12)),
        for (final block in blocks) ...[
          // La couleur d'une note est posée en bandeau : contrairement à un fond, il peut passer d'une page à l'autre
          if (block.color != null) pw.Container(height: 5, color: PdfColor.fromInt(block.color!)),
          if (block.title.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4, bottom: 3),
              child: pw.Text(block.title, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ),
          ..._richParagraphs(block.text),
          pw.SizedBox(height: 14),
        ],
      ],
    ),
  );
  return document.save();
}

/// Transforme le texte (brut ou enrichi) d'une note en paragraphes PDF : gras, italique, souligné, couleur, listes.
List<pw.Widget> _richParagraphs(String content) {
  const base = pw.TextStyle(fontSize: 11, lineSpacing: 2);
  pw.Widget paragraph(List<pw.InlineSpan> spans) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.RichText(text: pw.TextSpan(style: base, children: spans)),
  );
  // Les icônes de la police JW n'existent pas dans la police du PDF
  String clean(String text) => text.replaceAll(RegExp('[\uE000-\uF8FF]'), '');

  if (!isRichNoteContent(content)) {
    return [
      for (final line in content.split('\n'))
        if (line.trim().isNotEmpty) paragraph([pw.TextSpan(text: clean(line))]),
    ];
  }

  final result = <pw.Widget>[];
  var spans = <pw.InlineSpan>[];
  void flush() {
    if (spans.isNotEmpty) result.add(paragraph(spans));
    spans = [];
  }

  PdfColor? color(String? value) {
    if (value == null) return null;
    final hex = RegExp(r'^#([0-9a-fA-F]{6})').firstMatch(value.trim());
    if (hex != null) return PdfColor.fromHex('#${hex.group(1)}');
    final rgb = RegExp(r'rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)').firstMatch(value);
    if (rgb == null) return null;
    return PdfColor.fromInt(0xFF000000 | int.parse(rgb.group(1)!) << 16 | int.parse(rgb.group(2)!) << 8 | int.parse(rgb.group(3)!));
  }

  void walk(dom.Node node, pw.TextStyle style) {
    if (node is dom.Text) {
      final text = clean(node.text);
      if (text.isNotEmpty) spans.add(pw.TextSpan(text: text, style: style));
      return;
    }
    if (node is! dom.Element) return;
    final tag = node.localName;
    final css = node.attributes['style'] ?? '';
    var next = style;
    if (tag == 'b' || tag == 'strong' || css.contains('font-weight: bold')) next = next.copyWith(fontWeight: pw.FontWeight.bold);
    if (tag == 'i' || tag == 'em' || css.contains('font-style: italic')) next = next.copyWith(fontStyle: pw.FontStyle.italic);
    if (tag == 'u' || css.contains('underline')) next = next.copyWith(decoration: pw.TextDecoration.underline);
    final tint = color(node.attributes['color'] ?? RegExp(r'(?:^|;)\s*color\s*:\s*([^;]+)').firstMatch(css)?.group(1));
    if (tint != null) next = next.copyWith(color: tint);

    final block = const {'div', 'p', 'li', 'blockquote', 'ul', 'ol', 'tr', 'table'}.contains(tag);
    if (block || tag == 'br') flush();
    if (tag == 'li') spans.add(pw.TextSpan(text: '•  ', style: style));
    for (final child in node.nodes) {
      walk(child, next);
    }
    if (block) flush();
  }

  for (final node in html_parser.parseFragment(content.substring(kRichNoteMarker.length)).nodes) {
    walk(node, const pw.TextStyle());
  }
  flush();
  return result;
}
