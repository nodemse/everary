import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/features/workship/pages/workship_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/document_tile.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

typedef _Meeting = ({Publication publication, Map<String, dynamic>? document, String? context});

/// Section « Réunions » de l'accueil, comme JW Library : la semaine affichée (que l'on peut
/// changer), les deux publications de réunion et le lien vers la page « Culte ».
class MeetingsSection extends StatefulWidget {
  const MeetingsSection({super.key});

  @override
  State<MeetingsSection> createState() => _MeetingsSectionState();
}

class _MeetingsSectionState extends State<MeetingsSection> {
  late final List<Listenable> _sources = [CatalogDatabase().ready, EverarySettings().workshipLanguage];
  final Set<Publication> _watched = {};
  DateTime _date = DateTime.now();
  List<_Meeting> _meetings = const [];
  int _request = 0;

  @override
  void initState() {
    super.initState();
    for (final source in _sources) {
      source.addListener(_load);
    }
    _load();
  }

  @override
  void dispose() {
    for (final source in _sources) {
      source.removeListener(_load);
    }
    for (final publication in _watched) {
      publication.isDownloadedNotifier.removeListener(_load);
    }
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final request = ++_request;
    final date = _date;
    final publications = await CatalogDatabase().getPublicationsForTheDay(EverarySettings().workshipLanguage.value, date: date);
    final meetings = <_Meeting>[];
    // Cahier « Vie et ministère » puis Tour de Garde, comme JW Library
    for (final (pattern, midweek) in [(RegExp('mwb'), true), (RegExp(r'(?<!m)w'), false)]) {
      final publication = publications.where((p) => p.keySymbol.contains(pattern)).firstOrNull;
      if (publication == null) continue;
      // Le contenu apparaît tout seul à la fin du téléchargement
      if (_watched.add(publication)) publication.isDownloadedNotifier.addListener(_load);
      final document = midweek ? await fetchMidWeekMeeting(publication, date) : await fetchWeekendMeeting(publication, date);
      meetings.add((publication: publication, document: document, context: publication.getTitle()));
    }
    if (mounted && request == _request) setState(() => _meetings = meetings);
  }

  void _show(DateTime date) {
    setState(() => _date = date);
    _load();
  }

  static DateTime _monday(DateTime date) => DateTime(date.year, date.month, date.day - date.weekday + 1);

  String get _week {
    final locale = getSafeLocale();
    final monday = _monday(_date);
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    final start = monday.month == sunday.month ? '${monday.day}' : DateFormat.MMMMd(locale).format(monday);
    final range = '$start-${DateFormat.MMMMd(locale).format(sunday)}';
    return monday == _monday(DateTime.now()) ? '$range · ${i18n().labels_this_week}' : range;
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2016), lastDate: DateTime(DateTime.now().year + 2));
    if (date != null && mounted) _show(date);
  }

  @override
  Widget build(BuildContext context) {
    final double padding = AppDimensions.getContentPadding();
    final Color muted = subduedColor(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(i18n().pub_attributes_meetings, style: tabSectionTitleStyle(context)),
                    Text(_week, style: TextStyle(fontSize: 13, color: muted)),
                  ],
                ),
              ),
              IconButton(icon: Icon(JwIcons.chevron_left, color: jwAccentFill(context)), onPressed: () => _show(DateTime(_date.year, _date.month, _date.day - 7))),
              IconButton(icon: Icon(JwIcons.calendar, color: jwAccentFill(context)), onPressed: _pickDate),
              IconButton(icon: Icon(JwIcons.chevron_right, color: jwAccentFill(context)), onPressed: () => _show(DateTime(_date.year, _date.month, _date.day + 7))),
            ],
          ),
          for (final meeting in _meetings)
            Padding(padding: const EdgeInsets.only(top: AppSpacing.s8), child: _tile(meeting)),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => showPage(const WorkShipPage(fromHome: true)),
              iconAlignment: IconAlignment.end,
              icon: const Icon(JwIcons.chevron_right, size: 18),
              label: Text(i18n().label_other_meeting_publications),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(_Meeting meeting) {
    final publication = meeting.publication;
    final document = meeting.document;

    if (document == null) {
      // Pas encore téléchargée : le toucher lance le téléchargement
      return ValueListenableBuilder<double>(
        valueListenable: publication.progressNotifier,
        builder: (context, progress, _) => EveraryTile(
          title: publication.issueTitle.isNotEmpty ? publication.issueTitle : publication.title,
          subtitle: meeting.context,
          icon: JwIcons.cloud_arrow_down,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          onTap: () {
            if (publication.isDownloadedNotifier.value) {
              showPage(const WorkShipPage(fromHome: true));
            } else {
              publication.download(context);
            }
          },
        ),
      );
    }

    final String? filePath = document['FilePath'];
    final String title = (document['Title'] ?? '').toString().trim();
    return DocumentTile(
      publication: publication,
      mepsDocumentId: document['MepsDocumentId'],
      title: title,
      subtitle: meeting.context,
      imagePath: filePath != null && publication.path != null ? '${publication.path!}/$filePath' : null,
      height: AppDimensions.menuItemHeight(),
      qrTitle: title,
      isWorkship: true,
    );
  }
}
