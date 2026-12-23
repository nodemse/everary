import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_docs_page.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/library/pages/publications/publications_items_page.dart';
import 'package:everary/features/library/pages/publications/publications_subcategories_page.dart';
import 'package:everary/features/library/widgets/responsive_categories_wrap_layout.dart';
import 'package:everary/shared/actions/page_navigation.dart';

class PublicationsCategoriesWidget extends StatefulWidget {
  const PublicationsCategoriesWidget({super.key});

  @override
  State<PublicationsCategoriesWidget> createState() => _PublicationsCategoriesWidgetState();
}

class _PublicationsCategoriesWidgetState extends State<PublicationsCategoriesWidget>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context); // obligatoire avec AutomaticKeepAliveClientMixin

    return ListenableBuilder(
      listenable: Listenable.merge([AppDataService().publicationsCategories, JwHubService.instance]),
      builder: (context, _) {
        final categories = AppDataService().publicationsCategories.value;
        final bool connected = JwHubService.instance.isConnected;
        if (categories.isEmpty && !connected) return const SizedBox.shrink();

        return ResponsiveCategoriesWrapLayout(
          textDirection: EverarySettings().libraryLanguage.value.isRtl
              ? TextDirection.rtl
              : TextDirection.ltr,
          children: [
            for (final category in categories)
              _CategoryTile(key: ObjectKey(category), category: category),
            // Catégories de JW Documents absentes du catalogue ; les catégories
            // identiques sont réunies dans la page des publications
            if (connected)
              for (final docs in kJwDocsCategories)
                if (docs.categoryId == null)
                  _CategoryCard(
                    key: ValueKey(docs.id),
                    icon: docs.icon,
                    name: Future.value(docs.name),
                    initialName: docs.name,
                    onTap: () => showPage(JwDocsPage(title: docs.name, url: docs.url, icon: docs.icon, categoryId: docs.pdfCategoryId)),
                  )
                else if (!categories.any((c) => c.id == docs.categoryId))
                  _CategoryTile(
                    key: ValueKey(docs.id),
                    category: PublicationCategory.all.firstWhere((c) => c.id == docs.categoryId),
                  ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatefulWidget {
  final PublicationCategory category;

  const _CategoryTile({super.key, required this.category});

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  late Future<String> _nameFuture;
  late Object _language;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  @override
  void didUpdateWidget(_CategoryTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final currentLanguage = EverarySettings().libraryLanguage.value;
    if (oldWidget.category != widget.category || _language != currentLanguage) {
      _loadName();
    }
  }

  /// La Future n'est créée qu'ici (jamais dans build) : plus de relance
  /// de requête ni de clignotement à chaque reconstruction.
  void _loadName() {
    final language = EverarySettings().libraryLanguage.value;
    _language = language;
    _nameFuture = widget.category.getNameAsync(language.getSafeLocale());
  }

  void _onTap() {
    final c = widget.category;
    final Widget destinationPage = c.hasYears || c.type == 'Convention'
        ? PublicationSubcategoriesPage(category: c)
        : PublicationsItemsPage(
            category: c,
            mepsLanguage: EverarySettings().libraryLanguage.value,
          );
    showPage(destinationPage);
  }

  @override
  Widget build(BuildContext context) => _CategoryCard(
        icon: widget.category.icon,
        name: _nameFuture,
        initialName: widget.category.getName(),
        onTap: _onTap,
      );
}

class _CategoryCard extends StatelessWidget {
  final IconData icon;
  final Future<String> name;
  final String initialName;
  final VoidCallback onTap;

  const _CategoryCard({super.key, required this.icon, required this.name, required this.initialName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color backgroundColor = isDark ? AppColors.grey282828 : AppColors.white;
    final Color textColor = isDark ? AppColors.white : AppColors.grey282828;
    final Color iconColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    final double fontSize = AppDimensions.getFontSize();
    final bool isLargeScreen = AppDimensions.isLargeScreen();
    final double padding = isLargeScreen ? 30 : 20;
    final double iconSize = isLargeScreen ? 45 : 35;

    // Nouveau design : carte arrondie aux couleurs du thème, icône d'accent, pas de fond plein écran.
    final bool jw = EverarySettings().isNewDesign;
    final Color accent = Theme.of(context).primaryColor;

    return Material(
      color: jw ? (isDark ? AppColors.grey282828 : AppColors.white) : backgroundColor,
      shape: jw
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              side: BorderSide(color: isDark ? AppColors.grey4F4F4F : AppColors.greyC0C0C0, width: 0.5),
            )
          : null,
      clipBehavior: jw ? Clip.antiAlias : Clip.none,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: iconSize, color: jw ? accent : iconColor),
              SizedBox(width: jw ? 18.0 : 25.0),
              Expanded(
                child: FutureBuilder<String>(
                  future: name,
                  initialData: initialName, // affiché tout de suite
                  builder: (context, snapshot) {
                    return Text(
                      snapshot.data ?? initialName,
                      style: TextStyle(color: textColor, fontSize: fontSize, fontWeight: jw ? FontWeight.w500 : null),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
