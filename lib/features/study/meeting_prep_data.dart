import 'dart:typed_data';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Élément à préparer : une partie du cahier ou une question de La Tour de Garde.
class PrepPart {
  PrepPart({required this.paragraph, required this.title, this.startParagraph, this.documentId, this.reading});

  /// Lecture de la Bible de la semaine : premier chapitre à ouvrir.
  final ({int book, int chapter, int verse, int lastChapter, int lastVerse})? reading;

  /// Document de la question quand il n'est pas celui de la réunion (étude biblique).
  final int? documentId;

  /// Questions des textes étudiés, affichées en déroulant la partie.
  final List<PrepPart> children = [];

  /// Identifiant de la case cochée.
  String get key => reading != null ? 'reading' : (documentId == null ? '$paragraph' : '$documentId:$paragraph');

  /// Identifiant du titre ou de la question (sert à enregistrer la case cochée).
  final int paragraph;
  final String title;

  /// Paragraphe à ouvrir.
  final int? startParagraph;

  final List<String> fields = [];
  bool video = false;
  final List<({String label, int documentId, int? first, int? last})> links = [];

  /// Déduit des surlignages ou des cases déjà remplies.
  bool prepared = false;
}

final RegExp _spaces = RegExp(r'[\s\u00a0]+');
final RegExp _publicationLink = RegExp(r'^jwpub://p/[A-Za-z]+:(\d+)(?:/(\d+)(?:-(\d+))?)?');

String _text(dom.Element node) => node.text.replaceAll(_spaces, ' ').trim();

final RegExp _bibleLink = RegExp(r'^jwpub://b/[^/]+/(\d+):(\d+):(\d+)(?:-\d+:(\d+):(\d+))?');

/// « Lecture hebdomadaire : Ézéchiel 9-10 », d'après le titre biblique en tête du cahier.
PrepPart? weeklyReadingPart(dom.DocumentFragment html, String Function(String) title) {
  for (final heading in html.querySelectorAll('h2')) {
    final link = heading.querySelector('a[href^="jwpub://b/"]');
    final match = _bibleLink.firstMatch(link?.attributes['href'] ?? '');
    if (match == null) continue;
    // Le titre du cahier est en capitales
    final text = _text(heading).toLowerCase().replaceFirstMapped(RegExp(r'\p{L}', unicode: true), (m) => m[0]!.toUpperCase());
    final chapter = int.parse(match.group(2)!);
    final verse = int.parse(match.group(3)!);
    return PrepPart(
      paragraph: 0,
      title: title(text),
      reading: (
        book: int.parse(match.group(1)!),
        chapter: chapter,
        verse: verse,
        lastChapter: int.tryParse(match.group(4) ?? '') ?? chapter,
        lastVerse: int.tryParse(match.group(5) ?? '') ?? verse,
      ),
    );
  }
  return null;
}

/// Cahier : les parties qui ont une case à remplir ou une vidéo, et l'étude biblique avec ses liens.
List<PrepPart> midweekParts(dom.DocumentFragment html) {
  final all = <PrepPart>[];
  var life = false;
  PrepPart? current;
  PrepPart? study;
  for (final node in html.querySelectorAll('h2, h3, textarea, [data-video], a[href^="jwpub://p/"]')) {
    if (node.localName == 'h2') {
      if (node.className.contains('maroon')) life = true;
    } else if (node.localName == 'h3') {
      final paragraph = int.tryParse(node.attributes['data-pid'] ?? '') ?? 0;
      current = PrepPart(paragraph: paragraph, title: _text(node), startParagraph: paragraph);
      all.add(current);
      // La dernière partie numérotée de « Vie chrétienne » est l'étude biblique de l'assemblée
      if (life && RegExp(r'^\d+\s*\.').hasMatch(current.title)) study = current;
    } else if (node.localName == 'textarea') {
      final id = node.attributes['id'];
      if (id != null) current?.fields.add(id);
    } else if (node.attributes.containsKey('data-video')) {
      current?.video = true;
    } else {
      final match = _publicationLink.firstMatch(node.attributes['href'] ?? '');
      if (match != null) {
        current?.links.add((
          label: _text(node).replaceAll(RegExp(r'[,;]$'), ''),
          documentId: int.parse(match.group(1)!),
          first: int.tryParse(match.group(2) ?? ''),
          last: int.tryParse(match.group(3) ?? match.group(2) ?? ''),
        ));
      }
    }
  }
  for (final part in all) {
    if (part != study) part.links.clear();
  }
  return [for (final part in all) if (part.fields.isNotEmpty || part.video || part == study) part];
}

