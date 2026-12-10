import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/image_menu_region.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/bible/bible_book.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class BibleBookMediasView extends StatefulWidget {
  final Publication bible;
  final BibleBook bibleBook;

  const BibleBookMediasView(
      {super.key, required this.bible, required this.bibleBook});

  @override
  _BibleBookMediasViewState createState() => _BibleBookMediasViewState();
}

class _BibleBookMediasViewState extends State<BibleBookMediasView> {
  Map<int, List<Multimedia>> groupedMedias = {};
  bool isLoading = true;

  /// Espacement fixe entre les images (horizontal ET vertical).
  static const double kGridSpacing = 4.0;

  /// Largeur/hauteur maximale d'une image dans la grille.
  static const double kMaxImageSize = 220.0;

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    setState(() => isLoading = true);

    final int bookNumber   = widget.bibleBook.bookNumber;
    final int? firstVerseId = widget.bibleBook.firstVerseId;
    final int? lastVerseId  = widget.bibleBook.lastVerseId;

    if (firstVerseId != null && lastVerseId != null) {
      final List<Map<String, dynamic>> results =
          await widget.bible.documentsManager!.database.rawQuery('''
        SELECT 
          M.*, 
          BC.ChapterNumber AS ChapterNumber
        FROM 
          Multimedia M
        JOIN 
          VerseMultimediaMap VMM ON M.MultimediaId = VMM.MultimediaId
        JOIN
          BibleChapter BC ON VMM.BibleVerseId BETWEEN BC.FirstVerseId AND BC.LastVerseId
        WHERE 
          BC.BookNumber = ? AND BC.FirstVerseId BETWEEN ? AND ? AND M.CategoryType = 10
        GROUP BY 
          M.MultimediaId, BC.ChapterNumber
        ORDER BY 
          BC.ChapterNumber ASC;
      ''', [bookNumber, firstVerseId, lastVerseId]);

      final Map<int, List<Multimedia>> temp = {};
      for (final map in results) {
        final chapterNumber = map['ChapterNumber'] as int;
        temp.putIfAbsent(chapterNumber, () => []).add(Multimedia.fromMap(map));
      }

      setState(() {
        groupedMedias = temp;
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
    }
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  /// Nombre de colonnes tel que chaque cellule ≤ kMaxImageSize.
  int _crossAxisCount(double availableWidth) {
    return math.max(
      2,
      ((availableWidth + kGridSpacing) / (kMaxImageSize + kGridSpacing))
          .floor(),
    );
  }

  /// Taille de la police du label.
  double _labelFontSize(double availableWidth) =>
      availableWidth > 600 ? 13.0 : 11.0;

  /// Hauteur exacte en pixels de la zone texte (2 lignes, lineHeight 1.3, + 4 px de marge).
  double _labelTextHeight(double availableWidth) {
    const double lineHeightFactor = 1.3;
    // On utilise la taille de police * devicePixelRatio-independent
    return (_labelFontSize(availableWidth) * lineHeightFactor * 2) + 4.0;
  }

  /// Largeur d'une cellule en pixels exacts.
  double _itemWidth(double availableWidth) {
    final int cols = _crossAxisCount(availableWidth);
    return (availableWidth - kGridSpacing * (cols - 1)) / cols;
  }

  /// Hauteur totale d'une cellule en pixels exacts :
  ///   image carrée  +  espacement 4 px  +  zone texte
  /// C'est cette valeur qui est passée à mainAxisExtent.
  double _mainAxisExtent(double availableWidth) {
    final double imageSize = _itemWidth(availableWidth); // image est carrée
    return imageSize + kGridSpacing + _labelTextHeight(availableWidth);
  }

  String _chapterTitle(int chapterId) {
    final doc = widget.bible.documentsManager!.documents.firstWhereOrNull(
      (d) =>
          d.bookNumber == widget.bibleBook.bookNumber &&
          d.chapterNumberBible == chapterId,
    );
    return doc?.getDisplayTitle() ?? '';
  }

  // ─── Tuile image ───────────────────────────────────────────────────────────

  Widget _imageTile(
      BuildContext context, Multimedia media, double availableWidth) {
    final double fontSize   = _labelFontSize(availableWidth);
    final double labelH     = _labelTextHeight(availableWidth);
    final List<Multimedia> allMedias =
        groupedMedias.values.expand((l) => l).toList();

    return GestureDetector(
      onTap: () => showPage(
        FullScreenImagePage(
          publication: widget.bible,
          multimedias: allMedias,
          multimedia: media,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Image carrée (appui long / clic droit : menu image)
          ImageMenuRegion(
            source: media.getImage(widget.bible),
            child: AspectRatio(
            aspectRatio: 1.0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              child: ImageCachedWidget(
                imageUrl: media.getImage(widget.bible),
                icon: media.getImage(widget.bible) == null
                    ? JwIcons.image
                    : null,
                height: double.infinity,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
          ),

          // 2. Espacement image → texte
          const SizedBox(height: kGridSpacing),

          // 3. Zone label (hauteur fixe exacte)
          SizedBox(
            height: labelH,
            child: media.label.isNotEmpty
                ? Text(
                    media.label,
                    style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                      height: 1.3,
                    ),
                    textAlign: TextAlign.left,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final List<int> chapters    = groupedMedias.keys.toList()..sort();

    return AppPage(
      appBar: MainAppBar(
        title: i18n().label_media_gallery,
        subTitle: widget.bibleBook.bookName,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (BuildContext context) {
              HistoryDatabase().showHistoryDialog(context);
            },
          ),
        ],
      ),
      body: isLoading
          ? getLoadingWidget(Theme.of(context).primaryColor)
          : groupedMedias.isEmpty
              ? Center(child: Text(i18n().message_no_media_title))
              : ListView.builder(
                  padding: EdgeInsets.all(contentPadding),
                  itemCount: chapters.length,
                  itemBuilder: (context, index) {
                    final int chapterId           = chapters[index];
                    final List<Multimedia> medias = groupedMedias[chapterId]!;

                    return Padding(
                      padding:
                          const EdgeInsets.only(bottom: kGridSpacing * 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Titre du chapitre
                          Padding(
                            padding: const EdgeInsets.only(
                                bottom: kGridSpacing * 2),
                            child: Text(
                              _chapterTitle(chapterId),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          // LayoutBuilder donne la largeur EXACTE disponible
                          // à l'instant du rendu → plus aucun calcul approximatif.
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final double avail = constraints.maxWidth;
                              final int    cols  = _crossAxisCount(avail);
                              final double extent = _mainAxisExtent(avail);

                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount:   cols,
                                  crossAxisSpacing: kGridSpacing, // 4 px
                                  mainAxisSpacing:  kGridSpacing, // 4 px
                                  // ✅ Hauteur absolue en px → zéro overflow
                                  mainAxisExtent: extent,
                                ),
                                itemCount: medias.length,
                                itemBuilder: (context, i) =>
                                    _imageTile(context, medias[i], avail),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
