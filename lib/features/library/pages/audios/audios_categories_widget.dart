import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/features/library/pages/audios/audios_items_page.dart';
import 'package:everary/features/library/widgets/media_jw_widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/data/models/media/media_category.dart';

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

    final categoriesList = widget.categories.subCategories;
    return Directionality(
      textDirection: EverarySettings().libraryLanguage.value.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: jwSidePadding(constraints.maxWidth), vertical: 8),
          itemCount: categoriesList.length,
          itemBuilder: (context, index) => JwMediaCategoryRow(
            category: categoriesList[index],
            isAudio: true,
            onTap: () => showPage(AudioItemsPage(category: categoriesList[index])),
          ),
        ),
      ),
    );
  }
}
