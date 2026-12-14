import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:everary/app/services/media/media_kit_setup.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/media.dart' as m;
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Écran « Couper » d'un élément de playlist (vidéo ou audio).
/// Fonctionne avec un fichier local OU en streaming (aucun téléchargement requis).
/// Enregistre StartTrimOffsetTicks / EndTrimOffsetTicks (1 s = 10 000 000 ticks).
class PlaylistTrimPage extends StatefulWidget {
  final PlaylistItem item;

  /// Fichier local (facultatif). Sans lui, la source est résolue en ligne.
  final String? filePath;
  final m.Media? media;
  final bool isAudio;
  final VoidCallback? onSaved;

  const PlaylistTrimPage({
    super.key,
    required this.item,
    this.filePath,
    this.media,
    this.isAudio = false,
    this.onSaved,
  });

  @override
  State<PlaylistTrimPage> createState() => _PlaylistTrimPageState();
}

class _PlaylistTrimPageState extends State<PlaylistTrimPage> {
  static const double _handleWidth = 22;
  static const double _stripHeight = 56;
  static const int _frameCount = 8;
  static const Duration _minGap = Duration(seconds: 1);

  late final Player _player;
  late final VideoController _controller;
  final List<StreamSubscription> _subs = [];
  final List<Uint8List?> _frames = List<Uint8List?>.filled(_frameCount, null);

  Duration _duration = Duration.zero;
  Duration _start = Duration.zero;
  Duration _end = Duration.zero;
  Duration _position = Duration.zero;
  Duration _initialStart = Duration.zero; // bornes à l'ouverture, pour détecter les changements
  Duration _initialEnd = Duration.zero;
  bool _playing = false;
  bool _ready = false;
  bool _generatingFrames = false;
  bool _isRemote = false;
  bool _failed = false;
  bool _scrubbing = false; // la tête de lecture est en cours de déplacement

