import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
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
    EveraryStore.instance,
  ];
  List<PrepMeeting> _meetings = [];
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
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    var meetings = <PrepMeeting>[];
    try {
      meetings = await loadPrepWeek();
    } catch (_) {}
    if (mounted && request == _request) setState(() => _meetings = meetings);
  }

  Future<void> _open() async {
    await showPage(const MeetingPrepPage());
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.primaryColor;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          child: Material(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.r10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _open,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(JwIcons.check, color: color),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(
                          child: Text(i18n().prep_title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        ),
                        Icon(JwIcons.chevron_right, color: color),
                      ],
                    ),
                    for (final meeting in _meetings) ...[
                      const SizedBox(height: AppSpacing.s12),
                      Row(
                        children: [
                          Expanded(child: Text(meeting.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                          Text('${(meeting.progress * 100).round()} %', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: meeting.progress, minHeight: 6, color: color, backgroundColor: color.withValues(alpha: 0.2)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
