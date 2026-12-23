import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/study/meeting_prep_data.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

class PrepMeeting {
  PrepMeeting(this.title, this.publication, this.documentId, this.watchtower, this.parts, this.done);
  final String title;
  final Publication publication;
  final int documentId;
  final bool watchtower;
  final List<PrepPart> parts;
  final EveraryItem done;

  Set<int> get checked => done.list<num>('done').map((e) => e.toInt()).toSet();
  bool isDone(PrepPart part) => part.prepared || checked.contains(part.paragraph);
  double get progress => parts.isEmpty ? 0 : parts.where(isDone).length / parts.length;
}

Future<List<PrepMeeting>> loadPrepWeek() async {
  final data = AppDataService();
  final result = <PrepMeeting>[];
  for (final (title, publication, meeting, watchtower) in [
    (i18n().navigation_workship_life_and_ministry, data.midweekMeetingPub.value, data.midweekMeeting.value, false),
    (i18n().navigation_workship_watchtower_study, data.weekendMeetingPub.value, data.weekendMeeting.value, true),
  ]) {
    final documentId = meeting?['MepsDocumentId'] as int?;
    if (publication == null || documentId == null || !publication.isDownloadedNotifier.value) continue;
    final guid = 'prep-${publication.mepsLanguage.languageId}-$documentId';
    final done = await EveraryStore.instance.get(guid) ?? EveraryItem(guid: guid, type: EveraryTypes.meetingPrep);
    final parts = await loadPrepParts(publication, documentId, watchtower: watchtower);
    result.add(PrepMeeting(title, publication, documentId, watchtower, parts, done));
  }
  return result;
}

class MeetingPrepPage extends StatefulWidget {
  const MeetingPrepPage({super.key});

  @override
  State<MeetingPrepPage> createState() => PrepMeetingPrepPageState();
}

class PrepMeetingPrepPageState extends State<MeetingPrepPage> {
  /// Change au retour d'un document : les surlignages et les cases remplies sont relus.
  int _reload = 0;

  Future<void> _toggle(PrepMeeting meeting, int paragraph, bool value) async {
    final checked = meeting.checked;
    value ? checked.add(paragraph) : checked.remove(paragraph);
    meeting.done.data['done'] = checked.toList()..sort();
    meeting.done.date = DateTime.now().toIso8601String();
    await EveraryStore.instance.save(meeting.done);
  }

  Future<void> _open(PrepMeeting meeting, {int? paragraph, int? documentId}) async {
    await showDocumentPage(
      context,
      documentId ?? meeting.documentId,
      meeting.publication.mepsLanguage.languageId,
      startParagraphId: paragraph,
      endParagraphId: paragraph,
    );
    if (mounted) setState(() => _reload++);
  }

  Widget _part(PrepMeeting meeting, PrepPart part) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: Checkbox(
            value: meeting.isDone(part),
            // Préparé d'après les surlignages ou les cases remplies : rien à cocher
            onChanged: part.prepared ? null : (value) => _toggle(meeting, part.paragraph, value ?? false),
          ),
          title: Text(part.title, maxLines: 3, overflow: TextOverflow.ellipsis),
          trailing: part.video ? const Icon(JwIcons.video, size: 20) : null,
          onTap: () => _open(meeting, paragraph: part.startParagraph),
        ),
        if (part.links.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 72, end: AppSpacing.s16),
            child: Wrap(
              spacing: AppSpacing.s8,
              children: [
                for (final link in part.links)
                  ActionChip(label: Text(link.label.replaceAll(RegExp(r'[,;]$'), '')), onPressed: () => _open(meeting, documentId: link.documentId)),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().prep_title,
      subTitle: i18n().prep_subtitle,
      body: EveraryListBuilder<List<PrepMeeting>>(
        key: ValueKey(_reload),
        load: loadPrepWeek,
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
                    onPressed: () => _open(meeting),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
                  child: EveraryProgress(value: meeting.progress, label: i18n().prep_percent('${(meeting.progress * 100).round()}')),
                ),
                if (meeting.watchtower && meeting.progress > 0 && meeting.progress < 1)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    child: FilledButton(
                      onPressed: () => _open(meeting, paragraph: meeting.parts.firstWhere((p) => !meeting.isDone(p)).startParagraph),
                      child: Text(i18n().prep_resume),
                    ),
                  ),
                for (final part in meeting.parts) _part(meeting, part),
              ],
            ],
          );
        },
      ),
    );
  }
}
