import 'dart:typed_data';

import 'package:html/parser.dart' as html_parser;
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

class _Meeting {
  _Meeting(this.title, this.publication, this.documentId, this.parts, this.done);
  final String title;
  final Publication publication;
  final int documentId;
  final List<({int paragraph, String title})> parts;
  final EveraryItem done;

  Set<int> get checked => done.list<num>('done').map((e) => e.toInt()).toSet();
  double get progress => parts.isEmpty ? 0 : parts.where((p) => checked.contains(p.paragraph)).length / parts.length;
}

/// Parties d'un article de réunion : les questions d'étude, sinon les intertitres.
Future<List<({int paragraph, String title})>> _parts(Publication publication, int documentId) async {
  if (publication.documentsManager == null) {
    publication.documentsManager = DocumentsManager(publication: publication);
    await publication.documentsManager!.initializeDatabaseAndData();
  }
  final rows = await publication.documentsManager!.database
      .rawQuery('SELECT Content FROM Document WHERE MepsDocumentId = ?', [documentId]);
  if (rows.isEmpty || rows.first['Content'] == null) return [];
  final html = html_parser.parseFragment(decodeBlobContent(rows.first['Content'] as Uint8List, publication.hash!));
  var nodes = html.querySelectorAll('p.qu[data-pid]');
  if (nodes.isEmpty) nodes = html.querySelectorAll('h3[data-pid]');
  if (nodes.isEmpty) nodes = html.querySelectorAll('h2[data-pid]');
  return [
    for (final node in nodes)
      if (node.text.trim().isNotEmpty)
        (paragraph: int.tryParse(node.attributes['data-pid'] ?? '') ?? 0, title: node.text.replaceAll(RegExp(r'\s+'), ' ').trim()),
  ];
}

Future<List<_Meeting>> _loadWeek() async {
  final data = AppDataService();
  final result = <_Meeting>[];
  for (final (title, publication, meeting) in [
    (i18n().navigation_workship_life_and_ministry, data.midweekMeetingPub.value, data.midweekMeeting.value),
    (i18n().navigation_workship_watchtower_study, data.weekendMeetingPub.value, data.weekendMeeting.value),
  ]) {
    final documentId = meeting?['MepsDocumentId'] as int?;
    if (publication == null || documentId == null || !publication.isDownloadedNotifier.value) continue;
    final guid = 'prep-${publication.mepsLanguage.languageId}-$documentId';
    final done = await EveraryStore.instance.get(guid) ?? EveraryItem(guid: guid, type: EveraryTypes.meetingPrep);
    result.add(_Meeting(title, publication, documentId, await _parts(publication, documentId), done));
  }
  return result;
}

class MeetingPrepPage extends StatelessWidget {
  const MeetingPrepPage({super.key});

  Future<void> _toggle(_Meeting meeting, int paragraph, bool value) async {
    final checked = meeting.checked;
    value ? checked.add(paragraph) : checked.remove(paragraph);
    meeting.done.data['done'] = checked.toList()..sort();
    meeting.done.date = DateTime.now().toIso8601String();
    await EveraryStore.instance.save(meeting.done);
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().prep_title,
      subTitle: i18n().prep_subtitle,
      body: EveraryListBuilder<List<_Meeting>>(
        load: _loadWeek,
        builder: (context, meetings) {
          if (meetings.isEmpty) {
            return Center(
              child: Padding(padding: const EdgeInsets.all(AppSpacing.s20), child: Text(i18n().prep_none, textAlign: TextAlign.center)),
            );
          }
          final total = meetings.fold<double>(0, (sum, m) => sum + m.progress) / meetings.length;
          return ListView(
            padding: const EdgeInsets.only(bottom: 30),
            children: [
              EveraryCard(child: EveraryProgress(value: total, label: i18n().prep_week_total('${(total * 100).round()}'))),
              for (final meeting in meetings) ...[
                EverarySectionTitle(
                  meeting.title,
                  trailing: TextButton.icon(
                    icon: const Icon(JwIcons.chevron_right),
                    label: Text(i18n().prep_open),
                    onPressed: () => showDocumentPage(context, meeting.documentId, meeting.publication.mepsLanguage.languageId),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                  child: EveraryProgress(value: meeting.progress, label: i18n().prep_percent('${(meeting.progress * 100).round()}')),
                ),
                for (final part in meeting.parts)
                  ListTile(
                    leading: Checkbox(
                      value: meeting.checked.contains(part.paragraph),
                      onChanged: (value) => _toggle(meeting, part.paragraph, value ?? false),
                    ),
                    title: Text(part.title, maxLines: 3, overflow: TextOverflow.ellipsis),
                    onTap: () => showDocumentPage(
                      context,
                      meeting.documentId,
                      meeting.publication.mepsLanguage.languageId,
                      startParagraphId: part.paragraph,
                      endParagraphId: part.paragraph,
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
