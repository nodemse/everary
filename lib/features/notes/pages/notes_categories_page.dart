import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';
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

  /// Retourne le nombre de colonnes selon la largeur d'écran
  int _columnCount(double width) {
    if (width >= 1800) return 4;
    if (width >= 1200) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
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
        ? currentNotes
        : currentNotes.where((note) {
            final normalizedTitle = note.title != null ? normalize(note.title!) : '';
            final normalizedContent = note.content != null ? normalize(note.content!) : '';
            return normalizedTitle.contains(normalizedQuery) ||
                normalizedContent.contains(normalizedQuery);
          }).toList();

    final int columns = _columnCount(screenWidth);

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
      body: RepaintBoundary(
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
                keyboardType: TextInputType.text,
                style: isDesktop() ? const TextStyle(fontSize: 14) : null,
                onChanged: (value) {
                  searchQuery = value;
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 250), () {
                    if (mounted) setState(() {});
                  });
                },
                // Desktop : même champ que la barre de recherche de l'appbar (Fluent)
                decoration: isDesktop()
                    ? fluentSearchDecoration(context, hint: i18n().search_bar_search, icon: JwIcons.magnifying_glass)
                    : InputDecoration(
                  isDense: true,
                  hintText: i18n().search_bar_search,
                  hintStyle: TextStyle(color: greyColor),
                  prefixIcon: Icon(JwIcons.magnifying_glass, color: greyColor),
                  contentPadding: const EdgeInsets.all(AppSpacing.s10),
                  visualDensity: VisualDensity.compact,
                  border: UnderlineInputBorder(
                    borderSide: BorderSide(color: greyColor),
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: greyColor),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: greyColor),
                  ),
                ),
                cursorColor: Theme.of(context).primaryColor,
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
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...(showAllCategories
                          ? filteredTags
                          : filteredTags.take(10))
                      .map((category) {
                    return ElevatedButton(
                      onPressed: () async {
                        await showPage(TagPage(tag: category));
                      },
                      style: ButtonStyle(
                        minimumSize:
                            WidgetStateProperty.all<Size>(const Size(0, 30)),
                        padding:
                            WidgetStateProperty.all<EdgeInsetsGeometry>(
                          const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s15, vertical: 13),
                        ),
                        backgroundColor:
                            WidgetStateProperty.all<Color>(
                          isDark
                              ? AppColors.grey333333
                              : AppColors.greyD8D8D8,
                        ),
                        // Pastille ronde (le thème Fluent met 4px sur les boutons)
                        shape: WidgetStateProperty.all<OutlinedBorder>(const StadiumBorder()),
                      ),
                      child: Text(
                        category.name,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark
                              ? AppColors.linkBlueDark
                              : AppColors.linkBlueLight,
                        ),
                      ),
                    );
                  }),
                  if (filteredTags.length > 10)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          showAllCategories = !showAllCategories;
                        });
                      },
                      style: ButtonStyle(
                        minimumSize:
                            WidgetStateProperty.all<Size>(const Size(0, 30)),
                        padding:
                            WidgetStateProperty.all<EdgeInsetsGeometry>(
                          const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s10, vertical: 13),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            showAllCategories
                                ? i18n().action_collapse
                                : i18n().label_all_tags(
                                    formatNumber(filteredTags.length)),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s4),
                          Icon(
                            showAllCategories
                                ? Icons.expand_less
                                : Icons.expand_more,
                            size: 18,
                            color: Theme.of(context).primaryColor,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s16)),

          // ── Liste / Grille de notes (squelette : même grille de cartes de 260 px) ──
          if (showNotesSkeleton)
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: contentpadding),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  mainAxisExtent: 260,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => NoteCardSkeleton(height: 260, index: index),
                  childCount: columns * 3,
                ),
              ),
            )
          else
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: contentpadding),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                mainAxisExtent: 260,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final note = filteredNotes[index];
                  return KeepAliveNoteItem(
                    key: ValueKey('note_${note.guid}'),
                    note: note,
                    onUpdated: () => setState(() {}),
                    searchQuery: searchQuery,
                    fixedHeight: 260,
                  );
                },
                childCount: filteredNotes.length,
                // Plus de keep-alive : seules les cartes visibles existent
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                addSemanticIndexes: false,
              ),
            ),
          )
        ],
      ),
      ),
    );
  }
}