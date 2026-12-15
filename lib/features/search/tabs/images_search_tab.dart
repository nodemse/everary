import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/publication_dialogs.dart';
import 'package:everary/shared/widgets/right_click_region.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class ImagesSearchTab extends StatefulWidget {
  final SearchPageController model;

  const ImagesSearchTab({super.key, required this.model});

  @override
  _ImagesSearchTabState createState() => _ImagesSearchTabState();
}

class _ImagesSearchTabState extends State<ImagesSearchTab> {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: widget.model.fetchImages(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return getLoadingWidget(Theme.of(context).primaryColor);
        }
        if (snapshot.hasError) {
          return Center(child: Text('${i18n().error_generic} : ${snapshot.error}'));
        }

        final images = snapshot.data ?? [];

        if (images.isEmpty) {
          return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
        }

        final double screenWidth = MediaQuery.of(context).size.width;
        final double contentPadding = AppDimensions.getContentPadding();
        final int crossAxisCount = (screenWidth / 325).floor().clamp(2, 8);

        // MasonryGridView gère automatiquement la disposition en colonnes (effet Google Images)
        return MasonryGridView.count(
          padding: EdgeInsets.all(contentPadding),
          crossAxisCount: crossAxisCount, // Nombre de colonnes
          mainAxisSpacing: 4, // Espace vertical entre les éléments
          crossAxisSpacing: 4, // Espace horizontal
          itemCount: images.length,
          itemBuilder: (context, index) {
            final item = images[index];
            
            Publication? downloadPub = PublicationRepository()
                .getAllDownloadedPublications()
                .firstWhereOrNull((pub) => 
                    pub.keySymbol == item['KeySymbol'] && 
                    pub.year == item['Year'] && 
                    pub.mepsLanguage.languageId == item['MepsLanguageIndex']);

            if (downloadPub == null) return const SizedBox();

            final filePath = item['FilePath'];
            final path = downloadPub.path;

            if (filePath == null || path == null) return const SizedBox();

            final imageFile = File('$path/$filePath');
            if (!imageFile.existsSync()) return const SizedBox();

            // Entrée du menu : ouvre le document de la référence, au paragraphe de l'image
            final extraItems = [
              (
                label: i18n().action_open_document,
                icon: JwIcons.document_text,
                onTap: () => showDocumentPage(
                  context,
                  item['MepsDocumentId'],
                  item['MepsLanguageIndex'],
                  startParagraphId: item['BeginParagraphOrdinal'],
                  endParagraphId: item['EndParagraphOrdinal'],
                ),
              ),
            ];

            return RightClickRegion(
              // Desktop : clic droit = menu tout de suite (sans attendre l'appui long)
              onRightClick: (pos) => showFloatingMenuAtPosition(
                context,
                imageFile.path,
                pos.dx,
                pos.dy,
                extraItems: extraItems,
              ),
              child: GestureDetector(
              // Tap : image en plein écran ; la référence s'ouvre depuis le menu
              onTap: () {
                final Multimedia m = Multimedia(
                  filePath: filePath,
                  label: item['Label'] ?? '',
                );
                showPage(FullScreenImagePage(
                  publication: downloadPub,
                  multimedias: [m],
                  multimedia: m,
                ));
              },
              // Appui long : petit menu flottant (comme sur l'image de la page de menu d'une publication)
              onLongPressStart: (details) {
                HapticFeedback.mediumImpact();
                showFloatingMenuAtPosition(
                  context,
                  imageFile.path,
                  details.globalPosition.dx,
                  details.globalPosition.dy,
                  extraItems: extraItems,
                );
              },
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.r8),
                    child: Image.file(
                      imageFile,
                      fit: BoxFit.cover, // S'assure que l'image remplit la largeur de la colonne
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s5),
                  Text(
                    item['Label'] ?? 'Sans titre',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
              ),
            );
          },
        );
      },
    );
  }
}
