import 'package:everary/i18n/i18n.dart';

/// Chemin conseillé : lib/data/models/userdata/person_role.dart
class PersonRole {
  final int? personRoleId;
  final int personId;
  final int roleType; // 0: Assistant ministériel, 1: Ancien, etc.
  final String startDate;
  final String? endDate;

  const PersonRole({
    this.personRoleId,
    required this.personId,
    required this.roleType,
    required this.startDate,
    this.endDate,
  });

  static Map<int, String> get roleLabels => {
        0: i18n().person_role_ministerial_servant,
        1: i18n().person_role_elder,
      };

  /// Libellé dans la langue courante (la map est recalculée à chaque appel).
  static String labelFor(int type) => roleLabels[type] ?? i18n().person_role_other(type.toString());

  String get label => labelFor(roleType);
  bool get isActive => endDate == null || endDate!.isEmpty;

  factory PersonRole.fromMap(Map<String, dynamic> map) {
    return PersonRole(
      personRoleId: map['PersonRoleId'] as int?,
      personId: map['PersonId'] as int,
      roleType: map['RoleType'] as int,
      startDate: map['StartDate'] as String,
      endDate: map['EndDate'] as String?,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    return {
      if (includeId && personRoleId != null) 'PersonRoleId': personRoleId,
      'PersonId': personId,
      'RoleType': roleType,
      'StartDate': startDate,
      'EndDate': endDate,
    };
  }
}