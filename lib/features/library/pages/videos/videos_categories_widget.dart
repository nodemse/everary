import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/data/services/latest_videos.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/features/library/widgets/media_category_button.dart';
import 'package:everary/features/library/widgets/responsive_categories_wrap_layout.dart';
import 'package:everary/i18n/i18n.dart';

class VideosCategoriesWidget extends StatefulWidget {
  final MediaCategory categories;

  const VideosCategoriesWidget({super.key, required this.categories});

  @override
  State<VideosCategoriesWidget> createState() => _VideosCategoriesWidgetState();
}

class _VideosCategoriesWidgetState extends State<VideosCategoriesWidget>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _shuffle() async {
    final medias = await MediatorDatabase().shuffleMedias(
      EverarySettings().libraryLanguage.value.symbol,
      limit: 30,
    );
    if (!mounted || medias.isEmpty) return;
    medias.first.showPlayer(context, medias: medias);
  }

  /// Les dernières vidéos publiées, dans le désordre.
  Future<void> _shuffleLatest() async {
    final medias = await loadLatestVideos(EverarySettings().libraryLanguage.value);
    if (!mounted) return;
    if (medias.isEmpty) return showBottomMessage(i18n().video_latest_none);
    medias.shuffle();
    medias.first.showPlayer(context, medias: medias);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double itemHeight = AppDimensions.itemHeight();
    final double fontSize = AppDimensions.getFontSize();
    final bool isLargeScreen = AppDimensions.isLargeScreen();
    final double padding = isLargeScreen ? 20 : 10;
    final double itemWidth = isLargeScreen ? screenWidth / 2 : screenWidth;

    return ResponsiveCategoriesWrapLayout(
      textDirection: EverarySettings().libraryLanguage.value.isRtl
          ? TextDirection.rtl
          : TextDirection.ltr,
      type: 'video',
      iconData: JwIcons.tv,
      text: i18n().action_shuffle,
      onTap: _shuffle,
      secondText: i18n().video_shuffle_latest,
      secondIcon: JwIcons.arrows_twisted_right,
      onSecondTap: _shuffleLatest,
      children: [
        for (final category in widget.categories.subCategories)
          CategoryButton(
            key: ObjectKey(category),
            category: category,
            width: itemWidth,
            height: itemHeight,
            fontSize: fontSize,
            padding: padding,
            isAudio: false,
          ),
      ],
    );
  }
}
