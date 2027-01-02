import 'package:material_ui/material_ui.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/models/media/media_language.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/video_actions.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

class VideoItemsController extends ChangeNotifier {
  final MediaCategory initialCategory;

  MediaCategory? _category;
  MediaCategory? get category => _category;

  MediaLanguage? _language;
  MediaLanguage? get language => _language;

  List<MediaCategory> _subcategories = [];

  // Cache mémoire des objets Media (rempli progressivement, rangée par rangée)
  final Map<String, Media> _allMediaItems = {};

  /// Incrémenté à chaque fois que de nouveaux médias arrivent en cache.
  /// Seules les rangées écoutent ce notifier : la page entière n'est plus
  /// reconstruite pendant le chargement.
  final ValueNotifier<int> mediaTick = ValueNotifier<int>(0);

  /// Clés des rangées dont le téléchargement groupé est en cours.
  final ValueNotifier<Set<String>> downloadingRows = ValueNotifier<Set<String>>({});
  final Map<String, bool> _cancelRequested = {};
  final Map<String, List<Video>> _activeDownloads = {};

  List<MediaCategory> _filteredVideos = [];
  List<MediaCategory> get filteredVideos => _filteredVideos;

  final Map<String, List<String>> _filteredMediaMap = {};
  Map<String, List<String>> get filteredMediaMap => _filteredMediaMap;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  String _currentQuery = "";
  String get currentQuery => _currentQuery;

  int _loadToken = 0; // invalide un chargement obsolète (changement de langue)
  bool _disposed = false;
  Future<void>? _mediaLoading;

  VideoItemsController({required this.initialCategory});

