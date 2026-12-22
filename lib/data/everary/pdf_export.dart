import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Thème PDF avec la police de l'app (les polices PDF de base n'ont ni les apostrophes ni beaucoup d'accents).
Future<pw.ThemeData> everaryPdfTheme() async {
  Future<pw.Font> font(String name) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  return pw.ThemeData.withFont(
    base: await font('Roboto-Regular'),
    bold: await font('Roboto-Bold'),
    italic: await font('Roboto-Italic'),
    boldItalic: await font('Roboto-BoldItalic'),
  );
}

/// Document simple : titre, paragraphes et QR code optionnel.
Future<Uint8List> buildTextPdf({
  required String body,
  String title = '',
  String header = '',
  String qrData = '',
  String qrLabel = '',
}) async {
  final document = pw.Document(theme: await everaryPdfTheme());
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(56),
      build: (context) => [
        if (header.isNotEmpty) pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text(header)),
        if (header.isNotEmpty) pw.SizedBox(height: 24),
        if (title.isNotEmpty) pw.Text(title, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        if (title.isNotEmpty) pw.SizedBox(height: 16),
        for (final paragraph in body.split('\n'))
          paragraph.trim().isEmpty
              ? pw.SizedBox(height: 10)
              : pw.Paragraph(text: paragraph, style: const pw.TextStyle(fontSize: 12, lineSpacing: 3), margin: const pw.EdgeInsets.only(bottom: 4)),
        if (qrData.isNotEmpty) ...[
          pw.SizedBox(height: 28),
          pw.Center(child: pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: qrData, width: 110, height: 110)),
          if (qrLabel.isNotEmpty) pw.SizedBox(height: 6),
          if (qrLabel.isNotEmpty) pw.Center(child: pw.Text(qrLabel, style: const pw.TextStyle(fontSize: 10))),
        ],
      ],
    ),
  );
  return document.save();
}
