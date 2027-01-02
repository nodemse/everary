import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/ui/app_colors.dart';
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

  /// Hauteur d'une case de la grille. `null` : la hauteur compacte par défaut
  /// (catégories Publications). Vidéos/Audios passent ici la même hauteur que
  /// celle donnée à [CategoryButton] (AppDimensions.itemHeight()), sans quoi
  /// leurs vignettes à image déborderaient de la case.
  final double? mainAxisExtent;

  const ResponsiveCategoriesWrapLayout({
    super.key,
    required this.textDirection,
    required this.children,
    this.type = '',
    this.iconData = JwIcons.tv,
    this.text = '',
    this.onTap,
    this.mainAxisExtent,
  });

  @override
  Widget build(BuildContext context) {
    if (mainAxisExtent == null && type != 'video') {
      return Directionality(textDirection: textDirection, child: JwCategoryGrid(children: children));
    }
    return Directionality(
      textDirection: textDirection,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double contentPadding = AppDimensions.getContentPadding();
          final double categoryHeight = mainAxisExtent ?? AppDimensions.categoriesHeight();
          final double itemSpacing = AppDimensions.itemSpacing();

          final double availableWidth = constraints.maxWidth - (contentPadding * 2);

          final int crossAxisCount =
              ((availableWidth + itemSpacing) / (kMinItemWidth + itemSpacing)).floor();
          // Vidéos : 1 à 3 colonnes d'au moins 200 px, comme JW Library
          final int finalCrossAxisCount = type == 'video'
              ? ((availableWidth + itemSpacing) / 208).floor().clamp(1, 3)
              : (crossAxisCount > 0 ? crossAxisCount : 1);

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
                    child: Center(child: _button(context, iconData, text, onTap)),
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

  Widget _button(BuildContext context, IconData icon, String label, VoidCallback? onPressed) => ElevatedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 23),
    style: ElevatedButton.styleFrom(
      backgroundColor: jwAccentFill(context),
      foregroundColor: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s16),
      elevation: 0,
      minimumSize: Size.zero,
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    label: Text(label, style: const TextStyle(fontSize: 16)),
  );
}

/// Grille de catégories de JW Library : 1 à 3 colonnes d'au moins 200 px, chaque rangée
/// à la hauteur de son titre le plus long (68 px au minimum).
class JwCategoryGrid extends StatelessWidget {
  final List<Widget> children;

  const JwCategoryGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double side = constraints.maxWidth >= kMaxMenuItemWidth ? 24 : 28;
        final int columns = ((constraints.maxWidth - side * 2 + 8) / 208).floor().clamp(1, 3);
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(side, 20, side, 20),
          itemCount: (children.length / columns).ceil(),
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, row) => IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int column = 0; column < columns; column++) ...[
                  if (column > 0) const SizedBox(width: 8),
                  Expanded(
                    child: row * columns + column < children.length
                        ? ConstrainedBox(constraints: const BoxConstraints(minHeight: 68), child: children[row * columns + column])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Une case de catégorie : simple contour, icône 32 px, texte 16 px.
class JwCategoryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const JwCategoryCard({super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: isDark ? const Color(0xFF5A5A5A) : const Color(0xFFC0C0C0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 32),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 16, height: 1.5), maxLines: 2, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      ),
    );
  }
}
