import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart' show HardwareKeyboard, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';

/// Enrobe une liste horizontale :
///  - sur desktop : les flèches gauche / droite n'apparaissent QUE quand la souris survole la liste,
///    la molette de la souris fait défiler la liste, et le glisser à la souris est désactivé ;
///  - ailleurs : la liste est renvoyée telle quelle (swipe tactile).
///
/// La liste doit utiliser le [ScrollController] fourni par [builder].
///
/// IMPORTANT : l'état des flèches (survol, début / fin de liste) est porté par des ValueNotifier et seul
/// l'overlay des flèches se reconstruit. La liste elle-même n'est reconstruite que quand le PARENT se reconstruit
/// (sinon les FutureBuilder des éléments relanceraient leurs requêtes à chaque survol).
class DesktopScrollArrows extends StatefulWidget {
  final Widget Function(BuildContext context, ScrollController controller) builder;

  /// Hauteur de la zone sur laquelle centrer les flèches (depuis le haut). Par défaut : toute la hauteur.
  final double? arrowAreaHeight;

  /// Part de la largeur visible parcourue à chaque clic sur une flèche.
  final double scrollFraction;

  /// Contrôleur fourni par le parent (s'il en a besoin, ex: pour scroller sur l'élément courant).
  /// Sinon le widget en crée un et le donne à [builder].
  final ScrollController? controller;

  const DesktopScrollArrows({
    super.key,
    required this.builder,
    this.arrowAreaHeight,
    this.scrollFraction = 0.8,
    this.controller,
  });

  @override
  State<DesktopScrollArrows> createState() => _DesktopScrollArrowsState();
}

class _DesktopScrollArrowsState extends State<DesktopScrollArrows> {
  final ScrollController _ownController = ScrollController();
  ScrollController get _controller => widget.controller ?? _ownController;

  final ValueNotifier<bool> _hovering = ValueNotifier(false);
  final ValueNotifier<bool> _canGoBack = ValueNotifier(false);
  final ValueNotifier<bool> _canGoForward = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_updateArrows);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
  }

  @override
  void dispose() {
    _controller.removeListener(_updateArrows);
    _ownController.dispose();
    _hovering.dispose();
    _canGoBack.dispose();
    _canGoForward.dispose();
    super.dispose();
  }

  // Pas de setState : on ne touche qu'aux notifiers, donc seule la couche des flèches se reconstruit.
  void _updateArrows() {
    if (!mounted || !_controller.hasClients) return;
    final pos = _controller.position;
    _canGoBack.value = pos.pixels > 1;
    _canGoForward.value = pos.pixels < pos.maxScrollExtent - 1;
  }

  /// direction : -1 vers le début de la liste, +1 vers la fin (inversé automatiquement en RTL par le ListView).
  void _scrollBy(int direction) {
    if (!_controller.hasClients) return;
    final pos = _controller.position;
    final target = (pos.pixels + direction * pos.viewportDimension * widget.scrollFraction)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent)
        .toDouble();
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  /// Molette : fait défiler la liste horizontalement dans deux cas :
  /// 1. Scroll explicitement horizontal (trackpad horizontal)
  /// 2. Shift + molette verticale
  /// Sinon, le scroll vertical passe à la page principale.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_controller.hasClients) return;

    final dx = event.scrollDelta.dx;
    final dy = event.scrollDelta.dy;

    // Shift enfoncé → on capture le scroll vertical pour la liste horizontale
    final shiftHeld = HardwareKeyboard.instance.logicalKeysPressed
        .any((key) => key == LogicalKeyboardKey.shiftLeft || key == LogicalKeyboardKey.shiftRight);

    final bool isHorizontalScroll = dx.abs() > dy.abs();

    // Scroll vertical sans Shift → on laisse passer à la page principale
    if (!isHorizontalScroll && !shiftHeld) return;

    // Delta à appliquer : dx si horizontal, dy si Shift + vertical
    final delta = isHorizontalScroll ? dx : dy;
    if (delta == 0) return;

    final pos = _controller.position;
    if (pos.maxScrollExtent <= 0) return; // rien à faire défiler : on laisse la page

    final target = (pos.pixels + delta).clamp(pos.minScrollExtent, pos.maxScrollExtent).toDouble();

    GestureBinding.instance.pointerSignalResolver.register(event, (PointerSignalEvent e) {
      if (_controller.hasClients && target != _controller.position.pixels) _controller.jumpTo(target);
    });
  }

  Widget _buildArrow(IconData icon, VoidCallback onPressed, double height) {
    return Container(
      width: 34,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.35), width: 1),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        hoverColor: AppColors.white.withValues(alpha: 0.15),
        icon: Icon(icon, color: AppColors.white, size: 20),
        onPressed: onPressed,
      ),
    );
  }

  /// Couche des flèches : la seule partie qui se reconstruit quand le survol / la position change.
  Widget _buildArrowsOverlay(bool isRtl) {
    return ListenableBuilder(
      listenable: Listenable.merge([_hovering, _canGoBack, _canGoForward]),
      builder: (context, _) {
        final hovering = _hovering.value;
        return IgnorePointer(
          ignoring: !hovering,
          child: AnimatedOpacity(
            opacity: hovering ? 1 : 0,
            duration: const Duration(milliseconds: 150),
            // La hauteur des flèches s'adapte aux listes basses (ex: rangée de tags de 32 px)
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double h =
                    constraints.maxHeight.isFinite ? constraints.maxHeight.clamp(24.0, 46.0).toDouble() : 46.0;
                return Stack(
                  children: [
                    if (_canGoBack.value)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _buildArrow(isRtl ? JwIcons.chevron_right : JwIcons.chevron_left, () => _scrollBy(-1), h),
                      ),
                    if (_canGoForward.value)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: _buildArrow(isRtl ? JwIcons.chevron_left : JwIcons.chevron_right, () => _scrollBy(1), h),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget list = widget.builder(context, _controller);
    if (!isDesktop()) return list;

    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    final behavior = ScrollConfiguration.of(context);
    final Widget overlay = _buildArrowsOverlay(isRtl);

    return MouseRegion(
      onEnter: (_) => _hovering.value = true,
      onExit: (_) => _hovering.value = false,
      child: Listener(
        onPointerSignal: _onPointerSignal,
        child: Stack(
          // Contraintes du parent : la hauteur peut venir de la liste elle-même
          fit: StackFit.passthrough,
          children: [
            NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
                return false;
              },
              // Pas de glisser à la souris sur desktop : molette + flèches
              child: ScrollConfiguration(
                behavior: behavior.copyWith(
                  dragDevices: behavior.dragDevices.difference({PointerDeviceKind.mouse}),
                ),
                child: list,
              ),
            ),
            if (widget.arrowAreaHeight != null)
              Positioned(top: 0, left: 0, right: 0, height: widget.arrowAreaHeight, child: overlay)
            else
              Positioned.fill(child: overlay),
          ],
        ),
      ),
    );
  }
}