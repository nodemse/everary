import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';

/// Cartes à contour fin, comme celles de la Bibliothèque.
Color jwCardBorderColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? const Color(0xFF4A4A4A) : const Color(0xFFD8D8D8);

class JwOutlineCard extends StatelessWidget {
  const JwOutlineCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(AppSpacing.s16)});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: jwCardBorderColor(context)),
      borderRadius: BorderRadius.circular(4),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
  );
}

/// Carte d'une rubrique : icône, titre, précision.
class JwMenuCard extends StatelessWidget {
  const JwMenuCard({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return JwOutlineCard(
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            Icon(icon, size: 28, color: isDark ? AppColors.white : AppColors.grey111111),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grille à deux colonnes (une seule en fenêtre étroite). Les [fullWidth] prennent toute la ligne.
class JwCardGrid extends StatelessWidget {
  const JwCardGrid({super.key, required this.children, this.fullWidth = const {}});

  final List<Widget> children;
  final Set<Widget> fullWidth;

  static const double _gap = AppSpacing.s8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final half = width >= 560 ? (width - _gap) / 2 : width;
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final child in children) SizedBox(width: fullWidth.contains(child) ? width : half, child: child),
        ],
      );
    },
  );
}
