import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/features/study/collections_page.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/notes/widgets/keep_alive_note_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/tag_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class TagPage extends StatefulWidget {
  final Tag tag;
  const TagPage({super.key, required this.tag});

  @override
  State<TagPage> createState() => _TagPageState();
}

class _TagPageState extends State<TagPage> {
  late Tag _tag;

  @override
  void initState() {
    super.initState();
    _tag = widget.tag;
    // Charger l'ordre enregistré (TagMap.Position)
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<NotesController>().loadTagOrder(_tag.id));
    debugForceSkeletons.addListener(_onDebugSkeletons);
  }

  void _onDebugSkeletons() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    debugForceSkeletons.removeListener(_onDebugSkeletons);
    super.dispose();
  }

  // --- Fonctions de réordonnancement ---
  Future<void> _onReorder(int oldIndex, int newIndex, List<Note> notes) async {
    if (oldIndex < newIndex) newIndex -= 1;
    final note = notes.removeAt(oldIndex);
    notes.insert(newIndex, note);

    await context
        .read<NotesController>()
        .reorderNotesInTag(_tag.id, notes.map((n) => n.guid).toList());
  }

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    
    // Récupération sécurisée des notes
    final notesController = context.watch<NotesController>();
    final List<Note> filteredNotes = notesController.getNotesFromTagId(_tag.id);

    // Squelette tant que les notes ne sont pas lues (ou en mode debugForceSkeletons).
    if (!notesController.isLoaded) Future.microtask(() => notesController.loadNotes());
    final bool showSkeleton =
        debugForceSkeletons.value || (!notesController.isLoaded && filteredNotes.isEmpty);

    return AppPage(
      appBar: MainAppBar(
        title: _tag.name,
        subTitle: i18n().label_tag_notes(filteredNotes.length),
        actions: [
          IconTextButton(
            icon: Icon(JwIcons.note_plus),
            onPressed: (BuildContext context) async {
              // UTILISER READ ICI (pas watch)
              final controller = context.read<NotesController>();
              Note note = await controller.addNote(tagsIds: [_tag.id]);
              await showPage(NotePage(note: note));
            },
          ),
          IconTextButton(
            icon: Icon(JwIcons.pencil),
            onPressed: (BuildContext context) async {
              Tag? updatedCategory = await showEditTagDialog(context, _tag);
              if (updatedCategory != null) {
                setState(() => _tag = updatedCategory);
              }
            },
          ),
          IconTextButton(
            icon: const Icon(JwIcons.folder),
            text: i18n().va_collect,
            onPressed: (BuildContext context) => collectEntry(() async => tagCollectionData(_tag)),
          ),
          IconTextButton(
            icon: Icon(JwIcons.tag_crossed),
            text: i18n().action_remove_tag,
            onPressed: (BuildContext context) async {
              bool? tagDeleted = await showDeleteTagDialog(context, _tag);
              if (tagDeleted == true) {
                GlobalKeyService.mainPageKey.currentState?.handleBack(context);
              }
            },
          ),
        ],
      ),
      body: CenteredMaxWidth(
        child: showSkeleton
          ? ListView.builder(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.all(contentPadding),
              itemCount: 5,
              itemBuilder: (context, index) => Padding(
                padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
                child: NoteCardSkeleton(height: 140, index: index),
              ),
            )
          : ReorderableListView.builder(
        header: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_tag.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              Text(i18n().label_tag_notes(filteredNotes.length), style: const TextStyle(fontSize: 14)),
            ],
          ),
        ),
        // On passe la liste actuelle à la fonction de reorder pour éviter les décalages
        onReorder: (oldIdx, newIdx) => _onReorder(oldIdx, newIdx, filteredNotes),
        physics: const ClampingScrollPhysics(),
        // Desktop : pas de poignées visibles, on glisse la carte n'importe où
        buildDefaultDragHandles: isMobile(),
        padding: EdgeInsets.all(contentPadding),
        itemCount: filteredNotes.length,
        itemBuilder: (context, index) {
          final note = filteredNotes[index];

          if (note.guid.isEmpty) {
            return SizedBox.shrink(key: ValueKey('empty_$index'));
          }

          return ReorderableDragStartListener(
            // La clé doit être unique et persistante (le GUID est parfait)
            key: ValueKey(note.guid),
            index: index,
            enabled: isDesktop(),
            child: Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 6),
              child: KeepAliveNoteItem(
                note: note,
                tag: _tag,
                fullNote: true,
                // Utiliser context.read pour rafraîchir sans bloquer le thread de geste
                onUpdated: () => setState(() {}),
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}