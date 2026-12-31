import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/shared/actions/note_webview_actions.dart' show findDownloadedBible;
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

  Set<String> get checked => done.list<dynamic>('done').map((e) => '${e is num ? e.toInt() : e}').toSet();
  bool isDone(PrepPart part) => part.prepared || checked.contains(part.key);

  /// De 0 à 1 ; une partie avec des questions avance question par question.
  double score(PrepPart part) {
    if (part.children.isEmpty || checked.contains(part.key)) return isDone(part) ? 1 : 0;
    return part.children.where(isDone).length / part.children.length;
  }

  double get progress => parts.isEmpty ? 0 : parts.fold<double>(0, (sum, p) => sum + score(p)) / parts.length;
}

Future<PrepMeeting?> loadPrepMeeting(String title, Publication? publication, Map<String, dynamic>? meeting, {required bool watchtower}) async {
  final documentId = meeting?['MepsDocumentId'] as int?;
  if (publication == null || documentId == null || !publication.isDownloadedNotifier.value) return null;
  final guid = 'prep-${publication.mepsLanguage.languageId}-$documentId';
  final done = await EveraryStore.instance.get(guid) ?? EveraryItem(guid: guid, type: EveraryTypes.meetingPrep);
  final parts = await loadPrepParts(publication, documentId, watchtower: watchtower);
  return PrepMeeting(title, publication, documentId, watchtower, parts, done);
}

Future<List<PrepMeeting>> loadPrepWeek() async {
  final data = AppDataService();
  return [
    ?await loadPrepMeeting(i18n().navigation_workship_life_and_ministry, data.midweekMeetingPub.value, data.midweekMeeting.value, watchtower: false),
    ?await loadPrepMeeting(i18n().navigation_workship_watchtower_study, data.weekendMeetingPub.value, data.weekendMeeting.value, watchtower: true),
  ];
}

class MeetingPrepPage extends StatefulWidget {
  const MeetingPrepPage({super.key});

  @override
  State<MeetingPrepPage> createState() => PrepMeetingPrepPageState();
}

class PrepMeetingPrepPageState extends State<MeetingPrepPage> {
  /// Change au retour d'un document : les surlignages et les cases remplies sont relus.
  int _reload = 0;

  /// Sections repliées et parties déroulées (conservées d'une relecture à l'autre).
  final Set<int> _closed = {};
  final Set<String> _expanded = {};

  @override
  void initState() {
    super.initState();
    UserdataDatabase.studyChanges.addListener(_refresh);
  }

