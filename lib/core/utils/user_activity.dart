/// Activité de défilement de l'utilisateur : permet de repousser les travaux lourds lancés au
/// démarrage (création de WebViews…) tant que l'utilisateur fait défiler une page.
class UserActivity {
  UserActivity._();

  static DateTime _lastScroll = DateTime.fromMillisecondsSinceEpoch(0);

  /// À appeler à chaque mise à jour de défilement.
  static void markScroll() => _lastScroll = DateTime.now();

  /// Attend que l'utilisateur n'ait plus fait défiler depuis [quiet], au plus [maxWait].
  static Future<void> waitForScrollIdle({
    Duration quiet = const Duration(milliseconds: 1500),
    Duration maxWait = const Duration(seconds: 20),
  }) async {
    final deadline = DateTime.now().add(maxWait);
    while (DateTime.now().isBefore(deadline)) {
      final idleFor = DateTime.now().difference(_lastScroll);
      if (idleFor >= quiet) return;
      await Future.delayed(quiet - idleFor);
    }
  }
}
