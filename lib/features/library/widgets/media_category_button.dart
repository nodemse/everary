// media_category_button.dart

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/features/library/pages/audios/audios_items_page.dart';
import 'package:everary/features/library/pages/videos/videos_items_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

class CategoryButton extends StatelessWidget {
  final MediaCategory category;
  final double width;
  final double height;
  final double fontSize;
  final double padding;
  final bool isAudio;

  const CategoryButton({
    super.key,
    required this.category,
    required this.width,
    required this.height,
    required this.fontSize,
    required this.padding,
    required this.isAudio,
  });

  @override
  Widget build(BuildContext context) {
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    // Nouveau design : bannière aux coins arrondis avec contour fin, comme les cartes de catégories des publications.
    final bool jw = EverarySettings().isNewDesign;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Widget banner = SizedBox(
        width: width,
        height: height,
        child: Stack(
          children: [
            // 1. L'image, inversée horizontalement en RTL
            //    pour laisser la place au texte du bon côté
            Positioned.fill(
              child: Transform.flip(
                flipX: isRtl,
                child: ImageCachedWidget(
                  imageUrl: category.images?.extraWideImageUrl ?? '',
                  icon: isAudio ? JwIcons.headphones__simple : JwIcons.video,
                  height: height,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            // 2. Dégradé : foncé côté texte (start), transparent côté image (end).
            //    AlignmentDirectional l'inverse automatiquement en RTL.
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      AppColors.grey121212,
                      AppColors.grey121212,
                      AppColors.grey96121212,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.35, 0.50, 1.0],
                  ),
                ),
              ),
            ),

            // 3. Texte du côté start (gauche en LTR, droite en RTL)
            Positioned.fill(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: padding,
                    vertical: AppSpacing.s6,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 0.66,
                    child: Text(
                      category.name ?? '',
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: jw ? FontWeight.w500 : null,
                        color: AppColors.white,
                        overflow: TextOverflow.ellipsis,
                        shadows: const [
                          Shadow(
                            color: AppColors.grey111111,
                            blurRadius: 8,
                            offset: Offset(1, 1),
                          ),
                          Shadow(
                            color: AppColors.grey111111,
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      maxLines: 2,
                    ),
                  ),
                ),
              ),
            ),

            // 4. Effet de clic
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => isAudio
                      ? showPage(AudioItemsPage(category: category))
                      : showPage(VideoItemsPage(category: category)),
                ),
              ),
            ),
            // 5. Contour fin (nouveau design)
            if (jw)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                      border: Border.all(color: isDark ? AppColors.grey4F4F4F : AppColors.greyC0C0C0, width: 0.5),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

    return RepaintBoundary(
      child: jw
          ? ClipRRect(borderRadius: BorderRadius.circular(kRoundedBorderRadius), child: banner)
          : banner,
    );
  }
}