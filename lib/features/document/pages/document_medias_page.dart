import 'dart:core';
import 'package:everary/features/widgets/services/home_widget_service.dart';

import 'package:material_ui/material_ui.dart';
import 'package:html/parser.dart';
import 'package:everary/shared/widgets/image_menu_region.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/database_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/pub_collections_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/features/library/pages/audios/audios_items_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/media_item_item_widget.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class DocumentMediasView extends StatefulWidget {
  final Document document;

  const DocumentMediasView({super.key, required this.document});

  @override
  _DocumentMediasViewState createState() => _DocumentMediasViewState();
}

class _DocumentMediasViewState extends State<DocumentMediasView> {
  List<Multimedia> videos = [];
  List<Multimedia> images = [];
  List<Map<String, dynamic>> extractsMedias = [];

  late Future<void> _initFuture;

  static const double titleSpace = 45.0;
  static const double padding = 30.0;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeData();
  }

  Future<void> _initializeData() async {
    // 1. Filtrage initial des images
    images = widget.document.multimedias
        .where(
          (media) =>
              media.mimeType != 'video/mp4' &&
              !widget.document.multimedias.any(
                (media2) =>
                    media.id == media2.linkMultimediaId &&
                    media2.mimeType == 'video/mp4',
              ),
        )
        .toList();

    // 2. Pour les vidéos, on vérifie si elles sont valides AVANT de les ajouter à la liste
    List<Multimedia> validVideos = [];
    List<Multimedia> rawVideos = widget.document.multimedias
        .where((media) => media.mimeType == 'video/mp4')
        .toList();

    for (var v in rawVideos) {
      // On vérifie si l'item existe ou si l'API peut le trouver
      final item = await MediatorDatabase().getMediaItem(
        keySymbol: v.keySymbol,
        track: v.track,
        documentId: v.mepsDocumentId,
        issueTagNumber: v.issueTagNumber,
        mepsLanguage:
            v.mepsLanguage?.languageId ??
            widget.document.mepsLanguage.languageId,
        isVideo: true,
      );

      if (item != null) {
        validVideos.add(v);
      } else {
        // Optionnel : tentative API si pas en local
        Video? apiVideo = await JwApi.fetchVideoFromMultimedia(m: v);
        if (apiVideo != null) validVideos.add(v);
      }
    }
    videos = validVideos;

    // 3. Récupération des extraits (base locale : indisponible en lecture en ligne)
    if (widget.document.isOnline) return;
    await fetchOtherImagesInExtractPublications();
  }

  Future<void> fetchOtherImagesInExtractPublications() async {
    Database databasePub =
        widget.document.publication.documentsManager!.database;
    bool hasRefParagraphOrdinal = await checkIfColumnsExists(
      databasePub,
      'Extract',
      ['RefBeginParagraphOrdinal', 'RefEndParagraphOrdinal'],
    );
    bool hasRefMepsDocumentId = await checkIfColumnsExists(
      databasePub,
      'Extract',
      ['RefMepsDocumentId'],
    );
    bool hasDocumentExtract = await checkIfTableExists(
      databasePub,
      'DocumentExtract',
    );

    if (!hasRefParagraphOrdinal || !hasRefMepsDocumentId || !hasDocumentExtract)
      return;

    try {
      List<Map<String, dynamic>> response = await databasePub.rawQuery(
        '''
        SELECT ext.Caption, ext.RefMepsDocumentId, ext.RefBeginParagraphOrdinal, ext.RefEndParagraphOrdinal
        FROM Extract ext
        ${hasDocumentExtract ? 'INNER JOIN DocumentExtract dext ON ext.ExtractId = dext.ExtractId' : ''}
        INNER JOIN Document d ON dext.DocumentId = d.DocumentId
        WHERE d.MepsDocumentId = ?
      ''',
        [widget.document.mepsDocumentId],
      );

      for (Map<String, dynamic> extract in response) {
        if (extract['RefMepsDocumentId'] != null) {
          Publication? publicationPubExtract = await PubCollectionsDatabase()
              .getDocumentFromAvailable(
                extract['RefMepsDocumentId'] as int,
                widget.document.mepsLanguage.languageId,
              );
          if (publicationPubExtract != null &&
              publicationPubExtract.isDownloadedNotifier.value) {
            Database databaseExtract =
                publicationPubExtract.documentsManager == null
                ? await openReadOnlyDatabase(
                    publicationPubExtract.databasePath!,
                  )
                : publicationPubExtract.documentsManager!.database;
            bool hasSuppressZoom = await checkIfColumnsExists(
              databaseExtract,
              'Multimedia',
              ['SuppressZoom'],
            );

            String paragraphFilter = "";
            List<dynamic> queryParams = [extract['RefMepsDocumentId']];

            if (extract['RefBeginParagraphOrdinal'] != null &&
                extract['RefEndParagraphOrdinal'] != null) {
              paragraphFilter = "AND dm.BeginParagraphOrdinal >= ? AND dm.EndParagraphOrdinal <= ?";
              queryParams.add(extract['RefBeginParagraphOrdinal']);
              queryParams.add(extract['RefEndParagraphOrdinal']);
            }

            List<Map<String, dynamic>> responseExtract = await databaseExtract
                .rawQuery('''
              SELECT DISTINCT m.*
              FROM Multimedia m
              INNER JOIN DocumentMultimedia dm ON dm.MultimediaId = m.MultimediaId
              INNER JOIN Document d ON dm.DocumentId = d.DocumentId
              WHERE d.MepsDocumentId = ?
                AND m.MimeType IN ('image/jpeg', 'video/mp4')
                AND m.CategoryType != 9
                AND m.CategoryType != 4
                ${hasSuppressZoom ? 'AND m.SuppressZoom = 0' : ''}
                $paragraphFilter
            ''', queryParams);

            List<Multimedia> medias = responseExtract
                .map((e) => Multimedia.fromMap(e))
                .toList();

            if (medias.isNotEmpty) {
              var doc = parse(extract['Caption']);
              String caption = doc.querySelector('.etitle')?.text ?? '';

              extractsMedias.add({
                'title': caption,
                'medias': medias,
                'publication': publicationPubExtract,
              });
            }
            if (publicationPubExtract.documentsManager == null)
              await databaseExtract.close();
          }
        }
      }
    } catch (e) {
      AppLogger.logger.e(
        'Erreur lors de la récupération des médias des extraits',
      );
    }
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 100),
      child: emptyStateWidget(
        i18n().message_no_media_title,
        JwIcons.square_stack,
      ),
    );
  }

  Widget _buildFixedGrid({
    required int itemCount,
    required Widget Function(BuildContext, int) itemBuilder,
    required double spacing,
  }) {
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: List.generate(
          itemCount,
          (index) => itemBuilder(context, index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final contentPadding = AppDimensions.getContentPadding();
    final spacing = AppDimensions.itemSpacing();
    final double fixedImageHeight = AppDimensions.itemHeight();
    final double fixedWidth = fixedImageHeight * 2;
    final double totalCellHeight = fixedImageHeight + titleSpace;
    final primaryColor = Theme.of(context).primaryColor;

    return AppPage(
      appBar: MainAppBar(
        title: i18n().navigation_meetings_show_media,
        subTitle: widget.document.getDisplayTitle(),
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: HistoryDatabase().showHistoryDialog,
          ),
          IconTextButton(
            icon: const Icon(JwIcons.video_music),
            onPressed: (BuildContext context) async {
              final categoryKey = 'SJJMeetings';
              final languageSymbol =
                  widget.document.publication.mepsLanguage.symbol;
              final rows = await MediatorDatabase().database.query(
                MediatorDatabase.tableCategory,
                where: 'Key = ? AND LanguageSymbol = ?',
                whereArgs: [categoryKey, languageSymbol],
              );
              if (rows.isNotEmpty) {
                final category = await MediatorDatabase().loadCategoryTree(
                  rows.first,
                );
                showPage(AudioItemsPage(category: category));
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: getLoadingWidget(primaryColor));
          }

          if (videos.isEmpty && images.isEmpty && extractsMedias.isEmpty) {
            return _buildEmptyState();
          }

          return SingleChildScrollView(
            padding: EdgeInsets.all(contentPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (videos.isNotEmpty)
                  _buildFixedGrid(
                    itemCount: videos.length,
                    spacing: spacing,
                    itemBuilder: (context, index) {
                      final media = videos[index];
                      return FutureBuilder<Media?>(
                        future: MediatorDatabase().getMediaItem(
                          keySymbol: media.keySymbol,
                          track: media.track,
                          documentId: media.mepsDocumentId,
                          issueTagNumber: media.issueTagNumber,
                          mepsLanguage:
                              media.mepsLanguage?.languageId ??
                              widget.document.mepsLanguage.languageId,
                          isVideo: true,
                        ),
                        builder: (context, snapshotMedia) {
                          final mediaItem = snapshotMedia.data;
                          if (mediaItem == null) {
                            // On sait ici que video ne sera pas null car filtré au début
                            return FutureBuilder<Widget>(
                              future: videoTileNoMediaItem(
                                context,
                                media,
                                fixedImageHeight,
                                fixedWidth,
                              ),
                              builder: (context, snapshotTile) {
                                return SizedBox(
                                  width: fixedWidth,
                                  height: totalCellHeight,
                                  child:
                                      snapshotTile.data ??
                                      const SizedBox.shrink(),
                                );
                              },
                            );
                          }
                          return SizedBox(
                            width: fixedWidth,
                            height: totalCellHeight,
                            child: videoTile(context, mediaItem as Video),
                          );
                        },
                      );
                    },
                  ),

                if (images.isNotEmpty) ...[
                  if (videos.isNotEmpty) const SizedBox(height: padding),
                  Padding(
                    padding: EdgeInsets.only(bottom: spacing),
                    child: Text(
                      i18n().label_pictures,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _buildFixedGrid(
                    itemCount: images.length,
                    spacing: spacing,
                    itemBuilder: (context, index) => SizedBox(
                      width: fixedWidth,
                      height: totalCellHeight,
                      child: imageTile(
                        context,
                        images[index],
                        widget.document.publication,
                        fixedImageHeight,
                        fixedWidth,
                        // En ligne : le plein écran parcourt toutes les images de la page, dans l'ordre du document
                        allMedias: widget.document.isOnline ? images : null,
                      ),
                    ),
                  ),
                ],

                if (extractsMedias.isNotEmpty)
                  for (var extract in extractsMedias) ...[
                    const SizedBox(height: padding),
                    Padding(
                      padding: EdgeInsets.only(bottom: spacing),
                      child: Text(
                        extract['title'] ?? "",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _buildFixedGrid(
                      itemCount: (extract['medias'] as List<Multimedia>).length,
                      spacing: spacing,
                      itemBuilder: (context, index) {
                        final Multimedia media = extract['medias'][index];
                        final Publication publication = extract['publication'];

                        if (media.mimeType == 'video/mp4') {
                          return FutureBuilder<Media?>(
                            future: MediatorDatabase().getMediaItem(
                              keySymbol: media.keySymbol,
                              track: media.track,
                              documentId: media.mepsDocumentId,
                              issueTagNumber: media.issueTagNumber,
                              mepsLanguage:
                                  media.mepsLanguage?.languageId ??
                                  publication.mepsLanguage.languageId,
                              isVideo: true,
                            ),
                            builder: (context, snapshotExt) {
                              final mediaItem = snapshotExt.data;
                              if (mediaItem == null) {
                                return FutureBuilder<Widget>(
                                  future: videoTileNoMediaItem(
                                    context,
                                    media,
                                    fixedImageHeight,
                                    fixedWidth,
                                  ),
                                  builder: (context, snapshotTile) {
                                    return SizedBox(
                                      width: fixedWidth,
                                      height: totalCellHeight,
                                      child:
                                          snapshotTile.data ??
                                          const SizedBox.shrink(),
                                    );
                                  },
                                );
                              }
                              return SizedBox(
                                width: fixedWidth,
                                height: totalCellHeight,
                                child: videoTile(context, mediaItem as Video),
                              );
                            },
                          );
                        } else {
                          return SizedBox(
                            width: fixedWidth,
                            height: totalCellHeight,
                            child: imageTile(
                              context,
                              media,
                              publication,
                              fixedImageHeight,
                              fixedWidth,
                            ),
                          );
                        }
                      },
                    ),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<Widget> videoTileNoMediaItem(
    BuildContext context,
    Multimedia media,
    double fixedImageHeight,
    double fixedWidth,
  ) async {
    Video? video = await JwApi.fetchVideoFromMultimedia(m: media);
    if (video == null) return const SizedBox.shrink();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => video.showPlayer(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              child: Stack(
                children: [
                  ImageCachedWidget(
                    imageUrl: '',
                    icon: JwIcons.video,
                    width: fixedWidth,
                    height: fixedImageHeight,
                    fit: BoxFit.cover,
                  ),
                  PositionedDirectional(
                    top: 0,
                    start: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.black.withValues(alpha: 0.85),
                      ),
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.s2,
                        end: AppSpacing.s4,
                        top: AppSpacing.s2,
                        bottom: AppSpacing.s2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.play_arrow,
                            size: 8,
                            color: AppColors.white,
                          ),
                          const SizedBox(width: AppSpacing.s5),
                          Text(
                            formatDuration(video.duration),
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 10.5,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: video.isDownloadedNotifier,
                    builder: (context, isDownloaded, _) {
                      if (!isDownloaded) return const SizedBox.shrink();
                      return PositionedDirectional(
                        top: -5,
                        end: -8,
                        child: PopupMenuButton(
                          useRootNavigator: true,
                          icon: const Icon(
                            JwIcons.three_dots_horizontal,
                            color: AppColors.white,
                            shadows: [
                              Shadow(color: AppColors.black, blurRadius: 5),
                            ],
                          ),
                          itemBuilder: (context) => [
                            getMediaShareItem(context, video),
                            if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, video),
                            getMediaAddPlaylistItem(context, video),
                            getVideoDownloadItem(context, video),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              video.title,
              style: context.appStyles.rectangleMediaItemLargeTitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget videoTile(BuildContext context, Media media) {
    return MediaItemItemWidget(media: media, timeAgoText: false);
  }

  Widget imageTile(
    BuildContext context,
    Multimedia media,
    Publication publication,
    double fixedImageHeight,
    double fixedWidth, {
    List<Multimedia>? allMedias,
  }) {
    // En ligne, filePath est déjà une URL complète ; le texte alt est stocké dans label
    final bool isUrl = media.filePath.startsWith('http');
    final String imageUrl = isUrl
        ? media.filePath
        : '${publication.path}/${media.filePath}';
    final String text = media.caption.isNotEmpty ? media.caption : media.label;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => showPage(
          FullScreenImagePage(
            publication: publication,
            multimedias: allMedias ?? [media],
            multimedia: media,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ImageMenuRegion(
              source: imageUrl,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                child: Container(
                  width: fixedWidth,
                  height: fixedImageHeight,
                  color: AppColors.black.withValues(alpha: 0.03),
                  child: ImageCachedWidget(
                    imageUrl: imageUrl,
                    icon: JwIcons.image,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              text.isNotEmpty ? text : " ",
              style: context.appStyles.rectangleMediaItemLargeTitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
