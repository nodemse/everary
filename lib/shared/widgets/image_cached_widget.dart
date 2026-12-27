import 'package:everary/core/api/web_proxy.dart';
import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/models/tile.dart';

class ImageCachedWidget extends StatefulWidget {
  final String? imageUrl;
  final IconData? icon;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final bool animation;

  const ImageCachedWidget({
    super.key,
    required this.imageUrl,
    this.icon,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.animation = true,
  });

  @override
  State<ImageCachedWidget> createState() => _ImageCachedWidgetState();
}

class _ImageCachedWidgetState extends State<ImageCachedWidget> {
  late Future<Tile?> _imageFuture;
  /// Image déjà en cache (lecture synchrone) : affichée dès la première frame, sans placeholder.
  Tile? _cachedTile;
  int? _cacheW;
  int? _cacheH;

  /// Nouvelles tentatives : un Image.file qui échoue (fichier pas encore écrit, téléchargement
  /// raté…) ne se relance jamais seul, l'image restait vide jusqu'au prochain rebuild complet.
  static const int _maxRetries = 4;
  int _retryCount = 0;
  Timer? _retryTimer;
  /// Dernier fichier affiché (cache synchrone ou téléchargé) : celui à vider en cas d'erreur.
  File? _lastFile;

  bool _listening = false;

  @override
  void dispose() {
    _retryTimer?.cancel();
    _stopListening();
    super.dispose();
  }

  void _startListening() {
    if (_listening) return;
    _listening = true;
    TilesCacheDatabase().revision.addListener(_onCacheChanged);
  }

  void _stopListening() {
    if (!_listening) return;
    _listening = false;
    TilesCacheDatabase().revision.removeListener(_onCacheChanged);
  }

  /// Une image vient d'arriver dans le cache : si c'est la nôtre, on l'affiche tout de suite.
  void _onCacheChanged() {
    if (!mounted) return;
    final tile = TilesCacheDatabase().getCachedImage(widget.imageUrl);
    if (tile == null) return;
    _stopListening();
    _retryTimer?.cancel();
    setState(() {
      _cachedTile = tile;
      _imageFuture = Future<Tile?>.value(tile);
    });
  }

  @override
  void initState() {
    super.initState();
    _loadImage();
    // ✅ PAS de MediaQuery ici
  }

