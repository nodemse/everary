import 'package:everary/app/services/system/new_window.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/favorite_document_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/widgets/download_status_line.dart';

/// Tuile unique d'un document de publication (menu d'une publication, page « Adoration »...).
///
/// - vignette (ou rien), titre de contexte, titre, description ;
/// - durée de la vidéo (langue des signes) ;
/// - nuage en bas quand un média (audio / vidéo) du document peut encore être téléchargé ;
/// - barre de progression pendant le téléchargement d'un média ;
/// - menu « … » : lire l'audio, ajouter à la liste de lecture, voir le texte / la vidéo, partager, QR code.
class DocumentTile extends StatefulWidget {
  final Publication publication;
  final int mepsDocumentId;
  final String title;

  /// Ligne de contexte au-dessus du titre.
  final String? subtitle;
  final String? description;

  /// Chemin complet de la vignette.
  final String? imagePath;
  final bool showImage;
  final double? height;

  /// Retrouve l'audio du document (par défaut : premier audio dont documentId == mepsDocumentId).
  final Audio? Function(List<Audio> audios)? audioResolver;

  final VoidCallback? onTap;

  /// Appelé après « Voir le texte » / « Voir la vidéo » (le choix est mémorisé par publication).
  final VoidCallback? onPresentationChanged;

  /// Titre du dialogue du QR code (par défaut : le titre).
  final String? qrTitle;

  // Indique si le widget est utilisé dans le contexte d'une publication de type "Culte" (worship), ce qui influence l'affichage et le comportement du widget.
  final bool isWorkship;

  /// Icône quand le document n'a pas d'image.
  final IconData? fallbackIcon;

  /// Vignette toute faite, à la place de [imagePath] (favoris, collections).
  final Widget? cover;

  const DocumentTile({
    super.key,
    required this.publication,
    required this.mepsDocumentId,
    required this.title,
    this.subtitle,
    this.description,
    this.imagePath,
    this.showImage = true,
    this.height,
    this.audioResolver,
    this.onTap,
    this.onPresentationChanged,
    this.qrTitle,
    this.isWorkship = false,
    this.fallbackIcon,
    this.cover,
  });

  @override
  State<DocumentTile> createState() => _DocumentTileState();
}

