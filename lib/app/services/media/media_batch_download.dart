import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Lance le téléchargement d'un média (peut rendre la main avant la fin).
typedef BatchStarter = Future<void> Function(BuildContext context);

class BatchItem {
  final Media media;

  /// Taille attendue en octets (0 = inconnue).
  final int size;
  final BatchStarter start;

  const BatchItem({required this.media, required this.size, required this.start});
}

/// Téléchargement groupé (tous les audios / toutes les vidéos d'une publication).
///
/// - une seule progression globale pondérée par la taille des fichiers
/// - annulation : stoppe le(s) téléchargement(s) en cours ET ceux pas encore démarrés
///   (les fichiers déjà terminés sont conservés)
/// - survit à la fermeture du dialog : [active] permet de le retrouver à la réouverture
class MediaBatchDownload extends ChangeNotifier {
  static final Map<String, MediaBatchDownload> _active = {};

  static MediaBatchDownload? active(String key) => _active[key];

  final String key;
  final List<BatchItem> items;
  final int concurrency;

  /// Texte libre (ex. la résolution choisie).
  final String? label;

  bool _running = false;
  bool _cancelled = false;

  MediaBatchDownload({
    required this.key,
    required this.items,
    this.concurrency = 1,
    this.label,
  });

  bool get isRunning => _running;
  bool get isCancelled => _cancelled;

  // ─── Progression ───────────────────────────────────────────────────────────

  static double _fraction(Media m) {
    if (m.isDownloadedNotifier.value) return 1.0;
    if (m.isDownloadingNotifier.value) return m.progressNotifier.value.clamp(0.0, 1.0).toDouble();
    return 0.0;
  }

  bool get _useSizes => items.isNotEmpty && items.every((i) => i.size > 0);

  int get totalSize => items.fold(0, (s, i) => s + i.size);

  int get downloadedSize => items.fold(0, (s, i) => s + (i.size * _fraction(i.media)).round());

  int get completedCount => items.where((i) => i.media.isDownloadedNotifier.value).length;

  /// Progression globale 0..1 sur la taille totale de tous les fichiers.
  double get progress {
    if (items.isEmpty) return 0.0;
    double total = 0, done = 0;
    for (final i in items) {
      final w = _useSizes ? i.size.toDouble() : 1.0;
      total += w;
      done += w * _fraction(i.media);
    }
    return total > 0 ? (done / total).clamp(0.0, 1.0).toDouble() : 0.0;
  }

  // ─── Cycle de vie ──────────────────────────────────────────────────────────

  void _onMediaChanged() => notifyListeners();

  void _attach() {
    for (final i in items) {
      i.media.progressNotifier.addListener(_onMediaChanged);
      i.media.isDownloadingNotifier.addListener(_onMediaChanged);
      i.media.isDownloadedNotifier.addListener(_onMediaChanged);
    }
  }

  void _detach() {
    for (final i in items) {
      i.media.progressNotifier.removeListener(_onMediaChanged);
      i.media.isDownloadingNotifier.removeListener(_onMediaChanged);
      i.media.isDownloadedNotifier.removeListener(_onMediaChanged);
    }
  }

  /// Contexte global : celui du dialog peut être fermé pendant le téléchargement.
  BuildContext _context(BuildContext fallback) {
    try {
      return GlobalKeyService.mainPageKey.currentState!.getCurrentState().context;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _waitUntilIdle(Media m) async {
    if (!m.isDownloadingNotifier.value) return;
    final completer = Completer<void>();
    void listener() {
      if (!m.isDownloadingNotifier.value && !completer.isCompleted) completer.complete();
    }

    m.isDownloadingNotifier.addListener(listener);
    await completer.future;
    m.isDownloadingNotifier.removeListener(listener);
  }

  Future<void> start(BuildContext context) async {
    if (_running) return;
    _running = true;
    _cancelled = false;
    _active[key] = this;

    for (final i in items) {
      i.media.silentDownload = true; // pas une notification par fichier
    }
    _attach();
    notifyListeners();

    try {
      if (await hasInternetConnection(context: _context(context), type: 'download')) {
        final queue = Queue<BatchItem>.from(items.where((i) => !i.media.isDownloadedNotifier.value));

        Future<void> worker() async {
          while (!_cancelled && queue.isNotEmpty) {
            final item = queue.removeFirst();
            final media = item.media;
            if (media.isDownloadedNotifier.value || media.isDownloadingNotifier.value) continue;

            try {
              final ctx = _context(context);
              await item.start(ctx);
              // Annulé pendant que le téléchargement démarrait
              if (_cancelled && media.isDownloadingNotifier.value) {
                await media.cancelDownload(ctx);
              }
              await _waitUntilIdle(media);
            } catch (e, stack) {
              AppLogger.logger.e('Erreur téléchargement groupé', error: e, stackTrace: stack);
            }
          }
        }

        final workers = concurrency.clamp(1, items.isEmpty ? 1 : items.length).toInt();
        await Future.wait(List.generate(workers, (_) => worker()));
      }
    } finally {
      final bool allDone = items.every((i) => i.media.isDownloadedNotifier.value);
      for (final i in items) {
        i.media.silentDownload = false;
      }
      _detach();
      _running = false;
      _active.remove(key);
      notifyListeners();

      if (_cancelled) {
        showBottomMessage(i18n().message_download_cancel);
      } else if (allDone) {
        showBottomMessage(i18n().message_download_complete);
      }
    }
  }

  /// Annule le téléchargement en cours et tous ceux qui n'ont pas encore démarré.
  Future<void> cancel(BuildContext context) async {
    if (!_running) return;
    _cancelled = true;
    final ctx = _context(context);
    for (final i in items) {
      if (i.media.isDownloadingNotifier.value) {
        await i.media.cancelDownload(ctx);
      }
    }
    notifyListeners();
  }
}
