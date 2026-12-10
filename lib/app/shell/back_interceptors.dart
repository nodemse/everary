/// Composants qui veulent traiter le bouton retour système AVANT la navigation
/// (ex. barre de recherche ouverte dans l'App bar : le retour la ferme au lieu de quitter la page).
///
/// Le dernier inscrit est consulté en premier. Un intercepteur renvoie true s'il a traité le retour.
class BackInterceptors {
  BackInterceptors._();

  static final List<bool Function()> _interceptors = [];

  static void add(bool Function() interceptor) {
    _interceptors.remove(interceptor);
    _interceptors.add(interceptor);
  }

  static void remove(bool Function() interceptor) => _interceptors.remove(interceptor);

  /// true si un intercepteur a traité le retour.
  static bool handle() {
    for (final interceptor in _interceptors.reversed.toList()) {
      if (interceptor()) return true;
    }
    return false;
  }
}