class _DocumentTileState extends State<DocumentTile> {
  Video? _video;
  Duration? _videoDuration;
  final GlobalKey _cloudKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadVideo();
  }

  @override
  void didUpdateWidget(covariant DocumentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mepsDocumentId != widget.mepsDocumentId || oldWidget.publication != widget.publication) {
      _video = null;
      _videoDuration = null;
      _loadVideo();
    }
  }

  /// Vidéo à marqueurs du document (langue des signes), si elle existe.
  Future<void> _loadVideo() async {
    final publication = widget.publication;
    final int id = widget.mepsDocumentId;
    if (publication.isBible()) return;

    final videos = await SignLanguageRepository.getDocumentVideos(publication);
    final info = videos[id];
    if (info == null || !mounted || id != widget.mepsDocumentId) return;

    // Titre, images, état de téléchargement : la vidéo de la médiathèque (MediatorDatabase)
    final video = await SignLanguageRepository.resolveVideo(
      publication,
      info.multimedia,
      title: (info.multimedia['Label'] ?? info.multimedia['Caption'] ?? widget.title).toString(),
      duration: info.duration,
    );
    if (!mounted || id != widget.mepsDocumentId) return;

    setState(() {
      // Sans documentId : la vidéo est reconnue comme celle de la médiathèque (et donc comme téléchargée si elle l'est)
      _video = video;
      _videoDuration = info.duration;
    });
  }

  Audio? _audioFor(List<Audio> audios) {
    final resolver = widget.audioResolver;
    if (resolver != null) return resolver(audios);
    return audios.firstWhereOrNull((a) => a.documentId == widget.mepsDocumentId);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double itemHeight = widget.height ?? AppDimensions.menuItemHeight();

    final bool isWorkShip = widget.isWorkship;

    final String title = widget.title.trim();
    final String subtitle = (widget.subtitle ?? '').replaceAll('​', '').trim();
    final bool showSubtitle = subtitle.isNotEmpty && subtitle != title;

    final String description = (widget.description ?? '').replaceAll('​', '').trim();
    final bool showDescription = EverarySettings().showDocumentDescription && description.isNotEmpty && description != title;

    final Color secondaryColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final bool hasImageFile = widget.imagePath != null && widget.imagePath!.isNotEmpty;

    return ValueListenableBuilder<List<Audio>>(
      valueListenable: widget.publication.audiosNotifier,
      builder: (context, audios, _) {
        final Audio? audio = _audioFor(audios);
        final Audio? usableAudio = (audio != null && audio.fileSize != null) ? audio : null;

        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s4),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap ?? () => showPageDocument(widget.publication, widget.mepsDocumentId, fromWorkship: widget.isWorkship),
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.showImage)
                        Container(
                          width: itemHeight,
                          height: itemHeight,
                          margin: const EdgeInsetsDirectional.only(end: 10, start: 0),
                          decoration: BoxDecoration(
                            color: AppColors.coverPlaceholder,
                            borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (widget.cover != null) widget.cover!,
                                // Pas d'image (Introduction, Sommaire...) : icône de document, comme sur jw.org
                                if (widget.cover == null && !hasImageFile)
                                  Center(
                                    child: Icon(
                                      widget.fallbackIcon ?? JwIcons.document_text,
                                      color: AppColors.white,
                                      size: itemHeight * 0.5,
                                    ),
                                  ),
                                if (widget.cover == null && hasImageFile)
                                  Image.file(
                                    File(widget.imagePath!),
                                    fit: BoxFit.cover,
                                    cacheWidth: 180,
                                    errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                                  ),
                                if (_videoDuration != null)
                                  PositionedDirectional(
                                    bottom: 0,
                                    start: 0,
                                    child: Container(
                                      color: AppColors.black.withValues(alpha: 0.85),
                                      padding: const EdgeInsets.only(left: AppSpacing.s2, right: AppSpacing.s4, top: AppSpacing.s2, bottom: AppSpacing.s2),
                                      child: _durationLabel(Colors.white),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            top: showDescription || isWorkShip ? 2 : 4.0,
                            end: _video != null ? 72 : 30,
                            bottom: widget.showImage ? 0 : 15,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showSubtitle)
                                Text(subtitle, style: TextStyle(color: secondaryColor, fontSize: 14, height: 1.2), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: AppSpacing.s2),
                              Text(
                                title,
                                style: TextStyle(color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight, fontSize: 16, height: 1.25),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (isWorkShip && _video == null) ...[
                                const SizedBox(height: AppSpacing.s2),
                                DownloadStatusLine.publication(widget.publication, showFavorite: false),
                              ],
                              if (showDescription) ...[
                                const SizedBox(height: AppSpacing.s2),
                                Text(description, style: TextStyle(color: isDark ? AppColors.white : AppColors.black, fontSize: 12), maxLines: 4, overflow: TextOverflow.ellipsis),
                              ],
                              if (_videoDuration != null && !widget.showImage) ...[
                                const SizedBox(height: AppSpacing.s2),
                                _durationLabel(secondaryColor),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  PositionedDirectional(top: -5, end: 0, child: _buildPopupMenu(isDark, usableAudio)),

                  ..._buildProgress(itemHeight, usableAudio),
                  _buildCloud(isDark),
                  _buildFavoriteStar(isDark),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _durationLabel(Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.play_arrow, size: 8, color: color),
        const SizedBox(width: AppSpacing.s5),
        Text(formatMarkerDuration(_videoDuration!), style: TextStyle(fontSize: 10.5, height: 1.1, color: color)),
      ],
    );
  }

  List<Media> _medias(Audio? audio) => [
    ?_video,
    ?audio,
  ];

  /// Barre de progression d'un média en cours de téléchargement.
  List<Widget> _buildProgress(double itemHeight, Audio? audio) {
    return _medias(audio).map<Widget>((media) {
      return ValueListenableBuilder<bool>(
        valueListenable: media.isDownloadingNotifier,
        builder: (context, isDownloading, _) {
          if (!isDownloading) return const SizedBox.shrink();
          return PositionedDirectional(
            bottom: 5,
            start: widget.showImage ? itemHeight + 15 : 0,
            end: 40,
            child: ValueListenableBuilder<double>(
              valueListenable: media.progressNotifier,
              builder: (context, progress, _) => LinearProgressIndicator(
                value: progress,
                minHeight: 2,
                backgroundColor: Colors.transparent,
                color: Theme.of(context).primaryColor,
              ),
            ),
          );
        },
      );
    }).toList();
  }

  /// Étoile (document favori, sauf si sa publication l'est) et marque-page.
  Widget _buildFavoriteStar(bool isDark) {
    final publication = widget.publication;
    // Ni étoile ni marque-page tant que la publication (donc le document) n'est pas téléchargée
    return ValueListenableBuilder<bool>(
      valueListenable: publication.isDownloadedNotifier,
      builder: (context, downloaded, _) {
        if (!downloaded && publication.keySymbol != 'jwdocs') return const SizedBox.shrink();
        return DocumentMarkers(
          keySymbol: publication.keySymbol,
          issueTagNumber: publication.issueTagNumber,
          mepsLanguageId: publication.mepsLanguage.languageId,
          languageSymbol: publication.mepsLanguage.symbol,
          mepsDocumentId: widget.mepsDocumentId,
          title: widget.title,
          color: isDark ? AppColors.grey8E8E8E : AppColors.grey757575,
        );
      },
    );
  }

  /// Nuage : seulement si une vidéo de CategoryType = 1 est rattachée au document et pas encore téléchargée
  /// (sinon rien du tout). Il est à droite, à côté du menu « … ». Un appui lance le téléchargement.
  Widget _buildCloud(bool isDark) {
    final video = _video;
    if (video == null) return const SizedBox.shrink();

    return ListenableBuilder(
      listenable: Listenable.merge([video.isDownloadedNotifier, video.isDownloadingNotifier]),
      builder: (context, _) {
        if (video.isDownloadedNotifier.value || video.isDownloadingNotifier.value) return const SizedBox.shrink();

        // Centré sur la hauteur de la tuile, à gauche du menu « … »
        return PositionedDirectional(
          top: 0,
          bottom: 0,
          end: 44,
          child: Center(
            child: InkWell(
              key: _cloudKey,
              customBorder: const CircleBorder(),
              onTap: () {
                // Le menu des résolutions s'ouvre juste sous le nuage
                Offset? position;
                final box = _cloudKey.currentContext?.findRenderObject();
                if (box is RenderBox && box.hasSize) {
                  position = box.localToGlobal(Offset(0, box.size.height));
                }
                video.download(context, tapPosition: position);
              },
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(JwIcons.cloud_arrow_down, size: 24, color: isDark ? AppColors.grey8E8E8E : AppColors.grey757575),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Lien du document à partager.
  String _documentLink() {
    final publication = widget.publication;
    final String language = publication.mepsLanguage.symbol;
    return (publication.keySymbol == 'jwdocs' ? jwDocsShareLink(widget.mepsDocumentId, language) : null) ??
        JwOrgUri.document(wtlocale: language, docid: widget.mepsDocumentId, par: null).toString();
  }

  Widget _buildPopupMenu(bool isDark, Audio? audio) {
    final publication = widget.publication;
    final int id = widget.mepsDocumentId;

    return ItemMenuButton(compact: true, itemBuilder: (context) {
        final List<PopupMenuEntry> items = [];

        if (audio != null) {
          items.add(AppPopupMenuItem(
            child: Row(children: [const Icon(JwIcons.headphones__simple), const SizedBox(width: AppSpacing.s8), Text(i18n().action_play_audio)]),
            onTap: () {
              final int index = publication.audiosNotifier.value.indexWhere((a) => a.documentId == id);
              if (index != -1) showAudioPlayerPublicationLink(this.context, publication, index);
            },
          ));
          items.add(AppPopupMenuItem(
            child: Row(children: [const Icon(JwIcons.cloud_arrow_down), const SizedBox(width: AppSpacing.s8), ValueListenableBuilder<bool>(valueListenable: audio.isDownloadingNotifier, builder: (context, isDownloading, child) { return isDownloading ? const SizedBox.shrink() : Text(audio.isDownloadedNotifier.value ? i18n().action_remove_audio_size(formatFileSize(audio.fileSize!)) : i18n().action_download_audio_size(formatFileSize(audio.fileSize!)), style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black)); }),]), 
            onTap: () { 
              if (audio.isDownloadedNotifier.value) { 
                audio.remove(context); } 
              else { 
                audio.download(context); } 
              }
            ));
        }

        
        final Video? playlistVideo = _video;
        if (playlistVideo != null) {
          items.add(AppPopupMenuItem(
            child: Row(children: [const Icon(JwIcons.list_plus), const SizedBox(width: AppSpacing.s8), Text(i18n().action_add_to_playlist)]),
            
            onTap: () async {
              final document = publication.documentsManager?.getDocumentFromMepsDocumentId(id);
              final info = document == null ? null : await SignLanguageRepository.findForDocument(publication, document);
              if (!this.context.mounted) return;

              if (info == null) {
                showAddItemToPlaylistDialog(this.context, playlistVideo);
                return;
              }

              showAddItemToPlaylistDialog(
                this.context,
                SignLanguagePlaylistSelection(
                  info: info,
                  video: playlistVideo,
                  title: widget.title,
                  markerIndexes: const [],
                ),
              );
            },
          ));
        }

        
        if (_video != null) {
          final bool isTextMode = publication.userVideoPresentation == 'text';
          items.add(AppPopupMenuItem(
            child: Row(children: [
              Icon(isTextMode ? JwIcons.video : JwIcons.outline),
              const SizedBox(width: AppSpacing.s8),
              Text(isTextMode ? i18n().action_view_source : i18n().action_view_text),
            ]),
            onTap: () async {
              await publication.setUserVideoPresentation(isTextMode ? 'video' : 'text');
              widget.onPresentationChanged?.call();
              showPageDocument(publication, id, fromWorkship: widget.isWorkship);
            },
          ));
        }

        
        final Video? downloadedVideo = (_video != null && _video!.isDownloadedNotifier.value) ? _video : null;
        if (downloadedVideo != null) {
          items.add(AppPopupMenuItem(
            child: Row(children: [const Icon(JwIcons.trash), const SizedBox(width: AppSpacing.s8), Text(i18n().action_delete)]),
            onTap: () => downloadedVideo.remove(this.context),
          ));
        }

        
        if (NewWindow.available) items.add(getLinkNewWindowItem(_documentLink()));
        items.add(getDocumentFavoriteItem(publication, id, widget.title));
        items.add(getCollectionItem(() async => {
          'kind': 'link',
          'title': widget.title,
          'url': _documentLink(),
        }));

        items.add(AppPopupMenuItem(
          child: Row(children: [const Icon(JwIcons.bookmark), const SizedBox(width: AppSpacing.s8), Text(i18n().action_bookmarks)]),
          onTap: () {
            showBookmarkDialog(
              context, 
              publication, 
              mepsDocumentId: id, 
              title: widget.title, 
              snippet: '', 
              blockType: 0, 
              blockIdentifier: null,
            );
          },
        ));

        items.add(AppPopupMenuItem(
          child: Row(children: [const Icon(JwIcons.share), const SizedBox(width: AppSpacing.s8), Text(i18n().action_share)]),
          onTap: () {
            final String uri = publication.documentsManager == null
                ? _documentLink()
                : publication.documentsManager!.getDocumentFromMepsDocumentId(id).share(hide: true);

            showShareDialog(
              context,
              title: widget.qrTitle ?? widget.title,
              subtitle: publication.getTitle(),
              imageUrl: widget.imagePath ?? publication.imageSqr ?? '',
              icon: JwIcons.document_text,
              link: uri,
            );
          },
        ));

        return items;
      },);
  }
}