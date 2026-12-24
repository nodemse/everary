import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/media_batch_download.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
// TODO: adapter le chemin si besoin
import 'package:everary/features/document/models/video_marker.dart';

/// Une vidéo + le fichier (résolution) choisi pour elle.
class _VideoPick {
  final Video video;
  final List<dynamic> files;
  final int index;
  final int size;

  const _VideoPick({required this.video, required this.files, required this.index, required this.size});
}

/// Une résolution proposée dans le menu : un seul choix pour TOUTES les vidéos.
class _ResolutionInfo {
  final String label;
  final List<_VideoPick> picks;

  const _ResolutionInfo({required this.label, required this.picks});

  int get totalFileSize => picks.fold(0, (s, p) => s + p.size);
}

class PubMediaDownloadContent extends StatefulWidget {
  final Publication pub;
  final BuildContext dialogContext;

  /// Pour une Bible : limite les médias au livre (sinon toute la publication).
  final int? bookNumber;

  const PubMediaDownloadContent({
    super.key,
    required this.pub,
    required this.dialogContext,
    this.bookNumber,
  });

  @override
  _PubMediaDownloadContentState createState() => _PubMediaDownloadContentState();
}

class _PubMediaDownloadContentState extends State<PubMediaDownloadContent> {
  // ─── Audio ─────────────────────────────────────────────────────────────────
  List<Audio> _audios = [];
  MediaBatchDownload? _audioBatch;

  // ─── Vidéo ─────────────────────────────────────────────────────────────────
  List<Video> _videos = [];
  bool _isLoadingVideos = true;
  final Map<Video, List<dynamic>> _filesByVideo = {};
  MediaBatchDownload? _videoBatch;

  // ─── Vidéos en langue des signes (remplacent la partie Audio) ──────────────
  List<Video> _signVideos = [];
  bool _isLoadingSignVideos = true;
  MediaBatchDownload? _signBatch;

  // Clés pour positionner le showMenu sous l'icône nuage (une par section vidéo)
  final GlobalKey _cloudIconKey = GlobalKey();
  final GlobalKey _signCloudIconKey = GlobalKey();

  // Icône nuage dont les résolutions sont en cours de chargement (null = aucune)
  GlobalKey? _resolvingKey;

  String get _audioKey => '${widget.pub.getUniqueKey()}|${widget.bookNumber ?? 0}|audio';
  String get _videoKey => '${widget.pub.getUniqueKey()}|${widget.bookNumber ?? 0}|video';
  String get _signKey => '${widget.pub.getUniqueKey()}|${widget.bookNumber ?? 0}|signvideo';

  bool get _isAudioDownloading => _audioBatch?.isRunning ?? false;
  bool get _isVideoDownloading => _videoBatch?.isRunning ?? false;
  bool get _isSignDownloading => _signBatch?.isRunning ?? false;
  bool get _isLoadingResolutions => _resolvingKey != null;

  /// Publication en langue des signes : on affiche « Vidéos » à la place de « Audio ».
  bool get _isSignLanguage => _signVideos.isNotEmpty;

  // ─── Cycle de vie ──────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _setAudios(widget.pub.audiosNotifier.value);

    // Un téléchargement lancé avant la fermeture du dialog continue : on le retrouve
    _audioBatch = MediaBatchDownload.active(_audioKey)?..addListener(_onChanged);
    _videoBatch = MediaBatchDownload.active(_videoKey)?..addListener(_onChanged);
    _signBatch = MediaBatchDownload.active(_signKey)?..addListener(_onChanged);

