
/// Résultat de [PredicationRepository.getMyMinistryStatus] : mon statut
/// actuel, mon objectif (s'il y en a un) et mon avancement sur la période
/// correspondante (mois pour aux./spécial, année de service pour permanent).
class MinistryGoalStatus {
  final int statusType;
  final String statusLabel;

  /// null => pas d'objectif horaire pour ce statut (juste du suivi).
  final double? targetHours;
  final double achievedHours;
  final DateTime periodStart;
  final DateTime periodEnd;

  /// true si la période est l'année de service (pionnier permanent),
  /// false si c'est un mois calendaire.
  final bool isAnnual;

  const MinistryGoalStatus({
    required this.statusType,
    required this.statusLabel,
    required this.targetHours,
    required this.achievedHours,
    required this.periodStart,
    required this.periodEnd,
    required this.isAnnual,
  });

  bool get hasGoal => targetHours != null && targetHours! > 0;

  double get progress =>
      hasGoal ? (achievedHours / targetHours!).clamp(0.0, 1.0) : 0.0;

  double get remainingHours => hasGoal
      ? (targetHours! - achievedHours).clamp(0.0, double.infinity)
      : 0.0;

  bool get isGoalReached => hasGoal && achievedHours >= targetHours!;
}
