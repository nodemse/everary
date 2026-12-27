import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/data/services/watch_now.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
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

  bool _loading = false;

  Future<void> _watchNow() async {
    if (_loading) return;
    _loading = true;
    showBottomMessage(i18n().widget_loading);
    final medias = await loadWatchNow(EverarySettings().libraryLanguage.value);
    _loading = false;
    if (!mounted) return;
    if (medias.isEmpty) return showBottomMessage(i18n().video_latest_none);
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
      text: i18n().video_watch_now,
      onTap: _watchNow,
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
