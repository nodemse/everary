import 'package:everary/app/services/system/new_window.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:everary/core/ui/app_fonts.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/item_menu.dart';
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
                            vertical: 0,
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
    final TextStyle verseStyle = TextStyle(
      fontSize: 17,
      fontFamily: 'Wt-ClearText',
      fontFamilyFallback: kVerseFontFallback,
      height: 1.45,
      color: isDark ? AppColors.white : AppColors.black,
    );
    final String language = EverarySettings().libraryLanguage.value.symbol;
    final Publication? bible = PublicationRepository()
        .getAllDownloadedPublications()
        .where((pub) => pub.category.id == 1 && pub.mepsLanguage.symbol == language)
        .fold<Publication?>(null, (latest, pub) => latest == null || pub.year > latest.year ? pub : latest);
    final String plain = '${item['title']}\n${item['snippet']}'.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', ' ');

    final reference = parseBibleSearchLank(item['lank'] as String);

    void open() {
      final itemString = item['lank'] as String;
      final verseReference = parseBibleSearchLank(itemString);
      if (verseReference == null) {
        AppLogger.logger.w('Identifiant de verset invalide dans les résultats bibliques : $itemString');
        return;
      }
      final (bookNumber, chapterNumber, verseNumber) = verseReference;
      showChapterView(
        context,
        bible?.keySymbol ?? 'nwtsty',
        EverarySettings().libraryLanguage.value.languageId,
        bookNumber,
        chapterNumber,
        firstVerseNumber: verseNumber,
        lastVerseNumber: verseNumber,
        wordsSelected: model.query.split(' '),
      );
    }

    // Comme JW Library : sans carte, la Bible en gris, la référence en bleu, le verset en dessous
    return InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (bible != null)
                        Text(
                          bible.getShortTitle(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: subduedColor(context)),
                        ),
                      TextHtmlWidget(
                        text: item['title'],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        isSearch: false,
                        style: TextStyle(fontSize: 16, color: linkColor),
                      ),
                    ],
                  ),
                ),
                ItemMenuButton(
                  compact: true,
                  itemBuilder: (context) => [
                    if (NewWindow.available && reference != null)
                      getLinkNewWindowItem(JwOrgUri.bibleChapter(
                        wtlocale: language,
                        pub: bible?.keySymbol ?? 'nwtsty',
                        bible: '${reference.$1.toString().padLeft(2, '0')}${reference.$2.toString().padLeft(3, '0')}${reference.$3.toString().padLeft(3, '0')}',
                      ).toString()),
                    appPopupMenuItem<String>(icon: JwIcons.bible, title: i18n().action_open, onTap: open),
                    appPopupMenuItem<String>(icon: JwIcons.document_stack, title: i18n().action_copy, onTap: () => Clipboard.setData(ClipboardData(text: plain))),
                    appPopupMenuItem<String>(icon: JwIcons.share, title: i18n().action_share, onTap: () => SharePlus.instance.share(ShareParams(text: plain))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            TextHtmlWidget(
              text: item['snippet'],
              style: verseStyle,
              isSearch: false,
              fontFamily: 'Wt-ClearText',
              fontFamilyFallback: kVerseFontFallback,
            ),
          ],
        ),
      ),
    );
  }
}
