import 'package:everary/data/everary/sensitive_fields.dart';
/// Modèles correspondant aux tables `NewVisit` et `NewVisitMap`.
///
/// Chemin conseillé : lib/data/models/userdata/new_visit.dart
class NewVisit {
  final int? newVisitId;
  final int personId;
  final int proclaimerId;

  const NewVisit({
    this.newVisitId,
    required this.personId,
    required this.proclaimerId,
  });

  factory NewVisit.fromMap(Map<String, dynamic> map) {
    return NewVisit(
      newVisitId: map['NewVisitId'] as int?,
      personId: map['PersonId'] as int,
      proclaimerId: map['ProclaimerId'] as int,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    return {
      if (includeId && newVisitId != null) 'NewVisitId': newVisitId,
      'PersonId': personId,
      'ProclaimerId': proclaimerId,
    };
  }
}

class NewVisitMap {
  final int? newVisitMapId;
  final int newVisitId;
  final String date; // ISO8601 date+heure
  final int locationId;
  final int blockType; // 0 = aucun repère, 1 = paragraphe, 2 = verset
  final int? blockIdentifier;
  final int? accompanyingPerson;
  final String? notes;

  const NewVisitMap({
    this.newVisitMapId,
    required this.newVisitId,
    required this.date,
    required this.locationId,
    this.blockType = 0,
    this.blockIdentifier,
    this.accompanyingPerson,
    this.notes,
  });

  factory NewVisitMap.fromMap(Map<String, dynamic> map) {
    return NewVisitMap(
      newVisitMapId: map['NewVisitMapId'] as int?,
      newVisitId: map['NewVisitId'] as int,
      date: (map['Date'] as String?) ?? '',
      locationId: map['LocationId'] as int,
      blockType: (map['BlockType'] as int?) ?? 0,
      blockIdentifier: map['BlockIdentifier'] as int?,
      accompanyingPerson: map['AccompanyingPerson'] as int?,
      notes: SensitiveFields.open(map['Notes'] as String?),
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    return {
      if (includeId && newVisitMapId != null) 'NewVisitMapId': newVisitMapId,
      'NewVisitId': newVisitId,
      'Date': date,
      'LocationId': locationId,
      'BlockType': blockType,
      'BlockIdentifier': blockIdentifier,
      'AccompanyingPerson': accompanyingPerson,
      'Notes': SensitiveFields.seal(notes),
    };
  }
}
