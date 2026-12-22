import 'dart:typed_data';

import 'package:html/parser.dart' as html_parser;

import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';

/// Partie du programme de la réunion de semaine, avec son décalage en minutes depuis le début.
typedef ProgramPart = ({String title, int minutes, int offset});

/// Jour et heure de la réunion de semaine de l'assemblée, pour la semaine de [date].
Future<DateTime?> midweekMeetingOfWeek(DateTime date) async {
  final congregations = await UserdataDatabase().getCongregations();
  final congregation = congregations.where((c) => c.midweekWeekday != null && c.midweekTime != null).firstOrNull;
  if (congregation == null) return null;
  final monday = DateTime(date.year, date.month, date.day - (date.weekday - 1));
  return congregation.getMidweekMeeting(monday);
}

/// Programme du cahier « Vie et ministère » affiché dans l'onglet Réunions (vide s'il n'est pas téléchargé).
Future<List<ProgramPart>> loadMidweekProgram() async {
  final publication = AppDataService().midweekMeetingPub.value;
  final documentId = AppDataService().midweekMeeting.value?['MepsDocumentId'] as int?;
  if (publication == null || documentId == null || !publication.isDownloadedNotifier.value) return [];
  if (publication.documentsManager == null) {
    publication.documentsManager = DocumentsManager(publication: publication);
    await publication.documentsManager!.initializeDatabaseAndData();
  }
  final rows = await publication.documentsManager!.database
      .rawQuery('SELECT Content FROM Document WHERE MepsDocumentId = ?', [documentId]);
  if (rows.isEmpty || rows.first['Content'] == null) return [];
  final html = html_parser.parseFragment(decodeBlobContent(rows.first['Content'] as Uint8List, publication.hash!));
  return parseProgram([
    for (final node in html.querySelectorAll('h3, p'))
      (heading: node.localName == 'h3', text: node.text.replaceAll(RegExp(r'[\s\u00a0]+'), ' ').trim()),
  ]);
}

/// Extrait les parties « titre (N min) » et estime leur heure de passage : cantique, prière et
/// introduction au début, un conseil après chaque exposé d'élève et un cantique avant la dernière section.
List<ProgramPart> parseProgram(List<({bool heading, String text})> nodes) {
  final duration = RegExp(r'\((\d{1,2})\s*min');
  final parts = <({String title, int minutes})>[];
  String? heading;
  for (final node in nodes) {
    final match = duration.firstMatch(node.text);
    if (node.heading) {
      heading = node.text;
      if (match != null) {
        parts.add((title: node.text.substring(0, match.start).trim(), minutes: int.parse(match.group(1)!)));
        heading = null;
      }
    } else if (heading != null && match != null) {
      parts.add((title: heading, minutes: int.parse(match.group(1)!)));
      heading = null;
    }
  }

  // Les exposés d'élèves sont les parties courtes qui suivent les deux premières (discours et perles)
  var lastStudent = -1;
  for (var i = 2; i < parts.length && parts[i].minutes <= 6; i++) {
    lastStudent = i;
  }
  var offset = 6;
  final result = <ProgramPart>[];
  for (var i = 0; i < parts.length; i++) {
    result.add((title: parts[i].title, minutes: parts[i].minutes, offset: offset));
    offset += parts[i].minutes;
    if (i >= 2 && i <= lastStudent) offset += 1;
    if (i == lastStudent) offset += 5;
  }
  return result;
}
