import 'package:everary/features/study/collections_page.dart';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/features/home/widgets/favorite_document_cover.dart' show resolveDocumentImagePath;
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/favorite_document_actions.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/media_item_item_widget.dart';
import 'package:everary/shared/widgets/text_html_widget.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';

class AllSearchTab extends StatelessWidget {
  final SearchPageController model;
  final SearchPageState state;

  const AllSearchTab({super.key, required this.model, required this.state});

  // Cache des requêtes mediator par (langue, lank) : sans ça chaque rebuild / chaque item recréé par le ListView
  // relancerait la requête et l'item repasserait par l'état « waiting ».
  static final Map<String, Future<Media?>> _mediaFutures = {};
  static Future<Media?> _getMediaByNaturalKey(String lank, String lang) =>
      _mediaFutures.putIfAbsent(
        '$lang|$lank',
        () => MediatorDatabase().getMediaItemByNaturalKey(lank, lang),
      );
  static final Map<String, Future<Publication?>> _publicationFutures = {};
  static Future<Publication?> _getArticlePublication(
    int docId,
    int languageId,
  ) => _publicationFutures.putIfAbsent(
    '$languageId|$docId',
    () => getPublication(docId, languageId),
  );

  static const double _verseListHeight = 130.0;
  static const double _publicationListHeight = 130.0;

  // ── Verses ───────────────────────────────────────────────────────────────

