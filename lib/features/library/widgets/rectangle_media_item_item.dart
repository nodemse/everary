import 'package:everary/shared/widgets/media_download_button.dart';
import 'package:everary/shared/widgets/download_status_line.dart';
import 'package:everary/shared/widgets/media_duration_badge.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart' show ThumbnailRow;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

class RectangleMediaItemItem extends StatelessWidget {
  final Media media;
  final Color? backgroundColor;
  final double? height;
  final bool searchWidget;
  final bool showSize;
  final String query;
  final bool favorite;

  const RectangleMediaItemItem({
    super.key,
    required this.media,
    this.backgroundColor,
    this.height,
    this.searchWidget = false,
    this.showSize = false,
    this.query = '',
    this.favorite = false,
  });

  // Extrait la logique de la barre de progression
  Widget buildProgressBar(double leftOffset, Color greyColor) {
    return ValueListenableBuilder<bool>(
      valueListenable: media.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        return isDownloading
            ? PositionedDirectional(
          bottom: 0,
          end: 0,
          start: leftOffset, // Décalage basé sur la taille de l'image
          height: 2,
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: media.progressNotifier,
              builder: (context, progress, _) {
                return LinearProgressIndicator(
                  value: progress == -1 ? null : progress,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).primaryColor,
                  ),
                  backgroundColor: greyColor,
                  minHeight: 2,
                );
              },
            ),
          ),
        ) : const SizedBox.shrink();
      },
    );
  }

  // Bouton dynamique : même disposition que RectanglePublicationItem
  // (Annuler / Mise à jour / Téléchargement + taille / Favori)
  Widget buildDynamicButton(Color greyColor, {bool favorite = false, bool showSizeLabel = true}) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        media.isDownloadingNotifier,
        media.isDownloadedNotifier,
        media.hasUpdateNotifier,
        media.isFavoriteNotifier,
      ]),
      builder: (context, _) {
        final bool isDownloading = media.isDownloadingNotifier.value;
        final bool isDownloaded = media.isDownloadedNotifier.value;
        final bool hasUpdate = media.updateAvailable;
        final bool isFavorite = media.isFavoriteNotifier.value;

        // --- 1. Téléchargement / mise à jour en cours (Annuler) ---
        if (isDownloading) {
          return PositionedDirectional(
            bottom: 6, // Au-dessus de la barre de progression
            end: 2,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => media.updateAvailable ? media.cancelUpdate(context) : media.cancelDownload(context),
              icon: DownloadCancelSpinner(media: media, color: greyColor),
            ),
          );
        }

        // --- 2. Non téléchargé / mise à jour / taille demandée ---
        if (!isDownloaded || hasUpdate || showSize) {
          return Stack(
            children: [
              if (!showSize || hasUpdate)
                PositionedDirectional(
                  bottom: 2,
                  end: 3,
                  height: 40,
                  // Le contexte du bouton sert d'ancre (plus de GlobalKey recréée à chaque build,
                  // qui forçait la reconstruction complète du bouton)
                  child: Builder(
                    builder: (buttonContext) => IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        if (hasUpdate) {
                          media.update(context);
                        }
                        else {
                          final RenderBox? renderBox = buttonContext.findRenderObject() as RenderBox?;
                          if (renderBox != null) {
                            final Offset tapPosition = renderBox.localToGlobal(Offset.zero) + Offset(renderBox.size.width / 2, renderBox.size.height / 2);
                            media.download(context, tapPosition: tapPosition);
                          }
                        }
                      },
                      icon: Icon(
                        hasUpdate ? JwIcons.arrows_circular : JwIcons.cloud_arrow_down,
                        size: hasUpdate ? 20 : 24,
                        color: greyColor,
                      ),
                    ),
                  ),
                ),
                if(((showSizeLabel && Personalization.showFileSize) || showSize) && media.fileSize != null && media.fileSize! > 0)
                  PositionedDirectional(
                    bottom: hasUpdate ? 0 : (showSize ? 2 : 0),
                    end: 2,
                    child: Text(
                      formatFileSize(media.fileSize ?? 0),
                      style: TextStyle(fontSize: hasUpdate ? 10 : (showSize ? 12 : 10), color: greyColor),
                    ),
                  ),
            ],
          );
        }

        // --- 3. Téléchargé : étoile favori ---
        if (isFavorite && !favorite) {
          return PositionedDirectional(
            bottom: -4,
            end: 3,
            height: 40,
            child: Icon(JwIcons.star, color: greyColor, size: 22),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget buildNoteIndicator(BuildContext context) {
    final notesController = context.watch<NotesController>();
    Note? note = notesController.getNotesByItem(media: media).firstOrNull;

    return note != null
    ? PositionedDirectional(
        bottom: 4,
        start: 4,
        child: GestureDetector(
          onTap: () {
            showPage(NotePage(note: note));
          },
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: note.getColor(context),
              // --- Ajout de l'ombre ici ---
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.3), // Couleur de l'ombre
                  spreadRadius: 10, // Étendue de l'ombre
                  blurRadius: 10,   // Flou de l'ombre
                  offset: const Offset(0, 1), // Position (x, y)
                ),
              ],
              // ----------------------------
            ),
          ),
        ),
      )
    : const SizedBox.shrink();
  }

  // Extrait le menu contextuel (const)
  Widget buildPopupMenu(BuildContext context, Color greyColor) {
    return PositionedDirectional(
      top: -5,
      end: -8,
      child: RepaintBoundary(
        child: ItemMenuButton(itemBuilder: (context) => mediaMenuItems(context, media, query: query)),
      ),
    );
  }

  // --- Fin des fonctions d'extraction ---

  @override
  Widget build(BuildContext context) {
    final itemHeight = height ?? AppDimensions.itemHeight();
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // Simplifie le calcul de la couleur de fond
    
    final Color itemBackgroundColor = backgroundColor ?? (Colors.transparent);
    final Color jwTitleColor = isDarkMode ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final Color subtitleColor = isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final Color greyColor = isDarkMode ? AppColors.grey8E8E8E : AppColors.grey757575;

    final imageUrl = media.imagePath ?? media.images?.squareImageUrl ?? media.images?.squareFullSizeImageUrl ?? media.images?.wideImageUrl ?? media.images?.wideFullSizeImageUrl ?? '';

    final ThumbnailRow row = ThumbnailRow(itemHeight);

    return Material(
      color: itemBackgroundColor,
      child: row.box(InkWell(
        onTap: () => media.showPlayer(context),
        borderRadius: row.radius,
        child: SizedBox(
          height: row.height,
          child: Stack(
            children: [
              // --- Contenu principal (Image + Texte) ---
              Row(
                children: [
                  row.thumbnail(
                    ClipRRect(
                        borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                        child: ImageCachedWidget(
                          imageUrl: imageUrl,
                          icon: media is Audio ? JwIcons.headphones__simple : JwIcons.video,
                          height: row.thumb,
                          width: row.thumb,
                        ),
                      ),
                  ),
                  // Texte
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                          start: 6.0 + row.inset,
                          end: 25.0,
                          top: searchWidget ? 2.0 : 4.0,
                          bottom: 2.0
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if(searchWidget)
                            Text(
                              media.getCategoryName(),
                              style: TextStyle(fontSize: 12, color: subtitleColor, height: 1.1),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.start, // S'assurer de l'alignement
                            ),
                          Text(
                            media.title,
                            style: TextStyle(
                              height: 1.2,
                              fontSize: 14,
                              color: jwTitleColor,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          DownloadStatusLine.media(
                            media,
                            fontSize: 11,
                            showFavorite: !favorite,
                            details: [
                              formatDuration(media.duration),
                              if (Personalization.showYearSymbol) '${formatYear(formatDateTime(media.lastModified ?? media.firstPublished.toString()).year)} · ${media.keySymbol}',
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // --- Éléments Positionnés ---

              // Affichage de la durée (comme le bandeau de l'original)
              PositionedDirectional(
                top: 0,
                start: 0,
                child: MediaDurationBadge(label: '', audio: media is Audio),
              ),

              // Menu contextuel
              buildPopupMenu(context, greyColor),

              // Télécharger / annuler / mettre à jour, sous le « ⋯ » comme JW Library
              buildDynamicButton(greyColor, favorite: favorite, showSizeLabel: false),
              
              // Indicateur de note
              buildNoteIndicator(context),

              // Barre de progression
              buildProgressBar(row.thumb + row.inset, greyColor),
            ],
          ),
        ),
      )),
    );
  }
}