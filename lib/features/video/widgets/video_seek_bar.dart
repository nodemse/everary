
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';

import 'package:everary/core/ui/app_dimens.dart';

/// Barre de progression pensée pour le tactile ET la souris :
/// - zone de toucher de 44 px de haut (au lieu de ~16 px) ;
/// - un appui n'importe où sur la barre déplace la lecture ;
/// - on peut faire glisser depuis n'importe où sur la barre, pas seulement depuis le curseur ;
/// - la barre et le curseur grossissent pendant l'interaction (et au survol sur PC) ;
/// - une bulle affiche l'instant visé (au glissement, et au survol sur PC).
class VideoSeekBar extends StatefulWidget {
  final double value;
  final double max;
  final Color activeColor;
  final ValueChanged<double> onSeekStart;
  final ValueChanged<double> onSeekUpdate;
  final ValueChanged<double> onSeekEnd;

  const VideoSeekBar({super.key, 
    required this.value,
    required this.max,
    required this.activeColor,
    required this.onSeekStart,
    required this.onSeekUpdate,
    required this.onSeekEnd,
  });

  @override
  State<VideoSeekBar> createState() => _VideoSeekBarState();
}

class _VideoSeekBarState extends State<VideoSeekBar> {
  static const double _height = 30; // zone de toucher
  static const double _pad = 10; // marge latérale (le curseur ne sort jamais de l'écran)

  bool _dragging = false;
  bool _hovering = false;
  double _dragValue = 0;
  double _hoverValue = 0;

  double _valueAt(double dx, double usableWidth) {
    if (usableWidth <= 0 || widget.max <= 0) return 0;
    return ((dx - _pad) / usableWidth).clamp(0.0, 1.0) * widget.max;
  }

  String _fmt(double seconds) {
    final d = Duration(seconds: seconds.round());
    final String s = (d.inSeconds % 60).toString().padLeft(2, '0');
    if (d.inHours > 0) return '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:$s';
    return '${d.inMinutes}:$s';
  }

  void _tap(double v) {
    widget.onSeekStart(v);
    widget.onSeekUpdate(v);
    widget.onSeekEnd(v);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final double width = constraints.maxWidth;
      final double usable = (width - 2 * _pad).clamp(1.0, double.infinity);

      final bool active = _dragging || _hovering;
      final double shown = _dragging ? _dragValue : widget.value.clamp(0.0, widget.max);
      final double fraction = widget.max <= 0 ? 0 : (shown / widget.max).clamp(0.0, 1.0);

      final double trackHeight = active ? 7 : 3.5;
      final double thumbRadius = _dragging ? 11 : (_hovering ? 9 : 6);
      final double thumbX = _pad + fraction * usable;

      final double bubbleValue = _dragging ? _dragValue : _hoverValue;
      final double bubbleX = (_pad + (bubbleValue / (widget.max <= 0 ? 1 : widget.max)) * usable - 30)
          .clamp(0.0, (width - 60).clamp(0.0, double.infinity));

      return MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        onHover: (e) => setState(() => _hoverValue = _valueAt(e.localPosition.dx, usable)),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _tap(_valueAt(d.localPosition.dx, usable)),
          onHorizontalDragStart: (d) {
            final v = _valueAt(d.localPosition.dx, usable);
            setState(() {
              _dragging = true;
              _dragValue = v;
            });
            widget.onSeekStart(v);
            widget.onSeekUpdate(v);
          },
          onHorizontalDragUpdate: (d) {
            final v = _valueAt(d.localPosition.dx, usable);
            setState(() => _dragValue = v);
            widget.onSeekUpdate(v);
          },
          onHorizontalDragEnd: (_) {
            final v = _dragValue;
            setState(() => _dragging = false);
            widget.onSeekEnd(v);
          },
          onHorizontalDragCancel: () {
            if (!_dragging) return;
            final v = _dragValue;
            setState(() => _dragging = false);
            widget.onSeekEnd(v);
          },
          child: SizedBox(
            height: _height,
            width: width,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Piste
                Positioned(
                  left: _pad,
                  right: _pad,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      height: trackHeight,
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(trackHeight),
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: fraction,
                        child: Container(
                          decoration: BoxDecoration(
                            color: widget.activeColor,
                            borderRadius: BorderRadius.circular(trackHeight),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Curseur
                AnimatedPositioned(
                  duration: _dragging ? Duration.zero : const Duration(milliseconds: 120),
                  left: thumbX - thumbRadius,
                  top: _height / 2 - thumbRadius,
                  width: thumbRadius * 2,
                  height: thumbRadius * 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.activeColor,
                      shape: BoxShape.circle,
                      boxShadow: const [BoxShadow(color: AppColors.grey111111, blurRadius: 4)],
                    ),
                  ),
                ),
                // Bulle de temps
                if (active)
                  Positioned(
                    left: bubbleX,
                    top: -30,
                    width: 60,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.black.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(AppRadius.r6),
                          ),
                          child: Text(
                            _fmt(bubbleValue),
                            style: const TextStyle(color: AppColors.white, fontSize: 13),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
