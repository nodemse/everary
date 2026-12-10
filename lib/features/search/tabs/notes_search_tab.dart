import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/features/notes/widgets/keep_alive_note_item.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class NotesSearchTab extends StatefulWidget {
  final SearchPageController model;

  const NotesSearchTab({super.key, required this.model});

  @override
  _NotesSearchTabState createState() => _NotesSearchTabState();
}

class _NotesSearchTabState extends State<NotesSearchTab> {

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<NotesController>().searchNotes(widget.model.query);
    final double contentPadding = AppDimensions.getContentPadding();

    if (notes.isEmpty) {
      return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
    } 

    return ListView.builder(
      // On passe la liste actuelle à la fonction de reorder pour éviter les décalages
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.all(contentPadding),
      itemCount: notes.length,
      itemBuilder: (context, index) {
        final note = notes[index];

        if (note.guid.isEmpty) {
          return SizedBox.shrink(key: ValueKey('empty_$index'));
        }

        return Padding(
          key: ValueKey(note.guid),
          padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
          child: KeepAliveNoteItem(
            note: note,
            onUpdated: () => setState(() {}),
            searchQuery: widget.model.query,
          ),
        );
      },
    );
  }
}
