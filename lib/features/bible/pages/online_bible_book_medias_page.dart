import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/image_menu_region.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Galerie multimédia d'un livre de la Bible lue en ligne (équivalent de BibleBookMediasView).
/// Les images sont lues dans le HTML de /wol/gallery/..., groupées par chapitre ; le plein écran
/// est le même FullScreenImagePage qu'en local.
class OnlineBibleBookMediasPage extends StatefulWidget {
  final Publication bible;
  final int book;
  final String bookName;
  final String galleryPath;

  const OnlineBibleBookMediasPage({super.key, required this.bible, required this.book, required this.bookName, required this.galleryPath});

  @override
  State<OnlineBibleBookMediasPage> createState() => _OnlineBibleBookMediasPageState();
}

class _OnlineBibleBookMediasPageState extends State<OnlineBibleBookMediasPage> {
  bool _isLoading = true;
  final List<({String title, List<Multimedia> medias})> _groups = [];
  List<Multimedia> _all = [];

  static const double kGridSpacing = 4.0;
  static const double kMaxImageSize = 220.0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final html = await WolClient(widget.bible.mepsLanguage).fetchArticleHtml(widget.galleryPath);
      final groups = WolClient.parseGallery(html);

      var id = 0;
      final all = <Multimedia>[];
      for (final g in groups) {
        final medias = <Multimedia>[];
        for (final item in g.items) {
          // Le texte du bouton flottant du plein écran = le titre de l'image
          final m = Multimedia(id: ++id, mimeType: 'image/jpeg', filePath: item.largeUrl, linkFilePath: null, label: item.title);
          medias.add(m);
          all.add(m);
        }
        _groups.add((title: g.title, medias: medias));
      }
      _all = all;
    } catch (_) {}

    if (mounted) setState(() => _isLoading = false);
  }

  int _crossAxisCount(double w) => math.max(2, ((w + kGridSpacing) / (kMaxImageSize + kGridSpacing)).floor());
  double _labelFontSize(double w) => w > 600 ? 13.0 : 11.0;
  double _labelTextHeight(double w) => (_labelFontSize(w) * 1.3 * 2) + 4.0;
  double _itemWidth(double w) {
    final cols = _crossAxisCount(w);
    return (w - kGridSpacing * (cols - 1)) / cols;
  }

  double _mainAxisExtent(double w) => _itemWidth(w) + kGridSpacing + _labelTextHeight(w);

  Widget _tile(BuildContext context, Multimedia media, double width) {
    final double fontSize = _labelFontSize(width);
    final double labelH = _labelTextHeight(width);
    // Le titre peut contenir du HTML déjà nettoyé par _txt ; on l'affiche tel quel.
    return GestureDetector(
      onTap: () => showPage(FullScreenImagePage(publication: widget.bible, multimedias: _all, multimedia: media)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ImageMenuRegion(
            source: media.filePath,
            child: AspectRatio(
              aspectRatio: 1.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                child: ImageCachedWidget(
                  imageUrl: media.filePath,
                  height: double.infinity,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: kGridSpacing),
          SizedBox(
            height: labelH,
            child: media.label.isNotEmpty
                ? Text(
                    media.label,
                    style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500, color: Theme.of(context).textTheme.bodyMedium?.color, height: 1.3),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final bool isRtl = widget.bible.mepsLanguage.isRtl;

    return AppPage(
      appBar: MainAppBar(
        title: i18n().label_media_gallery,
        subTitle: widget.bookName,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (BuildContext context) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: _isLoading
            ? getLoadingWidget(Theme.of(context).primaryColor)
            : _groups.isEmpty
                ? Center(child: Text(i18n().message_no_media_title))
                : ListView.builder(
                    padding: EdgeInsets.all(contentPadding),
                    itemCount: _groups.length,
                    itemBuilder: (context, index) {
                      final group = _groups[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: kGridSpacing * 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: kGridSpacing * 2),
                              child: Text(group.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final double avail = constraints.maxWidth;
                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: _crossAxisCount(avail),
                                    crossAxisSpacing: kGridSpacing,
                                    mainAxisSpacing: kGridSpacing,
                                    mainAxisExtent: _mainAxisExtent(avail),
                                  ),
                                  itemCount: group.medias.length,
                                  itemBuilder: (context, i) => _tile(context, group.medias[i], avail),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
