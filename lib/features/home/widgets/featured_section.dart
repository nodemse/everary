import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/utils/string_utils.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/services/featured_service.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/features/home/widgets/whats_new_item_widget.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Élément de la page d'accueil de jw.org affiché comme une nouveauté (mêmes menu, nuage et ouverture).
WhatsNewItem _asNews(FeaturedItem item) => WhatsNewItem(
  contextTitle: '',
  title: item.title,
  description: item.description,
  timestamp: '',
  languageSymbol: item.languageSymbol,
  keySymbol: item.keySymbol,
  issueTagNumber: item.issueTagNumber,
  mepsDocumentId: item.mepsDocumentId,
  type: item.type.isEmpty && item.mepsDocumentId != null ? 'PublicationArticle' : item.type,
  imageNameFragment: '',
  // Fichier déjà téléchargé en priorité : la liste s'affiche aussi hors ligne.
  imageOverride: item.imagePath.isNotEmpty && File(item.imagePath).existsSync() ? item.imagePath : item.imageUrl,
  pageUrl: item.pageUrl,
  hasVideo: item.hasVideo,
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
            // Pas de hauteur fixe : la rangée prend celle de la tuile au titre le plus long
            // (les éléments sont peu nombreux, ils peuvent tous être construits).
            DesktopScrollArrows(
              arrowAreaHeight: imageHeight,
              builder: (context, controller) => SingleChildScrollView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: padding),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppDimensions.itemSpacing(),
                  children: [
                    for (final item in items)
                      WhatsNewItemWidget(
                        key: ValueKey('${item.languageSymbol}|${item.mepsDocumentId}|${item.title}'),
                        item: _asNews(item),
                        tileSize: Size(width, imageHeight),
                      ),
                  ],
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
    return SearchablePage(
      title: i18n().featured_recent,
      body: (context, query) => ValueListenableBuilder<List<FeaturedItem>>(
        valueListenable: FeaturedService.recent,
        builder: (context, items, _) {
          if (items.isEmpty) return getLoadingWidget(Theme.of(context).primaryColor);
          return WhatsNewList(
            isRtl: EverarySettings().articlesLanguage.value.isRtl,
            items: [
              for (final item in items)
                if (query.isEmpty || normalize(item.title).contains(query) || normalize(item.description).contains(query)) _asNews(item),
            ],
          );
        },
      ),
    );
  }
}
