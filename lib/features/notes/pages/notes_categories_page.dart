import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/features/notes/widgets/note_item_widget.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/notes/widgets/keep_alive_note_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/tag_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class NotesTagsPage extends StatefulWidget {
  const NotesTagsPage({super.key});

  @override
  _NotesTagsPageState createState() => _NotesTagsPageState();
}

class _NotesTagsPageState extends State<NotesTagsPage> {
  String searchQuery = '';
  bool showAllCategories = false;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    debugForceSkeletons.addListener(_onDebugSkeletons);
  }

  void _onDebugSkeletons() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    debugForceSkeletons.removeListener(_onDebugSkeletons);
    _debounce?.cancel();
    super.dispose();
  }

  bool _sortByTitle = false;

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    final notesController = context.watch<NotesController>();
    final tagsController = context.watch<TagsController>();

    // Notes et catégories ne sont plus chargées au démarrage : on s'assure que le chargement est lancé.
    if (!notesController.isLoaded) Future.microtask(() => notesController.loadNotes());
    if (!tagsController.isLoaded) Future.microtask(() => tagsController.loadTags());

    // Le filtrage est fait ICI, une seule fois par build.
    // (Le debounce ne fait plus que déclencher un rebuild.)
    final String normalizedQuery = normalize(searchQuery);

    final List<Tag> currentTags = tagsController.tags;
    final List<Tag> filteredTags = searchQuery.isEmpty
        ? currentTags
        : currentTags
            .where((tag) => normalize(tag.name).contains(normalizedQuery))
            .toList();

    final List<Note> currentNotes = notesController.getNotes();
    final List<Note> filteredNotes = searchQuery.isEmpty
        ? List.of(currentNotes)
        : currentNotes.where((note) {
            final normalizedTitle = note.title != null ? normalize(note.title!) : '';
            final normalizedContent = note.content != null ? normalize(note.content!) : '';
            return normalizedTitle.contains(normalizedQuery) ||
                normalizedContent.contains(normalizedQuery);
          }).toList();

    if (_sortByTitle) {
      filteredNotes.sort((a, b) => normalize(a.title ?? '').compareTo(normalize(b.title ?? '')));
    }

    // Les 4 catégories des notes les plus récentes, comme JW Library
    final List<Tag> shownTags;
    if (showAllCategories || searchQuery.isNotEmpty) {
      shownTags = filteredTags;
    } else {
      final recent = <int>{};
      for (final note in currentNotes) {
        recent.addAll(note.tagsId);
        if (recent.length >= 4) break;
      }
      shownTags = [for (final id in recent.take(4)) ...currentTags.where((t) => t.id == id)];
    }

    // Squelettes : tant que les données ne sont pas lues (ou en mode debugForceSkeletons).
    final bool forceSkeletons = debugForceSkeletons.value;
    final bool showTagsSkeleton = forceSkeletons || (!tagsController.isLoaded && currentTags.isEmpty);
    final bool showNotesSkeleton = forceSkeletons || (!notesController.isLoaded && currentNotes.isEmpty);

    return AppPage(
      appBar: MainAppBar(
        title: i18n().navigation_notes_and_tag,
        subTitle: i18n().label_tags_and_notes(
          formatNumber(filteredTags.length),
          formatNumber(filteredNotes.length),
        ),
        actions: [
          IconTextButton(
            icon: Icon(JwIcons.note_plus),
            text: i18n().action_add_a_note,
            onPressed: (BuildContext context) async {
              Note note = await notesController.addNote();
              await showPage(NotePage(note: note));
            },
          ),
          IconTextButton(
            icon: Icon(JwIcons.tag_plus),
            text: i18n().action_add_a_tag,
            onPressed: (BuildContext context) async {
              await showAddTagDialog(context, false);
            },
          ),
          IconTextButton(
            icon: Icon(JwIcons.arrow_circular_left_clock),
            text: i18n().action_history,
            onPressed: (BuildContext context) {
              HistoryDatabase().showHistoryDialog(context);
            },
          ),
        ],
      ),
      body: CenteredMaxWidth(
        child: CustomScrollView(
          physics: const ClampingScrollPhysics(),
          slivers: [
          // ── Barre de recherche ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                left: contentpadding,
                right: contentpadding,
                top: contentpadding,
                bottom: AppSpacing.s16,
              ),
              child: TextField(
                style: const TextStyle(fontSize: 16),
                onChanged: (value) {
                  searchQuery = value;
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 250), () {
                    if (mounted) setState(() {});
                  });
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Rechercher des notes et des catégories',
                  hintStyle: TextStyle(color: greyColor),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                  suffixIconConstraints: const BoxConstraints(),
                  suffixIcon: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(color: Color(0xFF4A6DA7), borderRadius: BorderRadius.horizontal(right: Radius.circular(4))),
                    child: const Icon(JwIcons.magnifying_glass, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ),
          ),

          // ── Tags (squelette : mêmes marges et mêmes pastilles que la vraie liste) ──
          if (showTagsSkeleton)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: contentpadding),
                child: const TagsSkeleton(topPadding: 0),
              ),
            )
          else
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: contentpadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final category in shownTags) NoteTagPill(label: category.name, onTap: () => showPage(TagPage(tag: category)))],
                  ),
                  if (searchQuery.isEmpty && filteredTags.length > shownTags.length || showAllCategories)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: InkWell(
                        onTap: () => setState(() => showAllCategories = !showAllCategories),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              showAllCategories ? i18n().action_collapse : 'Tout voir · ${i18n().label_all_tags(formatNumber(filteredTags.length)).replaceFirst(RegExp(r'^\D*(?=\d)'), '')}',
                              style: TextStyle(fontSize: 14, color: Theme.of(context).primaryColor),
                            ),
                            const SizedBox(width: AppSpacing.s4),
                            Icon(showAllCategories ? Icons.expand_less : Icons.expand_more, size: 18, color: Theme.of(context).primaryColor),
                          ],
                        ),
                      ),
                    ),
                  const Divider(height: 32),
                  InkWell(
                    onTap: () => setState(() => _sortByTitle = !_sortByTitle),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(JwIcons.arrows_up_down, size: 18, color: Theme.of(context).primaryColor),
                        const SizedBox(width: 8),
                        Text(_sortByTitle ? 'Titre' : 'Consultés récemment', style: TextStyle(fontSize: 15, color: Theme.of(context).primaryColor)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s16)),

          // ── Notes : une colonne, cartes à leur hauteur ──
          if (showNotesSkeleton)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: contentpadding),
              sliver: SliverList.builder(
                itemCount: 4,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: NoteCardSkeleton(height: 160, index: index),
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(contentpadding, 0, contentpadding, contentpadding),
              sliver: SliverList.builder(
                itemCount: filteredNotes.length,
                itemBuilder: (context, index) {
                  final note = filteredNotes[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: KeepAliveNoteItem(
                      key: ValueKey('note_${note.guid}'),
                      note: note,
                      onUpdated: () => setState(() {}),
                      searchQuery: searchQuery,
                      fullNote: true,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      ),
    );
  }
}