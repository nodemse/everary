// media_category_button.dart

import 'package:material_ui/material_ui.dart';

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

    return RepaintBoundary(
      child: SizedBox(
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
                      AppColors.grey111111,
                      AppColors.grey111111,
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
          ],
        ),
      ),
    );
  }
}