import 'package:everary/features/settings/personalization.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart' show ThumbnailRow;
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';
import 'package:everary/features/pdf/pages/pdf_viewer_page.dart';
import 'package:everary/features/pdf/pdf_import.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Tuile d'un PDF importé, au même format que [RectanglePublicationItem] :
/// image = icône de la catégorie, ouverture directe du PDF au clic.
class RectanglePdfItem extends StatelessWidget {
  final PdfPublication pdf;

  const RectanglePdfItem({super.key, required this.pdf});

  @override
  Widget build(BuildContext context) {
    final double itemHeight = AppDimensions.itemHeight();
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;
    // Nouveau design : comme RectanglePublicationItem (ligne sans fond, vignette arrondie, titre en bleu lien,
    // symbole juste sous le titre).
    final bool jw = EverarySettings().isNewDesign;
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;

    final String yearSymbol = pdf.year > 0
        ? '${formatYear(pdf.year, localeCode: pdf.mepsLanguage.getSafeLocale())} · ${pdf.keySymbol}'
        : pdf.keySymbol;

    final ThumbnailRow row = ThumbnailRow(itemHeight);

    return RepaintBoundary(
      child: Material(
        color: jw ? Colors.transparent : (isDark ? AppColors.grey292929 : AppColors.white),
        child: row.box(InkWell(
          onTap: () => showPage(PdfViewerPage(pdf: pdf)),
          borderRadius: row.radius,
          child: SizedBox(
            height: row.height,
            child: Stack(
              children: [
                Row(
                  children: [
                    row.thumbnail(
                      jw
                          ? ClipRRect(
                                borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                                child: ImageCachedWidget(
                                  imageUrl: null,
                                  icon: pdf.category?.icon ?? JwIcons.document,
                                  height: row.thumb,
                                  width: row.thumb,
                                ),
                              )
                          : ImageCachedWidget(
                              imageUrl: null,
                              icon: pdf.category?.icon ?? JwIcons.document,
                              height: row.thumb,
                              width: row.thumb,
                            ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(start: (jw ? 10 : 6) + row.inset, end: 25.0, top: jw ? 2 : 4, bottom: 2.0),
                        child: Column(
                          mainAxisAlignment: jw ? MainAxisAlignment.start : MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pdf.title,
                              style: jw
                                  ? TextStyle(height: 1.1, fontSize: 14.5, color: titleColor)
                                  : TextStyle(height: 1.2, fontSize: 14.5, color: theme.secondaryHeaderColor),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (jw) const SizedBox(height: AppSpacing.s4) else const Spacer(),
                            if (Personalization.showYearSymbol) Text(yearSymbol, style: TextStyle(fontSize: 11, color: subtitleColor)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                PositionedDirectional(
                  top: -5,
                  end: -8,
                  child: PopupMenuButton<String>(
                    useRootNavigator: true,
                    icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, greyColor)),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'share',
                        child: Row(children: [
                          const Icon(JwIcons.share),
                          const SizedBox(width: 8),
                          Text(i18n().action_share),
                        ]),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(children: [
                          const Icon(JwIcons.trash),
                          const SizedBox(width: 8),
                          Text(i18n().action_delete),
                        ]),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'share') sharePdfPublication(context, pdf);
                      if (value == 'delete') deletePdfPublication(context, pdf);
                    },
                  ),
                ),
                PositionedDirectional(
                  bottom: 4,
                  end: 6,
                  child: Icon(JwIcons.document_pdf, color: greyColor, size: 20),
                ),
              ],
            ),
          ),
        )),
      ),
    );
  }
}
