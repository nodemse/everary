import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';

final RegExp clRegex = RegExp(r'<span class="cl">(.*?)<\/span>');

final RegExp vlRegex = RegExp(r'<span class="vl">(.*?)<\/span>');

String formatVerseHtml(Map<String, dynamic> verseData, Publication bible) {
  final StringBuffer buffer = StringBuffer();
  String label = verseData['Label'] as String? ?? '';
  final langCode = bible.mepsLanguage.primaryIetfCode;

  if (label.isNotEmpty) {
    // Utilise tes Regex existantes ici ou une version simplifiée
    label = label.replaceAllMapped(RegExp(r'(\d+)'), (m) => 
      '<span class="vl">${formatNumber(int.parse(m.group(1)!), localeCode: langCode)}</span>');
  }
  buffer.write(label);

  if (verseData['Content'] != null) {
    buffer.write(decodeBlobContent(verseData['Content'] as Uint8List, bible.hash!));
  }
  return buffer.toString();
}