  @override
  void dispose() {
    UserdataDatabase.studyChanges.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() => _reload++);
  }

  Future<void> _toggle(PrepMeeting meeting, PrepPart part, bool value) async {
    final checked = meeting.checked;
    value ? checked.add(part.key) : checked.remove(part.key);
    meeting.done.data['done'] = checked.toList()..sort();
    meeting.done.date = DateTime.now().toIso8601String();
    await EveraryStore.instance.save(meeting.done);
  }

  Future<void> _open(PrepMeeting meeting, {int? paragraph, int? lastParagraph, int? documentId}) async {
    await showDocumentPage(
      context,
      documentId ?? meeting.documentId,
      meeting.publication.mepsLanguage.languageId,
      startParagraphId: paragraph,
      endParagraphId: lastParagraph ?? paragraph,
    );
    if (mounted) setState(() => _reload++);
  }

  /// La lecture de la semaine s'ouvre dans la Bible, les autres parties dans le cahier.
  Future<void> _openPart(PrepMeeting meeting, PrepPart part) async {
    final reading = part.reading;
    if (reading == null) return _open(meeting, paragraph: part.startParagraph, documentId: part.documentId);
    // La Bible choisie si elle est téléchargée, sinon une autre Bible téléchargée
    final language = meeting.publication.mepsLanguage.languageId;
    final bible = PublicationRepository()
            .getAllPublications()
            .where((p) =>
                p.isBible() &&
                p.isDownloadedNotifier.value &&
                p.keySymbol == EverarySettings().lookupBible.value &&
                p.mepsLanguage.languageId == language)
            .firstOrNull ??
        findDownloadedBible();
    await showChapterView(
      context,
      bible?.keySymbol ?? EverarySettings().lookupBible.value,
      bible?.mepsLanguage.languageId ?? language,
      reading.book,
      reading.chapter,
      lastBookNumber: reading.book,
      lastChapterNumber: reading.lastChapter,
      // Les versets de la semaine sont mis en évidence
      firstVerseNumber: reading.verse,
      lastVerseNumber: reading.lastVerse,
    );
    if (mounted) setState(() => _reload++);
  }

  Widget _part(PrepMeeting meeting, PrepPart part, {bool child = false}) {
    final expanded = _expanded.contains(part.key);
    final answered = part.children.where(meeting.isDone).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsetsDirectional.only(start: child ? 48 : 16, end: 8),
          leading: Checkbox(
            value: meeting.score(part) >= 1,
            // Préparé d'après les surlignages ou les cases remplies : rien à cocher
            onChanged: part.prepared ? null : (value) => _toggle(meeting, part, value ?? false),
          ),
          title: Text(part.title, maxLines: 3, overflow: TextOverflow.ellipsis),
          subtitle: part.children.isEmpty ? null : Text('$answered / ${part.children.length}'),
          trailing: part.children.isNotEmpty
              ? IconButton(
                  icon: Icon(expanded ? JwIcons.chevron_up : JwIcons.chevron_down),
                  onPressed: () => setState(() => expanded ? _expanded.remove(part.key) : _expanded.add(part.key)),
                )
              : part.video
              ? const Icon(JwIcons.video, size: 20)
              : null,
          onTap: () => _openPart(meeting, part),
        ),
        if (part.links.isNotEmpty && !child)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 72, end: AppSpacing.s16),
            child: Wrap(
              spacing: AppSpacing.s8,
              children: [
                for (final link in part.links)
                  OutlinedButton(
                    child: Text(link.label),
                    onPressed: () => _open(meeting, documentId: link.documentId, paragraph: link.first, lastParagraph: link.last),
                  ),
              ],
            ),
          ),
        if (expanded)
          for (final question in part.children) _part(meeting, question, child: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().prep_title,
      subTitle: i18n().prep_subtitle,
      body: EveraryListBuilder<List<PrepMeeting>>(
        refreshKey: _reload,
        load: loadPrepWeek,
        builder: (context, meetings) {
          if (meetings.isEmpty) {
            return Center(
              child: Padding(padding: const EdgeInsets.all(AppSpacing.s20), child: Text(i18n().prep_none, textAlign: TextAlign.center)),
            );
          }
          final total = meetings.fold<double>(0, (sum, m) => sum + m.progress) / meetings.length;
          return ListView(
            padding: const EdgeInsets.only(top: AppSpacing.s16, bottom: 30),
            children: [
              EveraryCard(child: EveraryProgress(value: total, label: i18n().prep_week_total('${(total * 100).round()}'))),
              for (final meeting in meetings) ...[
                EverarySectionTitle(
                  meeting.title,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(onPressed: () => _open(meeting), child: Text(i18n().prep_open)),
                      IconButton(
                        tooltip: _closed.contains(meeting.documentId) ? i18n().prep_show_all : i18n().prep_hide_all,
                        icon: Icon(_closed.contains(meeting.documentId) ? JwIcons.chevron_down : JwIcons.chevron_up),
                        // Déplie ou replie la section et toutes ses questions
                        onPressed: () => setState(() {
                          final keys = [for (final p in meeting.parts) if (p.children.isNotEmpty) p.key];
                          if (_closed.remove(meeting.documentId)) {
                            _expanded.addAll(keys);
                          } else {
                            _closed.add(meeting.documentId);
                            _expanded.removeAll(keys);
                          }
                        }),
                      ),
                    ],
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
                if (!_closed.contains(meeting.documentId))
                  for (final part in meeting.parts) _part(meeting, part),
              ],
            ],
          );
        },
      ),
    );
  }
}
