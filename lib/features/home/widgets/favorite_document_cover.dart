import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/shared/actions/favorite_document_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Vignette d'un document favori :
///  - publication téléchargée : l'image du DOCUMENT (si elle existe), sinon la couverture de la publication ;
///  - publication non téléchargée : la couverture de la publication (catalogue) ;
///  - publication inconnue : la même icône que sur la page d'une publication sans image.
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

    // Image enregistrée à l'ajout (article de « Nouveautés »)
    final String? savedImage = favoriteImageUrl(item);
    if (savedImage != null && (pub == null || !pub.isDownloadedNotifier.value)) {
      return ImageCachedWidget(imageUrl: savedImage, icon: JwIcons.article, width: width, height: height);
    }

    if (pub == null) {
      final bool isDark = Theme.of(context).brightness == Brightness.dark;
      return Container(
        width: width,
        height: height,
        color: isDark ? AppColors.grey4F4F4F : AppColors.grey8E8E8E,
        child: const Center(child: Icon(JwIcons.article, size: 40, color: AppColors.white)),
      );
    }

    // Publication téléchargée : l'image du document lui-même
    if (pub.isDownloadedNotifier.value) {
      try {
        final int? docId = item['DocumentId'] as int?;
        final String? path = docId == null ? null : pub.documentsManager?.getDocumentFromMepsDocumentId(docId).getImagePath();
        if (path != null && File(path).existsSync()) {
          return SizedBox(
            width: width,
            height: height,
            child: Image.file(File(path), fit: BoxFit.cover, errorBuilder: (_, _, _) => _publicationCover(pub)),
          );
        }
      } catch (_) {/* pas d'image de document : couverture de la publication */}
    }

    return _publicationCover(pub);
  }

  Widget _publicationCover(Publication pub) {
    return ImageCachedWidget(
      imageUrl: pub.imageSqr ?? pub.networkImageSqr,
      icon: pub.category.icon,
      width: width,
      height: height,
    );
  }
}
