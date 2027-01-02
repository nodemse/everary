import 'package:material_ui/material_ui.dart';

import 'package:everary/features/video/widgets/inline_video_player.dart';
import 'package:everary/shared/widgets/media_download_button.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/item_menu.dart';
import 'package:everary/shared/widgets/download_status_line.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/jw_card_grid.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

/// Page d'une vidéo, comme JW Library : l'image avec son bouton lecture, le titre, puis la vidéo
/// précédente et la suivante de la liste d'où l'on vient.
class VideoDetailPage extends StatefulWidget {
  final Media media;
  final List<Media> medias;

  const VideoDetailPage({super.key, required this.media, this.medias = const []});

  @override
  State<VideoDetailPage> createState() => _VideoDetailPageState();
}

class _VideoDetailPageState extends State<VideoDetailPage> {
  /// La vidéo a été lancée : le lecteur remplace l'image.
  bool _playing = false;

  Media get media => widget.media;
  List<Media> get medias => widget.medias;

  void _play() => setState(() => _playing = true);

  Future<void> _menu(BuildContext anchor) async {
    final box = anchor.findRenderObject() as RenderBox;
    final overlay = Overlay.of(anchor).context.findRenderObject() as RenderBox;
    final at = box.localToGlobal(Offset(0, box.size.height), ancestor: overlay);
    await showMenu<dynamic>(
      context: anchor,
      useRootNavigator: true,
      position: RelativeRect.fromRect(at & Size.zero, Offset.zero & overlay.size),
      items: mediaMenuItems(anchor, media),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String image = media.images?.wideFullSizeImageUrl ?? media.images?.wideImageUrl ?? media.imagePath ?? media.images?.squareFullSizeImageUrl ?? media.images?.squareImageUrl ?? '';
    final int index = medias.indexWhere((m) => m.naturalKey == media.naturalKey);
    final Media? previous = index > 0 ? medias[index - 1] : null;
    final Media? next = index >= 0 && index < medias.length - 1 ? medias[index + 1] : null;
    final Size screen = MediaQuery.sizeOf(context);

    return AppPage(
      appBar: MainAppBar(
        title: media.title,
        subTitle: [if (media.primaryCategoryName.isNotEmpty) media.primaryCategoryName, media.mepsLanguage.vernacularName ?? media.mepsLanguage.symbol].join(' · '),
        actions: [
          IconTextButton(
            text: i18n().action_add_to_playlist,
            icon: const Icon(JwIcons.list_plus),
            onPressed: (c) => getMediaAddPlaylistItem(c, media).onTap?.call(),
          ),
          if (media is Video)
            IconTextButton(
              text: i18n().action_languages,
              icon: const Icon(JwIcons.language),
              onPressed: (c) => getVideoLanguagesItem(c, media as Video).onTap?.call(),
            ),
          IconTextButton(icon: const Icon(JwIcons.three_dots_horizontal), onPressed: _menu),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Image 16:9, jamais plus haute que 70 % de la fenêtre, sur fond noir ; le lecteur prend sa place
          Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: screen.height * 0.7),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: _playing
                    ? InlineVideoPlayer(media: media, onClose: () => setState(() => _playing = false))
                    : GestureDetector(
                        onTap: _play,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ImageCachedWidget(imageUrl: image, icon: JwIcons.video, fit: BoxFit.cover),
                            PositionedDirectional(
                              start: 16,
                              bottom: 16,
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(4)),
                                child: const Icon(JwIcons.play, color: AppColors.white, size: 36),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760 + 2 * AppSpacing.s16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s24, AppSpacing.s16, AppSpacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(media.title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, height: 1.2)),
                    const SizedBox(height: AppSpacing.s8),
                    Row(
                      children: [
                        Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: DownloadStatusLine.media(media))),
                        MediaDownloadButton(media: media),
                      ],
                    ),
                    if (media.primaryCategoryName.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s16),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(media.primaryCategoryName)),
                          const Expanded(child: Divider()),
                        ],
                      ),
                    ],
                    if (previous != null || next != null) ...[
                      const SizedBox(height: AppSpacing.s12),
                      Row(
                        children: [
                          Expanded(child: previous == null ? const SizedBox.shrink() : _neighbour(context, previous, 'Précédent', false)),
                          const SizedBox(width: AppSpacing.s8),
                          Expanded(child: next == null ? const SizedBox.shrink() : _neighbour(context, next, 'Suivant', true)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _neighbour(BuildContext context, Media other, String label, bool forward) {
    final Widget text = Expanded(
      child: Column(
        crossAxisAlignment: forward ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(other.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, color: Theme.of(context).primaryColor)),
        ],
      ),
    );
    return JwOutlineCard(
      onTap: () => showPage(VideoDetailPage(media: other, medias: medias)),
      child: Row(
        children: forward
            ? [text, const SizedBox(width: 8), const Icon(JwIcons.chevron_right, size: 20)]
            : [const Icon(JwIcons.chevron_left, size: 20), const SizedBox(width: 8), text],
      ),
    );
  }
}
