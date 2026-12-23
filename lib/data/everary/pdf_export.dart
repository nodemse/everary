import 'package:flutter/services.dart';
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
