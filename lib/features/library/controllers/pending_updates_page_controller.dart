import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/media_repository.dart';
import 'package:everary/data/repositories/publication_repository.dart';

/// Contrôleur de l'onglet « Mises à jour en attente » de la bibliothèque.
/// Expose [isLoading] et [mixedItems] (publications + médias) au widget.
class PendingUpdatesPageController extends ChangeNotifier {
  bool isLoading = true;
  List<dynamic> mixedItems = [];

  bool _disposed = false;
  bool _checkingMedia = false;
  bool _updatingAll = false;

  PendingUpdatesPageController() {
    load();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Charge les publications et médias téléchargés qui ont une mise à jour.
  // ⚠️ À ADAPTER si besoin : les deux méthodes de repository ci-dessous
  // (getAllDownloadedPublications / getAllDownloadedMedias) sont déduites,
  // je n'ai pas vu ces classes. Utilise les méthodes équivalentes de ton projet.
  Future<void> load() async {
    isLoading = true;
    notifyListeners();

    // On accepte aussi un notifier déjà à true (vérification API faite ailleurs)
    final pubs = PublicationRepository()
        .getAllDownloadedPublications()
        .where((p) => p.hasUpdateNotifier.value || p.hasUpdate())
        .toList();

    final medias = MediaRepository()
        .getAllDownloadedMedias()
        .where((m) => m.updateAvailable) // notifier || hasUpdate()
        .toList();

    for (final p in pubs) {
      p.hasUpdateNotifier.value = true;
    }
    for (final m in medias) {
      m.hasUpdateNotifier.value = true;
    }

    mixedItems = [...pubs, ...medias];
    isLoading = false;
    notifyListeners();
  }

  /// Recharge toute la liste (publications + médias).
  /// Appelé de l'extérieur (page bibliothèque, pull-to-refresh, fin d'une MAJ…).
  Future<void> refreshData() async {
    await load();
    await checkMediaUpdates();
  }

  /// Recherche des MAJ des médias téléchargés (appelé en arrivant sur la page).
  /// 1) Déduction rapide via les dates (hasUpdate()), sans réseau.
  /// 2) Vérification en ligne auprès de l'API (JwApi.checkMediaUpdate) pour chaque média,
  ///    4 en parallèle, sans dialog (vérification de connexion silencieuse).
  /// Ne fait JAMAIS redescendre un notifier à false pour un média déjà détecté.
  Future<void> checkMediaUpdates() async {
    if (_checkingMedia) return;
    _checkingMedia = true;

    try {
      final medias = MediaRepository().getAllDownloadedMedias();
      if (medias.isEmpty) return;

      final known = mixedItems.whereType<Media>().toSet();

      void markFound(Media m) {
        if (!m.hasUpdateNotifier.value) m.hasUpdateNotifier.value = true;
        if (known.add(m)) {
          mixedItems = [...mixedItems, m];
          notifyListeners();
        }
      }

      // 1) Déduction par les dates
      for (final m in medias) {
        if (m.hasUpdate()) markFound(m);
      }

      // 2) Vérification sur internet (silencieuse : pas de context => aucun dialog)
      if (!await hasInternetConnection()) return;

      var next = 0;
      Future<void> worker() async {
        while (!_disposed && next < medias.length) {
          final m = medias[next++];
          if (m.isDownloadingNotifier.value) continue;
          try {
            await JwApi.checkMediaUpdate(m); // met à jour hasUpdateNotifier / remoteFiles / fileUrl
            m.updateChecked = true;
          } catch (_) {}
          if (m.updateAvailable) markFound(m);
        }
      }

      await Future.wait(List.generate(4, (_) => worker()));
    } finally {
      _checkingMedia = false;
    }
  }

  /// Met tout à jour avec UNE SEULE vérification de connexion (un seul dialog),
  /// et au plus [maxConcurrent] mises à jour en parallèle.
  ///
  /// Retourne :
  /// - `true`  : des mises à jour ont été lancées et terminées
  /// - `false` : rien à mettre à jour (tout est à jour)
  /// - `null`  : abandon (pas de connexion, refus du dialog, déjà en cours)
  Future<bool?> updateAll(BuildContext context, {int maxConcurrent = 3}) async {
    if (_updatingAll) return null;

    final pubs = mixedItems
        .whereType<Publication>()
        .where((p) => p.hasUpdateNotifier.value && !p.isDownloadingNotifier.value)
        .toList();
    final medias = mixedItems
        .whereType<Media>()
        .where((m) => m.hasUpdateNotifier.value && !m.isDownloadingNotifier.value)
        .toList();
    if (pubs.isEmpty && medias.isEmpty) return false;

    // Une seule vérification => un seul dialog (hors connexion / données mobiles)
    if (!await hasInternetConnection(context: context, type: 'download')) return null;
    if (!context.mounted) return null;

    _updatingAll = true;
    try {
      final tasks = <Future<void> Function()>[
        for (final p in pubs)
          () => p.update(context, skipConnectionCheck: true),
        for (final m in medias) () => _updateMedia(context, m),
      ];

      var next = 0;
      Future<void> worker() async {
        while (next < tasks.length) {
          final task = tasks[next++];
          try {
            await task();
          } catch (_) {}
        }
      }

      await Future.wait(List.generate(maxConcurrent, (_) => worker()));
      return true;
    } finally {
      _updatingAll = false;
    }
  }

  /// Mise à jour d'un média DÉJÀ téléchargé : on passe par Media.update (qui utilise
  /// remoteFiles / remoteFileIndex), pas par download() qui sort si le média est déjà téléchargé.
  Future<void> _updateMedia(BuildContext context, Media media) async {
    await media.update(context);
  }
}