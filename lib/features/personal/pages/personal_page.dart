import 'package:everary/shared/actions/note_menu.dart';
import 'package:everary/shared/widgets/jw_card_grid.dart';
import 'package:everary/features/notes/widgets/note_item_widget.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/features/study/study_section.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/core/platform/platform.dart';

import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/import_export/userdata_import_export.dart';
import 'package:everary/data/import_export/userdata_delta_handlers.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/features/backup/pages/transfer_backup_page.dart';
import 'package:everary/features/jwhub/jwhub_banner.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/notes/pages/notes_categories_page.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/core/utils/note_rich_text.dart';
import 'package:everary/features/playlists/pages/playlist_page.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'package:everary/features/playlists/pages/playlists_page.dart';
import 'package:everary/features/playlists/widgets/playlist_thumbnail.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/dialogs/tag_dialogs.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:provider/provider.dart';

class PersonalPage extends StatefulWidget {
  const PersonalPage({super.key});

  @override
  PersonalPageState createState() => PersonalPageState();
}

class PersonalPageState extends State<PersonalPage> {
  List<Playlist> playlists = [];

  /// false tant que les playlists ne sont pas lues : squelette au lieu du message « aucune playlist ».
  bool playlistsLoaded = false;

  @override
  void initState() {
    super.initState();
    initPlaylist();
    // Notes et tags ne sont plus chargés au démarrage : la page Personnel les demande ici.
    context.read<NotesController>().loadNotes();
    context.read<TagsController>().loadTags();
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

  Widget _buildNotesSkeleton() => const NotesSkeleton();

  Future<void> reloadData() async {
    initPlaylist();
  }

  /// Nombre d'éléments par liste, et nombre total de listes.
  Map<int, int> playlistCounts = {};
  int playlistTotal = 0;

  Future<void> _loadPlaylists() async {
    playlists = await UserdataDatabase().getPlaylists(limit: 20);
    final rows = await UserdataDatabase().database.rawQuery(
      'SELECT Tag.TagId AS Id, COUNT(TagMap.TagMapId) AS Total FROM Tag LEFT JOIN TagMap ON TagMap.TagId = Tag.TagId WHERE Tag.Type = 2 GROUP BY Tag.TagId',
    );
    playlistCounts = {for (final row in rows) row['Id'] as int: row['Total'] as int};
    playlistTotal = rows.length;
    playlistsLoaded = true;
  }

  Future<void> initPlaylist() async {
    await _loadPlaylists();
    if (!mounted) return;
    setState(() {});
  }

  void clearPlaylist() {
    playlists = [];
    setState(() {});
  }

  Future<void> refreshPlaylist() async {
    await _loadPlaylists();
    if (!mounted) return;
    setState(() {});
  }

  Future<void> refreshTag() async {
    setState(() {});
  }

  Future<void> openPlaylist(Playlist playlist) async {
    GlobalKeyService.mainPageKey.currentState?.changeNavBarIndex(5, goToFirstPage: true);
    await showPage(PlaylistPage(playlist: playlist));
    initPlaylist();
  }

  Future<void> _newNote(NotesController controller) async {
    final Note note = await controller.addNote();
    await showPage(NotePage(note: note, autoFocus: true));
  }

  Future<void> _newPlaylist() async {
    await showAddTagDialog(context, true);
    initPlaylist();
  }

  Widget buildSectionHeaderNotesTags(BuildContext context, NotesController controller) {
    return TabSectionHeader(
      title: i18n().navigation_notes_and_tag,
      onSeeAll: () => showPage(NotesTagsPage()),
      actions: [
        IconButton(
          icon: Icon(JwIcons.note_plus, color: Theme.of(context).primaryColor, size: 22),
          onPressed: () => _newNote(controller),
        ),
      ],
    );
  }

  Widget buildSectionHeaderPlaylist(BuildContext context) {
    return TabSectionHeader(
      title: i18n().navigation_playlists,
      onSeeAll: () async {
        await showPage(PlaylistsPage());
        initPlaylist();
      },
      actions: [
        PopupMenuButton<void>(
          icon: Icon(
            JwIcons.list_plus,
            color: Theme.of(context).primaryColor,
            size: 22,
          ),
          // Navigateur racine : le menu passe AU-DESSUS de la barre du bas
          useRootNavigator: true,
          onOpened: () => GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(true),
          onCanceled: () => GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(false),
          itemBuilder: (ctx) => [
            buildPopupMenuItem(JwIcons.plus, i18n().action_create_a_playlist, () async {
              GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(false);
              await showAddTagDialog(context, true);
              initPlaylist();
            }),
            buildPopupMenuItem(JwIcons.document, i18n().action_import_playlist, () async {
              GlobalKeyService.mainPageKey.currentState?.togglePopMenuOpen(false);
              await importPlaylist(context);
            }),
          ],
        ),
      ],
    );
  }

  /// Catégories en pastilles, suivies du bouton « nouvelle catégorie ».
  /// Les catégories des notes les plus récentes d'abord (4 comme JW Library).
  List<Tag> _recentTags(BuildContext context, List<Tag> tags) {
    final recent = <int>{};
    for (final note in context.read<NotesController>().getNotes()) {
      recent.addAll(note.tagsId);
      if (recent.length >= 4) break;
    }
    final result = [for (final id in recent.take(4)) ...tags.where((t) => t.id == id)];
    return result.isEmpty ? tags.take(4).toList() : result;
  }

  Widget _buildTagChips(BuildContext context, List<Tag> tags) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: Wrap(
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final tag in _recentTags(context, tags))
            NoteTagPill(label: tag.name, onTap: () => showPage(TagPage(tag: tag))),
          IconButton(
            icon: Icon(JwIcons.tag_plus, size: 20, color: Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B),
            onPressed: () => showAddTagDialog(context, false),
          ),
        ],
      ),
    );
  }

  /// Note en aperçu, comme JW Library : fond de sa couleur, titre puis une ligne du contenu et « … ».
  Widget _buildNoteCard(Note note, BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color text = isDark ? AppColors.white : AppColors.black;
    final title = richNoteToPlainText(note.title).trim();
    final content = richNoteToPlainText(note.content).replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();
    final notes = context.read<NotesController>();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Material(
        color: note.getColor(context),
        child: InkWell(
          onTap: () => showPage(NotePage(note: note)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsetsDirectional.fromSTEB(AppSpacing.s24, AppSpacing.s12, AppSpacing.s20, AppSpacing.s12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title.isNotEmpty) Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: text)),
                      if (content.isNotEmpty) Text(content, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.4, color: text)),
                    ],
                  ),
                ),
                PopupMenuButton<dynamic>(
                  icon: Icon(JwIcons.three_dots_horizontal, color: text, size: 20),
                  useRootNavigator: true,
                  itemBuilder: (context) => [
                    appPopupMenuItem(icon: JwIcons.trash, title: i18n().action_delete, onTap: () => notes.removeNote(note.guid)),
                    appPopupMenuItem(icon: JwIcons.folder, title: i18n().va_collect, onTap: () => collectEntry(() async => noteCollectionData(note))),
                    ...noteShareMenuItems<dynamic>(note),
                    noteColorMenuItem<dynamic>(note, (index) => notes.changeNoteColor(note.guid, 0, index)),
                    const PopupMenuDivider(),
                    noteDatesMenuItem<dynamic>(note),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Lien de bas de section (« 12 notes ») vers la liste complète.
  Widget _footerLink(String label, VoidCallback onPressed) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton(onPressed: onPressed, child: Text(label)),
      );

  /// Ligne d'une liste de lecture : vignette, nom, nombre d'éléments et menu.
  Widget _buildPlaylistRow(Playlist playlist, BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final int count = playlistCounts[playlist.id] ?? 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openPlaylist(playlist),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: Row(
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(kRoundedBorderRadius), child: PlaylistThumbnail(playlist: playlist, size: 64)),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(playlist.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight)),
                    Text(count > 1 ? '$count éléments' : '$count élément', style: TextStyle(fontSize: 13, color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B)),
                  ],
                ),
              ),
              PopupMenuButton(
                icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, AppColors.greyC0C0C0)),
                useRootNavigator: true,
                itemBuilder: (context) => [
                  buildPopupMenuItem(JwIcons.folder, i18n().va_collect, () => collectEntry(() async => tagCollectionData(playlist))),
                  buildPopupMenuItem(JwIcons.pencil, i18n().action_rename, () async {
                    await showEditTagDialog(context, playlist);
                    initPlaylist();
                  }),
                  buildPopupMenuItem(JwIcons.trash, i18n().action_delete, () async {
                    await showDeleteTagDialog(context, playlist);
                    initPlaylist();
                  }),
                  buildPopupMenuItem(JwIcons.share, i18n().action_share, () {
                    showSharePlaylist(context, playlist);
                  }),
                  if (isDesktop())
                    buildPopupMenuItem(JwIcons.cloud_arrow_up, i18n().action_export, () {
                      showExportPlaylist(context, playlist);
                    }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isRtl = Directionality.of(context) == TextDirection.rtl;
    final double contentpadding = AppDimensions.getContentPadding();

    final notesController = context.watch<NotesController>();
    final allNotes = notesController.getNotes();
    final int noteCount = allNotes.length;
    final tagsController = context.watch<TagsController>();
    final tags = tagsController.tags;

    // Mode debug : fige tous les skeletons de la page (les en-têtes de section restent réels).
    final bool forceSkeletons = debugForceSkeletons.value;

    // Tant que les notes / catégories ne sont pas lues : squelettes (et on s'assure que le chargement est lancé).
    if (!notesController.isLoaded) Future.microtask(() => notesController.loadNotes());
    if (!tagsController.isLoaded) Future.microtask(() => tagsController.loadTags());

    return AppPage(
      appBar: MainAppBar(
        title: i18n().navigation_personal_study,
        actions: [
          IconTextButton(
              icon: const Icon(JwIcons.device_arrows_left_right),
              text: i18n().settings_userdata_import,
              onPressed: (anchorContext) {
                final List<PopupMenuEntry> menuItems = [
                  appPopupMenuItem(
                    value: 'cloud_import',
                    icon: JwIcons.cloud_arrow_down,
                    title: i18n().settings_cloud_userdata_import,
                  ),
                  appPopupMenuItem(
                    value: 'cloud_export',
                    icon: JwIcons.cloud_arrow_up,
                    title: i18n().settings_cloud_userdata_export,
                  ),
                  const PopupMenuDivider(),
                  appPopupMenuItem(
                    value: 'import',
                    icon: JwIcons.device_arrow_left,
                    title: i18n().settings_userdata_import,
                  ),
                  appPopupMenuItem(
                    value: 'export',
                    icon: JwIcons.device_arrow_right,
                    title: i18n().settings_userdata_export,
                  ),
                  appPopupMenuItem(
                    value: 'export_jwlibrary',
                    icon: JwIcons.jwlibrary,
                    title: i18n().settings_userdata_export_jwlibrary,
                  ),
                  if (Platform.isAndroid) ...[
                    const PopupMenuDivider(),
                    appPopupMenuItem(
                      value: 'nearby_send',
                      icon: JwIcons.device_arrows_left_right,
                      title: i18n().transfer_local_between_devices,
                    ),
                  ],
                  const PopupMenuDivider(),
                  appPopupMenuItem(
                    value: 'reset',
                    icon: JwIcons.trash,
                    title: i18n().settings_userdata_reset,
                  ),
                ];

                // 2. Afficher le menu avec les options
                showMenu(
                  context: context,
                  elevation: 8.0,
                  items: menuItems,
                  initialValue: null,
                  position: RelativeRect.fromLTRB(
                    isRtl ? 10 : MediaQuery.of(context).size.width - 210, // left
                    40, // top
                    isRtl ? MediaQuery.of(context).size.width - 210 : 10, // right
                    0, // bottom
                  ),
                ).then((res) {
                  if (res != null) {
                    switch (res) {
                      case 'cloud_import':
                        handleReceivedOnCloud(context);
                        break;
                      case 'cloud_export':
                        handleSyncOnCloud(context);
                        break;
                      case 'delta_send':
                        handleSendDelta(context);
                        break;
                      case 'delta_receive':
                        handleReceiveDeltas(context);
                        break;
                      case 'delta_import':
                        handleImportDeltaFile(context);
                        break;
                      case 'delta_export':
                        handleExportDeltaFile(context);
                        break;
                      case 'import':
                        handleImport(context);
                        break;
                      case 'export':
                        handleExport(context);
                        break;
                      case 'export_jwlibrary':
                        handleExport(context, isJwLibrary: true);
                        break;
                      case 'nearby_send':
                        showPage(TransferBackupPage());
                        break;
                      case 'reset':
                        handleResetUserdata(context);
                        break;
                    }
                  }
                });
              }
          ),
          IconTextButton(inMenu: true, text: i18n().action_history, icon: Icon(JwIcons.arrow_circular_left_clock), onPressed: (anchorContext) { HistoryDatabase().showHistoryDialog(context); }),
        ],
      ),
      body: CenteredMaxWidth(
        child: SingleChildScrollView(
        padding: EdgeInsets.all(contentpadding),
        child: ListenableBuilder(
          listenable: Listenable.merge([PageLayout.personal.changes, Personalization.changes]),
          builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...PageLayout.personal.arrange({
            // En-tête : mon compte JW Hub
            'status': [const JwOutlineCard(padding: EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8), child: JwHubBanner())],
            'study': [const StudySection()],
            'collections': [const CollectionsSection()],
            'notes': [
            // Header Notes et Catégories
            buildSectionHeaderNotesTags(context, notesController),

            // Catégories en pastilles
            (forceSkeletons || (tags.isEmpty && !tagsController.isLoaded)) ? const TagsSkeleton() : _buildTagChips(context, tags),

            const SizedBox(height: AppSpacing.s20),

            if (forceSkeletons || (allNotes.isEmpty && !notesController.isLoaded))
              _buildNotesSkeleton()
            else if (allNotes.isEmpty)
              EmptySection(
                message: i18n().message_no_notes,
                label: 'Nouvelle note',
                icon: JwIcons.note_plus,
                onPressed: () => _newNote(notesController),
              )
            else ...[
              for (final note in allNotes.take(Personalization.personalNotes)) _buildNoteCard(note, context),
              _footerLink('${i18n().action_see_all} · ${noteCount > 1 ? '$noteCount notes' : '$noteCount note'}', () => showPage(NotesTagsPage())),
            ],

            ],
            'playlists': [
            // Header Listes de lectures
            buildSectionHeaderPlaylist(context),

        if (forceSkeletons || !playlistsLoaded)
          PlaylistsSkeleton(
            itemHeight: AppDimensions.itemHeight(),
            spacing: AppDimensions.itemSpacing(),
            minItemWidth: kMinItemWidth,
          )
        else if (playlists.isEmpty)
          EmptySection(message: i18n().message_no_playlists, label: 'Nouvelle liste de lecture', icon: JwIcons.list_plus, onPressed: _newPlaylist)
        else ...[
          for (final playlist in playlists.take(4)) _buildPlaylistRow(playlist, context),
          _footerLink(playlistTotal > 1 ? '$playlistTotal listes de lecture' : '$playlistTotal liste de lecture', () async {
            await showPage(PlaylistsPage());
            initPlaylist();
          }),
        ],
            ],
            }, separator: const SizedBox(height: 24)),
            CustomizeLayoutButton(PageLayout.personal),
          ],
        ),
        ),
      ),
      ),
    );
  }
}