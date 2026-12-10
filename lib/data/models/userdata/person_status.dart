import 'package:everary/i18n/i18n.dart';

/// Chemin conseillé : lib/data/models/userdata/person_status.dart
class PersonStatus {
  final int? personStatusId;
  final int personId;
  final int statusType; // 0: Étudiant biblique, 1: Proclamateur non baptisé, etc.
  final String startDate;
  final String? endDate;

  const PersonStatus({
    this.personStatusId,
    required this.personId,
    required this.statusType,
    required this.startDate,
    this.endDate,
  });

  static Map<int, String> get statusLabels => {
        0: i18n().person_status_bible_student,
        1: i18n().person_status_unbaptized_publisher,
        2: i18n().person_status_baptized_publisher,
        3: i18n().predication_auxiliary_pioneer,
        4: i18n().predication_permanent_pioneer,
        5: i18n().predication_special_pioneer,
      };

  /// Libellé dans la langue courante (la map est recalculée à chaque appel).
  static String labelFor(int type) => statusLabels[type] ?? i18n().person_status_other(type.toString());

  String get label => labelFor(statusType);
  bool get isActive => endDate == null || endDate!.isEmpty;

  factory PersonStatus.fromMap(Map<String, dynamic> map) {
    return PersonStatus(
      personStatusId: map['PersonStatusId'] as int?,
      personId: map['PersonId'] as int,
      statusType: map['StatusType'] as int,
      startDate: map['StartDate'] as String,
      endDate: map['EndDate'] as String?,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    return {
      if (includeId && personStatusId != null) 'PersonStatusId': personStatusId,
      'PersonId': personId,
      'StatusType': statusType,
      'StartDate': startDate,
      'EndDate': endDate,
    };
  }
}