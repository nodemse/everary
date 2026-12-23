import 'dart:typed_data';

import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';

/// Élément à préparer : une partie du cahier ou une question de La Tour de Garde.
class PrepPart {
  PrepPart({required this.paragraph, required this.title, this.startParagraph});

  /// Identifiant du titre ou de la question (sert à enregistrer la case cochée).
  final int paragraph;
  final String title;

  /// Paragraphe à ouvrir.
  final int? startParagraph;

  final List<String> fields = [];
  bool video = false;
  final List<({String label, int documentId})> links = [];

  /// Déduit des surlignages ou des cases déjà remplies.
  bool prepared = false;
}

final RegExp _spaces = RegExp(r'[\s\u00a0]+');
final RegExp _publicationLink = RegExp(r'^jwpub://p/[A-Za-z]+:(\d+)');

String _text(dom.Element node) => node.text.replaceAll(_spaces, ' ').trim();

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
      if (match != null) current?.links.add((label: _text(node), documentId: int.parse(match.group(1)!)));
    }
  }
  for (final part in all) {
    if (part != study) part.links.clear();
  }
  return [for (final part in all) if (part.fields.isNotEmpty || part.video || part == study) part];
}

/// La Tour de Garde : chaque question avec ses paragraphes ; surligner un mot suffit à la préparer.
List<PrepPart> watchtowerParts(dom.DocumentFragment html, Set<int> highlighted) {
  final paragraphs = html.querySelectorAll('p[data-rel-pid]');
  return [
    for (final question in html.querySelectorAll('p.qu[data-pid]'))
      () {
        final pid = int.tryParse(question.attributes['data-pid'] ?? '') ?? 0;
        final related = [
          for (final paragraph in paragraphs)
            if (RegExp('\\b$pid\\b').hasMatch(paragraph.attributes['data-rel-pid'] ?? ''))
              int.tryParse(paragraph.attributes['data-pid'] ?? '') ?? 0,
        ];
        return PrepPart(paragraph: pid, title: _text(question), startParagraph: related.firstOrNull ?? pid)
          ..prepared = related.any(highlighted.contains);
      }(),
  ];
}

Future<List<PrepPart>> loadPrepParts(Publication publication, int documentId, {required bool watchtower}) async {
  if (publication.documentsManager == null) {
    publication.documentsManager = DocumentsManager(publication: publication);
    await publication.documentsManager!.initializeDatabaseAndData();
  }
  final rows = await publication.documentsManager!.database
      .rawQuery('SELECT Content FROM Document WHERE MepsDocumentId = ?', [documentId]);
  if (rows.isEmpty || rows.first['Content'] == null) return [];
  final html = html_parser.parseFragment(decodeBlobContent(rows.first['Content'] as Uint8List, publication.hash!));

  if (watchtower) {
    final ranges = await UserdataDatabase().getBlockRangesFromDocumentId(documentId, publication.mepsLanguage.languageId);
    final parts = watchtowerParts(html, {for (final range in ranges) range.identifier});
    if (parts.isNotEmpty) return parts;
  }
  final parts = midweekParts(html);
  final filled = {
    for (final field in await UserdataDatabase().getInputFieldsFromDocumentId(documentId))
      if ('${field['Value'] ?? ''}'.trim().isNotEmpty) '${field['TextTag']}',
  };
  for (final part in parts) {
    part.prepared = part.fields.any(filled.contains);
  }
  return parts;
}
