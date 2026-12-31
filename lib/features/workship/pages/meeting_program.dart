import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/app/services/congregation/congregation_service.dart';
import 'dart:typed_data';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:intl/intl.dart';

import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';

/// Durée totale d'une réunion, cantiques et prières compris.
const int meetingMinutes = 105;

/// Partie du programme de la réunion de semaine, avec son décalage en minutes depuis le début.
typedef ProgramPart = ({String title, int minutes, int offset, int pid});

/// Titre ou paragraphe du cahier ; [section] vaut 'gems', 'ministry' ou 'life'.
typedef ProgramNode = ({bool heading, String text, int pid, String section});

final RegExp _spaces = RegExp(r'[\s\u00a0]+');
final RegExp _duration = RegExp(r'\((\d{1,2})\s*min');
final RegExp _numbered = RegExp(r'^\d+\s*\.');

List<ProgramNode> programNodes(dom.DocumentFragment html) {
  var section = '';
  final nodes = <ProgramNode>[];
  for (final node in html.querySelectorAll('h2, h3, p')) {
    if (node.localName == 'h2') {
      final classes = node.className;
      if (classes.contains('teal')) section = 'gems';
      if (classes.contains('gold')) section = 'ministry';
      if (classes.contains('maroon')) section = 'life';
      continue;
    }
    nodes.add((
      heading: node.localName == 'h3',
      text: node.text.replaceAll(_spaces, ' ').trim(),
      pid: int.tryParse(node.attributes['data-pid'] ?? '') ?? 0,
      section: section,
    ));
  }
  return nodes;
}

/// Horaire de chaque bloc : introduction, parties numérotées, cantique du milieu et conclusion.
/// Un conseil d'une minute suit la lecture de la Bible et chaque exposé d'élève.
List<ProgramPart> parseProgram(List<ProgramNode> nodes) {
  final timed = <({String title, int minutes, int pid, String section})>[];
  ProgramNode? heading;
  int? songPid;
  for (final node in nodes) {
    final match = _duration.firstMatch(node.text);
    if (node.heading) {
      // Titre sans durée ni numéro dans « Vie chrétienne » : le cantique
      if (match == null && node.section == 'life' && !_numbered.hasMatch(node.text)) songPid ??= node.pid;
      heading = node;
      if (match != null) {
        // « Cantique et prière | Paroles d'introduction (1 min) » : on garde le titre entier
        final title = _numbered.hasMatch(node.text) ? node.text.substring(0, match.start).trim() : node.text;
        timed.add((title: title, minutes: int.parse(match.group(1)!), pid: node.pid, section: node.section));
        heading = null;
      }
    } else if (heading != null && match != null) {
      timed.add((title: heading.text, minutes: int.parse(match.group(1)!), pid: heading.pid, section: heading.section));
      heading = null;
    }
  }

  final first = timed.indexWhere((p) => _numbered.hasMatch(p.title));
  if (first < 0) return [];
  final result = <ProgramPart>[];
  if (first > 0) result.add((title: timed.first.title, minutes: 6, offset: 0, pid: timed.first.pid));
  var offset = 6;
  var song = false;
  var number = 0;
  for (final part in timed.skip(first)) {
    if (!_numbered.hasMatch(part.title)) {
      result.add((title: part.title, minutes: meetingMinutes - offset, offset: offset, pid: part.pid));
      break;
    }
    number++;
    if (part.section == 'life' && !song) {
      song = true;
      if (songPid != null) result.add((title: '', minutes: 5, offset: offset, pid: songPid));
      offset += 5;
    }
    result.add((title: part.title, minutes: part.minutes, offset: offset, pid: part.pid));
    offset += part.minutes;
    if (number == 3 || (part.section == 'ministry' && part.minutes <= 6)) offset += 1;
  }
  return result;
}

/// Jour et heure de la réunion de semaine de l'assemblée, pour la semaine de [date].
Future<DateTime?> midweekMeetingOfWeek(DateTime date) async {
  final congregations = await CongregationService.getMine();
  bool hasTime(Congregation c) => c.midweekWeekday != null && c.midweekTime != null;
  final chosen = await CongregationService.preferred(congregations);
  final congregation = chosen != null && hasTime(chosen) ? chosen : congregations.where(hasTime).firstOrNull;
  if (congregation == null) return null;
  final monday = DateTime(date.year, date.month, date.day - (date.weekday - 1));
  return congregation.getMidweekMeeting(monday);
}

/// Inscrit les heures de passage au-dessus des titres du cahier. L'heure est portée par un attribut,
/// hors des paragraphes : les surlignages existants ne sont pas décalés.
Future<String> addMeetingTimes(String html) async {
  if (!Personalization.meetingTimes) return html;
  final start = await midweekMeetingOfWeek(DateTime.now());
  if (start == null) return html;
  final format = DateFormat('HH:mm');
  var result = html;
  for (final part in parseProgram(programNodes(html_parser.parseFragment(html)))) {
    final from = format.format(start.add(Duration(minutes: part.offset)));
    final to = format.format(start.add(Duration(minutes: part.offset + part.minutes)));
    final tag = RegExp('<h3\\b[^>]*\\bdata-pid="${part.pid}"');
    result = result.replaceFirstMapped(
      tag,
      (m) => '<div class="everary-time" data-time="$from – $to"></div>${m[0]}',
    );
  }
  return result;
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
  return parseProgram(programNodes(html)).where((p) => _numbered.hasMatch(p.title)).toList();
}
