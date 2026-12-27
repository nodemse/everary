import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/study/meeting_prep_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Carte de l'onglet Réunions : avancement de la semaine affichée, un tap ouvre la préparation.
class MeetingPrepCard extends StatefulWidget {
  const MeetingPrepCard({super.key});

  @override
  State<MeetingPrepCard> createState() => _MeetingPrepCardState();
}

class _MeetingPrepCardState extends State<MeetingPrepCard> {
  late final List<Listenable> _sources = [
    AppDataService().midweekMeeting,
    AppDataService().weekendMeeting,
    AppDataService().midweekMeetingPub,
    AppDataService().weekendMeetingPub,
    EveraryStore.instance,
    UserdataDatabase.studyChanges,
  ];
  /// Publications suivies : la carte apparaît dès la fin de leur téléchargement.
  final Set<Listenable> _downloads = {};
  List<PrepMeeting> _meetings = [];
  int _request = 0;
  /// Tant que la semaine n'est pas lue, la carte garde la place des deux réunions.
  bool _waiting = true;
  Timer? _giveUp;

  @override
  void initState() {
    super.initState();
    for (final source in _sources) {
      source.addListener(_load);
    }
    _load();
    // Aucune publication (rien de téléchargé) : le squelette finit par disparaître
    _giveUp = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _waiting = false);
    });
  }

  @override
  void dispose() {
    _giveUp?.cancel();
    for (final source in _sources) {
      source.removeListener(_load);
    }
    for (final download in _downloads) {
      download.removeListener(_load);
    }
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    for (final publication in [AppDataService().midweekMeetingPub.value, AppDataService().weekendMeetingPub.value]) {
      final download = publication?.isDownloadedNotifier;
      if (download != null && _downloads.add(download)) download.addListener(_load);
    }
    var meetings = <PrepMeeting>[];
    try {
      meetings = await loadPrepWeek();
    } catch (_) {}
    if (mounted && request == _request) {
      setState(() {
        _meetings = meetings;
        if (meetings.isNotEmpty) _waiting = false;
      });
    }
  }

  Future<void> _open() async {
    await showPage(const MeetingPrepPage());
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.primaryColor;
    final titleColor = theme.brightness == Brightness.dark ? Colors.white : Colors.black;
    return InkWell(
      onTap: _open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Même titre que « Réunion de semaine », avec le chevron
          Row(
            children: [
              Expanded(
                child: Text(i18n().prep_title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: titleColor)),
              ),
              Icon(JwIcons.chevron_right, color: titleColor, size: 28),
            ],
          ),
          if (_waiting && _meetings.isEmpty)
            for (int i = 0; i < 2; i++) ...const [
              SizedBox(height: AppSpacing.s12),
              SizedBox(height: 20, child: Align(alignment: AlignmentDirectional.centerStart, child: SkeletonBox(width: 150, height: 12))),
              SizedBox(height: AppSpacing.s4),
              SkeletonBox(width: double.infinity, height: 4),
            ],
          for (final meeting in _meetings) ...[
            const SizedBox(height: AppSpacing.s12),
            Row(
              children: [
                Expanded(child: Text(meeting.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text('${(meeting.progress * 100).round()} %', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            LinearProgressIndicator(value: meeting.progress, minHeight: 4, color: color, backgroundColor: color.withValues(alpha: 0.2)),
          ],
        ],
      ),
    );
  }
}