  // ✅ didChangeDependencies est appelé après initState et à chaque fois
  //    qu'une dépendance InheritedWidget change (MediaQuery, Theme…)
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _computeCacheDimensions();
  }

  @override
  void didUpdateWidget(covariant ImageCachedWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.width != oldWidget.width || widget.height != oldWidget.height) {
      _computeCacheDimensions();
    }
    if (widget.imageUrl != oldWidget.imageUrl) {
      _retryTimer?.cancel();
      _retryCount = 0;
      _loadImage();
    }
  }

  void _computeCacheDimensions() {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    _cacheW = null;
    _cacheH = _toCache(widget.height, pixelRatio);
  }

  static int? _toCache(double? dim, double pixelRatio) {
    if (dim == null || !dim.isFinite || dim <= 0) return null;
    return (dim * pixelRatio).round();
  }

  void _loadImage() {
    final url = widget.imageUrl;
    if (url == null || url.isEmpty) {
      _stopListening();
      _cachedTile = null;
      _imageFuture = Future.value(null);
      return;
    }
    _cachedTile = TilesCacheDatabase().getCachedImage(url);
    // Pas encore en cache : on écoute le cache pour s'afficher dès que le fichier arrive
    if (_cachedTile == null && url.startsWith('https')) {
      _startListening();
    } else {
      _stopListening();
    }
    final Future<Tile?> future = _cachedTile != null
        ? Future<Tile?>.value(_cachedTile)
        : TilesCacheDatabase().getOrDownloadImage(url);
    _imageFuture = future;

    // Téléchargement raté (réseau…) : on réessaie un peu plus tard
    future.then((tile) {
      if (tile == null && mounted && identical(_imageFuture, future)) _scheduleRetry();
    });
  }

  /// Relance le chargement après un délai croissant (0,5 s, 1 s, 2 s, 4 s).
  void _scheduleRetry() {
    if (_retryCount >= _maxRetries || (_retryTimer?.isActive ?? false)) return;
    final delay = Duration(milliseconds: 500 * (1 << _retryCount));
    _retryCount++;
    _retryTimer = Timer(delay, () async {
      if (!mounted) return;
      final url = widget.imageUrl;
      final file = _lastFile;

      // Fichier du cache absent ou vide : on l'oublie pour forcer un nouveau téléchargement
      if (url != null && url.startsWith('https') && file != null && !_isUsable(file)) {
        await TilesCacheDatabase().removeImage(file.uri.pathSegments.last);
      }
      // Vide le cache d'images de Flutter pour ce fichier, sinon l'erreur est resservie
      if (file != null) {
        await FileImage(file).evict();
        if (_cacheH != null || _cacheW != null) {
          await ResizeImage(FileImage(file), width: _cacheW, height: _cacheH).evict();
        }
      }
      if (!mounted) return;
      setState(_loadImage);
    });
  }

  static bool _isUsable(File file) {
    try {
      return file.existsSync() && file.lengthSync() > 0;
    } catch (_) {
      return false;
    }
  }

  Widget _errorBuilder(BuildContext context, Object error, StackTrace? stackTrace) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scheduleRetry();
    });
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() => CoverPlaceholder(
        icon: widget.icon,
        alignment: widget.alignment,
        width: (widget.width?.isFinite == true) ? widget.width : null,
        height: (widget.height?.isFinite == true) ? widget.height : null,
      );

  Widget _frameBuilder(BuildContext context, Widget child, int? frame, bool wasLoaded) {
    if (wasLoaded || frame != null) return child;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: _buildPlaceholder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Tile?>(
      future: _imageFuture,
      initialData: _cachedTile,
      builder: (context, snapshot) {
        final file = snapshot.data?.file;
        final url = widget.imageUrl;
        if (file != null) _lastFile = file;
        final bool ready = snapshot.connectionState == ConnectionState.done || _cachedTile != null;

        // 1. Si le futur n'est pas fini ou si on n'a ni fichier (mobile) ni URL (web valide)
        if (!ready || (isWeb() ? url == null : file == null)) {
          if (!widget.animation) {
            return SizedBox(width: widget.width, height: widget.height);
          }
          return SizedBox(
            width: widget.width,
            height: widget.height,
            child: _buildPlaceholder(),
          );
        }

        // 2. Affichage selon la plateforme
        if (isWeb()) {
          return Image.network(
            proxiedUrl(Uri.parse(url!)) ?? url!,
            key: ValueKey(_retryCount),
            errorBuilder: _errorBuilder,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            alignment: widget.alignment,
            cacheWidth: _cacheW,
            cacheHeight: _cacheH,
            filterQuality: FilterQuality.low,
            frameBuilder: widget.animation ? _frameBuilder : null,
          );
        } else {
          return Image.file(
            file!, // file est garanti non-nul ici grâce au check du dessus
            key: ValueKey(_retryCount),
            errorBuilder: _errorBuilder,
            width: widget.width,
            height: widget.height,
            fit: widget.fit,
            alignment: widget.alignment,
            cacheWidth: _cacheW,
            cacheHeight: _cacheH,
            filterQuality: FilterQuality.low,
            frameBuilder: widget.animation ? _frameBuilder : null,
          );
        }
      },
    );
  }
}

/// Vignette sans image : le même carré gris et la même taille d'icône partout dans l'application.
class CoverPlaceholder extends StatelessWidget {
  final IconData? icon;
  final Alignment alignment;
  final double? width;
  final double? height;

  const CoverPlaceholder({super.key, required this.icon, this.alignment = Alignment.center, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: AppColors.coverPlaceholder,
      // L'icône suit la taille réellement affichée : la moitié du plus petit côté
      child: icon == null
          ? null
          : FittedBox(
              alignment: alignment,
              child: SizedBox.square(dimension: 200, child: Center(child: Icon(icon, size: 100, color: AppColors.white))),
            ),
    );
  }
}
