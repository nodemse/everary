import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/library/controllers/download_page_controller.dart';
import 'package:everary/features/library/controllers/pending_updates_page_controller.dart';
import 'package:everary/features/library/widgets/media_jw_widgets.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/widgets/download_status_line.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// « Téléchargé », comme JW Library : une seule page avec le bandeau des mises à jour,
/// « Trier et filtrer », puis des lignes compactes.
///
/// Les deux contrôleurs sont ceux de [LibraryPageState] : ils vivent tant que l'app tourne, pas
/// seulement pendant que cette page est ouverte (un téléchargement peut se terminer ailleurs).
class DownloadedPage extends StatefulWidget {
  final DownloadPageController downloadController;
  final PendingUpdatesPageController pendingUpdatesController;

  /// 1 : arrivée par les mises à jour, le bandeau est alors déplié.
  final int initialIndex;

  const DownloadedPage({
    super.key,
    required this.downloadController,
    required this.pendingUpdatesController,
    this.initialIndex = 0,
  });

  @override
  State<DownloadedPage> createState() => _DownloadedPageState();
}

class _DownloadedPageState extends State<DownloadedPage> {
  late bool _updatesExpanded = widget.initialIndex == 1;

  @override
  void initState() {
    super.initState();
    // Recherche des MAJ des médias téléchargés en arrivant sur la page
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.pendingUpdatesController.checkMediaUpdates());
  }

  void _showSortMenu(BuildContext anchor) {
    PopupMenuEntry entry(String value, IconData icon, String label) =>
        AppPopupMenuItem(value: value, child: menuRow(icon, Text(label)));

    final box = anchor.findRenderObject()! as RenderBox;
    final Offset origin = box.localToGlobal(Offset(0, box.size.height));

    showMenu(
      context: context,
      items: [
        entry('title_asc', JwIcons.text_capital_a, i18n().label_sort_title_asc),
        entry('title_desc', JwIcons.text_capital_a, i18n().label_sort_title_desc),
        const PopupMenuDivider(),
        entry('year_desc', JwIcons.calendar, i18n().label_sort_year_desc),
        entry('year_asc', JwIcons.calendar, i18n().label_sort_year_asc),
        const PopupMenuDivider(),
        entry('symbol_asc', JwIcons.tag, i18n().label_sort_symbol_asc),
        entry('symbol_desc', JwIcons.tag, i18n().label_sort_symbol_desc),
        const PopupMenuDivider(),
        entry('frequently_used', JwIcons.star, i18n().label_sort_frequently_used),
        entry('rarely_used', JwIcons.clock, i18n().label_sort_rarely_used),
        const PopupMenuDivider(),
        entry('largest_size', JwIcons.document_stack, i18n().label_sort_largest_size),
      ],
      position: RelativeRect.fromLTRB(origin.dx, origin.dy, origin.dx, 0),
    ).then((value) {
      if (value != null) widget.downloadController.sortItems(value);
    });
  }

  Future<void> _updateAll() async {
    final bool? hasUpdate = await widget.pendingUpdatesController.updateAll(context);
    if (hasUpdate != null) {
      showBottomMessage(hasUpdate ? i18n().message_catalog_success : i18n().message_catalog_up_to_date);
    }
  }

  static ValueNotifier<bool> _downloaded(dynamic item) =>
      item is Publication ? item.isDownloadedNotifier : (item as Media).isDownloadedNotifier;

  static ValueNotifier<bool> _hasUpdate(dynamic item) =>
      item is Publication ? item.hasUpdateNotifier : (item as Media).hasUpdateNotifier;

  /// Titre de section puis ses lignes (`null` : liste mélangée, sans titre).
  List<(String?, List<dynamic>)> _sections() {
    final model = widget.downloadController;
    if (model.mixedItems.isNotEmpty) return [(null, model.mixedItems)];

    final List<(String?, List<dynamic>)> sections = [];
    for (final list in model.groupedItems.values) {
      if (list.isEmpty) continue;
      if (list.first is Publication) {
        sections.add(((list.first as Publication).category.getName(), list));
      } else {
        final audios = list.whereType<Audio>().toList();
        final videos = list.where((item) => item is! Audio).toList();
        if (audios.isNotEmpty) sections.add((i18n().pub_type_audio_programs, audios));
        if (videos.isNotEmpty) sections.add((i18n().label_videos, videos));
      }
    }
    return sections;
  }

  Widget _updatesBanner(List<dynamic> updates, double side) {
    return SliverToBoxAdapter(
      child: Column(
        children: [
          Material(
            color: const Color(0xFF1F2D4A),
            child: InkWell(
              onTap: () => setState(() => _updatesExpanded = !_updatesExpanded),
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 8, side, 8),
                child: Row(
                  children: [
                    Icon(_updatesExpanded ? JwIcons.chevron_down : JwIcons.chevron_right, size: 16, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Mises à jour (${updates.length})',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                    TextButton(
                      onPressed: _updateAll,
                      style: TextButton.styleFrom(foregroundColor: Colors.white),
                      child: const Text('Tout mettre à jour'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_updatesExpanded)
            for (final item in updates)
              Padding(padding: EdgeInsets.symmetric(horizontal: side), child: _CompactDownloadRow(item: item)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, double width) {
    final double side = jwSidePadding(width);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color link = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    final updates = widget.pendingUpdatesController.mixedItems.where((i) => _hasUpdate(i).value).toList();
    final sections = [
      for (final (title, items) in _sections()) (title, items.where((i) => _downloaded(i).value).toList()),
    ].where((s) => s.$2.isNotEmpty).toList();

    return CustomScrollView(
      slivers: [
        if (updates.isNotEmpty) _updatesBanner(updates, side),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(side, 12, side, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Builder(
                builder: (anchor) => InkWell(
                  onTap: () => _showSortMenu(anchor),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(JwIcons.arrows_up_down, size: 16, color: link),
                        const SizedBox(width: 8),
                        Text('Trier et filtrer', style: TextStyle(fontSize: 14, color: link)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (sections.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: emptyStateWidget(i18n().messages_empty_downloads, JwIcons.publication_video_music),
          ),
        for (final (title, items) in sections) ...[
          if (title != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 20, side, 6),
                child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: side),
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) => _CompactDownloadRow(key: ObjectKey(items[index]), item: items[index]),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: i18n().label_downloaded,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.publications_pile),
            text: i18n().action_import_publication,
            alsoInMenu: true,
            inMenu: true,
            onPressed: (context) => importPublicationFiles(context, onImported: () => widget.downloadController.refreshData()),
          ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: 'Consultés récemment',
            inMenu: true,
            onPressed: HistoryDatabase().showHistoryDialog,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.downloadController, widget.pendingUpdatesController]),
        builder: (context, _) {
          final model = widget.downloadController;
          if (model.isLoading) return getLoadingWidget(Theme.of(context).primaryColor);

          // La liste se met à jour dès qu'un élément est supprimé ou mis à jour
          final items = [...model.mixedItems, ...model.groupedItems.values.expand((e) => e)];
          return ListenableBuilder(
            listenable: Listenable.merge([
              for (final item in items) _downloaded(item),
              for (final item in widget.pendingUpdatesController.mixedItems) _hasUpdate(item),
            ]),
            builder: (context, _) => LayoutBuilder(builder: (context, constraints) => _buildBody(context, constraints.maxWidth)),
          );
        },
      ),
    );
  }
}

/// Ligne compacte : vignette 40 px, titre, puis « état · taille · langue ».
class _CompactDownloadRow extends StatelessWidget {
  final dynamic item;

  const _CompactDownloadRow({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final Publication? pub = item is Publication ? item as Publication : null;
    final Media? media = item is Media ? item as Media : null;

    final String title = pub != null
        ? (pub.issueTitle.isNotEmpty ? '${pub.issueTitle} · ${pub.coverTitle}' : pub.title)
        : media!.title;
    final int size = pub != null ? pub.expandedSize : media!.fileSize ?? 0;
    final List<String> details = [
      if (size > 0) formatFileSize(size),
      if (pub != null) pub.mepsLanguage.vernacular,
    ];

    return InkWell(
      onTap: () => pub != null ? showPage(PublicationMenuPage(publication: pub)) : media!.showPlayer(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            ImageCachedWidget(
              imageUrl: pub != null ? pub.imageSqr : media!.images?.squareImageUrl ?? media.images?.wideImageUrl,
              icon: pub != null ? pub.category.icon : (media is Audio ? JwIcons.headphones__simple : JwIcons.video),
              height: 40,
              width: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
                  const SizedBox(height: 2),
                  pub != null
                      ? DownloadStatusLine.publication(pub, fontSize: 11, details: details)
                      : DownloadStatusLine.media(media!, fontSize: 11, details: details),
                ],
              ),
            ),
            ItemMenuButton(
              itemBuilder: (context) => pub != null ? publicationMenuItems(context, pub) : mediaMenuItems(context, media!),
            ),
          ],
        ),
      ),
    );
  }
}
