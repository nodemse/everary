import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Vignette d'un document favori : la couverture de sa publication si elle existe (téléchargée ou
/// du catalogue), sinon la même icône de catégorie que sur la page d'une publication sans image.
class FavoriteDocumentCover extends StatelessWidget {
  final Map item;
  final double width;
  final double height;

  const FavoriteDocumentCover({super.key, required this.item, required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    final Publication? pub = PublicationRepository().getPublicationWithMepsLanguageId(
      item['KeySymbol'] ?? '',
      item['IssueTagNumber'] ?? 0,
      item['MepsLanguage'] ?? 0,
    );

    if (pub == null) {
      final bool isDark = Theme.of(context).brightness == Brightness.dark;
      return Container(
        width: width,
        height: height,
        color: isDark ? AppColors.grey4F4F4F : AppColors.grey8E8E8E,
        child: const Center(child: Icon(JwIcons.article, size: 40, color: AppColors.white)),
      );
    }

    return ImageCachedWidget(
      imageUrl: pub.imageSqr ?? pub.networkImageSqr,
      icon: pub.category.icon,
      width: width,
      height: height,
    );
  }
}
