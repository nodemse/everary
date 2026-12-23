import 'package:everary/features/study/collections_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class PublicationsSearchTab extends StatelessWidget {
  final SearchPageController model;
  final SearchPageState state;

  const PublicationsSearchTab({
    super.key,
    required this.model,
    required this.state,
  });

  Widget _buildDynamicButton(Publication publication, Color greyColor) {
    return PositionedDirectional(
      bottom: 2,
      end: 0,
      child: MultiValueListenableBuilder(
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

          // 1. CAS : TÉLÉCHARGEMENT EN COURS
          if (isDownloading) {
            return SizedBox(
              height: 40,
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: () => publication.cancelDownload(),
                icon: Icon(JwIcons.x, color: greyColor),
              ),
            );
          }

          // 2. CAS : NON TÉLÉCHARGÉ OU MISE À JOUR DISPONIBLE
          if (!isDownloaded || hasUpdate) {
            return Stack(
              children: [
                SizedBox(
                  height: 40,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      if (hasUpdate) {
                        publication.update(context);
                      } else {
                        publication.download(context);
                      }
                    },
                    icon: Icon(
                      hasUpdate
                          ? JwIcons.arrows_circular
                          : JwIcons.cloud_arrow_down,
                      size: hasUpdate ? 20 : 24,
                      color: greyColor,
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: 0,
                  end: 0,
                  child: Text(
                    formatFileSize(publication.size),
                    style: TextStyle(fontSize: 10, color: greyColor),
                  ),
                ),
              ],
            );
          }

          // 3. CAS : TÉLÉCHARGÉ (AFFICHAGE FAVORI)
          if (isFavorite) {
            return SizedBox(
              height: 40,
              child: Icon(JwIcons.star, color: greyColor, size: 22),
            );
          }

          // 4. RIEN À AFFICHER
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildProgressBar(
    Publication publication,
    double itemHeight,
    Color greyColor,
  ) {
    return PositionedDirectional(
      bottom: 0,
      start: itemHeight * 0.8,
      end: 0,
      height: 2,
      child: ValueListenableBuilder<bool>(
        valueListenable: publication.isDownloadingNotifier,
        builder: (context, isDownloading, _) {
          if (!isDownloading) return const SizedBox.shrink();
          return RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: publication.progressNotifier,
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
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contentPadding = AppDimensions.getContentPadding();
    final itemHeight = AppDimensions.itemHeight();
    final itemSpacing = AppDimensions.itemSpacing();
    final Color greyColor = isDark
        ? AppColors.grey8E8E8E
        : AppColors.grey757575;

    final results = state.results;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kSearchResultsScreenWidth),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(contentPadding),
          itemCount: results.length,
          separatorBuilder: (_, _) => Divider(
            height: 3,
            thickness: 1,
            color: isDark ? Colors.grey[850] : Colors.grey[200],
          ),
          itemBuilder: (context, index) {
            final item = results[index];

            final Map<String, dynamic> links = item['links'] is Map
                ? Map<String, dynamic>.from(item['links'] as Map)
                : const <String, dynamic>{};
            final String? jwLink = links['jw.org']?.toString();
            final String? wolLink = links['wol']?.toString();

            final String lank = item['lank']?.toString() ?? '';
            String keySymbol = '';
            int? issueTagNumber;

            if (wolLink != null && wolLink.isNotEmpty) {
              final regExp = RegExp(r'^(pub|pi)-([\w-]+?)(?:_(\d+))?$');
              final match = regExp.firstMatch(lank);

              if (match != null) {
                keySymbol = match.group(2) ?? '';
                if (match.group(3) != null) {
                  final rawNumber = match.group(3)!;
                  issueTagNumber = int.tryParse(
                    rawNumber.length == 6 ? '${rawNumber}00' : rawNumber,
                  );
                }
              }
            }

            final String itemTitle = item['title'] ?? '';
            final String? localeSymbol = Uri.tryParse(wolLink ?? jwLink ?? '')
                ?.queryParameters['wtlocale'];
            final int languageId =
                MepsLanguages.fromSymbol(localeSymbol)?.languageId ??
                EverarySettings().libraryLanguage.value.languageId;
            final Future<Publication?> publicationFuture = keySymbol.isEmpty
                ? Future<Publication?>.value(null)
                : issueTagNumber == null
                ? CatalogDatabase().searchPublicationByKeySymbol(
                    keySymbol,
                    languageId,
                  )
                : CatalogDatabase().searchPub(
                    keySymbol,
                    issueTagNumber,
                    languageId,
                  );

            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () async {
                  final publication = await publicationFuture;
                  if (!context.mounted) return;

                  if (wolLink != null && wolLink.isNotEmpty) {
                    if (publication != null) {
                      await showOnlinePublicationMenu(publication);
                    } else {
                      await showSearchArticleOnline(
                        context,
                        title: itemTitle,
                        language:
                            MepsLanguages.fromSymbol(localeSymbol) ??
                            EverarySettings().libraryLanguage.value,
                        wolLink: wolLink,
                        jwOrgLink: jwLink,
                        wordsSelected: model.query.split(' '),
                      );
                    }
                  } else if (jwLink != null && jwLink.isNotEmpty) {
                    await showSearchArticleOnline(
                      context,
                      title: itemTitle,
                      language:
                          MepsLanguages.fromSymbol(localeSymbol) ??
                          EverarySettings().libraryLanguage.value,
                      jwOrgLink: jwLink,
                      wordsSelected: model.query.split(' '),
                    );
                  }
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: contentPadding,
                    vertical: itemSpacing,
                  ),
                  child: FutureBuilder<Publication?>(
                    future: publicationFuture,
                    builder: (context, snapshot) {
                      final publication = snapshot.data;

                      return Stack(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Image ──────────────────────────────────────────
                              SizedBox(
                                width: itemHeight * 0.75,
                                height: itemHeight,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.r2,
                                  ),
                                  child:
                                      item['imageUrl'] != null &&
                                          item['imageUrl'] != ''
                                      ? Image.network(
                                          item['imageUrl'],
                                          fit: BoxFit.fitHeight,
                                        )
                                      : Center(
                                          child: Icon(
                                            JwIcons.book_stack,
                                            color: isDark
                                                ? AppColors.grey4F4F4F
                                                : AppColors.grey8E8E8E,
                                            size: 36,
                                          ),
                                        ),
                                ),
                              ),

                              SizedBox(width: AppSpacing.s10),

                              // ── Contenu ────────────────────────────────────────
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 30,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['context'].replaceAll(
                                          '&nbsp;',
                                          ' ',
                                        ),
                                        style: TextStyle(
                                          color: isDark
                                              ? AppColors.greyC0C0C0
                                              : AppColors.grey5B5B5B,
                                          fontSize: 12,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: AppSpacing.s4),
                                      Text(
                                        itemTitle.replaceAll('&nbsp;', ' '),
                                        style: TextStyle(
                                          color: isDark
                                              ? AppColors.linkBlueDark
                                              : AppColors.linkBlueLight,
                                          fontSize: 16.5,
                                          height: 1.1,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // ── Bouton dynamique (Cloud / Croix / Étoile) ──────
                          if (publication != null)
                            _buildDynamicButton(publication, greyColor),

                          // ── Barre de progression ───────────────────────────
                          if (publication != null)
                            _buildProgressBar(
                              publication,
                              itemHeight,
                              greyColor,
                            ),

                          // ── Menu actions ───────────────────────────────────
                          PositionedDirectional(
                            top: -5,
                            end: -2,
                            child: PopupMenuButton(
                              useRootNavigator: true,
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                JwIcons.three_dots_horizontal,
                                color: jwIconColor(context, greyColor),
                              ),
                              itemBuilder: (_) {
                                if (publication != null) {
                                  return [
                                    getPubFavoriteItem(publication),
                                    getPubCollectionItem(publication),
                                    getPubDownloadItem(context, publication),
                                    getPubLanguagesItem(
                                      context,
                                      i18n().label_languages_more,
                                      publication,
                                    ),
                                    getPubShareItem(context, publication),
                                    if (HomeWidgetService().canPin) getPubAddToHomeItem(context, publication),
                                  ];
                                }

                                // Fallback si la publication n'est pas trouvée en base locale
                                return [
                                  AppPopupMenuItem(
                                    child: Row(
                                      children: [
                                        const Icon(JwIcons.share),
                                        const SizedBox(width: AppSpacing.s8),
                                        Text(i18n().action_share),
                                      ],
                                    ),
                                    onTap: () {
                                      if (jwLink != null && jwLink.isNotEmpty) {
                                        showShareDialog(
                                          context,
                                          title: itemTitle,
                                          imageUrl:
                                              item['imageUrl'] as String? ??
                                              '', // image affichée à côté
                                          icon: JwIcons.book_stack,
                                          link: jwLink,
                                        );
                                      }
                                    },
                                  ),
                                ];
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