  @override
  void initState() {
    super.initState();
    _player = Player();
    _controller = MediaKitSetup.createVideoController(_player);

    _subs.addAll([
      _player.stream.duration.listen(_onDuration),
      _player.stream.position.listen(_onPosition),
      _player.stream.playing.listen((p) {
        if (mounted) setState(() => _playing = p);
      }),
    ]);

    _openSource();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  // ── Source (local ou streaming) ─────────────────────────────────────────────

  Future<void> _openSource() async {
    try {
      String? source = widget.filePath;

      if (source == null) {
        source = await _resolveOnlineUrl();
        _isRemote = true;
      }

      if (source == null) {
        _fail('Impossible de lire ce média en ligne.');
        return;
      }

      await _player.open(Media(_isRemote ? Uri.encodeFull(source) : source), play: false);
    }
    catch (e) {
      debugPrint('Erreur ouverture média (découpe) : $e');
      _fail('Impossible d’ouvrir ce média.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _failed = true);
    showBottomMessage(message);
  }

  Future<String?> _resolveOnlineUrl() async {
    final m.Media? media = widget.media;

    if (media?.fileUrl?.isNotEmpty == true) return media!.fileUrl;

    final location = widget.item.location;
    final String? keySymbol = media?.keySymbol ?? location?.keySymbol;
    if (keySymbol == null && media?.naturalKey == null) return null;

    final bool isMediator = media?.naturalKey?.isNotEmpty == true;
    final int? languageId = media?.mepsLanguage.languageId ?? location?.mepsLanguageId;
    final String lang = media?.mepsLanguage.symbol
        ?? MepsLanguages.fromId(languageId)?.symbol
        ?? '';

    final naturalKey = await media?.getNaturalKey();

    final dynamic files = await JwApi.fetchVideoResolutions(
      naturalKey: naturalKey,
      keySymbol: keySymbol,
      issueTagNumber: media?.issueTagNumber ?? location?.issueTagNumber,
      documentId: media?.documentId ?? location?.mepsDocumentId,
      track: media?.track ?? location?.track,
      langSymbol: lang,
    );

    if (files == null || files.isEmpty) return null;

    // video/mp4 pour les vidéos, audio/* (ex. audio/mpeg) pour les audios : même filtre que le lecteur flottant.
    // On choisit une résolution légère (≥ 360p) : suffisant pour couper, et plus rapide.
    final List mp4 = (files as List).where((f) {
      final dynamic mime = f['mimetype'];
      if (mime != 'video/mp4' && !(mime is String && mime.startsWith('audio/'))) return false;
      return isMediator ? f['progressiveDownloadURL'] != null : f['file']?['url'] != null;
    }).toList();
    if (mp4.isEmpty) return null;

    int res(dynamic f) => int.tryParse(((f['label'] as String?) ?? '').replaceAll('p', '')) ?? 0;
    mp4.sort((a, b) => res(a).compareTo(res(b)));
    final dynamic chosen = mp4.firstWhere((f) => res(f) >= 360, orElse: () => mp4.last);

    return (isMediator ? chosen['progressiveDownloadURL'] : chosen['file']['url']) as String?;
  }

  // ── Lecteur ─────────────────────────────────────────────────────────────────

  static Duration _ticks(int? t) => (t == null || t <= 0) ? Duration.zero : Duration(microseconds: t ~/ 10);

  void _onDuration(Duration d) {
    if (d == Duration.zero || _ready || !mounted) return;
    final Duration savedStart = _ticks(widget.item.startTrimOffsetTicks);
    final Duration savedEnd = _ticks(widget.item.endTrimOffsetTicks);

    setState(() {
      _duration = d;
      _start = savedStart < d ? savedStart : Duration.zero;
      _end = (savedEnd > _start && savedEnd <= d) ? savedEnd : d;
      _initialStart = _start;
      _initialEnd = _end;
      _ready = true;
    });

    if (!widget.isAudio) {
      _generateFrames();
    } else {
      _player.seek(_start);
    }
  }

  void _onPosition(Duration p) {
    if (!mounted || _generatingFrames || _scrubbing) return;
    // Pendant l'aperçu : on s'arrête (et on revient au début) à la borne de fin.
    if (_playing && _ready && p >= _end) {
      _player.pause();
      _player.seek(_start);
      setState(() => _position = _start);
      return;
    }
    setState(() => _position = p);
  }

  /// Extrait quelques images réparties sur toute la durée pour la bande d'aperçu.
  Future<void> _generateFrames() async {
    _generatingFrames = true;
    try {
      for (int i = 0; i < _frameCount; i++) {
        if (!mounted) return;
        final Duration t = Duration(microseconds: (_duration.inMicroseconds * (i + 0.5) / _frameCount).round());
        await _player.seek(t);

        // Laisse le décodeur (et le réseau) afficher l'image demandée
        await Future.delayed(Duration(milliseconds: _isRemote ? 450 : 200));
        for (int w = 0; w < 10 && _player.state.buffering; w++) {
          await Future.delayed(const Duration(milliseconds: 300));
        }

        final Uint8List? bytes = await _player.screenshot(format: 'image/jpeg');
        if (!mounted) return;
        if (bytes != null) setState(() => _frames[i] = bytes);
      }
    }
    catch (e) {
      debugPrint('Erreur génération des aperçus : $e');
    }
    finally {
      _generatingFrames = false;
      if (mounted) {
        await _player.seek(_start);
        setState(() => _position = _start);
      }
    }
  }

  Future<void> _togglePlay() async {
    if (!_ready || _generatingFrames) return;
    if (_playing) {
      await _player.pause();
      return;
    }
    if (_position < _start || _position >= _end - const Duration(milliseconds: 200)) {
      await _player.seek(_start);
    }
    await _player.play();
  }

  // ── Poignées ────────────────────────────────────────────────────────────────

  void _dragStart(double dx, double trackWidth) {
    var next = _start + _durationFromPixels(dx, trackWidth);
    if (next < Duration.zero) next = Duration.zero;
    if (next > _end - _minGap) next = _end - _minGap;
    setState(() => _start = next);
    if (!_generatingFrames) _player.seek(next);
  }

  void _dragEnd(double dx, double trackWidth) {
    var next = _end + _durationFromPixels(dx, trackWidth);
    if (next > _duration) next = _duration;
    if (next < _start + _minGap) next = _start + _minGap;
    setState(() => _end = next);
    if (!_generatingFrames) _player.seek(next);
  }

  void _scrubStart() => _scrubbing = true;

  /// Déplace la tête de lecture, limitée à la partie sélectionnée.
  void _scrubUpdate(double dx, double trackWidth) {
    if (!_ready || _generatingFrames) return;
    var next = _position + _durationFromPixels(dx, trackWidth);
    final Duration max = _end - const Duration(milliseconds: 100);
    if (next > max) next = max;
    if (next < _start) next = _start;
    setState(() => _position = next);
    _player.seek(next);
  }

  void _scrubEnd() => _scrubbing = false;

  Duration _durationFromPixels(double dx, double trackWidth) {
    if (trackWidth <= 0) return Duration.zero;
    return Duration(microseconds: (dx / trackWidth * _duration.inMicroseconds).round());
  }

  String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  void _close() => GlobalKeyService.mainPageKey.currentState?.handleBack(context);

  bool get _hasChanges => _ready && (_start != _initialStart || _end != _initialEnd);

  /// Annuler : si la découpe a changé, on demande confirmation avant de quitter.
  Future<void> _cancel() async {
    if (!_hasChanges) {
      _close();
      return;
    }

    bool discard = false;
    await showAppDialog<void>(
      context: context,
      titleText: i18n().message_discard_changes_title,
      contentText: i18n().message_discard_changes,
      buttonAxisAlignment: MainAxisAlignment.end,
      buttonDirection: Axis.vertical,
      buttons: [
        AppDialogButton(
          label: i18n().action_discard.toUpperCase(),
          closeDialog: false,
          onPressed: (buildContext) {
            discard = true;
            Navigator.of(buildContext).pop();
          },
        ),
        AppDialogButton(
          label: i18n().action_keep_editing.toUpperCase(),
          closeDialog: false,
          onPressed: (buildContext) => Navigator.of(buildContext).pop(),
        ),
      ],
    );

    if (discard && mounted) _close();
  }

  Future<void> _save() async {
    if (!_ready) return;

    // Pas de découpe d'un côté = null (comportement natif du média)
    final int? startTicks = _start <= const Duration(milliseconds: 100) ? null : _start.inMicroseconds * 10;
    final int? endTicks = _end >= _duration - const Duration(milliseconds: 100) ? null : _end.inMicroseconds * 10;

    await UserdataDatabase().updatePlaylistItemTrim(widget.item, startTicks: startTicks, endTicks: endTicks);
    widget.onSaved?.call();
    if (mounted) _close();
  }

  // ── UI ──────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final double topSystemPadding = AppDimensions.getTopPadding(); 

    return AppPage(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.grey212121,
      body: Padding(
        padding: EdgeInsets.only(top: topSystemPadding),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Text(
                widget.item.label ?? '',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.white, fontSize: 18),
              ),
            ),
            Expanded(
              child: Container(
                color: AppColors.black,
                child: widget.isAudio
                    ? _buildAudioArtwork()
                    : Video(controller: _controller, controls: NoVideoControls),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            _buildTimeline(),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  /// Pochette de l'audio : même source et même qualité que dans le lecteur de la playlist
  /// (image du média, sinon image pleine taille en ligne), à la place de l'icône casque.
  Widget _buildAudioArtwork() {
    final m.Media? media = widget.media;
    final String? source = (media?.imagePath != null && media!.imagePath!.isNotEmpty) ? media.imagePath
        : (media?.images?.squareFullSizeImageUrl
            ?? media?.images?.squareImageUrl
            ?? media?.images?.extraWideImageUrl
            ?? media?.images?.wideImageUrl);

    return LayoutBuilder(builder: (context, constraints) {
      final double preferred = (MediaQuery.of(context).size.shortestSide * 0.8).clamp(160.0, 520.0).toDouble();
      final double side = [preferred, constraints.maxWidth - 32, constraints.maxHeight - 32]
          .reduce((a, b) => a < b ? a : b)
          .clamp(80.0, 520.0)
          .toDouble();

      final Widget placeholder = Container(
        width: side,
        height: side,
        color: AppColors.grey292929,
        child: const Icon(JwIcons.headphones, color: AppColors.white, size: 72),
      );

      Widget image;
      if (source == null || source.isEmpty) {
        image = placeholder;
      }
      else if (source.startsWith('http')) {
        image = Image.network(
          source,
          width: side,
          height: side,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder,
        );
      }
      else {
        image = Image.file(
          File(source.startsWith('file://') ? Uri.parse(source).toFilePath() : source),
          width: side,
          height: side,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder,
        );
      }

      return Center(child: ClipRRect(borderRadius: BorderRadius.circular(AppRadius.r8), child: image));
    });
  }

  Widget _buildTimeline() {
    if (_failed) {
      return const SizedBox(height: _stripHeight + 50, child: Center(child: Icon(JwIcons.x_circle, color: AppColors.white)));
    }
    if (!_ready) {
      return SizedBox(height: _stripHeight + 50, child: getLoadingWidget(Theme.of(context).primaryColor));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      child: LayoutBuilder(builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double track = width - 2 * _handleWidth;
        final double total = _duration.inMicroseconds.toDouble();

        final double startX = _start.inMicroseconds / total * track;
        final double endX = _handleWidth + _end.inMicroseconds / total * track;
        final double playX = (_handleWidth + (_position.inMicroseconds / total * track))
            .clamp(_handleWidth, width - _handleWidth);

        final Color selectedColor = Color.alphaBlend(AppColors.black.withValues(alpha: 0.35), Theme.of(context).primaryColor);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _timeChip(_fmt(_start)),
                  Text(_fmt(_end - _start), style: const TextStyle(color: AppColors.greyC0C0C0, fontSize: 13)),
                  _timeChip(_fmt(_end)),
                ],
              ),
            ),
            SizedBox(
              height: _stripHeight,
              width: width,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Bande d'aperçus (images extraites de la vidéo)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.r6),
                      child: widget.isAudio
                          ? Container(color: AppColors.grey5B5B5B)
                          : Row(
                              children: List.generate(_frameCount, (i) {
                                final Uint8List? frame = _frames[i];
                                return Expanded(
                                  child: SizedBox(
                                    height: _stripHeight,
                                    child: frame != null
                                        ? Image.memory(frame, fit: BoxFit.cover, gaplessPlayback: true)
                                        : Container(color: Colors.grey.shade800),
                                  ),
                                );
                              }),
                            ),
                    ),
                  ),
                  // Zones exclues (assombries)
                  Positioned(left: 0, top: 0, bottom: 0, width: startX + _handleWidth,
                      child: Container(color: AppColors.grey121212)),
                  Positioned(left: endX, top: 0, bottom: 0, right: 0,
                      child: Container(color: AppColors.grey121212)),
                  // Partie sélectionnée : couleur principale plus foncée
                  Positioned(
                    left: startX + _handleWidth, width: endX - startX - _handleWidth, top: 0, bottom: 0,
                    child: IgnorePointer(
                      child: Container(color: selectedColor.withValues(alpha: widget.isAudio ? 1 : 0.55)),
                    ),
                  ),
                  // Poignée début
                  Positioned(
                    left: startX, top: 0, bottom: 0, width: _handleWidth,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (d) => _dragStart(d.delta.dx, track),
                      child: _handle(JwIcons.chevron_right, const BorderRadius.horizontal(left: Radius.circular(AppRadius.r6))),
                    ),
                  ),
                  // Poignée fin
                  Positioned(
                    left: endX, top: 0, bottom: 0, width: _handleWidth,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragUpdate: (d) => _dragEnd(d.delta.dx, track),
                      child: _handle(JwIcons.chevron_left, const BorderRadius.horizontal(right: Radius.circular(AppRadius.r6))),
                    ),
                  ),
                  // Tête de lecture (déplaçable), au-dessus du reste
                  Positioned(
                    left: playX - 12, top: -6, bottom: -4, width: 24,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: (_) => _scrubStart(),
                      onHorizontalDragUpdate: (d) => _scrubUpdate(d.delta.dx, track),
                      onHorizontalDragEnd: (_) => _scrubEnd(),
                      onHorizontalDragCancel: _scrubEnd,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 2,
                            decoration: const BoxDecoration(
                              color: AppColors.white,
                              boxShadow: [BoxShadow(color: AppColors.grey111111, blurRadius: 3)],
                            ),
                          ),
                          Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: AppColors.white,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: AppColors.grey111111, blurRadius: 3)],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _timeChip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s4),
        decoration: BoxDecoration(color: AppColors.black, borderRadius: BorderRadius.circular(AppRadius.r6)),
        child: Text(text, style: const TextStyle(color: AppColors.white, fontSize: 14)),
      );

  Widget _handle(IconData icon, BorderRadius radius) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          borderRadius: radius,
          boxShadow: [
            BoxShadow(color: AppColors.black.withValues(alpha: 0.55), blurRadius: 6, offset: const Offset(0, 2)),
          ],
        ),
        child: Icon(icon, color: AppColors.grey111111, size: 20),
      );

  Widget _buildBottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
      child: Row(
        children: [
          IconButton(
            iconSize: 35,
            color: AppColors.white,
            icon: Icon(_playing ? JwIcons.pause : JwIcons.play),
            onPressed: _togglePlay,
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: _cancel,
            icon: const Icon(JwIcons.x, color: AppColors.white, size: 21),
            label: Text(i18n().action_cancel, style: TextStyle(color: AppColors.white, fontSize: 16)),
          ),
          const SizedBox(width: AppSpacing.s6),
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(JwIcons.check, color: AppColors.white, size: 18),
            label: Text(i18n().action_done, style: TextStyle(color: AppColors.white, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
