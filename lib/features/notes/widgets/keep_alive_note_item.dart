import 'package:material_ui/material_ui.dart';

import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/notes/widgets/note_item_widget.dart';

/// Élément de note utilisé dans les listes (`notes_search_tab`,
/// `notes_categories_page` et `tag_page`).
///
/// Le keep-alive a été retiré : garder TOUTES les cartes vivantes dans une
/// grille faisait exploser la mémoire et le coût de layout. Le cache statique
/// de `NoteItemWidget` rend de toute façon la reconstruction d'une carte peu
/// coûteuse (plus aucune requête n'est relancée).
class KeepAliveNoteItem extends StatelessWidget {
  final Note note;
  final Tag? tag;
  final VoidCallback onUpdated;
  final String? searchQuery;
  final bool fullNote;
  final double? fixedHeight;

  const KeepAliveNoteItem({
    super.key,
    required this.note,
    required this.onUpdated,
    this.tag,
    this.searchQuery,
    this.fullNote = false,
    this.fixedHeight,
  });

  @override
  Widget build(BuildContext context) {
    return NoteItemWidget(
      note: note,
      tag: tag,
      onUpdated: onUpdated,
      fullNote: fullNote,
      highlightQuery: searchQuery,
      fixedHeight: fixedHeight,
    );
  }
}