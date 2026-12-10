import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/features/library/widgets/media_category_button.dart';
import 'package:everary/features/library/widgets/responsive_categories_wrap_layout.dart';

class AudiosCategoriesWidget extends StatefulWidget {
  final MediaCategory categories;

  const AudiosCategoriesWidget({super.key, required this.categories});

  @override
  State<AudiosCategoriesWidget> createState() => _AudiosCategoriesWidgetState();
}

class _AudiosCategoriesWidgetState extends State<AudiosCategoriesWidget>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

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
      children: [
        for (final category in widget.categories.subCategories)
          CategoryButton(
            key: ObjectKey(category),
            category: category,
            width: itemWidth,
            height: itemHeight,
            fontSize: fontSize,
            padding: padding,
            isAudio: true,
          ),
      ],
    );
  }
}