/// Questions d'un texte d'étude, avec les paragraphes et les cases de chacune.
/// Une question est préparée dès qu'un mot est surligné dans ses paragraphes ou qu'une de ses cases est remplie.
List<PrepPart> questionParts(
  dom.DocumentFragment html,
  Set<int> highlighted,
  Set<String> filled, {
  int? documentId,
  int? first,
  int? last,
}) {
  final paragraphs = html.querySelectorAll('p[data-rel-pid]');
  final result = <PrepPart>[];
  PrepPart? current;
  for (final node in html.querySelectorAll('p.qu[data-pid], textarea')) {
    if (node.localName == 'textarea') {
      final id = node.attributes['id'];
      if (id == null) continue;
      current?.fields.add(id);
      if (filled.contains(id)) current?.prepared = true;
      continue;
    }
    final pid = int.tryParse(node.attributes['data-pid'] ?? '') ?? 0;
    final related = [
      for (final paragraph in paragraphs)
        if (RegExp('\\b$pid\\b').hasMatch(paragraph.attributes['data-rel-pid'] ?? ''))
          int.tryParse(paragraph.attributes['data-pid'] ?? '') ?? 0,
    ];
    final start = related.firstOrNull ?? pid;
    // Seule une partie du chapitre est étudiée
    if (first != null && (start < first || start > (last ?? first))) {
      current = null;
      continue;
    }
    current = PrepPart(paragraph: pid, title: _text(node), startParagraph: start, documentId: documentId)
      ..prepared = related.any(highlighted.contains);
    result.add(current);
  }
  return result;
}

Future<Set<int>> _highlighted(int documentId, int mepsLanguageId) async {
  final ranges = await UserdataDatabase().getBlockRangesFromDocumentId(documentId, mepsLanguageId);
  return {for (final range in ranges) range.identifier};
}

Future<Set<String>> _filled(int documentId) async => {
  for (final field in await UserdataDatabase().getInputFieldsFromDocumentId(documentId))
    if ('${field['Value'] ?? ''}'.trim().isNotEmpty) '${field['TextTag']}',
};

Future<dom.DocumentFragment?> _documentHtml(Database database, Publication publication, int documentId) async {
  final rows = await database.rawQuery('SELECT Content FROM Document WHERE MepsDocumentId = ?', [documentId]);
  if (rows.isEmpty || rows.first['Content'] == null) return null;
  return html_parser.parseFragment(decodeBlobContent(rows.first['Content'] as Uint8List, publication.hash!));
}

/// Étude biblique : les questions des textes liés (si leur publication est téléchargée).
Future<void> _loadStudy(PrepPart study, int mepsLanguageId) async {
  for (final link in study.links) {
    final highlighted = await _highlighted(link.documentId, mepsLanguageId);
    final filled = await _filled(link.documentId);
    var questions = <PrepPart>[];
    Database? database;
    try {
      final publication = await getPublication(link.documentId, mepsLanguageId);
      if (publication != null && publication.isDownloadedNotifier.value) {
        database = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
        final html = await _documentHtml(database, publication, link.documentId);
        if (html != null) {
          questions = questionParts(html, highlighted, filled,
              documentId: link.documentId, first: link.first, last: link.last);
        }
      }
    } catch (e) {
      AppLogger.logger.w('Étude biblique : $e');
    } finally {
      await database?.close();
    }
    // Texte sans question (ou pas téléchargé) : une ligne pour le texte entier
    study.children.addAll(questions.isNotEmpty
        ? questions
        : [
            PrepPart(paragraph: 0, title: link.label, startParagraph: link.first, documentId: link.documentId)
              ..prepared = highlighted.isNotEmpty || filled.isNotEmpty,
          ]);
  }
}

Future<List<PrepPart>> loadPrepParts(Publication publication, int documentId, {required bool watchtower}) async {
  final database = await openReadOnlyDatabase(publication.databasePath!, singleInstance: false);
  final dom.DocumentFragment? html;
  try {
    html = await _documentHtml(database, publication, documentId);
  } finally {
    await database.close();
  }
  if (html == null) return [];
  final language = publication.mepsLanguage.languageId;
  final filled = await _filled(documentId);

  if (watchtower) {
    final parts = questionParts(html, await _highlighted(documentId, language), filled);
    if (parts.isNotEmpty) return parts;
  }
  final parts = midweekParts(html);
  for (final part in parts) {
    part.prepared = part.fields.any(filled.contains);
    if (part.links.isNotEmpty) await _loadStudy(part, language);
  }
  // En tout premier : la lecture de la Bible de la semaine
  final reading = weeklyReadingPart(html, i18n().prep_weekly_reading);
  return [?reading, ...parts];
}
