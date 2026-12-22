/// Modèles correspondant aux tables `BibleStudy` et `BibleStudyMap`.
///
/// Chemin conseillé : lib/data/models/userdata/bible_study.dart
///
/// - [BibleStudy] = le "cours" en cours avec un étudiant (1 ligne par étudiant).
///   durationTicks/date sont des CACHES agrégés (durée totale cumulée et
///   date+heure de la dernière séance), maintenus par le repository.
/// - [BibleStudyMap] = une séance individuelle du cours (date+heure, durée,
///   publication/paragraphe de départ et de fin, notes).
library;
import 'package:everary/data/everary/sensitive_fields.dart';

/// 10 000 000 ticks = 1 seconde (comme dans les fichiers de sauvegarde JW Library).
const int ticksPerSecond = 10000000;

/// Durée par défaut d'une séance de cours biblique.
const Duration defaultBibleStudyDuration = Duration(hours: 1);

int durationToTicks(Duration d) => d.inMicroseconds * 10;

Duration ticksToDuration(int ticks) => Duration(microseconds: (ticks / 10).round());

String formatDurationShort(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h > 0 && m > 0) return '${h}h ${m}min';
  if (h > 0) return '${h}h';
  return '${m}min';
}

class BibleStudy {
  final int? bibleStudyId;
  final int studentId;
  final int teacherId;
  final int durationTicks; // durée cumulée de toutes les séances
  final String date; // date+heure ISO8601 de la dernière séance

  const BibleStudy({
    this.bibleStudyId,
    required this.studentId,
    required this.teacherId,
    this.durationTicks = 0,
    required this.date,
  });

  factory BibleStudy.fromMap(Map<String, dynamic> map) {
    return BibleStudy(
      bibleStudyId: map['BibleStudyId'] as int?,
      studentId: map['StudentId'] as int,
      teacherId: map['TeacherId'] as int,
      durationTicks: (map['DurationTicks'] as int?) ?? 0,
      date: (map['Date'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    return {
      if (includeId && bibleStudyId != null) 'BibleStudyId': bibleStudyId,
      'StudentId': studentId,
      'TeacherId': teacherId,
      'DurationTicks': durationTicks,
      'Date': date,
    };
  }

  BibleStudy copyWith({int? bibleStudyId, int? studentId, int? teacherId, int? durationTicks, String? date}) {
    return BibleStudy(
      bibleStudyId: bibleStudyId ?? this.bibleStudyId,
      studentId: studentId ?? this.studentId,
      teacherId: teacherId ?? this.teacherId,
      durationTicks: durationTicks ?? this.durationTicks,
      date: date ?? this.date,
    );
  }
}

class BibleStudyMap {
  final int? bibleStudyMapId;
  final int bibleStudyId;
  final int locationId;
  final int blockType; // 0 = aucun repère, 1 = paragraphe, 2 = verset
  final int? blockIdentifier; // repère "de fin" (ou "de départ" si pas de fin)
  final int durationTicks;
  final String date; // ISO8601 date+heure
  final int? accompanyingPerson;
  final bool isCompleted;
  final String? notes;

  const BibleStudyMap({
    this.bibleStudyMapId,
    required this.bibleStudyId,
    required this.locationId,
    this.blockType = 0,
    this.blockIdentifier,
    required this.durationTicks,
    required this.date,
    this.accompanyingPerson,
    this.isCompleted = false,
    this.notes,
  });

  factory BibleStudyMap.fromMap(Map<String, dynamic> map) {
    return BibleStudyMap(
      bibleStudyMapId: map['BibleStudyMapId'] as int?,
      bibleStudyId: map['BibleStudyId'] as int,
      locationId: map['LocationId'] as int,
      blockType: (map['BlockType'] as int?) ?? 0,
      blockIdentifier: map['BlockIdentifier'] as int?,
      durationTicks: (map['DurationTicks'] as int?) ?? 0,
      date: (map['Date'] as String?) ?? '',
      accompanyingPerson: map['AccompanyingPerson'] as int?,
      isCompleted: ((map['IsCompleted'] as int?) ?? 0) == 1,
      notes: SensitiveFields.open(map['Notes'] as String?),
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    return {
      if (includeId && bibleStudyMapId != null) 'BibleStudyMapId': bibleStudyMapId,
      'BibleStudyId': bibleStudyId,
      'LocationId': locationId,
      'BlockType': blockType,
      'BlockIdentifier': blockIdentifier,
      'DurationTicks': durationTicks,
      'Date': date,
      'AccompanyingPerson': accompanyingPerson,
      'IsCompleted': isCompleted ? 1 : 0,
      'Notes': SensitiveFields.seal(notes),
    };
  }
}
