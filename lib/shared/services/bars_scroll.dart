import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:everary/app/services/system/global_key_service.dart';

/// Position de l'app bar et de la barre de navigation pendant le scroll d'une WebView.
///
/// [progress] vaut 1 quand les barres sont entièrement visibles et 0 quand elles sont
/// entièrement masquées. La page web (DocumentView.js) l'envoie à chaque frame de scroll,
/// puis une dernière fois avec `settle = true` quand le défilement s'arrête : les barres
/// glissent alors jusqu'à 0 ou 1.
class BarsScroll {
  BarsScroll._();
  static final BarsScroll instance = BarsScroll._();

  /// 1 = barres visibles, 0 = barres masquées.
  final ValueNotifier<double> progress = ValueNotifier<double>(1.0);

  /// Distance en pixels entre « visible » et « masqué » de l'app bar / de la zone du bas, telle que la page web
  /// la calcule pour caler la barre latérale et la fenêtre du bas. Les barres Flutter se translatent de cette
  /// même distance : plus aucun décalage entre elles et les fenêtres. 0 = inconnue (translation proportionnelle).
  double topTravel = 0;
  double bottomTravel = 0;

  /// Vrai tant que la page web pilote les barres (de la première valeur jusqu'à la fin du calage).
  bool _driving = false;
  bool get driving => _driving;

  Timer? _settleTimer;
  Timer? _watchdog;
  DateTime _holdUntil = DateTime.fromMillisecondsSinceEpoch(0);

  /// Barres tenues visibles pendant [duration] (retour d'une autre page).
  void holdVisible([Duration duration = const Duration(milliseconds: 900)]) {
    forceState(true);
    _holdUntil = DateTime.now().add(duration);
  }

  static const Duration _settleDuration = Duration(milliseconds: 120);
  static const Duration _frame = Duration(milliseconds: 16);

  /// Si plus aucun message n'arrive de la page (message de calage perdu, page quittée en plein geste),
  /// on cale nous-mêmes les barres : elles ne restent jamais bloquées à mi-course ni masquées à tort.
  static const Duration _watchdogDelay = Duration(milliseconds: 450);

  VoidCallback? _lastOnShow;
  VoidCallback? _lastOnHidden;

  /// Reçoit la position envoyée par la page web.
  /// [onShow] : réaffiche les barres (état Flutter) si elles étaient masquées.
  /// [onHidden] : les masque pour de bon une fois la glissade terminée.
  void onJsProgress(
    double value,
    bool settle, {
    required VoidCallback onShow,
    required VoidCallback onHidden,
    double? topTravel,
    double? bottomTravel,
  }) {
    final target = value.clamp(0.0, 1.0);
    // Juste après un retour sur la page : la WebView se redimensionne et envoie un « faux » défilement
    // qui masquait la barre du bas une seconde. On ignore les demandes de masquage pendant ce court délai.
    if (target < 1.0 && DateTime.now().isBefore(_holdUntil)) return;
    _driving = true;
    if (topTravel != null && topTravel > 0) this.topTravel = topTravel;
    if (bottomTravel != null && bottomTravel > 0) this.bottomTravel = bottomTravel;
    _lastOnShow = onShow;
    _lastOnHidden = onHidden;

    final main = GlobalKeyService.mainPageKey.currentState;
    final bool hiddenState = main != null && !main.controlsVisible.value;
    if (target > 0 && hiddenState) onShow();

    if (!settle) {
      _settleTimer?.cancel();
      progress.value = target;
      _armWatchdog();
      return;
    }

    _watchdog?.cancel();
    _animateTo(target, () {
      _driving = false;
      if (target <= 0) {
        onHidden();
      } else {
        // Barres entièrement revenues : l'état Flutter doit être « visible » même si un onShow a été manqué
        final m = GlobalKeyService.mainPageKey.currentState;
        if (m != null && !m.controlsVisible.value) onShow();
      }
    });
  }

  void _armWatchdog() {
    _watchdog?.cancel();
    _watchdog = Timer(_watchdogDelay, () {
      if (!_driving) return;
      final double target = progress.value >= 0.5 ? 1.0 : 0.0;
      final onShow = _lastOnShow;
      final onHidden = _lastOnHidden;
      _animateTo(target, () {
        _driving = false;
        if (target <= 0) {
          onHidden?.call();
        } else {
          onShow?.call();
        }
      });
    });
  }

  /// Aligne les barres sur l'état « visible / masqué » décidé ailleurs (plein écran, changement de page...).
  /// Sans effet pendant un pilotage par la page web.
  void syncToState(bool visible) {
    if (_driving) return;
    _settleTimer?.cancel();
    progress.value = visible ? 1.0 : 0.0;
  }

  /// Impose l'état des barres, même si la page web les pilotait (retour d'une autre page : l'état d'avant
  /// l'ouverture est restauré, un pilotage resté « en cours » ne doit plus bloquer les barres).
  void forceState(bool visible) {
    _settleTimer?.cancel();
    _watchdog?.cancel();
    _driving = false;
    progress.value = visible ? 1.0 : 0.0;
  }

  /// Retour immédiat à « visible » (quitter la page, nouvelle page...).
  void reset() {
    _settleTimer?.cancel();
    _watchdog?.cancel();
    _driving = false;
    progress.value = 1.0;
  }

  void _animateTo(double target, VoidCallback onDone) {
    _settleTimer?.cancel();
    final double from = progress.value;
    // Le calage est déjà animé côté page : un petit écart se rattrape tout de suite
    if ((from - target).abs() < 0.06) {
      progress.value = target;
      onDone();
      return;
    }

    final stopwatch = Stopwatch()..start();
    _settleTimer = Timer.periodic(_frame, (timer) {
      final t = (stopwatch.elapsedMilliseconds / _settleDuration.inMilliseconds).clamp(0.0, 1.0);
      final eased = Curves.easeOut.transform(t);
      progress.value = from + (target - from) * eased;
      if (t >= 1.0) {
        timer.cancel();
        progress.value = target;
        onDone();
      }
    });
  }
}

/// Décale [child] avec le défilement : [fromTop] pour une barre qui monte hors de l'écran,
/// sinon elle descend.
class BarsScrollTranslate extends StatelessWidget {
  final bool fromTop;
  final Widget child;

  const BarsScrollTranslate({super.key, required this.fromTop, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: BarsScroll.instance.progress,
      child: child,
      builder: (context, p, child) {
        if (p >= 1.0) return child!;
        final double hidden = 1.0 - p;
        final double travel = fromTop ? BarsScroll.instance.topTravel : BarsScroll.instance.bottomTravel;
        // Complètement masquée : toujours entièrement hors de l'écran (translation proportionnelle).
        if (travel <= 0 || p <= 0.001) {
          return FractionalTranslation(
            translation: Offset(0, fromTop ? -hidden : hidden),
            child: child,
          );
        }
        return Transform.translate(
          offset: Offset(0, (fromTop ? -hidden : hidden) * travel),
          child: child,
        );
      },
    );
  }
}
