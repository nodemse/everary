import 'package:everary/features/study/study_section.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'dart:io';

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
import 'package:everary/features/personal/pages/me_status_header.dart';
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
import 'package:everary/features/notes/widgets/note_rich_preview.dart';
import 'package:everary/core/utils/note_rich_text.dart';
import 'package:everary/features/playlists/pages/playlist_page.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'package:everary/features/playlists/pages/playlists_page.dart';
import 'package:everary/features/playlists/widgets/playlist_thumbnail.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/dialogs/tag_dialogs.dart';
import 'package:everary/shared/widgets/empty_message.dart';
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

  final GlobalKey<MeStatusHeaderState> meStatusHeaderKey = GlobalKey();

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

  /// Squelette des notes : mêmes règles que la vraie liste (liste de 4 en étroit, grille de 2 lignes en large).
  Widget _buildNotesSkeleton() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < kLargeScreenWidth) return const NotesSkeleton();
        int columns = (constraints.maxWidth / 325).floor();
        if (columns < 1) columns = 1;
        return NotesSkeleton(isGrid: true, crossAxisCount: columns);
      },
    );
  }

  Future<void> reloadData() async {
    initPlaylist();
  }

  Future<void> initPlaylist() async {
    playlists = await UserdataDatabase().getPlaylists(limit: 20);
    playlistsLoaded = true;
    if (!mounted) return;
    setState(() {});
  }

  void clearPlaylist() {
    playlists = [];
    setState(() {});
  }

  void clearProfile() {
    meStatusHeaderKey.currentState?.clearProfile();
  }

  Future<void> refreshPlaylist() async {
    playlists = await UserdataDatabase().getPlaylists(limit: 20);
    playlistsLoaded = true;
    if (!mounted) return;
    setState(() {});
  }

  Future<void> refreshProfile() async {
    meStatusHeaderKey.currentState?.loadProfile();
  }

  Future<void> refreshTag() async {
    setState(() {});
  }

  Future<void> openPlaylist(Playlist playlist) async {
    GlobalKeyService.mainPageKey.currentState?.changeNavBarIndex(5, goToFirstPage: true);
    await showPage(PlaylistPage(playlist: playlist));
    initPlaylist();
  }

  Widget buildSectionHeaderBibleReading() {
    return Padding(
      padding: const EdgeInsets.only(top: 0, bottom: 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () async {

            },
            child: Row(
              children: [
                Text(
                  i18n().navigation_bible_reading,
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: AppSpacing.s4),
                Icon(
                  JwIcons.chevron_right,
                  color: Theme.of(context).primaryColor,
                  size: 24,
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  JwIcons.bible,
                  color: Theme.of(context).primaryColor,
                  size: 25,
                ),
                onPressed: () async {

                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildSectionHeaderNotesTags(BuildContext context, NotesController controller) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: () async {
            showPage(NotesTagsPage());
          },
          child: Row(
            children: [
              Text(
                i18n().navigation_notes_and_tag,
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(width: kSpacingTitle),
              Icon(
                JwIcons.chevron_right,
                color: Theme.of(context).primaryColor,
                size: 24,
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                JwIcons.tag_plus,
                color: Theme.of(context).primaryColor,
                size: 25,
              ),
              onPressed: () async {
                await showAddTagDialog(context, false);
              },
            ),
            IconButton(
              icon: Icon(
                JwIcons.note_plus,
                color: Theme.of(context).primaryColor,
                size: 25,
              ),
              onPressed: () async {
                Note note = await controller.addNote();
                await showPage(NotePage(note: note, autoFocus: true));
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget buildSectionHeaderPlaylist(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: () async {
            await showPage(PlaylistsPage());
            initPlaylist();
          },
          child: Row(
            children: [
              Text(
                i18n().navigation_playlists,
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(width: kSpacingTitle),
              Icon(
                JwIcons.chevron_right,
                color: Theme.of(context).primaryColor,
                size: 24,
              ),
            ],
          ),
        ),
        PopupMenuButton<void>(
          icon: Icon(
            JwIcons.plus,
            color: Theme.of(context).primaryColor,
            size: 25,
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
        )
      ],
    );
  }

  Widget _buildNoteItem(Note note, BuildContext context, {required bool isGrid}) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    // Titre / contenu peuvent être du HTML (note à texte riche)
    final plainTitle = richNoteToPlainText(note.title).trim();
    bool hasTitle = plainTitle.isNotEmpty;
    final plainContent = richNoteToPlainText(note.content).replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();

    final titleStyle = TextStyle(
      fontSize: isGrid ? 14 : 15,
      fontWeight: hasTitle ? FontWeight.bold : FontWeight.normal,
      color: isDark ? AppColors.white.withValues(alpha: isGrid ? 1 : 0.9) : AppColors.black,
    );
    final contentStyle = TextStyle(
      fontSize: 13,
      color: isDark ? AppColors.white.withValues(alpha: 0.9) : AppColors.black,
      height: 1.3,
    );
    final hlBg = Colors.yellow.withValues(alpha: 0.45);

    return GestureDetector(
      onTap: () => showPage(NotePage(note: note)),
      child: Container(
        margin: isGrid ? EdgeInsets.zero : EdgeInsets.only(bottom: AppSpacing.s4),
        height: isGrid ? null : 45,
        padding: isGrid ? EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s8) : EdgeInsets.symmetric(horizontal: AppSpacing.s8),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.greyC0C0C0.withValues(alpha: 0.5), width: 0.6),
          color: note.getColor(context),
        ),
        child: Align(
          alignment: isGrid ? Alignment.topLeft : Alignment.centerLeft,
          child: isGrid
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasTitle) ...[
                    // Titre avec son style (gras, italique, couleur, alignement)
                    NoteRichTitle(title: note.title, style: titleStyle),
                    SizedBox(height: AppSpacing.s4),
                  ],
                  // Contenu ajusté à la place restante : texte coupé, image seulement s'il y a la place
                  Expanded(
                    child: NoteRichPreview(
                      content: note.content,
                      style: contentStyle,
                      highlightStyle: contentStyle.copyWith(backgroundColor: hlBg, color: AppColors.black),
                      fitToHeight: true,
                    ),
                  ),
                ],
              )
            : (hasTitle
                ? NoteRichTitle(title: note.title, style: titleStyle)
                : Text(
                    plainContent,
                    style: titleStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )),
        ),
      ),
    );
  }

  Color darken(Color color, [double amount = .1]) {
    final hsl = HSLColor.fromColor(color);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return hslDark.toColor();
  }

  @override
  Widget build(BuildContext context) {
    bool isRtl = Directionality.of(context) == TextDirection.rtl;
    final double contentpadding = AppDimensions.getContentPadding();

    final notesController = context.watch<NotesController>();
    final allNotes = notesController.getNotes(limit: 20);
    final tagsController = context.watch<TagsController>();
    final tags = tagsController.tags;

    // Mode debug : fige tous les skeletons de la page (les en-têtes de section restent réels).
    final bool forceSkeletons = debugForceSkeletons.value;

    // Tant que les notes / catégories ne sont pas lues : squelettes (et on s'assure que le chargement est lancé).
    if (!notesController.isLoaded) Future.microtask(() => notesController.loadNotes());
    if (!tagsController.isLoaded) Future.microtask(() => tagsController.loadTags());

    return AppPage(
      appBar: MainAppBar(
        title: i18n().navigation_personal,
        actions: [
          IconTextButton(
              icon: const Icon(JwIcons.cloud_arrow_up),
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
          IconTextButton(text: i18n().action_history, icon: Icon(JwIcons.arrow_circular_left_clock), onPressed: (anchorContext) { HistoryDatabase().showHistoryDialog(context); }),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(contentpadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête : mon nom, prénom et mon statut de prédicateur
            // (tap = changer de statut / définir un objectif personnalisé)
            MeStatusHeader(key: meStatusHeaderKey),
            const Divider(height: 24, thickness: 0.5),

            const StudySection(),
            const Divider(height: 24, thickness: 0.5),

            // Header Lecture de la Bible
            //buildSectionHeaderBibleReading(),

            // Lecture de la bible
            /*
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                child: InkWell(
                  onTap: () {
                    showChapterView(context, 'nwtsty', 3, 43, 3, firstVerseNumber: 16, lastVerseNumber: 16);
                  },
                  child: Card(
                    color: Theme.of(context).brightness == Brightness.light ? AppColors.white : AppColors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.r16),
                    ),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Jean 3:16",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.secondary,
                            ),
                          ),
                          SizedBox(height: AppSpacing.s4),
                          Text(
                            "Car Dieu a tant aimé le monde qu’il a donné son Fils unique, "
                                "afin que tout homme qui exerce la foi en lui ne soit pas détruit, "
                                "mais ait la vie éternelle.",
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
            ),

            */

            // Header Notes et Catégories
            buildSectionHeaderNotesTags(context, notesController),

            // Section Tags
            (forceSkeletons || (tags.isEmpty && !tagsController.isLoaded))
                ? const TagsSkeleton()
                : tags.isEmpty ? buildEmptyMessage(context, JwIcons.tag, i18n().message_whatsnew_create_tags, bottom: false)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      // 1. On limite la liste à 10 éléments maximum
                      final limitedTags = tags.take(10).toList();

                      return Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s15),
                        child: Wrap(
                          spacing: 6,    // Espace horizontal entre les boutons
                          runSpacing: 6, // Espace vertical entre les lignes
                          children: limitedTags.map((tag) {
                            return ElevatedButton(
                              onPressed: () async {
                                showPage(TagPage(tag: tag));
                              },
                              style: ButtonStyle(
                                minimumSize: WidgetStateProperty.all<Size>(const Size(0, 16)),
                                padding: WidgetStateProperty.all<EdgeInsetsGeometry>(
                                  const EdgeInsets.symmetric(horizontal: AppSpacing.s15, vertical: 13),
                                ),
                                backgroundColor: WidgetStateProperty.all<Color>(
                                  Theme.of(context).brightness == Brightness.dark
                                      ? AppColors.grey3C3C3C
                                      : AppColors.greyD8D8D8,
                                ),
                                shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                                  RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.r16),
                                  ),
                                ),
                              ),
                              child: Text(
                                tag.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? AppColors.linkBlueDark
                                      : AppColors.linkBlueLight,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),

            const SizedBox(height: AppSpacing.s20),

            (forceSkeletons || (allNotes.isEmpty && !notesController.isLoaded))
              ? _buildNotesSkeleton()
              : allNotes.isEmpty ?
              buildEmptyMessage(
                context,
                JwIcons.note_plus,
                i18n().message_no_notes,
                top: false,
              ) : LayoutBuilder(
                  builder: (context, constraints) {
                    List<Note> displayedNotes;
                    int crossAxisCount = 1;

                    if (constraints.maxWidth < kLargeScreenWidth) {
                      // MODE LISTE : On force 4 notes max
                      displayedNotes = allNotes.take(4).toList();
                      
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: displayedNotes.length,
                        itemBuilder: (context, index) => _buildNoteItem(displayedNotes[index], context, isGrid: false),
                      );
                    } else {
                      // MODE GRILLE : Calcul des colonnes (min 325px)
                      crossAxisCount = (constraints.maxWidth / 325).floor();
                      if (crossAxisCount < 1) crossAxisCount = 1;

                      // On veut 2 lignes, donc : nombre de colonnes * 2
                      // Tout en restant sous la limite des 20 et du nombre de notes dispos
                      int maxVisible = (crossAxisCount * 2).clamp(0, 20);
                      displayedNotes = allNotes.take(maxVisible).toList();

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount: displayedNotes.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisExtent: 115, 
                          crossAxisSpacing: 4,
                          mainAxisSpacing: 4,
                        ),
                        itemBuilder: (context, index) => _buildNoteItem(displayedNotes[index], context, isGrid: true),
                      );
                    }
                  },
                ),

            SizedBox(height: AppSpacing.s10),

            // Header Listes de lectures
            buildSectionHeaderPlaylist(context),

        // Section Playlists Corrigée
        (forceSkeletons || !playlistsLoaded)
          ? PlaylistsSkeleton(
              itemHeight: AppDimensions.itemHeight(),
              spacing: AppDimensions.itemSpacing(),
              minItemWidth: kMinItemWidth,
            )
          : playlists.isEmpty
          ? buildEmptyMessage(context, JwIcons.plus, i18n().message_no_playlists)
          : LayoutBuilder(
              builder: (context, constraints) {
                final double screenWidth = constraints.maxWidth;
                final double itemSpacing = AppDimensions.itemSpacing();
                final double itemHeight = AppDimensions.itemHeight();

                // Calcul du nombre de colonnes
                final int crossAxisCount = (screenWidth / (kMinItemWidth + itemSpacing)).floor();
                final int finalCrossAxisCount = crossAxisCount > 0 ? crossAxisCount : 1;
                
                final double totalSpacing = itemSpacing * (finalCrossAxisCount - 1);
                final double itemWidth = (screenWidth - totalSpacing) / finalCrossAxisCount;
                final double childAspectRatio = itemWidth / itemHeight;

                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s15),
                  child: GridView.builder(
                    // --- C'EST ICI QUE ÇA SE JOUE ---
                    shrinkWrap: true, 
                    physics: const NeverScrollableScrollPhysics(), 
                    // -------------------------------
                    itemCount: playlists.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: finalCrossAxisCount,
                      mainAxisSpacing: itemSpacing,
                      crossAxisSpacing: itemSpacing,
                      childAspectRatio: childAspectRatio,
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      Playlist playlist = playlists[index];
                      return Material(
                        clipBehavior: Clip.antiAlias,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? AppColors.grey292929 
                            : AppColors.white,
                        child: InkWell(
                          onTap: () => openPlaylist(playlist),
                          child: Stack(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  PlaylistThumbnail(playlist: playlist, size: itemHeight),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(start: 8.0, end: 25.0, top: 4.0, bottom: 4.0),
                                      child: Text(
                                        playlist.name,
                                        style: TextStyle(
                                          height: 1.2,
                                          fontSize: 14.5,
                                          color: Theme.of(context).secondaryHeaderColor,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              PositionedDirectional(
                                top: -5,
                                end: -8,
                                child: PopupMenuButton(
                                  icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, AppColors.greyC0C0C0)),
                                  useRootNavigator: true,
                                  itemBuilder: (context) => [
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
                                    if(isDesktop())
                                      buildPopupMenuItem(JwIcons.cloud_arrow_up, i18n().action_export, () {
                                        showExportPlaylist(context, playlist);
                                      }),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      )
    );
  }
}