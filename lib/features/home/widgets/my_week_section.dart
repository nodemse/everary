import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/app/services/congregation/congregation_service.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/features/predication/pages/agenda_notifications.dart';
import 'package:everary/features/predication/pages/agenda_page.dart';
import 'package:everary/features/study/meeting_prep_page.dart';
import 'package:everary/features/workship/widgets/congregation_card.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Section de l'accueil : la prochaine réunion (avec sa préparation) et les rendez-vous des 7 jours.
class MyWeekSection extends StatefulWidget {
  const MyWeekSection({super.key});

  @override
  State<MyWeekSection> createState() => _MyWeekSectionState();
}

class _MyWeekSectionState extends State<MyWeekSection> {
  static const int _maxEvents = 3;

  late final List<Listenable> _sources = [EveraryStore.instance, UserdataDatabase.studyChanges, CatalogDatabase().ready, CongregationService.selection];
  ({DateTime date, Congregation congregation, double? progress})? _meeting;
  List<(DateTime, EveraryItem)> _events = const [];
  int _request = 0;

  @override
  void initState() {
    super.initState();
    for (final source in _sources) {
      source.addListener(_load);
    }
    _load();
    // Les bases s'ouvrent pendant le démarrage
    Future.delayed(const Duration(seconds: 1), _load);
  }

  @override
  void dispose() {
    for (final source in _sources) {
      source.removeListener(_load);
    }
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final request = ++_request;
    final now = DateTime.now();
    ({DateTime date, Congregation congregation, double? progress})? meeting;
    var events = <(DateTime, EveraryItem)>[];
    try {
      final congregation = await CongregationService.preferred();
      final next = congregation?.nextMeeting(now);
      if (congregation != null && next != null) {
        double? progress;
        try {
          final title = next['type'] == 'midweek' ? i18n().navigation_workship_life_and_ministry : i18n().navigation_workship_watchtower_study;
          progress = (await loadPrepWeek()).where((m) => m.title == title).firstOrNull?.progress;
        } catch (_) {}
        meeting = (date: next['date'] as DateTime, congregation: congregation, progress: progress);
      }
    } catch (_) {}
    try {
      final limit = DateTime(now.year, now.month, now.day + 8);
      for (final type in [EveraryTypes.agendaEvent, EveraryTypes.assignment]) {
        for (final item in await EveraryStore.instance.list(type)) {
          if (item.locked) continue;
          final date = AgendaNotifications.dateTimeOf(item);
          if (date.isAfter(now.subtract(const Duration(hours: 1))) && date.isBefore(limit)) events.add((date, item));
        }
      }
      events.sort((a, b) => a.$1.compareTo(b.$1));
    } catch (_) {}
    if (mounted && request == _request) {
      setState(() {
        _meeting = meeting;
        _events = events.take(_maxEvents).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_meeting == null && _events.isEmpty) return const SizedBox.shrink();
    final double padding = AppDimensions.getContentPadding();
    final locale = getSafeLocale();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => showPage(const AgendaPage()),
            child: HomeSectionTitleRow(text: i18n().home_week),
          ),
          if (_meeting case final meeting?)
            EveraryTile(
              title: meetingLabel(meeting.date),
              subtitle: [
                relativeDay(meeting.date),
                meeting.congregation.name,
                if (meeting.progress case final progress?) i18n().home_prepared('${(progress * 100).round()}'),
              ].where((s) => s.isNotEmpty).join(' · '),
              icon: JwIcons.kingdom_hall,
              dense: true,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s6),
              onTap: () => showPage(const MeetingPrepPage()),
            ),
          for (final (date, event) in _events)
            EveraryTile(
              title: event.text('title'),
              subtitle: [
                '${DateFormat.MMMEd(locale).format(date)} · ${DateFormat.Hm(locale).format(date)}',
                event.text('place'),
              ].where((s) => s.isNotEmpty).join(' · '),
              icon: JwIcons.calendar,
              dense: true,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s6),
              onTap: () => showPage(const AgendaPage()),
            ),
        ],
      ),
    );
  }
}
