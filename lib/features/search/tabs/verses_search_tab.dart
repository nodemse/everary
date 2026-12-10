import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:html/parser.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class VersesSearchTab extends StatefulWidget {
  final SearchPageController model;

  const VersesSearchTab({super.key, required this.model});

  @override
  _VersesSearchTabState createState() => _VersesSearchTabState();
}

class _VersesSearchTabState extends State<VersesSearchTab> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<List<Map<String, dynamic>>?>(
      future: widget.model.fetchVerses(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return getLoadingWidget(Theme.of(context).primaryColor);
        } else if (snapshot.hasError) {
          return emptyStateWidget(
            i18n().search_results_none,
            JwIcons.magnifying_glass,
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return emptyStateWidget(
            i18n().search_results_none,
            JwIcons.magnifying_glass,
          );
        }

        final results = snapshot.data;

        if (results == null) {
          return emptyStateWidget(
            i18n().search_results_none,
            JwIcons.magnifying_glass,
          );
        }

        if (results.isEmpty) {
          return emptyStateWidget(
            i18n().search_results_none,
            JwIcons.magnifying_glass,
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          separatorBuilder: (context, index) => Divider(
            height: 10,
            thickness: 1,
            color: isDark ? Colors.grey[850] : Colors.grey[200],
          ),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final item = results[index];

            String paragraphText = '';
            final beginPosition = item['BeginPosition'];
            final endPosition = item['EndPosition'];
            final publication = item['publication'] as Publication;

            if (beginPosition != null && endPosition != null) {
              final documentBlob = decodeBlobParagraph(
                item['Content'],
                publication.hash!,
              );
              final paragraphBlob = documentBlob.sublist(
                beginPosition,
                endPosition,
              );
              final paragraphHtml = utf8.decode(paragraphBlob);
              paragraphText = parse(paragraphHtml).body?.text ?? '';
            }

            return item['Content'] == null
                ? const SizedBox.shrink()
                : Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        showDocumentPage(
                          context,
                          item['MepsDocumentId'],
                          publication.mepsLanguage.languageId,
                          startParagraphId: item['ParagraphOrdinal'],
                          endParagraphId: item['ParagraphOrdinal'],
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16,
                          vertical: 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ---------------------------------------
                            //     EN-TÊTE : Titre du document + Image
                            // ---------------------------------------
                            if (item['FilePath'] != null)
                              Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.grey[850]
                                          : Colors.grey[100],
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.r4,
                                      ),
                                      border: Border.all(
                                        color: isDark
                                            ? Colors.grey[800]!
                                            : Colors.grey[200]!,
                                        width: 1,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.r4,
                                      ),
                                      child: Image.file(
                                        File(
                                          '${publication.path}/${item['FilePath']}',
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.s12),
                                  Expanded(
                                    child: Text(
                                      item['DocumentTitle'],
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.linkBlueDark
                                            : AppColors.linkBlueLight,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.1,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                item['DocumentTitle'],
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.linkBlueDark
                                      : AppColors.linkBlueLight,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.1,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),

                            const SizedBox(height: AppSpacing.s12),

                            // ---------------------------------------
                            //     TEXTE DU PARAGRAPHE
                            // ---------------------------------------
                            Text(
                              paragraphText,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: isDark
                                    ? Colors.grey[200]
                                    : Colors.grey[800],
                                letterSpacing: -0.1,
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ---------------------------------------
                            //     PIED : Infos de la publication
                            // ---------------------------------------
                            Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.grey[850]
                                        : Colors.grey[100],
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.r4,
                                    ),
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.grey[800]!
                                          : Colors.grey[200]!,
                                      width: 1,
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.r4,
                                    ),
                                    child: ImageCachedWidget(
                                      imageUrl: publication.imageSqr,
                                      icon: publication.category.icon,
                                      height: 42,
                                      width: 42,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.s10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        publication.category.getName(),
                                        style: TextStyle(
                                          color: isDark
                                              ? Colors.grey[500]
                                              : Colors.grey[600],
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.s2),
                                      Text(
                                        publication.getTitle(),
                                        style: TextStyle(
                                          color: isDark
                                              ? Colors.grey[300]
                                              : Colors.grey[700],
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: -0.1,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: AppSpacing.s2),
                                      Text(
                                        '${publication.keySymbol} - ${publication.year}',
                                        style: TextStyle(
                                          color: isDark
                                              ? Colors.grey[500]
                                              : Colors.grey[600],
                                          fontSize: 11,
                                          letterSpacing: 0.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
          },
        );
      },
    );
  }
}
