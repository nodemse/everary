import 'package:everary/data/everary/sensitive_fields.dart';
/// Modèle correspondant à la table `Person` de la base userdata.
///
/// Chemin conseillé : lib/data/models/userdata/person.dart
///
/// NB : le lien vers un contact du téléphone (flutter_contacts) N'EST PAS
/// stocké ici, car la table `Person` existante n'a pas de colonne prévue
/// pour ça et je ne veux pas modifier ton schéma existant. Il est géré par
/// une petite table annexe `PersonContactLink` créée automatiquement par
/// PredicationRepository (voir INSTRUCTIONS.md).
class Person {
  final int? personId;
  final String firstName;
  final String lastName;
  final String? dateOfBirthDay; // yyyy-MM-dd
  final int? congregationId;
  final String? address;
  final String? phoneNumber;
  final String? email;
  final String? dateBaptism; // yyyy-MM-dd
  final String? comment;
  final bool me;

  const Person({
    this.personId,
    required this.firstName,
    required this.lastName,
    this.dateOfBirthDay,
    this.congregationId,
    this.address,
    this.phoneNumber,
    this.email,
    this.dateBaptism,
    this.comment,
    this.me = false,
  });

  String get fullName => '$firstName $lastName'.trim();

  String get initial => firstName.isNotEmpty ? firstName[0].toUpperCase() : '?';

  factory Person.fromMap(Map<String, dynamic> map) {
    return Person(
      personId: map['PersonId'] as int?,
      firstName: (map['FirstName'] as String?) ?? '',
      lastName: (map['LastName'] as String?) ?? '',
      dateOfBirthDay: map['DateOfBirthDay'] as String?,
      congregationId: map['CongregationId'] as int?,
      address: SensitiveFields.open(map['Address'] as String?),
      phoneNumber: SensitiveFields.open(map['PhoneNumber'] as String?),
      email: SensitiveFields.open(map['Email'] as String?),
      dateBaptism: map['DateBaptism'] as String?,
      comment: SensitiveFields.open(map['Comment'] as String?),
      me: ((map['Me'] as int?) ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    return {
      if (includeId && personId != null) 'PersonId': personId,
      'FirstName': firstName,
      'LastName': lastName,
      'DateOfBirthDay': dateOfBirthDay,
      'CongregationId': congregationId,
      'Address': SensitiveFields.seal(address),
      'PhoneNumber': SensitiveFields.seal(phoneNumber),
      'Email': SensitiveFields.seal(email),
      'DateBaptism': dateBaptism,
      'Comment': SensitiveFields.seal(comment),
      'Me': me ? 1 : 0,
    };
  }

  Person copyWith({
    int? personId,
    String? firstName,
    String? lastName,
    String? dateOfBirthDay,
    int? congregationId,
    String? address,
    String? phoneNumber,
    String? email,
    String? dateBaptism,
    String? comment,
    bool? me,
  }) {
    return Person(
      personId: personId ?? this.personId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      dateOfBirthDay: dateOfBirthDay ?? this.dateOfBirthDay,
      congregationId: congregationId ?? this.congregationId,
      address: address ?? this.address,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      dateBaptism: dateBaptism ?? this.dateBaptism,
      comment: comment ?? this.comment,
      me: me ?? this.me,
    );
  }
}
