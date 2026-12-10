import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/media_item_item_widget.dart';

class AudiosSearchTab extends StatelessWidget {
  final SearchPageController model;
  final SearchPageState state;

  const AudiosSearchTab({super.key, required this.model, required this.state});

  @override
  Widget build(BuildContext context) {
    final contentPadding = AppDimensions.getContentPadding();
    final itemHeight = AppDimensions.itemHeight();
    final itemSpacing = AppDimensions.itemSpacing();

    final results = state.results;

    return SingleChildScrollView(
      padding: EdgeInsets.all(contentPadding),
      child: Wrap(
        spacing: itemSpacing * 2,
        runSpacing: itemSpacing * 2,
        alignment: WrapAlignment.start,
        children: results.map((item) {
          // On adapte les subtypes pour l'audio (ex: audioCategory, audio)
          if (item['subtype'] == 'audioCategory' ||
              item['subtype'] == 'audioAlbum') {
            return _buildAudioCategoryCard(
              context,
              item,
              itemHeight,
              itemSpacing,
            );
          } else if (item['subtype'] == 'audio') {
            return _buildAudioCard(context, item, itemHeight, itemSpacing);
          }
          return const SizedBox.shrink();
        }).toList(),
      ),
    );
  }

  Widget _buildAudioCategoryCard(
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
      child: SizedBox(
        width: itemHeight * 2,
        height: itemHeight + 50,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(kRoundedBorderRadius),
          child: Stack(
            children: [
              item['imageUrl'] != null && item['imageUrl'].isNotEmpty
                  ? Image.network(
                      item['imageUrl'],
                      width: itemHeight * 2,
                      height: itemHeight,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: Colors.blueGrey, // Couleur différente pour distinguer l'audio
                      width: itemHeight * 2,
                      height: itemHeight,
                      child: const Icon(
                        Icons.library_music,
                        color: AppColors.white,
                      ),
                    ),
              _buildTitleAndContext(item['title'], item['context']),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAudioCard(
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
          return SizedBox(width: itemHeight * 2, height: itemHeight + 50);
        }

        final media = snapshot.data;
        // On vérifie si c'est bien un objet Audio
        if (media == null || media is! Audio) return const SizedBox.shrink();

        return SizedBox(
          height: itemHeight + 50,
          child: MediaItemItemWidget(media: media, query: model.query),
        );
      },
    );
  }

  Widget _buildTitleAndContext(String? title, String? contextStr) {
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
              style: const TextStyle(color: AppColors.greyC0C0C0, fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          Text(
            title ?? '',
            style: const TextStyle(
              color: AppColors.white,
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
