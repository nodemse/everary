import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';

/// Grille responsive de catégories.
/// Utilise un CustomScrollView + SliverGrid : seuls les éléments visibles
/// sont construits (contrairement à Wrap dans un SingleChildScrollView).
class ResponsiveCategoriesWrapLayout extends StatelessWidget {
  final TextDirection textDirection;
  final List<Widget> children;
  final String type;
  final IconData iconData;
  final String text;
  final VoidCallback? onTap;

  const ResponsiveCategoriesWrapLayout({
    super.key,
    required this.textDirection,
    required this.children,
    this.type = '',
    this.iconData = JwIcons.tv,
    this.text = '',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: textDirection,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double contentPadding = AppDimensions.getContentPadding();
          final double categoryHeight = AppDimensions.categoriesHeight();
          final double itemSpacing = AppDimensions.itemSpacing();

          final double availableWidth = constraints.maxWidth - (contentPadding * 2);

          final int crossAxisCount =
              ((availableWidth + itemSpacing) / (kMinItemWidth + itemSpacing)).floor();
          final int finalCrossAxisCount = crossAxisCount > 0 ? crossAxisCount : 1;

          final bool hasButton = type == 'video';

          return CustomScrollView(
            slivers: [
              if (hasButton)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: contentPadding * 2,
                      right: contentPadding * 2,
                      top: contentPadding + 12,
                      bottom: 12 + contentPadding,
                    ),
                    child: Center(
                      child: ElevatedButton.icon(
                        onPressed: onTap,
                        icon: Icon(iconData, size: 23),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
                          elevation: 0,
                          minimumSize: Size.zero,
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        label: Text(text, style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ),
                ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  contentPadding,
                  hasButton ? 0 : contentPadding,
                  contentPadding,
                  contentPadding,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: finalCrossAxisCount,
                    mainAxisSpacing: itemSpacing,
                    crossAxisSpacing: itemSpacing,
                    mainAxisExtent: categoryHeight,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => RepaintBoundary(child: children[index]),
                    childCount: children.length,
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: false,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