    _initAudios();
    _initSignVideos().then((_) => _initVideos());
  }

  @override
  void dispose() {
    _detachMediaListeners(_audios.cast<dynamic>());
    _detachMediaListeners(_videos.cast<dynamic>());
    _detachMediaListeners(_signVideos.cast<dynamic>());
    _audioBatch?.removeListener(_onChanged);
    _videoBatch?.removeListener(_onChanged);
    _signBatch?.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _attachMediaListeners(List<dynamic> medias) {
    for (final m in medias) {
      m.isDownloadingNotifier.addListener(_onChanged);
      m.isDownloadedNotifier.addListener(_onChanged);
    }
  }

  void _detachMediaListeners(List<dynamic> medias) {
    for (final m in medias) {
      m.isDownloadingNotifier.removeListener(_onChanged);
      m.isDownloadedNotifier.removeListener(_onChanged);
    }
  }

  // ─── Audio ─────────────────────────────────────────────────────────────────

  void _setAudios(List<Audio> all) {
    _detachMediaListeners(_audios.cast<dynamic>());
    _audios = widget.bookNumber == null
        ? List<Audio>.of(all)
        : all.where((a) => a.bookNumber == widget.bookNumber).toList();
    _attachMediaListeners(_audios.cast<dynamic>());
  }

  Future<void> _initAudios() async {
    if (widget.pub.audiosNotifier.value.isEmpty) {
      await widget.pub.fetchMedias();
      if (!mounted) return;
      setState(() => _setAudios(widget.pub.audiosNotifier.value));
    }
  }

  void _setAudioBatch(MediaBatchDownload batch) {
    _audioBatch?.removeListener(_onChanged);
    _audioBatch = batch..addListener(_onChanged);
  }

  void _startAudioDownload() {
    if (_isAudioDownloading) return;

    final pending = _audios
        .where((a) => !a.isDownloadedNotifier.value && !a.isDownloadingNotifier.value)
        .toList();
    if (pending.isEmpty) return;

    final batch = MediaBatchDownload(
      key: _audioKey,
      concurrency: 3,
      items: pending
          .map((a) => BatchItem(media: a, size: a.fileSize ?? 0, start: (ctx) => a.download(ctx)))
          .toList(),
    );

    setState(() => _setAudioBatch(batch));
    batch.start(widget.dialogContext);
  }

  /// Annule l'audio en cours et tous ceux pas encore téléchargés.
  void _cancelAudioDownload() => _audioBatch?.cancel(widget.dialogContext);

  Future<void> _deleteAudioDownload() async {
    final downloaded = _audios.where((a) => a.isDownloadedNotifier.value).toList();
    await Future.wait(downloaded.map((a) => a.remove(context, silent: true)));
    showBottomMessage(i18n().message_delete_item(i18n().pub_type_audio_programs));
    if (mounted) setState(() {});
  }

  // ─── Vidéos langue des signes : liste ──────────────────────────────────────

  Future<void> _initSignVideos() async {
    List<Video> videos = const [];
    try {
      videos = await SignLanguageRepository.getSignLanguageVideos(widget.pub, bookNumber: widget.bookNumber);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _signVideos = videos;
      _isLoadingSignVideos = false;
    });
    _attachMediaListeners(_signVideos.cast<dynamic>());
  }

  // ─── Vidéo : liste ─────────────────────────────────────────────────────────

  Future<void> _initVideos() async {
    var videos = await widget.pub.getPubVideos(bookNumber: widget.bookNumber);
    if (!mounted) return;

    // Évite les doublons : une vidéo déjà dans la section « Vidéos » (langue des signes)
    // n'est pas reproposée dans les vidéos supplémentaires
    if (_signVideos.isNotEmpty) {
      String id(Video v) => '${v.keySymbol}|${v.track}|${v.issueTagNumber}';
      final signIds = _signVideos.map(id).toSet();
      videos = videos.where((v) => !signIds.contains(id(v))).toList();
    }

    setState(() {
      _videos = videos;
      _isLoadingVideos = false;
    });
    _attachMediaListeners(_videos.cast<dynamic>());
  }

  // ─── Vidéo : résolutions (chargées au tap du nuage) ────────────────────────

  static int _resolutionNumber(String label) =>
      int.tryParse(RegExp(r'\d+').firstMatch(label)?.group(0) ?? '') ?? 0;

  /// Fichier de la vidéo pour la résolution [label] ; si elle n'existe pas pour cette vidéo,
  /// la meilleure résolution inférieure, à défaut la plus petite disponible.
  static int _pickIndex(List<dynamic> files, String label) {
    final exact = files.indexWhere((f) => f is Map && f['label'] == label);
    if (exact >= 0) return exact;

    final target = _resolutionNumber(label);
    int below = -1, belowRes = -1, above = -1, aboveRes = 1 << 30;
    for (int i = 0; i < files.length; i++) {
      final f = files[i];
      if (f is! Map) continue;
      final res = _resolutionNumber((f['label'] as String?) ?? '');
      if (res <= 0) continue;
      if (res <= target && res > belowRes) {
        below = i;
        belowRes = res;
      }
      if (res > target && res < aboveRes) {
        above = i;
        aboveRes = res;
      }
    }
    return below >= 0 ? below : above;
  }

  Future<void> _onCloudVideoTapped() async {
    final res = await _chooseResolution(_videos, _cloudIconKey);
    if (res != null && mounted) _startVideoDownload(res);
  }

  Future<void> _onCloudSignTapped() async {
    final res = await _chooseResolution(_signVideos, _signCloudIconKey);
    if (res != null && mounted) _startSignDownload(res);
  }

  /// Charge les résolutions des vidéos pas encore téléchargées de [videos], affiche le menu
  /// sous l'icône [iconKey] et renvoie la résolution choisie (null si annulé).
  Future<_ResolutionInfo?> _chooseResolution(List<Video> videos, GlobalKey iconKey) async {
    if (_isLoadingResolutions) return null;

    final pending = videos.where((v) => !v.isDownloadedNotifier.value).toList();
    if (pending.isEmpty) return null;

    // Position du menu, relevée avant tout await
    final ctx = iconKey.currentContext ?? context;
    final renderBox = ctx.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    if (!await hasInternetConnection(context: context, type: 'download')) return null;
    if (!mounted) return null;

    setState(() => _resolvingKey = iconKey);

    // Une seule fois par vidéo, en parallèle
    final missing = pending.where((v) => !_filesByVideo.containsKey(v)).toList();
    await Future.wait(missing.map((v) async {
      final naturalKey = await v.getNaturalKey();
      try {
        final files = await JwApi.fetchVideoResolutions(
          naturalKey: naturalKey,
          keySymbol: v.keySymbol,
          issueTagNumber: v.issueTagNumber,
          track: v.track,
          documentId: v.documentId,
          langId: v.mepsLanguage.languageId,
          langSymbol: v.mepsLanguage.symbol,
        );
        _filesByVideo[v] = files ?? const [];
      } catch (_) {
        _filesByVideo[v] = const [];
      }
    }));
    if (!mounted) return null;

    // Toutes les résolutions existantes, avec le total sur l'ensemble des vidéos
    final labels = <String>{};
    for (final v in pending) {
      for (final f in _filesByVideo[v] ?? const []) {
        final label = f is Map ? f['label'] as String? : null;
        if (label != null && label.isNotEmpty) labels.add(label);
      }
    }

    final options = <_ResolutionInfo>[];
    for (final label in labels) {
      final picks = <_VideoPick>[];
      for (final v in pending) {
        final files = _filesByVideo[v] ?? const [];
        final index = _pickIndex(files, label);
        if (index < 0) continue;
        picks.add(_VideoPick(
          video: v,
          files: files,
          index: index,
          size: ((files[index] as Map)['filesize'] as num?)?.toInt() ?? 0,
        ));
      }
      if (picks.isNotEmpty) options.add(_ResolutionInfo(label: label, picks: picks));
    }
    options.sort((a, b) => _resolutionNumber(a.label).compareTo(_resolutionNumber(b.label)));

    setState(() => _resolvingKey = null);

    if (options.isEmpty) {
      showBottomMessage(i18n().message_no_content);
      return null;
    }

    // Résolution choisie UNE fois : elle s'applique à toutes les vidéos
    return showMenu<_ResolutionInfo>(
      context: context,
      position: RelativeRect.fromLTRB(offset.dx, offset.dy + size.height, offset.dx + size.width, 0),
      items: options
          .map((res) => AppPopupMenuItem<_ResolutionInfo>(
                value: res,
                child: menuRow(JwIcons.cloud_arrow_down, Text('${res.label} (${formatFileSize(res.totalFileSize)})')),
              ))
          .toList(),
    );
  }

  // ─── Vidéo : téléchargement ────────────────────────────────────────────────

  void _startVideoDownload(_ResolutionInfo res) {
    if (_isVideoDownloading) return;
    final batch = _buildVideoBatch(_videoKey, res);
    _videoBatch?.removeListener(_onChanged);
    setState(() => _videoBatch = batch..addListener(_onChanged));
    batch.start(widget.dialogContext);
  }

  void _startSignDownload(_ResolutionInfo res) {
    if (_isSignDownloading) return;
    final batch = _buildVideoBatch(_signKey, res);
    _signBatch?.removeListener(_onChanged);
    setState(() => _signBatch = batch..addListener(_onChanged));
    batch.start(widget.dialogContext);
  }

  MediaBatchDownload _buildVideoBatch(String key, _ResolutionInfo res) {
    return MediaBatchDownload(
      key: key,
      concurrency: 1, // une vidéo à la fois : annuler stoppe la courante et les suivantes
      label: res.label,
      items: res.picks
          .map((p) => BatchItem(
                media: p.video,
                size: p.size,
                start: (ctx) => p.video.downloadFromFiles(ctx, p.files, p.index),
              ))
          .toList(),
    );
  }

  /// Annule la vidéo en cours et toutes celles pas encore téléchargées
  /// (les vidéos déjà terminées sont conservées).
  void _cancelVideoDownload() => _videoBatch?.cancel(widget.dialogContext);
  void _cancelSignDownload() => _signBatch?.cancel(widget.dialogContext);

  Future<void> _deleteVideos(List<Video> videos, String label) async {
    final downloaded = videos.where((v) => v.isDownloadedNotifier.value).toList();
    await Future.wait(downloaded.map((v) => v.remove(context, silent: true)));
    showBottomMessage(i18n().message_delete_item(label));
    if (mounted) setState(() {});
  }

  // ─── UI ────────────────────────────────────────────────────────────────────

  /// Loader de taille fixe : sans contrainte il prenait toute la hauteur du dialog.
  Widget _smallLoader({double size = 24}) {
    return SizedBox(
      width: size,
      height: size,
      child: getLoadingWidget(size: size, Theme.of(context).primaryColor),
    );
  }

  Widget _progressBar(double value) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s8),
      child: LinearProgressIndicator(
        value: value > 0 ? value : null,
        // Couleurs : thème de l'app (progressIndicatorTheme)
      ),
    );
  }

  String _runningText(MediaBatchDownload b) {
    final done = b.completedCount;
    final count = b.items.length;
    return b.totalSize > 0
        ? 'Téléchargement en cours : ${formatFileSize(b.downloadedSize)} / ${formatFileSize(b.totalSize)} ($done/$count)'
        : 'Téléchargement en cours : $done / $count';
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;

    final pendingAudios = _audios.where((a) => !a.isDownloadedNotifier.value).toList();
    final downloadedAudios = _audios.where((a) => a.isDownloadedNotifier.value).toList();
    final downloadedVideos = _videos.where((v) => v.isDownloadedNotifier.value).toList();
    final downloadedSignVideos = _signVideos.where((v) => v.isDownloadedNotifier.value).toList();

    final pendingAudiosSize = pendingAudios.fold<int>(0, (s, a) => s + (a.fileSize ?? 0));
    final downloadedAudiosSize = downloadedAudios.fold<int>(0, (s, a) => s + (a.fileSize ?? 0));
    final downloadedVideosSize = downloadedVideos.fold<int>(0, (s, v) => s + (v.fileSize ?? 0));
    final downloadedSignVideosSize = downloadedSignVideos.fold<int>(0, (s, v) => s + (v.fileSize ?? 0));

    // Audio masqué pour la langue des signes (et le temps de savoir si c'en est une)
    final showAudio = !_isLoadingSignVideos && !_isSignLanguage;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Titre Télécharger ──
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.s10),
            child: Text(
              i18n().action_download,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),

          // ── Audio – Télécharger ──
          if (showAudio && _isAudioDownloading && _audioBatch != null) ...[
            ListTile(
              leading: const Icon(JwIcons.headphones__simple, size: 25),
              title: Text(i18n().pub_type_audio_programs),
              subtitle: Text(_runningText(_audioBatch!), style: const TextStyle(fontWeight: FontWeight.bold)),
              trailing: IconButton(
                icon: const Icon(JwIcons.x, size: 25),
                color: primary,
                onPressed: _cancelAudioDownload,
              ),
              contentPadding: EdgeInsets.zero,
            ),
            _progressBar(_audioBatch!.progress),
          ] else if (showAudio && pendingAudios.isNotEmpty)
            ListTile(
              leading: const Icon(JwIcons.headphones__simple, size: 25),
              title: Text(i18n().pub_type_audio_programs),
              subtitle: Text(
                '${formatFilesLength(pendingAudios.length)} • ${formatFileSize(pendingAudiosSize)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              trailing: IconButton(
                icon: const Icon(JwIcons.cloud_arrow_down, size: 25),
                color: primary,
                onPressed: _startAudioDownload,
              ),
              contentPadding: EdgeInsets.zero,
            ),

          // ── Vidéos langue des signes – Télécharger (à la place de l'audio) ──
          if (_isSignLanguage)
            _buildVideoDownloadSection(
              context,
              title: _signVideosLabel,
              videos: _signVideos,
              isLoading: false,
              batch: _signBatch,
              isDownloading: _isSignDownloading,
              iconKey: _signCloudIconKey,
              onCloudTap: _onCloudSignTapped,
              onCancel: _cancelSignDownload,
            ),

          // ── Vidéo – Télécharger ──
          _buildVideoDownloadSection(
            context,
            title: i18n().label_supplemental_videos,
            videos: _videos,
            isLoading: _isLoadingVideos,
            batch: _videoBatch,
            isDownloading: _isVideoDownloading,
            iconKey: _cloudIconKey,
            onCloudTap: _onCloudVideoTapped,
            onCancel: _cancelVideoDownload,
          ),

          // ══ Section Supprimer ═════════════════════════════════════════════
          if ((showAudio && downloadedAudios.isNotEmpty) || downloadedSignVideos.isNotEmpty || downloadedVideos.isNotEmpty) ...[
            const Divider(height: 30, thickness: 1),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s10),
              child: Text(
                i18n().action_delete,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (showAudio && downloadedAudios.isNotEmpty)
              ListTile(
                leading: const Icon(JwIcons.headphones__simple, size: 25),
                title: Text(i18n().pub_type_audio_programs),
                subtitle: Text(
                  '${formatFileSize(downloadedAudiosSize)} • ${formatFilesLength(downloadedAudios.length)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: IconButton(
                  icon: Icon(JwIcons.trash, color: primary, size: 25),
                  onPressed: _deleteAudioDownload,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            if (downloadedSignVideos.isNotEmpty)
              ListTile(
                leading: const Icon(JwIcons.video, size: 25),
                title: Text(_signVideosLabel),
                subtitle: Text(
                  '${formatFileSize(downloadedSignVideosSize)} • ${formatFilesLength(downloadedSignVideos.length)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: IconButton(
                  icon: Icon(JwIcons.trash, color: primary, size: 25),
                  onPressed: () => _deleteVideos(_signVideos, _signVideosLabel),
                ),
                contentPadding: EdgeInsets.zero,
              ),
            if (downloadedVideos.isNotEmpty)
              ListTile(
                leading: const Icon(JwIcons.video, size: 25),
                title: Text(i18n().label_supplemental_videos),
                subtitle: Text(
                  '${formatFileSize(downloadedVideosSize)} • ${formatFilesLength(downloadedVideos.length)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: IconButton(
                  icon: Icon(JwIcons.trash, color: primary, size: 25),
                  onPressed: () => _deleteVideos(_videos, i18n().label_supplemental_videos),
                ),
                contentPadding: EdgeInsets.zero,
              ),
          ],
        ],
      ),
    );
  }

  // ─── Section vidéo téléchargement ─────────────────────────────────────────

  // TODO: remplacer par une clé i18n (ex. i18n().label_videos) si elle existe
  String get _signVideosLabel => 'Vidéos';

  /// Section de téléchargement d'une liste de vidéos (vidéos en langue des signes ou vidéos supplémentaires).
  Widget _buildVideoDownloadSection(
    BuildContext context, {
    required String title,
    required List<Video> videos,
    required bool isLoading,
    required MediaBatchDownload? batch,
    required bool isDownloading,
    required GlobalKey iconKey,
    required VoidCallback onCloudTap,
    required VoidCallback onCancel,
  }) {
    final primary = Theme.of(context).primaryColor;

    // Liste en cours de chargement
    if (isLoading) {
      return ListTile(
        leading: const Icon(JwIcons.video, size: 25),
        title: Text(title),
        trailing: _smallLoader(),
        contentPadding: EdgeInsets.zero,
      );
    }

    if (videos.isEmpty) return const SizedBox.shrink();

    // Téléchargement en cours : progression sur la taille totale de toutes les vidéos
    if (isDownloading && batch != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const Icon(JwIcons.video, size: 25),
            title: Text(batch.label != null ? '$title • ${batch.label}' : title),
            subtitle: Text(_runningText(batch), style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: IconButton(
              icon: Icon(JwIcons.x, color: primary, size: 25),
              onPressed: onCancel,
            ),
            contentPadding: EdgeInsets.zero,
          ),
          _progressBar(batch.progress),
        ],
      );
    }

    final pendingVideos = videos.where((v) => !v.isDownloadedNotifier.value).toList();

    // Tout est téléchargé : ça se gère dans « Supprimer »
    if (pendingVideos.isEmpty) return const SizedBox.shrink();

    // Idle : icône nuage
    return ListTile(
      leading: const Icon(JwIcons.video, size: 25),
      title: Text(title),
      subtitle: Text(
        '${pendingVideos.length} vidéo${pendingVideos.length > 1 ? 's' : ''}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      trailing: _resolvingKey == iconKey
          ? _smallLoader(size: 25)
          : IconButton(
              key: iconKey,
              icon: Icon(JwIcons.cloud_arrow_down, color: primary, size: 25),
              onPressed: onCloudTap,
            ),
      contentPadding: EdgeInsets.zero,
    );
  }
}