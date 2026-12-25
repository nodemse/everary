import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/services/featured_service.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

Future<void> openFeaturedItem(BuildContext context, FeaturedItem item) => showArticleOrDocument(
  context,
  title: item.title,
  link: item.link,
  mepsDocumentId: item.mepsDocumentId,
  mepsLanguageId: EverarySettings().articlesLanguage.value.languageId,
  type: item.type,
  keySymbol: item.keySymbol,
  issueTagNumber: item.issueTagNumber,
);

Widget _image(FeaturedItem item, double width, double height) => ClipRRect(
  borderRadius: BorderRadius.circular(kRoundedBorderRadius),
  child: Image.file(
    File(item.imagePath),
    width: width,
    height: height,
    fit: BoxFit.cover,
    cacheWidth: 600,
    errorBuilder: (_, _, _) => Container(width: width, height: height, color: Colors.grey.withValues(alpha: 0.3)),
  ),
);

/// « Notre sélection » de jw.org, en rangée qui défile.
class FeaturedSection extends StatelessWidget {
  const FeaturedSection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<MepsLanguage>(
    valueListenable: EverarySettings().articlesLanguage,
    builder: (context, language, _) => _FeaturedRow(key: ValueKey(language.symbol), language: language),
  );
}

class _FeaturedRow extends StatefulWidget {
  const _FeaturedRow({super.key, required this.language});
  final MepsLanguage language;

  @override
  State<_FeaturedRow> createState() => _FeaturedRowState();
}

class _FeaturedRowState extends State<_FeaturedRow> {
  @override
  void initState() {
    super.initState();
    FeaturedService.loadFeatured(widget.language);
  }

  @override
  Widget build(BuildContext context) {
    final double padding = AppDimensions.getContentPadding();
    final double width = EverarySettings().isNewDesign ? AppDimensions.itemWidth() : AppDimensions.itemHeight() * 1.78;
    final double imageHeight = EverarySettings().isNewDesign ? AppDimensions.itemImageHeight() : AppDimensions.itemHeight();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder<List<FeaturedItem>>(
      valueListenable: FeaturedService.featured,
      builder: (context, items, _) {
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: padding),
              child: InkWell(onTap: () => showPage(const RecentFeaturedPage()), child: HomeSectionTitleRow(text: i18n().featured_title)),
            ),
            const SizedBox(height: kSpacingTitle),
            SizedBox(
              height: imageHeight + 68,
              child: DesktopScrollArrows(
                arrowAreaHeight: imageHeight,
                builder: (context, controller) => ListView.separated(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: padding),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => SizedBox(width: AppDimensions.itemSpacing()),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return InkWell(
                      onTap: () => openFeaturedItem(context, item),
                      child: SizedBox(
                        width: width,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                _image(item, width, imageHeight),
                                if (item.hasVideo)
                                  const PositionedDirectional(
                                    start: 4,
                                    bottom: 4,
                                    child: Icon(Icons.play_arrow, color: AppColors.white, shadows: [Shadow(color: AppColors.black, blurRadius: 5)]),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            Text(
                              item.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: EverarySettings().isNewDesign ? 15 : 12,
                                height: 1.2,
                                color: EverarySettings().isNewDesign ? (isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight) : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// « Récemment en page d'accueil ».
class RecentFeaturedPage extends StatefulWidget {
  const RecentFeaturedPage({super.key});

  @override
  State<RecentFeaturedPage> createState() => _RecentFeaturedPageState();
}

class _RecentFeaturedPageState extends State<RecentFeaturedPage> {
  @override
  void initState() {
    super.initState();
    FeaturedService.loadRecent(EverarySettings().articlesLanguage.value);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return EveraryPage(
      title: i18n().featured_recent,
      body: ValueListenableBuilder<List<FeaturedItem>>(
        valueListenable: FeaturedService.recent,
        builder: (context, items, _) {
          if (items.isEmpty) return getLoadingWidget(Theme.of(context).primaryColor);
          return ListView.separated(
            padding: EdgeInsets.all(AppDimensions.getContentPadding()),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
            itemBuilder: (context, index) {
              final item = items[index];
              return InkWell(
                onTap: () => openFeaturedItem(context, item),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _image(item, 112, 63),
                    const SizedBox(width: AppSpacing.s10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: TextStyle(fontSize: 15, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight)),
                          if (item.description.isNotEmpty)
                            Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    if (item.hasVideo) const Icon(JwIcons.video, size: 18),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
