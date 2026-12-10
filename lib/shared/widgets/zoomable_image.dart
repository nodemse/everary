import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// État de zoom d'une image, NORMALISÉ pour être identique quelle que soit la
/// taille de la fenêtre qui l'affiche (fenêtre principale ET écran secondaire).
///
/// - [scale] : 1 = image entière visible ; 2 = zoom ×2, etc.
/// - [cx], [cy] : point de l'image (0..1 sur chaque axe) affiché au centre de la fenêtre.
@immutable
class ImageViewState {
  final double scale;
  final double cx;
  final double cy;

  const ImageViewState({this.scale = 1.0, this.cx = 0.5, this.cy = 0.5});

  static const ImageViewState identity = ImageViewState();

  @override
  bool operator ==(Object other) =>
      other is ImageViewState && other.scale == scale && other.cx == cx && other.cy == cy;

  @override
  int get hashCode => Object.hash(scale, cx, cy);
}

/// Image avec zoom / déplacement.
///
/// - [interactive] = true  : molette = zoom (autour du curseur), glisser (clic gauche) = déplacer.
/// - [interactive] = false : affichage seul, l'image suit [state] (écran secondaire).
///
/// Les deux fenêtres partagent le même [state] : ce qui est fait dans la fenêtre
/// principale est reproduit à l'identique sur l'écran secondaire.
class ZoomableImage extends StatefulWidget {
  final ImageProvider provider;
  final ValueNotifier<ImageViewState> state;
  final bool interactive;

  /// Faux pour les pages voisines d'une galerie : elles restent à l'échelle 1
  /// au lieu de suivre le zoom de la page courante.
  final bool active;
  final VoidCallback? onTap;
  final Widget? loading;

  const ZoomableImage({
    super.key,
    required this.provider,
    required this.state,
    this.interactive = true,
    this.active = true,
    this.onTap,
    this.loading,
  });

  @override
  State<ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<ZoomableImage> {
  static const double _maxScale = 8.0;

  ImageStream? _stream;
  ImageStreamListener? _listener;
  double? _aspect; // largeur / hauteur de l'image

  Size _viewport = Size.zero;
  Size _contained = Size.zero; // taille de l'image entière ajustée à la fenêtre

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(ZoomableImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.provider != widget.provider) {
      _aspect = null;
      _resolve();
    }
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  void _resolve() {
    final stream = widget.provider.resolve(createLocalImageConfiguration(context));
    if (_stream != null && stream.key == _stream!.key) return;

    _stopListening();
    _stream = stream;
    _listener = ImageStreamListener(
      (info, _) {
        if (!mounted) return;
        final h = info.image.height;
        if (h == 0) return;
        setState(() => _aspect = info.image.width / h);
      },
      onError: (_, __) {},
    );
    stream.addListener(_listener!);
  }

  void _stopListening() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  Size _containedSize(Size v, double aspect) {
    if (v.width <= 0 || v.height <= 0) return Size.zero;
    return v.width / v.height > aspect
        ? Size(v.height * aspect, v.height)
        : Size(v.width, v.width / aspect);
  }

  /// Applique un état en gardant l'image dans la fenêtre (pas de vide autour
  /// quand l'image est zoomée).
  void _apply(double scale, double cx, double cy) {
    final c = _contained;
    final v = _viewport;
    if (c.isEmpty) return;

    double clampAxis(double center, double viewportExtent, double containedExtent) {
      final visible = viewportExtent / (scale * containedExtent);
      if (visible >= 1) return 0.5;
      final half = visible / 2;
      return center.clamp(half, 1 - half).toDouble();
    }

    widget.state.value = ImageViewState(
      scale: scale,
      cx: clampAxis(cx, v.width, c.width),
      cy: clampAxis(cy, v.height, c.height),
    );
  }

  /// Molette : zoom centré sur le curseur (le point sous la souris ne bouge pas).
  void _onWheel(PointerScrollEvent e) {
    if (!widget.active || _contained.isEmpty) return;

    final st = widget.state.value;
    final newScale = (st.scale * math.exp(-e.scrollDelta.dy * 0.0015)).clamp(1.0, _maxScale).toDouble();
    if (newScale == st.scale) return;

    final p = e.localPosition;
    final c = _contained;
    final v = _viewport;

    final dx = p.dx - v.width / 2;
    final dy = p.dy - v.height / 2;

    // Point de l'image sous le curseur avant le zoom
    final u = st.cx + dx / (st.scale * c.width);
    final w = st.cy + dy / (st.scale * c.height);

    // Nouveau centre pour que ce même point reste sous le curseur
    _apply(newScale, u - dx / (newScale * c.width), w - dy / (newScale * c.height));
  }

  /// Glisser avec le clic gauche : déplace l'image (seulement si elle est zoomée).
  void _onMove(PointerMoveEvent e) {
    if (!widget.active || _contained.isEmpty) return;
    if (e.kind != PointerDeviceKind.mouse || (e.buttons & kPrimaryMouseButton) == 0) return;

    final st = widget.state.value;
    if (st.scale <= 1.0) return;

    final c = _contained;
    _apply(
      st.scale,
      st.cx - e.delta.dx / (st.scale * c.width),
      st.cy - e.delta.dy / (st.scale * c.height),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aspect = _aspect;
    if (aspect == null) {
      return Center(child: widget.loading ?? const SizedBox.shrink());
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = constraints.biggest;
        _contained = _containedSize(_viewport, aspect);
        final Size c = _contained;

        Widget content = ClipRect(
          child: ValueListenableBuilder<ImageViewState>(
            valueListenable: widget.state,
            builder: (context, st, _) {
              final s = widget.active ? st : ImageViewState.identity;

              // Point (cx, cy) de l'image ramené au centre de la fenêtre, puis échelle.
              final double tx = s.scale * (0.5 - s.cx) * c.width;
              final double ty = s.scale * (0.5 - s.cy) * c.height;

              return Center(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..translate(tx, ty)
                    ..scale(s.scale, s.scale, 1.0),
                  child: SizedBox(
                    width: c.width,
                    height: c.height,
                    child: Image(
                      image: widget.provider,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              );
            },
          ),
        );

        if (!widget.interactive) return content;

        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerSignal: (event) {
            if (event is PointerScrollEvent) {
              GestureBinding.instance.pointerSignalResolver.register(event, (_) => _onWheel(event));
            }
          },
          onPointerMove: _onMove,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: content,
          ),
        );
      },
    );
  }
}