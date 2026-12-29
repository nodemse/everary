import 'package:flutter/services.dart' show MethodChannel;
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Un rendez-vous à verser dans l'agenda du téléphone.
typedef CalendarEntry = ({String uid, String title, DateTime start, Duration duration, String location, bool weekly});

/// Fichier iCalendar (RFC 5545). Les heures sont « flottantes » : 19:30 reste 19:30, même après un changement d'heure.
String buildIcs(List<CalendarEntry> entries, {DateTime? now}) {
  String two(int n) => '$n'.padLeft(2, '0');
  String stamp(DateTime d) => '${d.year}${two(d.month)}${two(d.day)}T${two(d.hour)}${two(d.minute)}00';
  String escape(String s) => s
      .replaceAll('\\', '\\\\')
      .replaceAll(';', '\\;')
      .replaceAll(',', '\\,')
      .replaceAll('\r', '')
      .replaceAll('\n', '\\n');

  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Everary//FR',
    for (final entry in entries) ...[
      'BEGIN:VEVENT',
      'UID:${entry.uid}@everary',
      'DTSTAMP:${stamp((now ?? DateTime.now()).toUtc())}Z',
      'DTSTART:${stamp(entry.start)}',
      'DTEND:${stamp(entry.start.add(entry.duration))}',
      if (entry.weekly) 'RRULE:FREQ=WEEKLY',
      'SUMMARY:${escape(entry.title)}',
      if (entry.location.isNotEmpty) 'LOCATION:${escape(entry.location)}',
      'END:VEVENT',
    ],
    'END:VCALENDAR',
    '',
  ].join('\r\n');
}

/// Ouvre le fichier dans l'agenda de l'appareil ; à défaut, propose de le partager.
Future<void> exportToCalendar(List<CalendarEntry> entries) async {
  if (entries.isEmpty) return;
  // Android : l'agenda du téléphone s'ouvre avec l'événement rempli (un fichier .ics n'est pas
  // toujours accepté). Plusieurs événements d'un coup passent par le fichier.
  if (Platform.isAndroid && entries.length == 1 && !entries.first.weekly) {
    final entry = entries.first;
    final wholeDays = entry.duration.inHours >= 24 && entry.start.hour == 0 && entry.start.minute == 0;
    // Une journée entière se compte en temps universel, sinon elle glisse d'un jour
    final begin = wholeDays ? DateTime.utc(entry.start.year, entry.start.month, entry.start.day) : entry.start;
    try {
      final opened = await const MethodChannel('com.application.app/content_resolver').invokeMethod<bool>('insertEvent', {
        'title': entry.title,
        'begin': begin.millisecondsSinceEpoch,
        'end': begin.add(entry.duration).millisecondsSinceEpoch,
        'location': entry.location,
        'allDay': wholeDays,
      });
      if (opened == true) return;
    } catch (_) {}
  }
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/everary.ics');
  await file.writeAsString(buildIcs(entries));
  final result = await OpenFile.open(file.path, type: 'text/calendar');
  if (result.type != ResultType.done) {
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'text/calendar')]));
  }
}
