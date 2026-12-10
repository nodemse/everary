import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';

// =============================================================================
// TYPES
// =============================================================================

class FeedbackTypeInfo {
  final String value;
  final String label; // affiché sur le bandeau des cartes
  final String pluralLabel; // affiché sur les filtres
  final IconData icon;
  final Color color;

  const FeedbackTypeInfo(this.value, this.label, this.pluralLabel, this.icon, this.color);
}

const List<FeedbackTypeInfo> kFeedbackTypes = [
  FeedbackTypeInfo('bug', 'BUG', 'Bugs', Icons.bug_report, Colors.red),
  FeedbackTypeInfo('suggestion', 'SUGGESTION', 'Suggestions', JwIcons.lightbulb__fill, Colors.amber),
  FeedbackTypeInfo('improvement', 'AMÉLIORATION', 'Améliorations', JwIcons.chart_graph, Colors.teal),
  FeedbackTypeInfo('other', 'AUTRE', 'Autres', JwIcons.speech_balloon, Colors.blueGrey),
];

FeedbackTypeInfo typeInfo(String? value) =>
    kFeedbackTypes.firstWhere((t) => t.value == value, orElse: () => kFeedbackTypes.last);

// =============================================================================
// STATUTS
// =============================================================================

class FeedbackStatusInfo {
  final String value;
  final String label;
  final String description;
  final IconData icon;
  final Color color;

  const FeedbackStatusInfo(this.value, this.label, this.description, this.icon, this.color);
}

const List<FeedbackStatusInfo> kFeedbackStatuses = [
  FeedbackStatusInfo('pending', 'En attente', "Pas encore pris en compte", JwIcons.hourglass, Colors.orange),
  FeedbackStatusInfo('planned', 'Planifié', "Prévu dans une prochaine version", JwIcons.calendar_check, Colors.purple),
  FeedbackStatusInfo('in-progress', 'En cours', "En train d'être corrigé / développé", JwIcons.hammer_hardhat, Colors.blue),
  FeedbackStatusInfo('testing', 'En test', "Disponible en test, en attente de validation", JwIcons.gear, Colors.teal),
  FeedbackStatusInfo('resolved', 'Résolu', "Corrigé ou ajouté", JwIcons.check_circle, Colors.green),
  FeedbackStatusInfo('rejected', 'Rejeté', "Ne sera pas fait", JwIcons.x_circle__fill, Colors.grey),
  FeedbackStatusInfo('duplicate', 'Doublon', "Déjà signalé par quelqu'un d'autre", JwIcons.square_stack, Colors.blueGrey),
];

FeedbackStatusInfo statusInfo(String? value) =>
    kFeedbackStatuses.firstWhere((s) => s.value == value, orElse: () => kFeedbackStatuses.first);

// =============================================================================
// PRIORITÉS
// =============================================================================

class FeedbackPriorityInfo {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const FeedbackPriorityInfo(this.value, this.label, this.icon, this.color);
}

const List<FeedbackPriorityInfo> kFeedbackPriorities = [
  FeedbackPriorityInfo('low', 'Faible', Icons.arrow_downward, Colors.grey),
  FeedbackPriorityInfo('normal', 'Normale', Icons.remove, Colors.blue),
  FeedbackPriorityInfo('high', 'Haute', Icons.arrow_upward, Colors.orange),
  FeedbackPriorityInfo('critical', 'Critique', Icons.priority_high, Colors.red),
];

FeedbackPriorityInfo priorityInfo(String? value) =>
    kFeedbackPriorities.firstWhere((p) => p.value == value, orElse: () => kFeedbackPriorities[1]);
