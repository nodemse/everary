import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/media_item_item_widget.dart';

class VideosSearchTab extends StatelessWidget {
  final SearchPageController model;
  final SearchPageState state;

  const VideosSearchTab({super.key, required this.model, required this.state});

  @override
  Widget build(BuildContext context) {
    final contentPadding = AppDimensions.getContentPadding();
    final itemHeight = AppDimensions.itemHeight();
    final itemSpacing = AppDimensions.itemSpacing();

    final results = state.results;
    final double targetWidth = itemHeight * 2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(contentPadding),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: targetWidth,
        mainAxisSpacing: itemSpacing * 2,
        crossAxisSpacing: itemSpacing * 2,
        // childAspectRatio gère l'espace nécessaire pour le titre + snippet + liens
        childAspectRatio: targetWidth / (itemHeight + 150),
      ),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index];
        if (item['subtype'] == 'videoCategory') {
          return _buildVideoCategoryCard(
            context,
            item,
            itemHeight,
            itemSpacing,
          );
        } else if (item['subtype'] == 'video') {
          return _buildVideoCard(context, item, itemHeight, itemSpacing);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildVideoCategoryCard(
    BuildContext context,
    Map<String, dynamic> item,
    double itemHeight,
    double itemSpacing,
  ) {
    return GestureDetector(
      onTap: () async {
        final link = item['links']?['jw.org']?.toString();
        if (link == null || link.isEmpty) return;
        await showSearchArticleOnline(
          context,
          title: item['title']?.toString() ?? '',
          jwOrgLink: link,
          language:
              MepsLanguages.fromSymbol(
                Uri.tryParse(link)?.queryParameters['wtlocale'],
              ) ??
              EverarySettings().libraryLanguage.value,
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(kRoundedBorderRadius),
        child: Stack(
          children: [
            item['imageUrl'] != null && item['imageUrl'].isNotEmpty
                ? Image.network(
                    item['imageUrl'],
                    width: double.infinity,
                    height: itemHeight,
                    fit: BoxFit.cover,
                  )
                : Container(
                    color: Colors.grey,
                    width: double.infinity,
                    height: itemHeight,
                  ),
            _buildTitleAndContext(context, item['title'], item['context']),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoCard(
    BuildContext context,
    Map<String, dynamic> item,
    double itemHeight,
    double itemSpacing,
  ) {
    return FutureBuilder<Media?>(
      future: MediatorDatabase().getMediaItemFromLank(
        item['lank'],
        EverarySettings().libraryLanguage.value.symbol,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final media = snapshot.data;
        if (media == null || media is! Video) return const SizedBox.shrink();

        return MediaItemItemWidget(
          media: media,
          query: model.query,
          snippet: item['snippet'], // <-- TRANSMISSION DU SNIPPET
          deepLinks: item['deepLinks'], // <-- TRANSMISSION DES DEEPLINKS
        );
      },
    );
  }

  Widget _buildTitleAndContext(
    BuildContext context,
    String? title,
    String? contextStr,
  ) {
    return Positioned(
      bottom: 10,
      left: 8,
      right: 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (contextStr != null && contextStr.isNotEmpty)
            Text(
              contextStr,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.greyC0C0C0
                    : AppColors.grey111111,
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          Text(
            title ?? '',
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.white
                  : AppColors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
