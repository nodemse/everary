import 'package:everary/features/study/collections_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';

class RectangleTopicItem extends StatelessWidget {
  final dynamic topic;
  final Publication publication;
  final Color? backgroundColor;
  final String query;

  const RectangleTopicItem({
    super.key,
    required this.topic,
    required this.publication,
    this.backgroundColor,
    this.query = '',
  });

  Widget _buildDynamicButton() {
    return MultiValueListenableBuilder(
      listenables: [
        publication.isDownloadingNotifier,
        publication.isDownloadedNotifier,
        publication.hasUpdateNotifier,
        publication.isFavoriteNotifier,
      ],
      builder: (context) {
        final bool isDownloading = publication.isDownloadingNotifier.value;
        final bool isDownloaded = publication.isDownloadedNotifier.value;
        final bool hasUpdate = publication.hasUpdateNotifier.value;
        final bool isFavorite = publication.isFavoriteNotifier.value;
    
        // 1. PRIORITÉ : Téléchargement en cours (Bouton Annuler)
        if (isDownloading) {
          return PositionedDirectional(
            bottom: 6, // Au-dessus de la barre de progression
            end: 2,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => publication.cancelDownload(),
              icon: const Icon(
                JwIcons.x,
                color: AppColors.greyC0C0C0,
              ),
            ),
          );
        }
    
        // 2. ÉTAT : Mise à jour disponible
        if (hasUpdate) {
          // MODIFICATION : On positionne le conteneur global à droite (end: 0)
          return PositionedDirectional(
            bottom: 0,
            end: 0,
            width: 45, // Ajustez la largeur si nécessaire pour le texte et le bouton
            height: kItemTopicsHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PositionedDirectional(
                  bottom: 2,
                  end: 3,
                  height: 40,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => publication.update(context),
                    icon: const Icon(
                      JwIcons.arrows_circular,
                      size: 20,
                      color: AppColors.greyC0C0C0,
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: 0,
                  end: 2,
                  child: Text(
                    formatFileSize(publication.size),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.greyC0C0C0,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
    
        // 3. ÉTAT : Non téléchargé (Bouton Download)
        if (!isDownloaded) {
          // MODIFICATION : On positionne le conteneur global à droite (end: 0)
          return PositionedDirectional(
            bottom: 0,
            end: 0,
            width: 45, // Même largeur pour aligner
            height: kItemTopicsHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PositionedDirectional(
                  bottom: 2,
                  end: 3,
                  height: 40,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => publication.download(context),
                    icon: const Icon(
                      JwIcons.cloud_arrow_down,
                      size: 24,
                      color: AppColors.greyC0C0C0,
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: 0,
                  end: 2,
                  child: Text(
                    formatFileSize(publication.size),
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.greyC0C0C0,
                    ),
                  ),
                ),
              ],
            ),
          );
        }
    
        // 4. ÉTAT : Téléchargé (Affichage Favori)
        if (isFavorite) {
          return const PositionedDirectional(
            bottom: -4,
            end: 3,
            height: 40,
            child: Icon(
              JwIcons.star,
              color: AppColors.greyC0C0C0,
              size: 22,
            ),
          );
        }
    
        // Par défaut : rien
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildPopupMenu() {
    return PositionedDirectional(
      top: -5,
      end: -8,
      child: RepaintBoundary(
        child: PopupMenuButton(
          useRootNavigator: true,
          popUpAnimationStyle: AnimationStyle.lerp(
            const AnimationStyle(curve: Curves.ease),
            const AnimationStyle(curve: Curves.ease),
            0.5,
          ),
          icon: Icon(JwIcons.three_dots_horizontal, color: AppColors.greyC0C0C0),
          itemBuilder: (context) => [
            getPubShareItem(context, publication),
            if (HomeWidgetService().canPin) getPubAddToHomeItem(context, publication),
            getPubLanguagesItem(context, i18n().label_languages_more, publication),
            getPubFavoriteItem(publication),
            getPubCollectionItem(publication),
            getPubDownloadItem(context, publication),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(double itemHeight) {
    return ValueListenableBuilder<bool>(
      valueListenable: publication.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        return isDownloading ? PositionedDirectional(
          bottom: 0,
          start: itemHeight,
          end: 0, // Va jusqu'au bout du widget
          height: 2,
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: publication.progressNotifier,
              builder: (context, progress, _) {
                return LinearProgressIndicator(
                  value: progress == -1 ? null : progress,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).primaryColor,
                  ),
                  backgroundColor: AppColors.greyC0C0C0,
                  minHeight: 2,
                );
              },
            ),
          ),
        ) : const SizedBox.shrink();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final bool jw = EverarySettings().isNewDesign;
    final Color itemBackgroundColor = backgroundColor ?? (jw ? Colors.transparent : (isDarkMode ? AppColors.grey292929 : AppColors.white));
    final Color jwTitleColor = isDarkMode ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final ThumbnailRow row = ThumbnailRow(kItemTopicsHeight);
    final Color subtitleColor = isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    return Material(
      color: itemBackgroundColor,
      child: row.box(InkWell(
        borderRadius: row.radius,
        onTap: () {
          if(topic['Type'] == 'heading') {
            showDocumentPage(context, topic['MepsDocumentId'], topic['MepsLanguageId'], startParagraphId: topic['BeginParagraphOrdinal'], endParagraphId: topic['EndParagraphOrdinal'], wordsSelected: query.split(' '));
          }
          else if(topic['Type'] == 'topic') {
            showDocumentPage(context, topic['MepsDocumentId'], topic['MepsLanguageId'], wordsSelected: query.split(' '));
          }
        },
        child: SizedBox(
          height: row.height,
          child: Stack(
            children: [
              Row(
                children: [
                  row.thumbnail(
                    ClipRRect(
                      borderRadius: BorderRadius.circular(jw ? kRoundedBorderRadius : 0),
                      child: ImageCachedWidget(
                        imageUrl: publication.imageSqr,
                        icon: publication.category.icon,
                        height: row.thumb,
                        width: row.thumb,
                      ),
                    ),
                  ),

                  // Texte
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(start: 6.0 + row.inset, end: 25.0, top: 2.0, bottom: 2.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            topic['ParentTitle'] != null ? '${publication.getShortTitle()} • ${topic['ParentTitle']}' : publication.getShortTitle(),
                            style: TextStyle(fontSize: 12, color: subtitleColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start, // S'assurer de l'alignement
                          ),
                          Text(
                            topic['Title'],
                            style: TextStyle(
                              height: 1.2,
                              fontSize: 14.5,
                              color: jw ? jwTitleColor : Theme.of(context).secondaryHeaderColor,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.start, // S'assurer de l'alignement
                          ),
                          const Spacer(),
                          Text(
                            // Le texte de référence est généralement aligné avec le reste
                            '${formatYear(publication.year, localeCode: publication.mepsLanguage.getSafeLocale())} · ${publication.keySymbol}',
                            style: TextStyle(fontSize: 11, color: subtitleColor),
                            textAlign: TextAlign.start, // S'assurer de l'alignement
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              _buildPopupMenu(),
              _buildDynamicButton(),
              _buildProgressBar(row.thumb + row.inset),
            ],
          ),
        ),
      )),
    );
  }
}
