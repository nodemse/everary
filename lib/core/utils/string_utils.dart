

import 'package:html/parser.dart' as html_parser;

import 'package:everary/core/utils/diacritic.dart';

/// Texte simple à partir de HTML (notes) : balises retirées, entités décodées (&amp; -> &),
/// retours à la ligne gardés pour <br>, paragraphes, blocs et éléments de liste.
String htmlToPlainText(String html) {
  if (!html.contains('<') && !html.contains('&')) return html;

  var s = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(RegExp(r'</(p|div|h[1-6]|li|ul|ol|blockquote)>', caseSensitive: false), '\n');

  // Le parseur retire les balises restantes et décode les entités
  s = html_parser.parseFragment(s).text ?? s;

  return s
      .replaceAll(' ', ' ')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

String capitalize(String s) => s[0].toUpperCase() + s.substring(1);

String removeDiacritics(String text) {
  return String.fromCharCodes(replaceCodeUnits(text.codeUnits));
}

String normalize(String s) {
  return removeDiacritics(s).toLowerCase();
}

String cleanCopiedText(String text) {
  String result = text;

  // 1. Transforme les "\n" textuels en vrais sauts de ligne
  result = result.replaceAll('\\n', '\n');

  // 2. Supprime les numéros Strong / ID de mots (ex: 26, 3114)
  result = result.replaceAll(RegExp(r'\s*\d{2,5}\s*'), ' ');

  // 3. Sépare les numéros de versets collés au début d'un mot (ex: "4L'amour" -> "4 L'amour")
  result = result.replaceAllMapped(RegExp(r'(\d)([a-zA-ZÀ-ÿ])'), (match) {
    return '${match.group(1)} ${match.group(2)}';
  });

  // 4. Supprime les crochets (ex: [d’orgueil] -> d’orgueil)
  result = result.replaceAll('[', '').replaceAll(']', '');

  // 5. Nettoie les espaces et les sauts de ligne multiples
  result = result.replaceAll(RegExp(r' {2,}'), ' ');   // Remplace les doubles espaces par un seul
  result = result.replaceAll(RegExp(r'\n{2,}'), '\n'); // Remplace les doubles sauts de ligne par un seul
  
  // 6. Nettoie le début et la fin (vire les espaces ET les \n au début/fin)
  result = result.trim(); 

  return result;
}
