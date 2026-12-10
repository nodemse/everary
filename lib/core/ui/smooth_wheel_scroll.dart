// lib/core/ui/smooth_wheel_scroll.dart
//
// Défilement animé à la molette (comme Windows 11), pour TOUTE l'app, sans
// modifier aucun ListView / ScrollView : on intercepte les événements de molette
// de la souris et on les redistribue en petits pas, image par image, avec une
// décélération douce. Le pavé tactile, le tactile et le clavier ne sont pas touchés.
//
// Utilisation : `SmoothWheelScroll.install();` une seule fois (desktop).

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';

class SmoothWheelScroll {
  SmoothWheelScroll._();

  /// Active / désactive le lissage (ex. à désactiver si un WebView réagit mal).
  static bool enabled = true;

  /// Durée de "rattrapage" en ms : plus grand = plus doux et plus long.
  static const double _tauMs = 90;

  /// Multiplicateur de distance (1.0 = distance native d'un cran de molette).
  static const double speed = 1.0;

  // Nombre de "suspendeurs" actifs (pages avec WebView) : si > 0, aucun lissage.
  static int _suspendCount = 0;
  static void suspend() {
    _suspendCount++;
    _remX = 0;
    _remY = 0;
  }

  static void resume() {
    if (_suspendCount > 0) _suspendCount--;
  }

  static bool _installed = false;
  static ui.PointerDataPacketCallback? _original;

  static ui.PointerData? _last;
  static double _remX = 0;
  static double _remY = 0;
  static bool _ticking = false;
  static Duration? _lastFrame;

  /// À appeler après `WidgetsFlutterBinding.ensureInitialized()`.
  static void install() {
    if (_installed) return;
    _installed = true;
    final ui.PlatformDispatcher dispatcher = ui.PlatformDispatcher.instance;
    _original = dispatcher.onPointerDataPacket;
    dispatcher.onPointerDataPacket = _onPacket;
  }

  static void _onPacket(ui.PointerDataPacket packet) {
    if (!enabled || _suspendCount > 0) {
      _original?.call(packet);
      return;
    }

    final List<ui.PointerData> passthrough = <ui.PointerData>[];
    for (final ui.PointerData d in packet.data) {
      final bool isMouseWheel = d.signalKind == ui.PointerSignalKind.scroll && d.kind == ui.PointerDeviceKind.mouse;
      // Ctrl + molette = zoom : on ne touche pas.
      if (isMouseWheel && !HardwareKeyboard.instance.isControlPressed) {
        _absorb(d);
      } else {
        passthrough.add(d);
      }
    }

    if (passthrough.length == packet.data.length) {
      _original?.call(packet);
    } else if (passthrough.isNotEmpty) {
      _original?.call(ui.PointerDataPacket(data: passthrough));
    }
  }

  static void _absorb(ui.PointerData d) {
    _last = d;
    // Changement de sens : on repart de zéro (réaction immédiate).
    if (d.scrollDeltaY != 0 && _remY * d.scrollDeltaY < 0) _remY = 0;
    if (d.scrollDeltaX != 0 && _remX * d.scrollDeltaX < 0) _remX = 0;
    _remX = (_remX + d.scrollDeltaX * speed).clamp(-6000.0, 6000.0);
    _remY = (_remY + d.scrollDeltaY * speed).clamp(-6000.0, 6000.0);

    if (!_ticking) {
      _ticking = true;
      _lastFrame = null;
      SchedulerBinding.instance.scheduleFrameCallback(_tick);
    }
  }

  static void _tick(Duration timeStamp) {
    final double dtMs = _lastFrame == null ? 16.0 : (timeStamp - _lastFrame!).inMicroseconds / 1000.0;
    _lastFrame = timeStamp;

    final double f = 1 - math.exp(-dtMs / _tauMs);
    double stepX = _remX * f;
    double stepY = _remY * f;

    // Fin de course : on solde le reste d'un coup.
    if (_remX.abs() < 1.5) stepX = _remX;
    if (_remY.abs() < 1.5) stepY = _remY;

    _remX -= stepX;
    _remY -= stepY;
    _emit(stepX, stepY, timeStamp);

    if (_remX.abs() > 0.01 || _remY.abs() > 0.01) {
      SchedulerBinding.instance.scheduleFrameCallback(_tick);
    } else {
      _remX = 0;
      _remY = 0;
      _ticking = false;
    }
  }

  static void _emit(double dx, double dy, Duration timeStamp) {
    final ui.PointerData? l = _last;
    if (l == null || (dx == 0 && dy == 0)) return;
    final ui.PointerData synthetic = ui.PointerData(
      timeStamp: timeStamp,
      change: ui.PointerChange.hover,
      kind: ui.PointerDeviceKind.mouse,
      signalKind: ui.PointerSignalKind.scroll,
      device: l.device,
      physicalX: l.physicalX,
      physicalY: l.physicalY,
      scrollDeltaX: dx,
      scrollDeltaY: dy,
      viewId: l.viewId,
    );
    _original?.call(ui.PointerDataPacket(data: <ui.PointerData>[synthetic]));
  }
}


/// À placer autour d'une WebView (ou d'une page qui en contient une) : tant que ce widget
/// est affiché ET visible (page au premier plan, onglet actif), le défilement animé global est
/// coupé : la molette est transmise telle quelle (la WebView gère son propre défilement).
class NoSmoothWheel extends StatefulWidget {
  final Widget child;
  const NoSmoothWheel({super.key, required this.child});

  @override
  State<NoSmoothWheel> createState() => _NoSmoothWheelState();
}

class _NoSmoothWheelState extends State<NoSmoothWheel> {
  bool _suspended = false;

  void _apply(bool suspend) {
    if (suspend == _suspended) return;
    _suspended = suspend;
    if (suspend) {
      SmoothWheelScroll.suspend();
    } else {
      SmoothWheelScroll.resume();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool visible = TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
    _apply(visible);
  }

  @override
  void dispose() {
    _apply(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}