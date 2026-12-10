// À placer dans : lib/core/utils/note_rich_text.dart
//
// Format de Note.content :
//   - '<!--jwrich-->' + HTML  -> note à texte riche (éditée par NoteView.js)
//   - sinon                   -> ancienne note en texte brut

const String kRichNoteMarker = '<!--jwrich-->';

bool isRichNoteContent(String? content) => content != null && content.startsWith(kRichNoteMarker);

/// Texte brut d'une note (aperçu dans NoteItemWidget, recherche...).
/// Un contenu sans marqueur est renvoyé tel quel.
String richNoteToPlainText(String? content) {
  if (content == null || content.isEmpty) return '';
  if (!isRichNoteContent(content)) return content;

  var s = content.substring(kRichNoteMarker.length);

  // Sauts de ligne / puces avant de retirer les balises
  s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  s = s.replaceAllMapped(RegExp(r'<li[^>]*>', caseSensitive: false), (_) => '• ');
  s = s.replaceAll(RegExp(r'</(td|th)>', caseSensitive: false), '  ');   // cellules d'un tableau
  s = s.replaceAll(RegExp(r'</(div|p|li|blockquote|ul|ol|tr)>', caseSensitive: false), '\n');
  s = s.replaceAll(RegExp(r'<[^>]*>'), '');

  s = s
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&'); // & en dernier

  // Icônes de la police JW (zone d'usage privé) : pas affichables en texte brut
  s = s.replaceAll(RegExp('[\uE000-\uF8FF]'), '');

  return s.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}