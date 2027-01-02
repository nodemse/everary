import 'dart:io' hide Platform;
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/shared/widgets/download_status_line.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'dart:core';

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
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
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

    if (!hasRefParagraphOrdinal || !hasRefMepsDocumentId || !hasDocumentExtract) {
      return;
    }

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
            if (publicationPubExtract.documentsManager == null) {
              await databaseExtract.close();
            }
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

  /// Deux colonnes sur un téléphone, davantage quand la place le permet.
  Widget _grid(List<Widget> tiles) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const double gap = AppSpacing.s8;
        final int columns = (constraints.maxWidth / 220).floor().clamp(2, 5);
        final double width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: AppSpacing.s16,
          children: [for (final tile in tiles) SizedBox(width: width, child: tile)],
        );
      },
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s24, bottom: AppSpacing.s12),
    child: Text(title, style: tabSectionTitleStyle(context)),
  );

  /// Vignette comme JW Library : image arrondie, titre bleu et « ⋯ », puis le nuage.
  Widget _tile({
    required Widget image,
    required String title,
    required VoidCallback onTap,
    Widget? menu,
    Widget? status,
    bool video = false,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r4),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: Colors.grey.withValues(alpha: 0.12), child: image),
                  if (video)
                    PositionedDirectional(
                      start: 0,
                      bottom: 0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadiusDirectional.only(topEnd: Radius.circular(AppRadius.r4)),
                        ),
                        child: const Icon(JwIcons.play, color: AppColors.white, size: 16),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, height: 1.25, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight),
                ),
              ),
              ?menu,
            ],
          ),
          ?status,
        ],
      ),
    );
  }

  final Map<Multimedia, Future<Media?>> _videoItems = {};

  Future<Media?> _videoItem(Multimedia media, Publication publication) => _videoItems.putIfAbsent(media, () async {
    final Media? local = await MediatorDatabase().getMediaItem(
      keySymbol: media.keySymbol,
      track: media.track,
      documentId: media.mepsDocumentId,
      issueTagNumber: media.issueTagNumber,
      mepsLanguage: media.mepsLanguage?.languageId ?? publication.mepsLanguage.languageId,
      isVideo: true,
    );
    return local ?? await JwApi.fetchVideoFromMultimedia(m: media);
  });

  Widget _videoTile(Multimedia media, Publication publication) {
    return FutureBuilder<Media?>(
      future: _videoItem(media, publication),
      builder: (context, snapshot) {
        final Media? video = snapshot.data;
        if (video == null) {
          return const AspectRatio(aspectRatio: 16 / 9, child: SizedBox.shrink());
        }
        final String image = video.imagePath ??
            video.images?.wideImageUrl ??
            video.images?.wideFullSizeImageUrl ??
            video.images?.squareImageUrl ??
            '';
        return _tile(
          video: true,
          image: ImageCachedWidget(imageUrl: image, icon: JwIcons.video, fit: BoxFit.cover),
          title: video.title,
          onTap: () => video.showPlayer(context),
          menu: ItemMenuButton(compact: true, itemBuilder: (context) => mediaMenuItems(context, video)),
          status: DownloadStatusLine.media(video, fontSize: 12, details: [formatDuration(video.duration)]),
        );
      },
    );
  }

  Widget _imageTile(Multimedia media, Publication publication, {List<Multimedia>? allMedias}) {
    // En ligne, filePath est déjà une URL complète ; le texte alt est stocké dans label
    final bool isUrl = media.filePath.startsWith('http');
    final String path = isUrl ? media.filePath : '${publication.path}/${media.filePath}';
    return _tile(
      image: ImageMenuRegion(
        source: path,
        child: isUrl
            ? ImageCachedWidget(imageUrl: path, icon: JwIcons.image, fit: BoxFit.contain)
            : Image.file(File(path), fit: BoxFit.contain, cacheWidth: 600),
      ),
      title: media.caption.isNotEmpty ? media.caption : media.label,
      onTap: () => showPage(
        FullScreenImagePage(publication: publication, multimedias: allMedias ?? [media], multimedia: media),
      ),
    );
  }

  Future<void> _otherSongs() async {
    final rows = await MediatorDatabase().database.query(
      MediatorDatabase.tableCategory,
      where: 'Key = ? AND LanguageSymbol = ?',
      whereArgs: ['SJJMeetings', widget.document.publication.mepsLanguage.symbol],
    );
    if (rows.isEmpty) return;
    final category = await MediatorDatabase().loadCategoryTree(rows.first);
    showPage(AudioItemsPage(category: category));
  }

  @override
  Widget build(BuildContext context) {
    final contentPadding = AppDimensions.getContentPadding();

    return AppPage(
      appBar: MainAppBar(
        title: i18n().navigation_meetings_show_media,
        subTitle: widget.document.getDisplayTitle(),
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: HistoryDatabase().showHistoryDialog,
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: getLoadingWidget(Theme.of(context).primaryColor));
          }

          if (videos.isEmpty && images.isEmpty && extractsMedias.isEmpty) {
            return _buildEmptyState();
          }

          final Publication own = widget.document.publication;
          return SingleChildScrollView(
            padding: EdgeInsets.all(contentPadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: OutlinedButton.icon(
                        onPressed: _otherSongs,
                        icon: const Icon(JwIcons.video_music),
                        label: Text(i18n().label_other_songs),
                      ),
                    ),
                    if (videos.isNotEmpty) ...[
                      _sectionTitle(i18n().label_videos),
                      _grid([for (final media in videos) _videoTile(media, own)]),
                    ],
                    if (images.isNotEmpty) ...[
                      _sectionTitle(i18n().label_pictures),
                      _grid([
                        // En ligne : le plein écran parcourt toutes les images de la page, dans l'ordre du document
                        for (final media in images) _imageTile(media, own, allMedias: widget.document.isOnline ? images : null),
                      ]),
                    ],
                    for (final extract in extractsMedias) ...[
                      _sectionTitle(extract['title'] ?? ''),
                      _grid([
                        for (final Multimedia media in extract['medias'])
                          media.mimeType == 'video/mp4'
                              ? _videoTile(media, extract['publication'])
                              : _imageTile(media, extract['publication']),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
