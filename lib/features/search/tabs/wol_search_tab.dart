import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/features/home/widgets/favorite_document_cover.dart' show resolveDocumentImagePath;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/text_html_widget.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class WolSearchTab extends StatefulWidget {
  final SearchPageController model;

  const WolSearchTab({super.key, required this.model});

  @override
  _WolSearchTabState createState() => _WolSearchTabState();
}

class _WolSearchTabState extends State<WolSearchTab> {
  @override
  void initState() {
    super.initState();
  }

  // ---------------------------------------------------------------------------
  //  BUILD ARTICLE — ASYNC (RENVOI WIDGET)
  // ---------------------------------------------------------------------------

  Future<Widget> _buildArticle(dynamic article) async {
    // ---- Extraction docId ----
    int docId = -1;
    try {
      String lastSegment = article['url'].toString().split('/').last;
      docId = int.parse(lastSegment.split('?').first);
    } 
    catch (e) {
      debugPrint("Erreur parsing docId: $e");
    }

    final bool hasOnlineImage = article["documentImageUrl"] != null && article["documentImageUrl"].toString().isNotEmpty && await hasInternetConnection();

    String? imageUrl;
    String? documentImagePath;
    Publication? pub;
    if (hasOnlineImage) {
      imageUrl = JwApi.wolAddPathUrl(article["documentImageUrl"]);
    }
    else {
      // ---- Récupération Publication ----
      if (docId != -1) {
        // Publication téléchargée en priorité, sinon celle du catalogue
        pub = await getPublication(docId, EverarySettings().libraryLanguage.value.languageId);
        pub ??= await CatalogDatabase().searchPubNoMepsFromMepsDocumentId(docId, EverarySettings().libraryLanguage.value);
      }

      // ---- 1) Image propre au document (publication téléchargée) ----
      if (pub != null && docId != -1) {
        documentImagePath = await resolveDocumentImagePath(pub, docId);
      }

      // ---- 2) Image de la publication ----
      if (pub != null) {
        final String? cover = pub.imageSqr ?? pub.networkImageSqr;
        if (cover != null && cover.isNotEmpty) imageUrl = cover;
      }
    }

    final double menuItemHeight = AppDimensions.menuItemHeight();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final String title = article['caption'] ?? '';

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (docId != -1) {
              showDocumentPage(
                context,
                docId,
                EverarySettings().libraryLanguage.value.languageId,
                wordsSelected: widget.model.query.split(' '),
              );
            }
          },
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: menuItemHeight,
                    height: menuItemHeight,
                    margin: const EdgeInsetsDirectional.only(end: 10, start: 5),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.grey5B5B5B : AppColors.grey5B5B5B,
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                      child: hasOnlineImage && imageUrl != null ?
                        Image.network(imageUrl, width: menuItemHeight,
                                  height: menuItemHeight,
                                  fit: BoxFit.cover
                          ) : documentImagePath != null
                          ? Image.file(
                        File(documentImagePath),
                        width: menuItemHeight,
                        height: menuItemHeight,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ImageCachedWidget(
                          imageUrl: imageUrl,
                          icon: pub?.category.icon ?? JwIcons.document_text,
                          width: menuItemHeight,
                          height: menuItemHeight,
                          fit: BoxFit.cover,
                        ),
                      ) : pub != null
                          // Image de la publication, sinon l'icône de sa catégorie
                          ? ImageCachedWidget(
                        imageUrl: imageUrl,
                        icon: pub.category.icon,
                        width: menuItemHeight,
                        height: menuItemHeight,
                        fit: BoxFit.cover,
                      )
                          : Center(
                        child: Icon(
                          JwIcons.document_text,
                          color: isDark ? AppColors.greyC0C0C0 : AppColors.greyD8D8D8,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                    
                  Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(start: 0, top: 2, end: 30, bottom: 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ---- Titre de la publication (en haut) ----
                          if (pub?.title != null && pub!.title.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                              child: Text(
                                pub.title,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  letterSpacing: 0.1,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                                
                          // ---- Caption (titre de l'article) ----
                          if (article['caption'] != null &&
                              article['caption'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.s6),
                              child: Text(
                                article['caption'],
                                style: TextStyle(color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight, fontSize: 16.5, height: 1.1),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                                
                          // ---- Content HTML (extrait) ----
                          if (article['content'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                              child: TextHtmlWidget(
                                text: article['content'],
                                style: TextStyle(color: isDark ? AppColors.white : AppColors.black, fontSize: 12),
                                inOneLine: true,
                                isWolContent: true,
                              ),
                            ),
                                
                          // ---- Reference (en bas) ----
                          if (article['reference'].toString().isNotEmpty)
                            Text(
                              article['reference'],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: isDark ? Colors.grey[500] : Colors.grey[500],
                                letterSpacing: 0.1,
                              ),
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
                end: 0, 
                child: PopupMenuButton(
                  // On utilise padding: EdgeInsets.zero pour annuler l'espace par défaut autour de l'icône
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    JwIcons.three_dots_horizontal,
                    color: jwIconColor(context, isDark ? AppColors.grey8E8E8E : AppColors.grey757575),
                  ),
                  itemBuilder: (context) {
                    List<PopupMenuEntry> menuItems = [];

                    if (pub != null && docId != -1) {
                      // 1. Bouton Signets (Bookmark)
                      menuItems.add(
                        AppPopupMenuItem(
                          child: Row(children: [
                            const Icon(JwIcons.bookmark), 
                            const SizedBox(width: AppSpacing.s8), 
                            Text(i18n().action_bookmarks)
                          ]),
                          onTap: () => showBookmarkDialog(
                            context, 
                            pub!, 
                            mepsDocumentId: docId, 
                            title: title, 
                            snippet: '', 
                            blockType: 0, 
                            blockIdentifier: null,
                          ),
                        ),
                      );

                      // 2. Bouton Partager (dialog : lien, QR code, partage système)
                      menuItems.add(
                        AppPopupMenuItem(
                          child: Row(children: [
                            const Icon(JwIcons.share),
                            const SizedBox(width: AppSpacing.s8),
                            Text(i18n().action_share),
                          ]),
                          onTap: () {
                            final String uri = JwOrgUri.document(
                              wtlocale: pub!.mepsLanguage.symbol,
                              docid: docId,
                              par: null,
                            ).toString();

                            showShareDialog(
                              this.context, // contexte du State : celui du menu est déjà fermé au onTap
                              title: title,
                              subtitle: pub.getTitle(),
                              imageUrl: imageUrl ?? '', // image affichée à côté
                              icon: JwIcons.document_text,
                              link: uri,
                            );
                          },
                        ),
                      );
                    }

                    return menuItems;
                  },
                )
              ),
            ]
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  //  BUILD MAIN WIDGET
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List>(
      future: widget.model.fetchWolSearch(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return getLoadingWidget(Theme.of(context).primaryColor);
        }

        if (snapshot.hasError) {
          return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return emptyStateWidget(i18n().search_results_none, JwIcons.magnifying_glass);
        }

        final results = snapshot.data!;
        final double contentpadding = AppDimensions.getContentPadding();

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: kMaxMenuItemWidth,
            ),
            child: ListView.builder(
              padding: EdgeInsets.all(contentpadding),
              itemCount: results.length,
              itemBuilder: (context, index) {
                final article = results[index];
            
                return FutureBuilder<Widget>(
                  future: _buildArticle(article),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return Container(
                        height: 96,
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: getLoadingWidget(Theme.of(context).primaryColor)
                        ),
                      );
                    }
                    return snapshot.data!;
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}