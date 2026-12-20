import 'dart:async';

/// Désactive l'animation d'ouverture de la PREMIÈRE page ouverte depuis l'extérieur (widget de l'écran d'accueil,
/// lien jw.org, partage) : l'animation fait ramer le démarrage de l'app. Les pages suivantes retrouvent leur
/// transition habituelle (droite / bas).
class PageTransitionOverride {
  static bool _armed = false;
  static String? _firstKey;
  static Timer? _timer;

  /// Armé : la prochaine page ouverte n'est pas animée. Se désarme tout seul après [duration] si aucune page
  /// ne s'ouvre.
  static void suppressFor(Duration duration) {
    _armed = true;
    _firstKey = null;
    _timer?.cancel();
    _timer = Timer(duration, () => _armed = false);
  }

  /// Vrai pour la première page ouverte après l'armement (et ses reconstructions), faux ensuite.
  static bool shouldSuppress(String pageKey) {
    if (_firstKey == pageKey) return true;
    if (_armed) {
      _armed = false;
      _firstKey = pageKey;
      _timer?.cancel();
      return true;
    }
    return false;
  }
}
