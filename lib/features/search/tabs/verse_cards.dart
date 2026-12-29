import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Carte commune à l'onglet « Versets ».
class VerseCard extends StatelessWidget {
  const VerseCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(AppSpacing.s12)});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s12, 0, AppSpacing.s12, AppSpacing.s10),
      child: Material(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: isDark ? const Color(0xFF2E2E31) : const Color(0xFFE4E4E7)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

/// Titre d'une partie, avec son nombre d'éléments.
class VerseSectionTitle extends StatelessWidget {
  const VerseSectionTitle(this.title, {super.key, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s8),
        child: Row(
          children: [
            Flexible(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            if (count != null)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.s8),
                child: Text('$count', style: TextStyle(fontSize: 14, color: Theme.of(context).hintColor)),
              ),
          ],
        ),
      );
}

/// Vignette, titre (couleur de lien) et précision : l'en-tête d'un résultat.
class VerseSource extends StatelessWidget {
  const VerseSource({super.key, required this.title, this.subtitle = '', this.image, this.icon});

  final String title;
  final String subtitle;
  final Widget? image;
  final IconData? icon;

  /// Vignette depuis une adresse ou le cache des images.
  static Widget? fromUrl(Object? url, [IconData? icon]) =>
      '${url ?? ''}'.isEmpty ? null : ImageCachedWidget(imageUrl: '$url', icon: icon, width: 44, height: 44);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        if (image != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s10),
            child: ClipRRect(borderRadius: BorderRadius.circular(AppRadius.r4), child: SizedBox(width: 44, height: 44, child: image)),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight)),
              if (subtitle.isNotEmpty)
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
            ],
          ),
        ),
      ],
    );
  }
}
