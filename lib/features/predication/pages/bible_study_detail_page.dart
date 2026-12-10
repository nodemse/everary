import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/userdata/bible_study.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/widgets/predication_tiles.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:everary/shared/dialogs/app_time_picker.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Détail d'un cours biblique.
///
/// Les séances avec une vraie publication/repère (paragraphe ou verset) sont
/// créées depuis la page de lecture (document_page → reading_session_actions.dart)
/// et affichées ici en lecture. Le bouton "+" de cette page ne sert qu'à un
/// ajout manuel (date/heure/durée/notes), sans publication précise — c'est
/// voulu : plus de dialog de sélection de publication ou de paragraphe/verset.
class BibleStudyDetailPage extends StatefulWidget {
  final int bibleStudyId;
  final String studentName;

  const BibleStudyDetailPage({super.key, required this.bibleStudyId, required this.studentName});

  @override
  BibleStudyDetailPageState createState() => BibleStudyDetailPageState();
}

class BibleStudyDetailPageState extends State<BibleStudyDetailPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _sessions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() => _loading = true);
    final sessions = await _repository.getBibleStudySessions(widget.bibleStudyId);
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _loading = false;
    });
  }

  Future<void> _showManualSessionDialog({Map<String, dynamic>? existing}) async {
    final isEditing = existing != null;
    DateTime selectedDateTime = isEditing
        ? (DateTime.tryParse(existing['Date'] as String? ?? '') ?? DateTime.now())
        : DateTime.now();
    final existingDuration = isEditing ? ticksToDuration(existing['DurationTicks'] as int? ?? 0) : defaultBibleStudyDuration;
    final minutesController = TextEditingController(text: existingDuration.inMinutes.toString());
    final notesController = TextEditingController(text: isEditing ? (existing['Notes'] as String? ?? '') : '');
    bool isCompleted = isEditing ? ((existing['IsCompleted'] as int? ?? 0) == 1) : false;
    final locale = getSafeLocale();
    
    final result = await showAppDialog<bool>(
      context: context,
      titleText: isEditing ? i18n().predication_edit_session : i18n().predication_add_session_manually,
      useHorizontalPadding: true,
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Correction : Envelopper le ListTile dans un Material widget transparent
                Material(
                  color: Colors.transparent,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(i18n().predication_date_and_time),
                    subtitle: Text(DateFormat('EEEE d MMMM y • HH:mm', locale).format(selectedDateTime)),
                    trailing: const Icon(JwIcons.calendar),
                    onTap: () async {
                      final pickedDate = await showAppDatePicker(
                        context: context,
                        initialDate: selectedDateTime,
                        firstDate: DateTime(1900),
                        lastDate: DateTime(2100),
                      );
                      if (pickedDate == null) return;
                      if (!context.mounted) return;
                      final pickedTime = await showAppTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(selectedDateTime),
                      );
                      if (pickedTime == null) return;
                      setDialogState(() {
                        selectedDateTime = DateTime(
                          pickedDate.year, pickedDate.month, pickedDate.day,
                          pickedTime.hour, pickedTime.minute,
                        );
                      });
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.s10),
                TextFormField(
                  controller: minutesController,
                  decoration: InputDecoration(labelText: i18n().predication_duration_minutes),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.s10),
                TextFormField(
                  controller: notesController,
                  decoration: InputDecoration(labelText: i18n().predication_notes_optional),
                  maxLines: 2,
                ),
              ],
            ),
          );
        },
      ),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: isEditing ? i18n().action_done_uppercase : i18n().action_add_uppercase, result: true),
      ],
    );

    if (result != true) return;
    
    final minutes = int.tryParse(minutesController.text.trim()) ?? defaultBibleStudyDuration.inMinutes;
    final duration = Duration(minutes: minutes);
    
    if (!isEditing) {
      await _repository.addManualBibleStudySession(
        bibleStudyId: widget.bibleStudyId,
        dateTime: selectedDateTime,
        duration: duration,
        notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
        isCompleted: isCompleted,
      );
    } else {
      await _repository.updateBibleStudySession(
        bibleStudyMapId: existing['BibleStudyMapId'] as int,
        bibleStudyId: widget.bibleStudyId,
        dateTime: selectedDateTime,
        duration: duration,
        notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
        isCompleted: isCompleted,
      );
    }
    await _loadSessions();
  }

  Future<void> _confirmDeleteSession(Map<String, dynamic> session) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_session_title,
      contentText: i18n().predication_delete_session_content,
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteBibleStudySession(session['BibleStudyMapId'] as int, widget.bibleStudyId);
      await _loadSessions();
    }
  }

  Future<void> _confirmDeleteStudy(BuildContext context) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_bible_study_title,
      contentText: i18n().predication_delete_bible_study_with_name_content(widget.studentName),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteBibleStudy(widget.bibleStudyId);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitleColor = PredicationTheme.subtitleColor(context);

    final totalTicks = _sessions.fold<int>(0, (sum, s) => sum + ((s['DurationTicks'] as int?) ?? 0));
    final totalDuration = ticksToDuration(totalTicks);

    final double contentPadding = AppDimensions.getContentPadding();
    final double itemSpacing = AppDimensions.itemSpacing();

    return AppPage(
      appBar: MainAppBar(
        title: widget.studentName,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.trash),
            text: i18n().action_delete,
            onPressed: _confirmDeleteStudy,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showManualSessionDialog(),
        tooltip: i18n().predication_add_session_manually,
        child: const Icon(JwIcons.plus),
      ),
      body: SafeArea(
        left: false,
        right: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
            child: _loading
                ? getLoadingWidget(Theme.of(context).primaryColor)
                : Column(
                    children: [
                      if (_sessions.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: Text(
                            _sessions.length == 1
                                ? i18n().predication_sessions_total_one(formatDurationShort(totalDuration))
                                : i18n().predication_sessions_total_other(formatDurationShort(totalDuration), _sessions.length.toString()),
                            style: TextStyle(fontWeight: FontWeight.w600, color: subtitleColor, fontSize: 13),
                          ),
                        ),
                      Expanded(
                        child: _sessions.isEmpty
                            ? emptyStateWidget(i18n().predication_no_session, JwIcons.persons_bible_study)
                            : AppRefreshIndicator(
                                onRefresh: _loadSessions,
                                child: ListView.separated(
                                  padding: EdgeInsets.all(contentPadding),
                                  itemCount: _sessions.length,
                                  separatorBuilder: (context, index) => SizedBox(height: itemSpacing),
                                  itemBuilder: (context, index) => _buildSessionTile(context, _sessions[index]),
                                ),
                              ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionTile(BuildContext context, Map<String, dynamic> session) {
    final date = DateTime.tryParse(session['Date'] as String? ?? '');
    final locale = getSafeLocale();
    final formattedDate = date != null ? DateFormat('d MMMM y • HH:mm', locale).format(date) : session['Date'];
    final duration = ticksToDuration((session['DurationTicks'] as int?) ?? 0);
    final isCompleted = ((session['IsCompleted'] as int?) ?? 0) == 1;
    final notes = session['Notes'] as String?;
    final locationTitle = session['LocationTitle'] as String?;
    final blockType = (session['BlockType'] as int?) ?? 0;
    final blockIdentifier = session['BlockIdentifier'] as int?;

    String? markerLabel;
    if (blockIdentifier != null && blockType != 0) {
      final isVerse = blockType == 2;
      String marker = isVerse
          ? i18n().predication_marker_verse(blockIdentifier.toString())
          : i18n().predication_marker_paragraph(blockIdentifier.toString());
      // Portion étudiée : du repère de départ jusqu'au repère précédant
      // celui de la séance suivante (liste triée de la plus récente à la plus ancienne).
      final i = _sessions.indexOf(session);
      if (isCompleted && i > 0) {
        final nextSession = _sessions[i - 1];
        final nextStart = nextSession['BlockIdentifier'] as int?;
        if (nextStart != null &&
            nextSession['LocationId'] == session['LocationId'] &&
            nextStart - 1 > blockIdentifier) {
          marker = isVerse
              ? i18n().predication_marker_verses_range(blockIdentifier.toString(), (nextStart - 1).toString())
              : i18n().predication_marker_paragraphs_range(blockIdentifier.toString(), (nextStart - 1).toString());
        }
      }
      if (!isCompleted) marker = i18n().predication_marker_todo(marker);
      markerLabel = marker;
    }

    final highlighted = locationTitle != null && locationTitle.isNotEmpty
        ? (markerLabel != null ? '$locationTitle ($markerLabel)' : locationTitle)
        : null;

    return PredicationSessionTile(
      icon: isCompleted ? JwIcons.check_circle__fill : JwIcons.circle,
      iconColor: isCompleted ? Theme.of(context).primaryColor : PredicationTheme.iconGrey,
      title: '$formattedDate • ${formatDurationShort(duration)}',
      highlightedSubtitle: highlighted,
      notes: notes,
      // Clic sur l'icône seule (ex: changer l'état sans ouvrir le document)
      onIconTap: () async {
        await _repository.updateBibleStudySession(
          bibleStudyMapId: session['BibleStudyMapId'] as int,
          bibleStudyId: widget.bibleStudyId,
          dateTime: date ?? DateTime.now(),
          duration: duration,
          notes: notes,
          isCompleted: !isCompleted, // Alterne l'état validé
        );
        await _loadSessions();
      },
      menuItems: [
        AppPopupMenuItem(
          value: 'edit', 
          child: Row(
            children: [
              const Icon(JwIcons.pencil),
              const SizedBox(width: AppSpacing.s8),
              Text(i18n().action_edit),
            ],
          ),
        ),
        AppPopupMenuItem(
          value: 'delete', 
          child: Row(
            children: [
              const Icon(JwIcons.trash),
              const SizedBox(width: AppSpacing.s8),
              Text(i18n().action_delete),
            ],
          ),
        ),
      ],
      onMenuSelected: (value) {
        if (value == 'edit') _showManualSessionDialog(existing: session);
        if (value == 'delete') _confirmDeleteSession(session);
      },
      // N'ouvre la publication que si un document est renseigné
      onTap: session['DocumentId'] != null ? () {
        showDocumentPage(
          context,
          session['DocumentId'],
          session['MepsLanguage'],
          startParagraphId: session['BlockIdentifier'],
          endParagraphId: session['BlockIdentifier'],
        );
      } : null,
    );
  }
}