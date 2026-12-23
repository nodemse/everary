import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/text_html_widget.dart';

(int, int, int)? parseBibleSearchLank(String lank) {
  final lankParts = lank.split('-');
  if (lankParts.length < 2) return null;

  final verseId = lankParts[1]
      .split('_')
      .first
      .replaceAll(RegExp(r'[^0-9]'), '');
  if (verseId.length < 7 || verseId.length > 8) return null;

  return (
    int.parse(verseId.substring(0, verseId.length - 6)),
    int.parse(verseId.substring(verseId.length - 6, verseId.length - 3)),
    int.parse(verseId.substring(verseId.length - 3)),
  );
}

class BibleSearchTab extends StatelessWidget {
  final SearchPageController model;
  final SearchPageState state;

  const BibleSearchTab({super.key, required this.model, required this.state});

  @override
  Widget build(BuildContext context) {
    final contentPadding = AppDimensions.getContentPadding();

    final results = state.results;

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isGridMode = constraints.maxWidth >= kLargeScreenWidth;
        final int crossAxisCount = (constraints.maxWidth / 325).floor().clamp(
          1,
          6,
        );

        return CustomScrollView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s10)),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: contentPadding),
              sliver: isGridMode
                  ? SliverMasonryGrid.count(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 4.0,
                      crossAxisSpacing: 4.0,
                      childCount: results.length,
                      itemBuilder: (context, index) =>
                          _buildVerseItem(context, results[index]),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.s2,
                          ),
                          child: _buildVerseItem(context, results[index]),
                        ),
                        childCount: results.length,
                      ),
                    ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s10)),
          ],
        );
      },
    );
  }

  Widget _buildVerseItem(BuildContext context, Map<String, dynamic> item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color linkColor = isDark
        ? AppColors.linkBlueDark
        : AppColors.linkBlueLight;
    final TextStyle baseTextStyle = TextStyle(
      fontSize: 16.5,
      fontFamily: 'NotoSans',
      height: 1.3,
      color: isDark ? AppColors.white : AppColors.black,
    );

    return GestureDetector(
      onTap: () async {
        final itemString = item['lank'] as String;
        final verseReference = parseBibleSearchLank(itemString);
        if (verseReference == null) {
          AppLogger.logger.w(
            'Identifiant de verset invalide dans les résultats bibliques : $itemString',
          );
          return;
        }

        final (bookNumber, chapterNumber, verseNumber) = verseReference;

        final publications = PublicationRepository()
            .getAllDownloadedPublications()
            .where(
              (pub) =>
                  pub.category.id == 1 &&
                  pub.mepsLanguage.symbol ==
                      EverarySettings().libraryLanguage.value.symbol,
            )
            .toList();

        final Publication? latestBible = publications.isEmpty
            ? null
            : publications.reduce((a, b) => a.year > b.year ? a : b);

        final List<String> wordsSelected = model.query.split(' ');

        showChapterView(
          context,
          latestBible?.keySymbol ?? 'nwtsty',
          EverarySettings().libraryLanguage.value.languageId,
          bookNumber,
          chapterNumber,
          firstVerseNumber: verseNumber,
          lastVerseNumber: verseNumber,
          wordsSelected: wordsSelected,
        );
      },
      child: Card(
        color: isDark ? AppColors.grey292929 : AppColors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        margin: const EdgeInsets.symmetric(vertical: 0),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 8, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: TextHtmlWidget(
                      text: item['title'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                        color: linkColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                ],
              ),
              TextHtmlWidget(text: item['snippet'], style: baseTextStyle),
            ],
          ),
        ),
      ),
    );
  }
}