  @override
  void dispose() {
    _disposed = true;
    mediaTick.dispose();
    downloadingRows.dispose();
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  bool _isStale(int token) => _disposed || token != _loadToken;

  Future<void> loadItems({String? symbol}) async {
    final int token = ++_loadToken;
    _isLoading = true;
    notifyListeners();

    try {
      symbol ??= initialCategory.languageSymbol;
      final db = MediatorDatabase();

      // 1. Langue
      final langRows = await db.database.query(
        MediatorDatabase.tableLanguage,
        where: 'Symbol = ?',
        whereArgs: [symbol],
        limit: 1,
      );
      if (_isStale(token)) return;

      if (langRows.isEmpty) {
        // Avant : return silencieux => loading infini
        _subcategories = [];
        _filteredVideos = [];
        _isLoading = false;
        notifyListeners();
        return;
      }
      _language = MediaLanguage.fromMap(langRows.first);

      // 2. Catégorie racine (sans recharger tout l'arbre)
      final catRows = await db.database.query(
        MediatorDatabase.tableCategory,
        where: 'Key = ? AND LanguageSymbol = ?',
        whereArgs: [initialCategory.key, symbol],
        limit: 1,
      );
      if (_isStale(token)) return;

      if (catRows.isNotEmpty) {
        final row = catRows.first;
        _category = MediaCategory.fromMap(
          row,
          images: null,
          mediaIds: const [],
          subCategories: const [],
        );
        // 3. Sous-catégories : UNE seule fois (avant : chargées 2 fois)
        _subcategories = await db.loadSubcategories(row['CategoryId'] as String);
      } else {
        _category = null;
        _subcategories = [];
      }
      if (_isStale(token)) return;

      _allMediaItems.clear();
      _filteredMediaMap.clear();
      _currentQuery = '';
      _filteredVideos = List.from(_subcategories);

      // 4. On affiche TOUT DE SUITE les titres des rangées
      _isLoading = false;
      notifyListeners();

      // 5. Les médias arrivent en arrière-plan, rangée par rangée
      _mediaLoading = _loadMediasProgressively(token);
    } catch (e, s) {
      debugPrint('VideoItemsController.loadItems error: $e\n$s');
      if (!_isStale(token)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadMediasProgressively(int token) async {
    try {
      for (final sub in _subcategories) {
        if (_isStale(token)) return;
        await _ensureMedias(sub.mediaIds);
        if (_isStale(token)) return;
        mediaTick.value++;
        // Laisse l'UI dessiner la rangée avant de charger la suivante
        await Future.delayed(Duration.zero);
      }
    } catch (e, s) {
      debugPrint('VideoItemsController._loadMediasProgressively error: $e\n$s');
    }
  }

  /// Charge uniquement les médias absents du cache.
  Future<void> _ensureMedias(List<String> ids) async {
    final missing = ids.where((id) => !_allMediaItems.containsKey(id)).toList();
    if (missing.isEmpty) return;

    final fetched = await MediatorDatabase().getMediaItemsByIds(missing);
    for (final media in fetched) {
      final id = media.mediaId;
      if (id != null) _allMediaItems[id] = media;
    }
  }

  Future<void> _waitForAllMedias() async {
    final loading = _mediaLoading;
    if (loading != null) await loading;
  }

  // Récupération synchrone depuis le cache mémoire
  Media? getMediaFromCache(String id) => _allMediaItems[id];

  bool hasAllMedias(List<String> ids) => ids.every(_allMediaItems.containsKey);

  List<Media> getMediasFromCache(List<String> ids) =>
      ids.map((id) => _allMediaItems[id]).whereType<Media>().toList();

  Future<void> filterVideos(String query) async {
    _currentQuery = query;
    _filteredMediaMap.clear();

    if (query.isEmpty) {
      _filteredVideos = List.from(_subcategories);
      notifyListeners();
      return;
    }

    // La recherche porte sur les titres : il faut que tout soit chargé
    await _waitForAllMedias();
    if (_disposed || query != _currentQuery) return; // une saisie plus récente existe

    final normalizedQuery = normalize(query);
    final List<MediaCategory> result = [];

    for (final subCategory in _subcategories) {
      final List<String> matchingIds = [];

      for (final id in subCategory.mediaIds) {
        final media = _allMediaItems[id];
        if (media != null && normalize(media.title).contains(normalizedQuery)) {
          matchingIds.add(id);
        }
      }

      if (matchingIds.isNotEmpty) {
        _filteredMediaMap[subCategory.key] = matchingIds;
        result.add(subCategory);
      }
    }

    _filteredVideos = result;
    notifyListeners();
  }

  void _setRowDownloading(String rowKey, bool value) {
    if (_disposed) return;
    final set = Set<String>.from(downloadingRows.value);
    value ? set.add(rowKey) : set.remove(rowKey);
    downloadingRows.value = set;
  }

  /// Demande la résolution (dialog), puis télécharge toute la rangée sans rien afficher.
  Future<void> downloadAllVideo(BuildContext context, String rowKey, List<String> mediaIds) async {
    if (downloadingRows.value.contains(rowKey)) return;
    if (!await hasInternetConnection(context: context, type: 'download')) return;
    if (!context.mounted) return;

    // Dialog de choix de la résolution (une seule fois pour toute la rangée)
    final List<Map<String, String>> resolutions = [
      {'label': '240p'}, {'label': '360p'}, {'label': '480p'}, {'label': '720p'},
    ];
    final int? resolutionIndex = await showVideoDownloadDialog(context, resolutions);
    if (resolutionIndex == null || !context.mounted) return;

    // Attention : le dialog trie la liste sur place, l'index se lit donc dans la liste triée
    final String chosenLabel = resolutions[resolutionIndex]['label'] ?? '';
    final int chosenHeight =
        int.tryParse(RegExp(r'\d+').firstMatch(chosenLabel)?.group(0) ?? '') ?? 720;

    _cancelRequested[rowKey] = false;
    _setRowDownloading(rowKey, true);

    List<Video> videos = [];
    try {
      await _ensureMedias(mediaIds);
      videos = getMediasFromCache(mediaIds)
          .whereType<Video>()
          .where((v) => !v.isDownloadedNotifier.value)
          .toList();
      _activeDownloads[rowKey] = videos;

      // Pas de notification / message par fichier
      for (final v in videos) {
        v.silentDownload = true;
      }

      for (final v in videos) {
        if (_disposed || !context.mounted || _cancelRequested[rowKey] == true) break;
        await v.downloadBest(
          context,
          preferredHeight: chosenHeight,
          isCancelled: () => _cancelRequested[rowKey] == true,
        );
      }
    } catch (e, s) {
      debugPrint('VideoItemsController.downloadAllVideo error: $e\n$s');
    } finally {
      for (final v in videos) {
        v.silentDownload = false;
      }
      final wasCancelled = _cancelRequested[rowKey] == true;
      _activeDownloads.remove(rowKey);
      _cancelRequested.remove(rowKey);
      _setRowDownloading(rowKey, false);

      if (!wasCancelled && !_disposed) {
        showBottomMessage(i18n().message_download_complete);
      }
    }
  }

  /// Vrai si toutes les vidéos de la rangée sont chargées ET téléchargées.
  bool areAllDownloaded(List<String> ids) {
    if (ids.isEmpty || !hasAllMedias(ids)) return false;
    return ids.every((id) {
      final m = _allMediaItems[id];
      return m is Video && m.isDownloadedNotifier.value;
    });
  }

  /// À écouter pour savoir quand l'icône de la rangée doit changer
  /// (arrivée des médias, début/fin de téléchargement, téléchargement/suppression d'une vidéo).
  Listenable rowStateListenable(List<String> ids) {
    return Listenable.merge([
      mediaTick,
      downloadingRows,
      ...getMediasFromCache(ids).whereType<Video>().map((v) => v.isDownloadedNotifier),
    ]);
  }

  /// Supprime toutes les vidéos téléchargées de la rangée (sans message par vidéo).
  Future<void> removeAllVideo(BuildContext context, String rowKey, List<String> mediaIds) async {
    if (downloadingRows.value.contains(rowKey)) return;
    await _ensureMedias(mediaIds);
    if (!context.mounted) return;

    final videos = getMediasFromCache(mediaIds)
        .whereType<Video>()
        .where((v) => v.isDownloadedNotifier.value)
        .toList();

    for (final v in videos) {
      await v.remove(context, silent: true);
    }
  }

  /// Annule la vidéo en cours et empêche le lancement des suivantes.
  Future<void> cancelDownloadAll(BuildContext context, String rowKey) async {
    _cancelRequested[rowKey] = true;
    for (final v in List<Video>.from(_activeDownloads[rowKey] ?? const [])) {
      if (v.isDownloadingNotifier.value) {
        await v.cancelDownload(context);
      }
    }
    if (!_disposed) showBottomMessage(i18n().message_download_cancel);
  }

  void _playMedia(BuildContext context, List<Media> medias) {
    if (medias.isNotEmpty) {
      medias.first.showPlayer(context, medias: medias, playNow: true);
    }
  }

  Future<void> playMediaSequentially(BuildContext context, List<String> mediaIds) async {
    await _ensureMedias(mediaIds);
    if (!context.mounted) return;
    _playMedia(context, getMediasFromCache(mediaIds));
  }

  Future<void> playMediaRandomly(BuildContext context, List<String> mediaIds) async {
    await _ensureMedias(mediaIds);
    if (!context.mounted) return;
    final medias = getMediasFromCache(mediaIds)..shuffle();
    _playMedia(context, medias);
  }

  Future<void> playAllMediaRandomly(BuildContext context) async {
    await _waitForAllMedias();
    if (!context.mounted) return;
    final medias = _allMediaItems.values.toList()..shuffle();
    _playMedia(context, medias);
  }

  void showLanguageSelection(BuildContext context) async {
    final language = await showLanguageDialog(
      context,
      firstSelectedLanguage: _language?.symbol,
      type: 'medias',
    );
    if (language != null) {
      final languageSymbol = language['Symbol'] as String;
      if (languageSymbol != _language?.symbol) {
        loadItems(symbol: languageSymbol);
        if (await JwApi.isLibraryUpdateAvailable(languageSymbol)) {
          JwApi.updateLibrary(languageSymbol).then((_) => loadItems(symbol: languageSymbol));
        }
      }
    }
  }

  void setIsSearching(bool value) {
    _isSearching = value;
    notifyListeners();
  }
}