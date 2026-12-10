/// Marqueur d'un audio (paragraphe / verset) : correspond à la table AudioMarker
/// et au JSON de l'API ("duration", "startTime" au format "HH:MM:SS.mmm").
class Marker {
  final String duration;
  final String startTime;
  final String? label;
  final String? caption;
  final int? mepsParagraphId;
  final int? verseNumber;

  Marker({
    required this.duration,
    required this.startTime,
    this.label,
    this.caption,
    this.mepsParagraphId,
    this.verseNumber,
  });

  /// Début du marqueur (calculé une seule fois).
  late final Duration startDuration = parseTime(startTime);

  /// Durée du marqueur (calculée une seule fois).
  late final Duration durationValue = parseTime(duration);

  /// Fin du marqueur = début + durée.
  late final Duration endDuration = startDuration + durationValue;

  /// JSON de l'API : { duration, startTime, mepsParagraphId, verseNumber, label, caption }
  factory Marker.fromJson(Map<String, dynamic> json) {
    return Marker(
      duration: json['duration'] ?? '',
      startTime: json['startTime'] ?? '',
      label: json['label'] ?? '',
      caption: json['caption'] ?? '',
      verseNumber: json['verseNumber'],
      mepsParagraphId: json['mepsParagraphId'],
    );
  }

  /// Convertit une liste dynamique (JSON) en liste de [Marker].
  static List<Marker> listFromJson(dynamic data) {
    if (data is! List) return [];
    return data
        .whereType<Map>()
        .map((m) => Marker.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// Ligne de la table AudioMarker -> Marker
  factory Marker.fromDb(Map<String, dynamic> row) {
    return Marker(
      duration: ticksToTimeString((row['DurationTicks'] as int?) ?? 0),
      startTime: ticksToTimeString((row['StartTimeTicks'] as int?) ?? 0),
      label: (row['Label'] as String?) ?? '',
      caption: (row['Caption'] as String?) ?? '',
      mepsParagraphId: row['MepsParagraphId'] as int?,
      verseNumber: row['VerseNumber'] as int?,
    );
  }

  /// Marker -> Map pour l'insertion dans AudioMarker
  Map<String, dynamic> toDb(int audioId) => {
    'AudioId': audioId,
    'Label': label ?? '',
    'Caption': caption ?? '',
    'StartTimeTicks': timeStringToTicks(startTime),
    'DurationTicks': timeStringToTicks(duration),
    'MepsParagraphId': mepsParagraphId,
    'VerseNumber': verseNumber,
  };

  Map<String, dynamic> toJson() => {
    'duration': duration,
    'startTime': startTime,
    if (label != null) 'label': label ?? '',
    if (caption != null) 'caption': caption ?? '',
    if (verseNumber != null) 'verseNumber': verseNumber,
    if (mepsParagraphId != null) 'mepsParagraphId': mepsParagraphId,
  };

  /// "HH:MM:SS.mmm", "MM:SS.mmm" ou "SS.mmm" -> Duration (précision à la microseconde)
  static Duration parseTime(String time) {
    if (time.isEmpty) return Duration.zero;
    double seconds = 0;
    for (final part in time.split(':')) {
      seconds = seconds * 60 + (double.tryParse(part) ?? 0);
    }
    return Duration(microseconds: (seconds * 1000000).round());
  }

  /// "HH:MM:SS.mmm" -> ticks (1 tick = 100 ns)
  static int timeStringToTicks(String time) {
    return parseTime(time).inMicroseconds * 10;
  }

  /// ticks (100 ns) -> "HH:MM:SS.mmm"
  static String ticksToTimeString(int ticks) {
    final totalMs = ticks ~/ 10000;
    final h = totalMs ~/ 3600000;
    final m = (totalMs % 3600000) ~/ 60000;
    final s = (totalMs % 60000) ~/ 1000;
    final ms = totalMs % 1000;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}.'
        '${ms.toString().padLeft(3, '0')}';
  }
}