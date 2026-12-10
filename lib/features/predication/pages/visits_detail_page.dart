import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/widgets/predication_tiles.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:everary/shared/dialogs/app_time_picker.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Détail d'une visite.
///
/// Les visites avec une vraie publication/repère (paragraphe ou verset) sont
/// créées depuis la page de lecture (document_page → reading_session_actions.dart)
/// et affichées ici en lecture. Le bouton "+" de cette page ne sert qu'à un
/// ajout manuel (date/heure/notes), sans publication précise.
class VisitDetailPage extends StatefulWidget {
  final int newVisitId;
  final String personName;

  const VisitDetailPage({super.key, required this.newVisitId, required this.personName});

  @override
  VisitDetailPageState createState() => VisitDetailPageState();
}

class VisitDetailPageState extends State<VisitDetailPage> {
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
    final sessions = await _repository.getVisitSessions(widget.newVisitId);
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

    final notesController = TextEditingController(text: isEditing ? (existing['Notes'] as String? ?? '') : '');

    final locale = getSafeLocale();

    final result = await showAppDialog<bool>(
      context: context,
      titleText: isEditing ? i18n().predication_edit_visit : i18n().predication_add_visit_manually,
      useHorizontalPadding: true,
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Enveloppement du ListTile dans un Material transparent pour éviter l'erreur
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
                  controller: notesController,
                  decoration: InputDecoration(labelText: i18n().predication_visit_notes_hint),
                  maxLines: 3,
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

    if (!isEditing) {
      await _repository.addManualVisitSession(
        newVisitId: widget.newVisitId,
        dateTime: selectedDateTime,
        notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
      );
    } else {
      await _repository.updateVisitSession(
        newVisitMapId: existing['NewVisitMapId'] as int,
        dateTime: selectedDateTime,
        notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
      );
    }

    await _loadSessions();
  }

  Future<void> _confirmDeleteSession(Map<String, dynamic> session) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_visit_title,
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteVisitSession(session['NewVisitMapId'] as int);
      await _loadSessions();
    }
  }

  Future<void> _confirmDeleteVisit(BuildContext context) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_visit_file_title,
      contentText: i18n().predication_delete_visit_file_with_name_content(widget.personName),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteVisit(widget.newVisitId);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: widget.personName,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.trash),
            text: i18n().action_delete,
            onPressed: _confirmDeleteVisit,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showManualSessionDialog(),
        tooltip: i18n().predication_add_visit_manually,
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
                : _sessions.isEmpty
                    ? emptyStateWidget(i18n().predication_no_visits_recorded, JwIcons.persons_doorstep)
                    : AppRefreshIndicator(
                        onRefresh: _loadSessions,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                          itemCount: _sessions.length,
                          separatorBuilder: (context, index) => const Divider(indent: 16, height: 1),
                          itemBuilder: (context, index) => _buildSessionTile(context, _sessions[index]),
                        ),
                      ),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionTile(BuildContext context, Map<String, dynamic> session) {
    final locale = getSafeLocale();

    final date = DateTime.tryParse(session['Date'] as String? ?? '');
    final formattedDate = date != null ? DateFormat('d MMMM y • HH:mm', locale).format(date) : session['Date'];
    final notes = session['Notes'] as String?;
    final locationTitle = session['LocationTitle'] as String?;
    final blockType = (session['BlockType'] as int?) ?? 0;
    final blockIdentifier = session['BlockIdentifier'] as int?;

    String? markerLabel;
    if (blockIdentifier != null && blockType != 0) {
      markerLabel = blockType == 2
          ? i18n().predication_marker_verse(blockIdentifier.toString())
          : i18n().predication_marker_paragraph(blockIdentifier.toString());
    }

    final highlighted = locationTitle != null && locationTitle.isNotEmpty
        ? (markerLabel != null ? '$locationTitle ($markerLabel)' : locationTitle)
        : null;

    return PredicationSessionTile(
      icon: JwIcons.persons_doorstep,
      title: formattedDate.toString(),
      highlightedSubtitle: highlighted,
      notes: notes,
      menuItems: [
        AppPopupMenuItem(
          value: 'edit', 
          child: Row(
            children: [
              const Icon(JwIcons.pencil),
              const SizedBox(width: AppSpacing.s8),
              Text(i18n().action_edit),
            ],
          )),
        AppPopupMenuItem(
          value: 'delete', 
          child: Row(
            children: [
              const Icon(JwIcons.trash),
              const SizedBox(width: AppSpacing.s8),
              Text(i18n().action_delete),
            ],
          )),
      ],
      onMenuSelected: (value) {
        if (value == 'edit') _showManualSessionDialog(existing: session);
        if (value == 'delete') _confirmDeleteSession(session);
      },
    );
  }
}