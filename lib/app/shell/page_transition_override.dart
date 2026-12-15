import 'dart:async';

/// Désactive brièvement l'animation d'ouverture des pages : utilisé quand une page est ouverte depuis
/// l'extérieur (widget de l'écran d'accueil, lien jw.org, partage), où l'animation fait ramer le
/// démarrage de l'app.
class PageTransitionOverride {
  static bool _suppressed = false;
  static Timer? _timer;

  static bool get suppressed => _suppressed;

  static void suppressFor(Duration duration) {
    _suppressed = true;
    _timer?.cancel();
    _timer = Timer(duration, () => _suppressed = false);
  }
}
