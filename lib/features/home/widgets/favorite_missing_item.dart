import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/features/home/widgets/favorite_document_cover.dart';
import 'package:everary/shared/actions/favorite_document_actions.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Rectangle d'un favori dont la publication / le média n'a pas été importé.
/// Menu « ... » : Importer la publication / Supprimer des favoris.
class FavoriteMissingItem extends StatelessWidget {
  final Map item;

  const FavoriteMissingItem({super.key, required this.item});

  void _import(BuildContext context) {
    if (isFavoriteDocumentRow(item)) {
      openFavoriteDocument(item);
      return;
    }
    if (item['Type'] == 3 || item['Type'] == 2) {
      showImportMedia(
        context,
        keySymbol: item['KeySymbol'],
        documentId: item['DocumentId'],
        issueTagNumber: item['IssueTagNumber'],
        mepsLanguageId: item['MepsLanguage'],
      );
    } else {
      showImportPublication(
        context,
        item['KeySymbol'] ?? '',
        item['IssueTagNumber'] ?? 0,
        item['MepsLanguage'] ?? 0,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final double itemHeight = AppDimensions.itemHeight();

    final Color background = isDark ? AppColors.grey292929 : AppColors.white;
    final Color squareColor = isDark ? AppColors.grey4F4F4F : AppColors.grey8E8E8E;
    final Color subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    final bool isDocument = isFavoriteDocumentRow(item);
    final String symbol = isDocument ? favoriteDocumentTitle(item) : '${item['KeySymbol'] ?? ''}';
    final String language = isDocument
        ? '${item['KeySymbol'] ?? ''} • ${item['LanguageVernacularName'] ?? ''}'
        : '${item['LanguageVernacularName'] ?? ''}';

    return RepaintBoundary(
      child: Material(
        color: background,
        child: InkWell(
          onTap: () => _import(context),
          child: SizedBox(
            height: itemHeight,
            child: Stack(
              children: [
                Row(
                  children: [
                    isDocument
                        ? FavoriteDocumentCover(item: item, width: itemHeight, height: itemHeight)
                        : Container(
                            height: itemHeight,
                            width: itemHeight,
                            color: squareColor,
                            child: const Center(
                              child: Icon(JwIcons.publication_video_music, size: 40, color: AppColors.white),
                            ),
                          ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 6, end: 25, top: 4, bottom: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              symbol,
                              style: TextStyle(height: 1.2, fontSize: 14.5, color: theme.secondaryHeaderColor),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Spacer(),
                            Text(
                              language,
                              style: TextStyle(fontSize: 11, color: subtitleColor),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                PositionedDirectional(
                  top: -5,
                  end: -8,
                  child: PopupMenuButton(
                    icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, isDark ? AppColors.grey8E8E8E : AppColors.grey757575)),
                    itemBuilder: (context) => [
                      if (!isDocument)
                      AppPopupMenuItem(
                        onTap: () => _import(context),
                        child: Row(
                          children: [
                            const Icon(JwIcons.cloud_arrow_down),
                            const SizedBox(width: AppSpacing.s8),
                            // Remplacez par votre clé i18n « Importer la publication » si elle existe
                            Text(i18n().label_import_jwpub),
                          ],
                        ),
                      ),
                      AppPopupMenuItem(
                        onTap: () async => await UserdataDatabase().removeAFavorite(item),
                        child: Row(
                          children: [
                            const Icon(JwIcons.star_crossed),
                            const SizedBox(width: AppSpacing.s8),
                            Text(i18n().action_favorites_remove),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
