import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:everary/i18n/i18n.dart';

/// Une semaine de réunion et le numéro (cahier ou Tour de Garde) qui la couvre.
typedef MeetingWeek = ({DateTime monday, Publication publication});

final RegExp _studyWatchtower = RegExp(r'^w(_|\d|$)');

/// Semaines consécutives autour de [around], tous numéros confondus.
Future<List<MeetingWeek>> loadMeetingWeeks(MepsLanguage language, {required bool workbook, required DateTime around}) async {
  final monday = DateTime(around.year, around.month, around.day - (around.weekday - 1));
  final weeks = <MeetingWeek>[];
  for (var offset = -8; offset <= 30; offset++) {
    final day = DateTime(monday.year, monday.month, monday.day + 7 * offset);
    final publications = await CatalogDatabase().getPublicationsForTheDay(language, date: day);
    final publication = publications.where((p) {
      final key = p.keySymbol.toLowerCase();
      return workbook ? key.startsWith('mwb') : _studyWatchtower.hasMatch(key);
    }).firstOrNull;
    if (publication != null) weeks.add((monday: day, publication: publication));
  }
  return weeks;
}

/// Liste des semaines à la suite. Le titre de l'article apparaît quand le numéro est téléchargé.
class MeetingWeekList extends StatelessWidget {
  const MeetingWeekList({super.key, required this.weeks, required this.current, required this.workbook, required this.onSelected});

  final List<MeetingWeek> weeks;

  /// Semaine mise en évidence.
  final DateTime current;
  final bool workbook;
  final ValueChanged<MeetingWeek> onSelected;

  static const double _rowHeight = 68;

  static String label(DateTime monday) {
    final locale = getSafeLocale();
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    final start = DateFormat(monday.month == sunday.month ? 'd' : 'd MMMM', locale).format(monday);
    return '$start – ${DateFormat('d MMMM', locale).format(sunday)}';
  }

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).primaryColor;
    final int selected = weeks.indexWhere((w) => !current.isBefore(w.monday) && current.isBefore(w.monday.add(const Duration(days: 7))));
    return SizedBox(
      width: double.maxFinite,
      height: (MediaQuery.of(context).size.height * 0.55).clamp(240.0, 480.0),
      child: ListView.builder(
        controller: ScrollController(initialScrollOffset: ((selected - 1) * _rowHeight).clamp(0.0, double.infinity)),
        itemExtent: _rowHeight,
        itemCount: weeks.length,
        itemBuilder: (context, i) {
          final week = weeks[i];
          final bool downloaded = week.publication.isDownloadedNotifier.value;
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            selected: i == selected,
            selectedTileColor: primary.withValues(alpha: 0.12),
            title: Text(label(week.monday), style: TextStyle(fontWeight: FontWeight.bold, color: i == selected ? primary : null)),
            subtitle: downloaded
                ? FutureBuilder<Map<String, dynamic>?>(
                    future: workbook ? fetchMidWeekMeeting(week.publication, week.monday) : fetchWeekendMeeting(week.publication, week.monday),
                    builder: (context, snapshot) => Text(
                      '${snapshot.data?['Title'] ?? week.publication.getShortTitle()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                : Text(week.publication.getShortTitle(), maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: downloaded ? null : Icon(JwIcons.cloud_arrow_down, color: primary, semanticLabel: i18n().action_download),
            onTap: () => onSelected(week),
          );
        },
      ),
    );
  }
}
