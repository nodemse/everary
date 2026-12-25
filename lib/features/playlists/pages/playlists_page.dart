import 'package:everary/features/library/widgets/rectangle_publication_item.dart' show ThumbnailRow;
import 'package:material_ui/material_ui.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/playlist.dart';
import 'package:everary/features/playlists/pages/playlist_page.dart';
import 'package:everary/features/playlists/widgets/playlist_thumbnail.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/dialogs/tag_dialogs.dart';
import 'package:everary/shared/widgets/empty_message.dart';
import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

class PlaylistsPage extends StatefulWidget {

  const PlaylistsPage({super.key});

  @override
  _PlaylistsPageState createState() => _PlaylistsPageState();
}

class _PlaylistsPageState extends State<PlaylistsPage> {
  List<Playlist> filteredPlaylists = [];
  List<Playlist> allPlaylists = [];
  String searchQuery = '';

  /// false tant que les playlists ne sont pas lues : squelette au lieu du message « aucune playlist ».
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    initPlaylist();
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

  void initPlaylist() async {
    List<Playlist> playlists = await UserdataDatabase().getPlaylists();
    if (!mounted) return;

    setState(() {
      _loaded = true;
      allPlaylists = playlists;
      filteredPlaylists = playlists;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    return AppPage(
      appBar: MainAppBar(
        title: i18n().navigation_playlists,
        subTitle: i18n().label_playlist_items(formatNumber(filteredPlaylists.length)),
        actions: [
          IconTextButton(
            icon: Icon(JwIcons.plus),
            text: i18n().action_create_a_playlist,
            onPressed: (BuildContext context) async {
              await showAddTagDialog(context, true);
              initPlaylist();
            },
          ),
          IconTextButton(
            icon: Icon(JwIcons.document),
            text: i18n().action_import_playlist,
            onPressed: (BuildContext context) async {
              await importPlaylist(context);
            },
          )
        ],
      ),
      body: Scrollbar(
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s10)),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: contentpadding),
                child: TextField(
                  keyboardType: TextInputType.text,
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                      filteredPlaylists = allPlaylists.where((tag) => tag.name.toLowerCase().contains(searchQuery.toLowerCase())).toList();
                    });
                  },
                  decoration: InputDecoration(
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
            SliverToBoxAdapter(
              child: // Section Notes
              (debugForceSkeletons.value || !_loaded)
                  ? Padding(
                      // Même marge que la vraie grille (Padding.all(contentpadding))
                      padding: EdgeInsets.all(contentpadding),
                      child: PlaylistsSkeleton(
                        itemHeight: AppDimensions.itemHeight(),
                        spacing: AppDimensions.itemSpacing(),
                        minItemWidth: kMinItemWidth,
                        rows: 6,
                      ),
                    )
                  : filteredPlaylists.isEmpty
                  ? buildEmptyMessage(context, JwIcons.plus, i18n().message_no_playlists)
                  : Padding(
                    padding: EdgeInsets.all(contentpadding),
                    child: LayoutBuilder(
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
                        itemCount: filteredPlaylists.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: finalCrossAxisCount,
                          mainAxisSpacing: itemSpacing,
                          crossAxisSpacing: itemSpacing,
                          childAspectRatio: childAspectRatio,
                        ),
                        itemBuilder: (BuildContext context, int index) {
                          Playlist playlist = filteredPlaylists[index];
                          final ThumbnailRow row = ThumbnailRow(itemHeight);
                          return Material(
                            clipBehavior: Clip.antiAlias,
                            color: EverarySettings().isNewDesign ? Colors.transparent : (Theme.of(context).brightness == Brightness.dark 
                                ? AppColors.grey292929 
                                : AppColors.white),
                            child: row.box(InkWell(
                              onTap: () async {
                                await showPage(PlaylistPage(playlist: playlist));
                                initPlaylist();
                              },
                              borderRadius: row.radius,
                              child: Stack(
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      row.thumbnail(PlaylistThumbnail(playlist: playlist, size: row.thumb)),
                                      Expanded(
                                        child: Padding(
                                          padding: EdgeInsetsDirectional.only(start: 8.0 + row.inset, end: 25.0, top: 4.0, bottom: 4.0),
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
                                        if(isDesktop())
                                          buildPopupMenuItem(JwIcons.cloud_arrow_up, i18n().action_export, () {
                                            showExportPlaylist(context, playlist);
                                          }),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )),
                          );
                        },
                      ),
                    );
                                    },
                                  ),
                  ),
            ),
          ],
        ),
      ),
    );
  }

}