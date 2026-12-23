/// Élément générique des fonctionnalités Everary (territoire, lettre, plan de lecture, carte à mémoriser…).
class EveraryItem {
  EveraryItem({
    String? guid,
    required this.type,
    this.parentGuid,
    this.date,
    this.status = 0,
    this.position = 0,
    Map<String, dynamic>? data,
    this.lastModified,
    this.locked = false,
  }) : guid = guid ?? '',
       data = data ?? <String, dynamic>{};

  String guid;
  final String type;
  String? parentGuid;

  /// Date principale de l'élément (ISO 8601), utilisée pour les tris et les requêtes.
  String? date;
  int status;
  int position;
  Map<String, dynamic> data;
  String? lastModified;

  /// true : contenu chiffré avec une clé non déverrouillée sur cet appareil.
  final bool locked;

  String text(String key) => data[key]?.toString() ?? '';
  int integer(String key, [int fallback = 0]) => (data[key] as num?)?.toInt() ?? fallback;
  double? decimal(String key) => (data[key] as num?)?.toDouble();
  bool flag(String key) => data[key] == true;
  List<T> list<T>(String key) => (data[key] as List?)?.cast<T>().toList() ?? <T>[];
  DateTime? get dateTime => date == null ? null : DateTime.tryParse(date!);
}

/// Types d'éléments stockés dans la table `EveraryItem`.
abstract final class EveraryTypes {
  static const keyring = 'keyring';
  static const territory = 'territory';
  static const address = 'address';
  static const territoryLog = 'territory_log';
  static const letter = 'letter';
  static const letterTemplate = 'letter_template';
  static const readingPlan = 'reading_plan';
  static const memoryCard = 'memory_card';
  static const collection = 'collection';
  static const collectionEntry = 'collection_entry';
  static const meetingPrep = 'meeting_prep';
  static const studyDay = 'study_day';
  static const resume = 'resume';
  static const agendaEvent = 'agenda_event';
  static const presentation = 'presentation';
  static const assignment = 'assignment';
  static const assemblyNote = 'assembly_note';
  static const theme = 'theme';
  static const personalReading = 'personal_reading';

  /// Types chiffrés quand le verrouillage est activé.
  static const Set<String> sensitive = {
    territory,
    address,
    territoryLog,
    letter,
    presentation,
    agendaEvent,
  };
}
