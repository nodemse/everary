import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:everary/app/services/media/media_kit_setup.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Lecteur posé à la place de l'image d'une vidéo, comme JW Library : lecture, curseur,
/// volume et plein écran, sans quitter la page.
class InlineVideoPlayer extends StatefulWidget {
  const InlineVideoPlayer({super.key, required this.media, this.onClose});

  final m.Media media;

  /// La lecture est impossible (hors ligne, fichier introuvable) : on revient à l'image.
  final VoidCallback? onClose;

  /// Adresse à lire : le fichier téléchargé, sinon le flux de la qualité préférée (720p par défaut).
  static Future<String?> source(m.Media media) async {
    if (media.isDownloadedNotifier.value && media.filePath != null) return media.filePath;
    if (media.fileUrl?.isNotEmpty == true) return Uri.encodeFull(media.fileUrl!);

    final bool isMediator = media.naturalKey?.isNotEmpty == true;
    final files = await JwApi.fetchVideoResolutions(
      naturalKey: isMediator ? media.naturalKey : null,
      keySymbol: media.keySymbol,
      issueTagNumber: media.issueTagNumber,
      documentId: media.documentId,
      track: media.track,
      bookNumber: media.bookNumber,
      langSymbol: media.mepsLanguage.symbol,
    );

    final String? favorite = AppSharedPreferences().getPreferredVideoResolution();
    final int wanted = int.tryParse((favorite ?? '').replaceAll('p', '')) ?? 720;
    String? best;
    int bestHeight = -1;
    for (final file in files ?? const <dynamic>[]) {
      if (file is! Map || file['mimetype'] != 'video/mp4') continue;
      final url = isMediator ? file['progressiveDownloadURL'] : (file['file'] is Map ? file['file']['url'] : null);
      if (url is! String || url.isEmpty) continue;
      final int height = int.tryParse('${file['label']}'.replaceAll('p', '')) ?? 0;
      // La plus haute qui ne dépasse pas la qualité voulue, sinon la plus petite
      final bool better = best == null ||
          (height <= wanted ? (bestHeight > wanted || height > bestHeight) : (bestHeight > wanted && height < bestHeight));
      if (better) {
        best = url;
        bestHeight = height;
      }
    }
    return best == null ? null : Uri.encodeFull(best);
  }

  @override
  State<InlineVideoPlayer> createState() => _InlineVideoPlayerState();
}

class _InlineVideoPlayerState extends State<InlineVideoPlayer> {
  late final Player _player = MediaKitSetup.createPlayer();
  late final VideoController _controller = MediaKitSetup.createVideoController(_player);
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final String? source = await InlineVideoPlayer.source(widget.media);
      if (!mounted) return;
      if (source == null) {
        widget.onClose?.call();
        return;
      }
      // Un audio en cours s'arrête : un seul son à la fois
      try {
        await MediaPlayer().pause();
      } catch (_) {}
      if (!mounted) return;
      await _player.open(Media(source));
      if (!mounted) return;
      setState(() => _ready = true);
      HistoryDatabase().insertMedia(widget.media);
    } catch (e, s) {
      AppLogger.logger.e('Lecture intégrée impossible', error: e, stackTrace: s);
      if (mounted) widget.onClose?.call();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Une autre page ou un autre onglet passe devant : pause
    final bool hidden = !(ModalRoute.isCurrentOf(context) ?? true) || !TickerMode.valuesOf(context).enabled;
    if (hidden && _ready) _player.pause();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.black,
      child: _ready
          ? Video(controller: _controller)
          : Center(child: getLoadingWidget(Theme.of(context).primaryColor)),
    );
  }
}