  Widget _buildVerseList(
    BuildContext context,
    dynamic result,
    double itemSpacing,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color linkColor = isDark
        ? AppColors.linkBlueDark
        : AppColors.linkBlueLight;
    final TextStyle baseTextStyle = TextStyle(
      fontSize: 16.5,
      fontFamily: 'NotoSans',
      height: 1.3,
      color: isDark ? AppColors.white : AppColors.black,
    );

    return SizedBox(
      height: _verseListHeight,
      child: DesktopScrollArrows(
        builder: (context, controller) => ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          itemCount: (result['results'] as List).length,
          separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
          itemBuilder: (context, verseIndex) {
            final item = result['results'][verseIndex];
            return GestureDetector(
              onTap: () {
                final itemString = item['lank'] as String;
                final itemString2 = itemString.split('-')[1].split('_')[0];

                final verseNumber = int.parse(
                  itemString2.substring(itemString2.length - 3),
                );
                final remaining = itemString2.substring(
                  0,
                  itemString2.length - 3,
                );
                final chapterNumber = int.parse(
                  remaining.substring(remaining.length - 3),
                );
                final bookNumber = int.parse(
                  remaining.substring(0, remaining.length - 3),
                );

                final publications = PublicationRepository()
                    .getAllDownloadedPublications()
                    .where(
                      (pub) =>
                          pub.category.id == 1 &&
                          pub.mepsLanguage.symbol ==
                              EverarySettings().libraryLanguage.value.symbol,
                    )
                    .toList();

                final Publication? latestBible = publications.isEmpty
                    ? null
                    : publications.reduce((a, b) => a.year > b.year ? a : b);

                final List<String> wordsSelected = model.query.split(' ');
                showChapterView(
                  context,
                  latestBible?.keySymbol ?? 'nwtsty',
                  EverarySettings().libraryLanguage.value.languageId,
                  bookNumber,
                  chapterNumber,
                  firstVerseNumber: verseNumber,
                  lastVerseNumber: verseNumber,
                  wordsSelected: wordsSelected,
                );
              },
              child: Container(
                width: 250,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.grey292929 : AppColors.white,
                  borderRadius: BorderRadius.circular(0),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 8, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: TextHtmlWidget(
                              text: item['title'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: linkColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s8),
                        ],
                      ),
                      TextHtmlWidget(
                        text: item['snippet'],
                        style: baseTextStyle,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Index (linkGroup) ─────────────────────────────────────────────────────

  Widget _buildIndexList(BuildContext context, dynamic result) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 5),
      child: Wrap(
        spacing: 16.0,
        runSpacing: 12.0,
        children: (result['results'] as List).map((item) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                final Map<String, dynamic> links = item['links'] is Map
                    ? Map<String, dynamic>.from(item['links'] as Map)
                    : const <String, dynamic>{};
                final String? wolLink = links['wol']?.toString();
                final String? jwLink = links['jw.org']?.toString();
                final MepsLanguage language =
                    MepsLanguages.fromSymbol(
                      Uri.tryParse(wolLink ?? jwLink ?? '')
                          ?.queryParameters['wtlocale'],
                    ) ??
                    EverarySettings().libraryLanguage.value;

                if (wolLink != null && wolLink.isNotEmpty) {
                  await showSearchArticleOnline(
                    context,
                    title: item['title']?.toString() ?? '',
                    language: language,
                    wolLink: wolLink,
                    wordsSelected: model.query.split(' '),
                  );
                } else if (jwLink != null && jwLink.isNotEmpty) {
                  await showSearchArticleOnline(
                    context,
                    title: item['title']?.toString() ?? '',
                    language: language,
                    jwOrgLink: jwLink,
                    wordsSelected: model.query.split(' '),
                  );
                }
              },
              child: TextHtmlWidget(
                text: item['title'],
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark
                      ? AppColors.linkBlueDark
                      : AppColors.linkBlueLight,
                  letterSpacing: -0.1,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Videos ────────────────────────────────────────────────────────────────

  Widget _buildVideosList(
    dynamic result,
    double itemHeight,
    double itemSpacing,
  ) {
    return SizedBox(
      height: itemHeight + 50,
      child: DesktopScrollArrows(
        arrowAreaHeight: itemHeight, // flèches centrées sur l'image
        builder: (context, controller) => ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          itemCount: (result['results'] as List).length,
          separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
          itemBuilder: (context, videoIndex) {
            final item = result['results'][videoIndex];

            return FutureBuilder<Media?>(
              future: _getMediaByNaturalKey(
                item['lank'] as String,
                EverarySettings().libraryLanguage.value.symbol,
              ),
              builder: (context, snapshot) {
                // On peut afficher un placeholder léger ou un SizedBox pendant le chargement
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return SizedBox(width: itemHeight * 0.7);
                }

                final media = snapshot.data;
                if (media == null || media is! Video)
                  return const SizedBox.shrink();

                return MediaItemItemWidget(media: media, query: model.query);
              },
            );
          },
        ),
      ),
    );
  }

  // ── Audios ────────────────────────────────────────────────────────────────

  Widget _buildAudioList(
    dynamic result,
    double itemHeight,
    double itemSpacing,
  ) {
    return SizedBox(
      height: itemHeight + 50,
      child: DesktopScrollArrows(
        arrowAreaHeight: itemHeight, // flèches centrées sur l'image
        builder: (context, controller) => ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          itemCount: (result['results'] as List).length,
          separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
          itemBuilder: (context, audioIndex) {
            final item = result['results'][audioIndex];

            return FutureBuilder<Media?>(
              future: _getMediaByNaturalKey(
                item['lank'] as String,
                EverarySettings().libraryLanguage.value.symbol,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return SizedBox(width: itemHeight * 0.7);
                }

                final media = snapshot.data;
                if (media == null || media is! Audio)
                  return const SizedBox.shrink();

                return MediaItemItemWidget(media: media, query: model.query);
              },
            );
          },
        ),
      ),
    );
  }

  // ── Publications ──────────────────────────────────────────────────────────

  Widget _buildPublicationsList(BuildContext context, dynamic result) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: _publicationListHeight,
      child: DesktopScrollArrows(
        builder: (context, controller) => ListView.builder(
          controller: controller,
          scrollDirection: Axis.horizontal,
          itemCount: (result['results'] as List).length,
          itemBuilder: (context, publicationIndex) {
            final item = result['results'][publicationIndex];

            return GestureDetector(
              onTap: () async {
                final Map<String, dynamic> links = item['links'] is Map
                    ? Map<String, dynamic>.from(item['links'] as Map)
                    : const <String, dynamic>{};
                final String? jwLink = links['jw.org']?.toString();
                final String? wolLink = links['wol']?.toString();
                final MepsLanguage language =
                    MepsLanguages.fromSymbol(
                      Uri.tryParse(wolLink ?? jwLink ?? '')
                          ?.queryParameters['wtlocale'],
                    ) ??
                    EverarySettings().libraryLanguage.value;

                if (wolLink != null && wolLink.isNotEmpty) {
                  final String lank = item['lank']?.toString() ?? '';
                  String keySymbol = '';
                  int? issueTagNumber;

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

                  Publication? publication;
                  if (keySymbol.isNotEmpty) {
                    try {
                      publication = issueTagNumber == null
                          ? await CatalogDatabase()
                                .searchPublicationByKeySymbol(
                                  keySymbol,
                                  language.languageId,
                                )
                          : await CatalogDatabase().searchPub(
                              keySymbol,
                              issueTagNumber,
                              language.languageId,
                            );
                    } catch (e, stackTrace) {
                      AppLogger.logger.w(
                        'Publication de recherche introuvable : $lank',
                        error: e,
                        stackTrace: stackTrace,
                      );
                    }
                  }
                  if (!context.mounted) return;

                  if (publication == null && keySymbol.isNotEmpty) {
                    PublicationCategory.initialize();
                    PublicationAttribute.initialize();
                    publication = Publication(
                      id: -1,
                      mepsLanguage: language,
                      category: PublicationCategory.all.firstWhere(
                        (category) => category.type == 'Web',
                      ),
                      attributes: const [],
                      title: item['title']?.toString() ?? keySymbol,
                      issueTagNumber: issueTagNumber ?? 0,
                      symbol: keySymbol,
                      keySymbol: keySymbol,
                    );
                  }

                  if (publication != null) {
                    await showOnlinePublicationMenu(publication);
                  } else {
                    await showSearchArticleOnline(
                      context,
                      title: item['title']?.toString() ?? '',
                      language: language,
                      wolLink: wolLink,
                      jwOrgLink: jwLink,
                      wordsSelected: model.query.split(' '),
                    );
                  }
                } else if (jwLink != null && jwLink.isNotEmpty) {
                  await showSearchArticleOnline(
                    context,
                    title: item['title']?.toString() ?? '',
                    language: language,
                    jwOrgLink: jwLink,
                    wordsSelected: model.query.split(' '),
                  );
                }
              },
              child: Container(
                width: kMinItemWidth,
                margin: const EdgeInsets.only(
                  right: AppSpacing.s12,
                  top: AppSpacing.s4,
                  bottom: AppSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.grey1E1E1E : AppColors.white,
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      child: (item['imageUrl'] as String).isNotEmpty
                          ? Image.network(
                              item['imageUrl'],
                              width: 90,
                              height: double.infinity,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 90,
                              height: double.infinity,
                              color: isDark
                                  ? Colors.grey[800]
                                  : Colors.grey[300],
                              child: Icon(
                                JwIcons.book_stack,
                                color: isDark
                                    ? Colors.grey[600]
                                    : Colors.grey[400],
                                size: 28,
                              ),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if ((item['context'] as String).isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.s4),
                              TextHtmlWidget(
                                text: item['context'],
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                  fontSize: 12,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            TextHtmlWidget(
                              text: item['title'],
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: isDark
                                    ? AppColors.white
                                    : AppColors.grey111111,
                                height: 1.3,
                                letterSpacing: -0.1,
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
              ),
            );
          },
        ),
      ),
    );
  }

  // ── Articles (flat) ───────────────────────────────────────────────────────

  Widget _buildArticlesList(
    BuildContext context,
    dynamic result, {
    bool isGroup = false,
  }) {
    final menuItemHeight = AppDimensions.menuItemHeight();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Nouveau design : vignette grise #A7A7A7 (coins 4 px), textes plus grands, extrait sur plusieurs lignes.
    final bool jw = EverarySettings().isNewDesign;
    final results = (isGroup ? result['results'] as List : result as List);

    return Column(
      children: results.map<Widget>((article) {
        // 1. Récupération du titre et du docId (mepsDocumentId)
        final String title = article['title'] ?? '';

        int? mepsDocumentId;
        String? articleWtlocale;
        final Map<String, dynamic> links = article['links'] is Map
            ? Map<String, dynamic>.from(article['links'] as Map)
            : const <String, dynamic>{};
        final String? wolLink = links['wol']?.toString();
        final String? jwLink = links['jw.org']?.toString();

        if (article['lank'] != null && (article['lank'] as String).isNotEmpty) {
          mepsDocumentId = int.tryParse(
            (article['lank'] as String).replaceAll('pa-', ''),
          );
        }

        if (jwLink != null && jwLink.isNotEmpty) {
          final JwOrgUri jwOrgUri = JwOrgUri.parse(jwLink);
          mepsDocumentId ??= jwOrgUri.docid;
          articleWtlocale = jwOrgUri.wtlocale;
        }

        final String? wolLocale = Uri.tryParse(wolLink ?? '')
            ?.queryParameters['wtlocale'];
        final articleLanguage =
            MepsLanguages.fromSymbol(articleWtlocale ?? wolLocale) ??
            EverarySettings().libraryLanguage.value;
        final int languageId = articleLanguage.languageId;
        final Future<Publication?> publicationFuture = mepsDocumentId == null
            ? Future<Publication?>.value(null)
            : _getArticlePublication(mepsDocumentId, languageId);

        return Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.s4,
            bottom: AppSpacing.s10,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () async {
                if ((wolLink == null || wolLink.isEmpty) &&
                    (jwLink == null || jwLink.isEmpty)) {
                  return;
                }
                // Publication déjà téléchargée : on l'ouvre en priorité en mode hors ligne.
                if (mepsDocumentId != null) {
                  final Publication? pub = await publicationFuture;
                  if (pub != null && pub.isDownloadedNotifier.value) {
                    if (!context.mounted) return;
                    await showDocumentPage(
                      context,
                      mepsDocumentId!,
                      languageId,
                      wordsSelected: model.query.split(' '),
                    );
                    return;
                  }
                }
                if (!context.mounted) return;
                await showSearchArticleOnline(
                  context,
                  title: title,
                  language: articleLanguage,
                  wolLink: wolLink,
                  jwOrgLink: jwLink,
                  wordsSelected: model.query.split(' '),
                );
              },
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: menuItemHeight,
                        height: menuItemHeight,
                        margin: const EdgeInsetsDirectional.only(
                          end: 10,
                          start: 5,
                        ),
                        decoration: BoxDecoration(
                          color: jw
                              ? const Color(0xFFA7A7A7)
                              : isDark
                              ? AppColors.grey4F4F4F
                              : AppColors.grey8E8E8E,
                          borderRadius: BorderRadius.circular(
                            kRoundedBorderRadius,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            kRoundedBorderRadius,
                          ),
                          child: (article['imageUrl'] as String).isNotEmpty
                              ? ImageCachedWidget(
                                  imageUrl: article['imageUrl'],
                                  width: menuItemHeight,
                                  height: menuItemHeight,
                                  fit: BoxFit.cover,
                                )
                              // Pas d'image : image du document (si téléchargé) > image de la
                              // publication > icône de sa catégorie > icône document_text
                              : FutureBuilder<Publication?>(
                                  future: publicationFuture,
                                  builder: (context, pubSnapshot) {
                                    final Publication? pub = pubSnapshot.data;
                                    Widget fallbackIcon() => Center(
                                      child: Icon(
                                        pub?.category.icon ??
                                            JwIcons.document_text,
                                        color: AppColors.white,
                                        size: 32,
                                      ),
                                    );
                                    if (pub == null) return fallbackIcon();

                                    Widget publicationCover() =>
                                        ImageCachedWidget(
                                          imageUrl:
                                              pub.imageSqr ??
                                              pub.networkImageSqr,
                                          icon: pub.category.icon,
                                          width: menuItemHeight,
                                          height: menuItemHeight,
                                          fit: BoxFit.cover,
                                        );

                                    if (mepsDocumentId == null) {
                                      return publicationCover();
                                    }
                                    return FutureBuilder<String?>(
                                      future: resolveDocumentImagePath(
                                        pub,
                                        mepsDocumentId,
                                      ),
                                      builder: (context, imgSnapshot) {
                                        final String? docImage =
                                            imgSnapshot.data;
                                        if (docImage == null) {
                                          return publicationCover();
                                        }
                                        return Image.file(
                                          File(docImage),
                                          width: menuItemHeight,
                                          height: menuItemHeight,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              publicationCover(),
                                        );
                                      },
                                    );
                                  },
                                ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: 30,
                            top: 2,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((article['context'] as String).isNotEmpty)
                                TextHtmlWidget(
                                  text: article['context'],
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.greyC0C0C0
                                        : AppColors.grey5B5B5B,
                                    fontSize: jw ? 14 : 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              const SizedBox(height: AppSpacing.s4),
                              TextHtmlWidget(
                                text: article['title'],
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.linkBlueDark
                                      : AppColors.linkBlueLight,
                                  fontSize: jw ? 18 : 16.5,
                                  height: 1.1,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if ((article['snippet'] as String)
                                  .isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.s4),
                                TextHtmlWidget(
                                  text: article['snippet'],
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.white
                                        : AppColors.black,
                                    fontSize: jw ? 14 : 12,
                                  ),
                                  inOneLine: !jw,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Positioned.fill(
                    child: FutureBuilder<Publication?>(
                      future: publicationFuture,
                      builder: (context, snapshot) {
                        final publication = snapshot.data;
                        final greyColor = isDark
                            ? AppColors.grey8E8E8E
                            : AppColors.grey757575;

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            if (publication != null)
                              PublicationDynamicButton(
                                publication: publication,
                                showSize: false,
                                greyColor: greyColor,
                              ),
                            if (publication != null)
                              PublicationProgressBar(
                                publication: publication,
                                itemHeight: menuItemHeight + 15,
                                greyColor: greyColor,
                              ),
                            PositionedDirectional(
                              top: -5,
                              end: 0,
                              child: PopupMenuButton(
                                useRootNavigator: true,
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  JwIcons.three_dots_horizontal,
                                  color: jwIconColor(context, greyColor),
                                ),
                                itemBuilder: (context) {
                                  final List<PopupMenuEntry> menuItems = [];

                                  if (publication != null) {
                                    menuItems.addAll([
                                      // Résultat = un DOCUMENT : on ajoute le document aux favoris (et non sa publication, même si
                                      // celle-ci est déjà en favoris). Sans document : la publication.
                                      if (mepsDocumentId != null)
                                        getDocumentFavoriteItem(publication, mepsDocumentId!, title)
                                      else
                                        getPubFavoriteItem(publication),
                                        getPubCollectionItem(publication),
                                      getPubDownloadItem(context, publication),
                                      getPubLanguagesItem(
                                        context,
                                        i18n().label_languages_more,
                                        publication,
                                      ),
                                    ]);
                                  }

                                  if (mepsDocumentId != null &&
                                      publication != null) {
                                    menuItems.add(
                                      AppPopupMenuItem(
                                        child: Row(
                                          children: [
                                            const Icon(JwIcons.bookmark),
                                            const SizedBox(
                                              width: AppSpacing.s8,
                                            ),
                                            Text(i18n().action_bookmarks),
                                          ],
                                        ),
                                        onTap: () => showBookmarkDialog(
                                          context,
                                          publication,
                                          mepsDocumentId: mepsDocumentId,
                                          title: title,
                                          snippet: '',
                                          blockType: 0,
                                          blockIdentifier: null,
                                        ),
                                      ),
                                    );
                                  }

                                  final String? shareLink =
                                      mepsDocumentId != null
                                      ? JwOrgUri.document(
                                          wtlocale: articleLanguage.symbol,
                                          docid: mepsDocumentId,
                                        ).toString()
                                      : (jwLink ?? wolLink);
                                  if (shareLink != null &&
                                      shareLink.isNotEmpty) {
                                    menuItems.add(
                                      AppPopupMenuItem(
                                        child: Row(
                                          children: [
                                            const Icon(JwIcons.share),
                                            const SizedBox(
                                              width: AppSpacing.s8,
                                            ),
                                            Text(i18n().action_share),
                                          ],
                                        ),
                                        onTap: () => showShareDialog(
                                          context,
                                          title: title,
                                          subtitle:
                                              publication?.getTitle() ?? '',
                                          imageUrl:
                                              article['imageUrl'] as String? ??
                                              '',
                                          icon: JwIcons.document_text,
                                          link: shareLink,
                                        ),
                                      ),
                                    );
                                  }

                                  return menuItems;
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contentPadding = AppDimensions.getContentPadding();
    final itemHeight = AppDimensions.itemHeight();
    final itemSpacing = AppDimensions.itemSpacing();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kSearchResultsScreenWidth),
        child: state.results.first['type'] == 'group'
            ? ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.all(contentPadding),
                itemCount: state.results.length,
                separatorBuilder: (_, _) => Divider(
                  color: isDark ? AppColors.grey5B5B5B : AppColors.greyC0C0C0,
                  height: 25,
                ),
                itemBuilder: (context, index) {
                  final result = state.results[index];
                  if ((result['results'] as List).isNotEmpty) {
                    final layout = result['layout'] as List;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((result['label'] as String).isNotEmpty)
                          Text(
                            result['label'],
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.white
                                  : AppColors.grey111111,
                              letterSpacing: -0.3,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.s12),
                        if (layout.contains('bible'))
                          _buildVerseList(context, result, itemSpacing)
                        else if (layout.contains('videos'))
                          _buildVideosList(result, itemHeight, itemSpacing)
                        else if (layout.contains('audio'))
                          _buildAudioList(result, itemHeight, itemSpacing)
                        else if (layout.contains('publications'))
                          _buildPublicationsList(context, result)
                        else if (layout.contains('linkGroup'))
                          _buildIndexList(context, result)
                        else if (layout.contains('flat'))
                          _buildArticlesList(context, result, isGroup: true),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              )
            : Padding(
                padding: EdgeInsets.all(contentPadding),
                child: _buildArticlesList(context, state.results),
              ),
      ),
    );
  }
}