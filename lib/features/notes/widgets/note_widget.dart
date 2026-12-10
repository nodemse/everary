import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/note_rich_text.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/features/notes/controllers/note_controller.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';

class NoteWidget extends StatefulWidget {
  const NoteWidget({super.key});

  @override
  _NoteWidgetState createState() => _NoteWidgetState();
}

class _NoteWidgetState extends State<NoteWidget> {
  String? noteGuid;

  @override
  void initState() {
    super.initState();
    noteController.addListener(_onControllerChanged);
    noteGuid = noteController.currentNoteguid;
  }

  @override
  void dispose() {
    noteController.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {
        noteGuid = noteController.currentNoteguid;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notesController = context.watch<NotesController>();
    final note = notesController.getNoteByGuid(noteController.currentNoteguid ?? '');

    if (note == null || !noteController.isVisible) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Titre et contenu peuvent être du HTML (note à texte riche) : on affiche du texte brut sur une ligne
    String oneLine(String? v) => richNoteToPlainText(v).replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();
    final title = oneLine(note.title);
    final content = oneLine(note.content);

    return GestureDetector(
      onTap: () {
        showPage(NotePage(note: note));
      },
      child: Container(
        width: double.infinity,
        height: kNoteHeight, // Utilisation de ta constante
        decoration: BoxDecoration(
          color: note.getColor(context),
        ),
        child: Row(
          children: [
            // Icône de gauche : Chevron Up
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              child: Icon(
                JwIcons.chevron_up,
                color: isDark ? AppColors.white : AppColors.grey5B5B5B,
                size: 23,
              ),
            ),
        
            // Centre : Titre et Contenu
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center, // Centre verticalement
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (title.isNotEmpty)
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? AppColors.white : AppColors.black,
                          height: 1.2,
                          fontSize: 12.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    Text(
                      content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
                        height: 1.2,
                        fontSize: 11.5,
                      ),
                      textAlign: TextAlign.center,                   
                    ),
                  ],
                ),
              ),
            ),
        
            // Icône de droite : Fermer (X)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.s8),
              child: IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  JwIcons.x,
                  color: isDark ? AppColors.white : AppColors.grey5B5B5B,
                  size: 23,
                ),
                onPressed: () {
                  noteController.hide();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}