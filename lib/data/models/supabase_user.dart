class UserProfile {
  final String userId;
  final String firstName;
  final String lastName;
  final DateTime birthDate;

  UserProfile({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.birthDate
  });

  // Pour transformer le JSON de Supabase en objet Dart
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      userId: json['UserId'],
      firstName: json['FirstName'],
      lastName: json['LastName'],
      birthDate: DateTime.parse(json['BirthDate'])
    );
  }
}
