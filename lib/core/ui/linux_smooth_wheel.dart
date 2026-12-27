import 'package:everary/core/platform/platform.dart';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';

import 'package:flutter/scheduler.dart';

/// Lissage de la molette de la souris sous Linux.
///
/// Sous Linux, chaque cran de molette arrive d'un seul bloc (≈ 53 px) et la liste
/// « saute » à la nouvelle position, sans transition. Ici, on intercepte les
/// évènements de molette (souris uniquement : le pavé tactile envoie déjà des
/// évènements continus) et on les redistribue sur quelques images, avec un
/// ralentissement progressif. Le total défilé reste exactement le même.
///
/// Les webviews (webview_plus, mode intégré) sont EXCLUES : leur molette est
/// retransmise telle quelle à WebKit, qui a son propre défilement fluide.
///
/// À appeler une seule fois, après `WidgetsFlutterBinding.ensureInitialized()`.
class LinuxSmoothWheel {
  LinuxSmoothWheel._();

  static bool _installed = false;

  /// Distance défilée par cran de molette, en multiple de la valeur native de
  /// GTK (53 px). 2.0 ≈ 106 px par cran, comme sous Windows (≈ 100 px).
  /// Ne s'applique pas aux webviews. Augmenter pour défiler plus vite.
  static const double wheelMultiplier = 2.0;

  /// Part du déplacement restant émise à chaque image (plus petit = plus doux).
  static const double _ease = 0.3;

  /// En dessous de ce reste (en pixels), on termine d'un coup.
  static const double _epsilon = 0.6;

  static ui.PointerDataPacketCallback? _original;

  // Déplacement restant à émettre + contexte du dernier cran reçu.
  static double _dx = 0;
  static double _dy = 0;
  static ui.PointerData? _template;
  static bool _scheduled = false;

  static void install() {
    if (_installed || !Platform.isLinux) return;
    _installed = true;

    final dispatcher = ui.PlatformDispatcher.instance;
    _original = dispatcher.onPointerDataPacket;
    dispatcher.onPointerDataPacket = _onPacket;
  }

  static bool _isMouseWheel(ui.PointerData d) =>
      d.signalKind == ui.PointerSignalKind.scroll && d.kind == ui.PointerDeviceKind.mouse;

  /// Vrai si la souris est au-dessus d'une webview (le « trou » de webview_plus).
  static bool _overWebview(ui.PointerData d) {
    final view = ui.PlatformDispatcher.instance.view(id: d.viewId);
    if (view == null) return false;
    final position = ui.Offset(d.physicalX, d.physicalY) / view.devicePixelRatio;
    final result = HitTestResult();
    GestureBinding.instance.hitTestInView(result, position, d.viewId);
    return result.path.any((e) => e.target.runtimeType.toString() == '_RenderLinuxEmbeddedHole');
  }

  static void _onPacket(ui.PointerDataPacket packet) {
    final original = _original;
    if (original == null) return;

    // Pas de molette dans ce paquet : on ne touche à rien.
    if (!packet.data.any(_isMouseWheel)) {
      original(packet);
      return;
    }

    var smoothed = false;
    final others = <ui.PointerData>[];
    for (final d in packet.data) {
      if (_isMouseWheel(d) && !_overWebview(d)) {
        // Le nouveau cran s'ajoute à ce qui reste à défiler.
        _dx += d.scrollDeltaX * wheelMultiplier;
        _dy += d.scrollDeltaY * wheelMultiplier;
        _template = d;
        smoothed = true;
      } else {
        others.add(d);
      }
    }
    if (others.isNotEmpty) original(ui.PointerDataPacket(data: others));
    if (smoothed) _schedule();
  }

  static void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) => _tick());
    SchedulerBinding.instance.scheduleFrame();
  }

  static double _step(double remaining) {
    if (remaining.abs() <= _epsilon) return remaining;
    final s = remaining * _ease;
    // Au moins 1 px par image pour ne pas traîner sur la fin.
    return s.abs() < 1 ? (remaining > 0 ? 1.0 : -1.0) : s;
  }

  static void _tick() {
    _scheduled = false;
    final t = _template;
    final original = _original;
    if (t == null || original == null) return;

    final sx = _step(_dx);
    final sy = _step(_dy);
    _dx -= sx;
    _dy -= sy;

    if (sx != 0 || sy != 0) {
      original(
        ui.PointerDataPacket(
          data: [
            ui.PointerData(
              viewId: t.viewId,
              embedderId: t.embedderId,
              timeStamp: t.timeStamp,
              change: t.change,
              kind: t.kind,
              signalKind: ui.PointerSignalKind.scroll,
              device: t.device,
              physicalX: t.physicalX,
              physicalY: t.physicalY,
              buttons: t.buttons,
              scrollDeltaX: sx,
              scrollDeltaY: sy,
            ),
          ],
        ),
      );
    }

    if (_dx.abs() > 0 || _dy.abs() > 0) _schedule();
  }
}
