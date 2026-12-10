import 'dart:async';
import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/models/userdata/person_role.dart';
import 'package:everary/data/models/userdata/person_status.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/workship/dialogs/person_form_dialog.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/congregation_picker_dialog.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class PersonDetailPage extends StatefulWidget {
  final int personId;

  const PersonDetailPage({super.key, required this.personId});

  @override
  State<PersonDetailPage> createState() => _PersonDetailPageState();
}

class _PersonDetailPageState extends State<PersonDetailPage> {
  final _repository = PredicationRepository();
  Person? _person;
  String? _congregationName;
  String? _deviceContactId;
  List<Map<String, dynamic>> _statuses = [];
  List<Map<String, dynamic>> _roles = [];
  bool _isStudent = false;
  double _hoursTogether = 0;
  int _outingsTogether = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    // Remettre l'horloge sur l'écran arrière en quittant
    if (isMobile() && RearDisplayService.instance.isAvailable) {
      RearDisplayService.instance.showClock();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final person = await _repository.getPersonById(widget.personId);
    final statuses = await _repository.getPersonStatusRows(widget.personId);
    final roles = await _repository.getPersonRoleRows(widget.personId);
    final deviceContactId = await _repository.getLinkedDeviceContactId(widget.personId);
    final isStudent = await _repository.isBibleStudent(widget.personId);
    final together = await _repository.getPreachingWithPerson(widget.personId);

    String? congregationName;
    if (person?.congregationId != null) {
      final congregations = await _repository.getCongregationsRaw();
      final match = congregations.where((c) => c['CongregationId'] == person!.congregationId).toList();
      if (match.isNotEmpty) congregationName = match.first['Name'] as String?;
    }

    if (!mounted) return;
    setState(() {
      _person = person;
      _statuses = statuses;
      _roles = roles;
      _deviceContactId = deviceContactId;
      _congregationName = congregationName;
      _isStudent = isStudent;
      _hoursTogether = together.hours;
      _outingsTogether = together.outings;
      _loading = false;
    });

    // Afficher le contact sur l'écran arrière (Xiaomi 18 Pro)
    if (person != null && isMobile() && RearDisplayService.instance.isAvailable) {
      RearDisplayService.instance.showContactCard(
        name: person.fullName,
        phone: person.phoneNumber,
        email: person.email,
      );
    }
  }

  // ───────────────────────── Actions externes ─────────────────────────

  Future<void> _call() async {
    final rawPhone = _person?.phoneNumber;
    if (rawPhone == null || rawPhone.isEmpty) return;

    // 1. Nettoyage du numéro (+ et chiffres uniquement)
    final cleanPhone = rawPhone.replaceAll(RegExp(r'(?!^\+)[^\d]'), '');

    if (Platform.isAndroid) {
      // Tente d'abord d'ouvrir l'application Google Phone (Composeur Android standard)
      final intent = AndroidIntent(
        action: 'android.intent.action.DIAL',
        data: 'tel:$cleanPhone',
        package: 'com.google.android.dialer',
      );

      try {
        await intent.launch();
        return;
      } catch (e) {
        // Fallback si l'application Google Phone n'est pas installée (ex: Samsung Phone)
        try {
          final genericIntent = AndroidIntent(
            action: 'android.intent.action.DIAL',
            data: 'tel:$cleanPhone',
          );
          await genericIntent.launch();
          return;
        } catch (_) {}
      }
    }

    // Fallback pour iOS / autres plateformes
    final fallbackUri = Uri(scheme: 'tel', path: cleanPhone);
    await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
  }

  Future<void> _sms() async {
    final rawPhone = _person?.phoneNumber;
    if (rawPhone == null || rawPhone.isEmpty) return;

    // Nettoyage complet des espaces et caractères spéciaux
    final cleanPhone = rawPhone.replaceAll(RegExp(r'(?!^\+)[^\d]'), '');

    if (Platform.isAndroid) {
      final intent = AndroidIntent(
        action: 'android.intent.action.VIEW', // Préférer ACTION_VIEW pour l'ouverture directe
        data: Uri.encodeFull('smsto:$cleanPhone'),
        package: 'com.google.android.apps.messaging',
        componentName: 'com.google.android.apps.messaging.ui.conversationlist.ConversationListActivity', // Force l'activité exacte
      );

      try {
        await intent.launch();
        return;
      } catch (e) {
        // Si la cible directe échoue, tente de lancer sans préciser l'activité interne
        try {
          final fallbackIntent = AndroidIntent(
            action: 'android.intent.action.SENDTO',
            data: Uri.encodeFull('smsto:$cleanPhone'),
            package: 'com.google.android.apps.messaging',
          );
          await fallbackIntent.launch();
          return;
        } catch (_) {}
      }
    }

    // Fallback iOS / Autres cas
    final fallbackUri = Uri(scheme: 'sms', path: cleanPhone);
    await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openEmail() async {
    final email = _person?.email;
    if (email == null || email.isEmpty) return;

    final uri = Uri(scheme: 'mailto', path: email.trim());
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _openMap() async {
    final address = _person?.address;
    if (address == null || address.isEmpty) return;

    final query = Uri.encodeComponent(address);

    if (Platform.isAndroid) {
      // Ouvre directement l'application Google Maps
      final intent = AndroidIntent(
        action: 'android.intent.action.VIEW',
        data: 'geo:0,0?q=$query',
        package: 'com.google.android.apps.maps',
      );
      try {
        await intent.launch();
        return;
      } catch (_) {
        // Google Maps non installé → fallback web ci-dessous
      }
    }

    final webUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    try {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  // ───────────────────────── Édition / liens ─────────────────────────

  Future<void> _editPerson(BuildContext context) async {
    final result = await showPersonFormDialog(context, existing: _person, existingDeviceContactId: _deviceContactId);
    if (result == null) return;
    await _repository.updatePerson(result.person);
    if (result.deviceContactId != null) {
      await _repository.linkPersonToDeviceContact(widget.personId, result.deviceContactId!);
    }
    await _load();
  }

  /// Retourne -1 si l'utilisateur valide sans sélection (= retirer l'assemblée).
  Future<void> _pickCongregation() async {
    final result = await showCongregationPickerDialog(context, initialId: _person?.congregationId);
    if (result == null) return; // Annulé
    await _repository.updatePersonCongregation(widget.personId, result == -1 ? null : result);
    await _load();
  }

  // ───────────────────────── Statuts / Rôles ─────────────────────────

  static String? _dateToDb(DateTime? d) => d == null ? null : DateFormat('yyyy-MM-dd').format(d);

  static DateTime? _dbToDate(String? s) => (s == null || s.isEmpty) ? null : DateTime.tryParse(s);

  String _formatDate(DateTime date) => DateFormat('d MMMM y', getSafeLocale()).format(date);

  bool _isActive(Map<String, dynamic> row) {
    final end = _dbToDate(row['EndDate'] as String?);
    if (end == null) return true;
    final today = DateTime.now();
    return !end.isBefore(DateTime(today.year, today.month, today.day));
  }

  String _periodText(Map<String, dynamic> row) {
    final start = _dbToDate(row['StartDate'] as String?);
    final end = _dbToDate(row['EndDate'] as String?);
    if (start != null && end != null) return i18n().person_period_from_to(_formatDate(start), _formatDate(end));
    if (start != null) return i18n().person_period_since(_formatDate(start));
    if (end != null) return i18n().person_period_until(_formatDate(end));
    return i18n().person_dates_not_provided;
  }

  Widget _dateTile(
    BuildContext ctx,
    StateSetter setDialogState, {
    required String title,
    required DateTime? value,
    required void Function(DateTime?) onChanged,
  }) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(JwIcons.calendar),
        title: Text(title),
        subtitle: Text(value == null ? i18n().profile_not_provided : _formatDate(value)),
        trailing: value == null
            ? null
            : IconButton(
                icon: const Icon(JwIcons.x),
                onPressed: () => setDialogState(() => onChanged(null)),
              ),
        onTap: () async {
          final picked = await showAppDatePicker(
            context: ctx,
            initialDate: value ?? DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime(2100),
          );
          if (picked != null) setDialogState(() => onChanged(picked));
        },
      ),
    );
  }

  /// Dialog commun d'ajout / modification d'un statut ou d'un rôle, avec
  /// dates de début et de fin facultatives.
  Future<void> _showPeriodDialog({required bool isRole, Map<String, dynamic>? existing}) async {
    final labels = isRole ? PersonRole.roleLabels : PersonStatus.statusLabels;
    final typeKey = isRole ? 'RoleType' : 'StatusType';
    final isEditing = existing != null;

    int selected = isEditing ? ((existing[typeKey] as int?) ?? 0) : (isRole ? labels.keys.first : 2);
    DateTime? start = _dbToDate(existing?['StartDate'] as String?);
    DateTime? end = _dbToDate(existing?['EndDate'] as String?);

    final confirmed = await showAppDialog<bool>(
      context: context,
      useHorizontalPadding: true,
      titleText: isEditing
          ? (isRole ? i18n().person_edit_role : i18n().person_edit_status)
          : (isRole ? i18n().person_add_role : i18n().person_add_status),
      content: StatefulBuilder(
        builder: (ctx, setDialogState) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isEditing)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                  child: Text(labels[selected] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                )
              else
                AppDropdownMenu<int>(
                  initialSelection: selected,
                  enableSearch: false,
                  selectOnly: true,
                  expandedInsets: EdgeInsets.zero,
                  dropdownMenuEntries: labels.entries.map((e) => DropdownMenuEntry(value: e.key, label: e.value)).toList(),
                  onSelected: (v) => setDialogState(() => selected = v ?? selected),
                ),
              const Divider(),
              _dateTile(ctx, setDialogState, title: i18n().person_start_date, value: start, onChanged: (d) => start = d),
              _dateTile(ctx, setDialogState, title: i18n().person_end_date, value: end, onChanged: (d) => end = d),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s4),
                child: Text(
                  i18n().person_leave_empty_hint,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: isEditing ? i18n().action_done_uppercase : i18n().action_add_uppercase, result: true),
      ],
    );

    if (confirmed != true) return;

    if (start != null && end != null && end!.isBefore(start!)) {
      showBottomMessage('La date de fin est avant la date de début.');
      return;
    }

    final startDb = _dateToDb(start);
    final endDb = _dateToDb(end);

    if (isEditing) {
      if (isRole) {
        await _repository.updatePersonRolePeriod(existing['PersonRoleId'] as int, startDate: startDb, endDate: endDb);
      } else {
        await _repository.updatePersonStatusPeriod(existing['PersonStatusId'] as int, startDate: startDb, endDate: endDb);
      }
    } else if (isRole) {
      await _repository.addPersonRole(widget.personId, selected, startDate: startDb, endDate: endDb);
    } else {
      await _repository.addPersonStatus(widget.personId, selected, startDate: startDb, endDate: endDb);
    }
    await _load();
  }

  Future<void> _endRow(Map<String, dynamic> row, {required bool isRole}) async {
    if (isRole) {
      await _repository.endPersonRole(row['PersonRoleId'] as int);
    } else {
      await _repository.endPersonStatus(row['PersonStatusId'] as int);
    }
    await _load();
  }

  Future<void> _deleteRow(Map<String, dynamic> row, {required bool isRole}) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: isRole ? i18n().person_delete_role_title : i18n().person_delete_status_title,
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );
    if (confirmed != true) return;
    if (isRole) {
      await _repository.deletePersonRole(row['PersonRoleId'] as int);
    } else {
      await _repository.deletePersonStatus(row['PersonStatusId'] as int);
    }
    await _load();
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().person_delete_contact_title,
      contentText: i18n().person_delete_contact_content,
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
        ),
        AppDialogButton(
          label: i18n().action_delete_uppercase,
          closeDialog: false,
          onPressed: (buildContext) async {
            Navigator.of(buildContext).pop(true);
            return true;
          },
        ),
      ],
    );

    if (confirmed == true) {
      await _repository.deletePerson(widget.personId);
      if (mounted) Navigator.pop(context);
    }
  }

  // ───────────────────────── UI ─────────────────────────

  String _formatHours(double totalHours) {
    final totalMinutes = (totalHours * 60).round();
    return '${totalMinutes ~/ 60}h${(totalMinutes % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.primaryColor;

    if (_loading || _person == null) {
      return Scaffold(body: getLoadingWidget(Theme.of(context).primaryColor));
    }

    final person = _person!;
    final hasPhone = person.phoneNumber != null && person.phoneNumber!.isNotEmpty;
    final hasAddress = person.address != null && person.address!.isNotEmpty;
    final hasEmail = person.email != null && person.email!.isNotEmpty;

    final outlineButtonStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      minimumSize: const Size(0, 48),
    );

    final activeStatuses = _statuses.where(_isActive).toList();
    final activeRoles = _roles.where(_isActive).toList();

    return AppPage(
      appBar: MainAppBar(
        title: person.fullName,
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.pencil),
            text: i18n().action_edit,
            onPressed: _editPerson,
          ),
          IconTextButton(
            icon: const Icon(JwIcons.trash),
            text: i18n().action_delete,
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: AppRefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.s16),
              children: [
            Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: primary.withValues(alpha: 0.1),
                child: Text(
                  person.initial,
                  style: TextStyle(fontSize: 32, color: primary, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Center(child: Text(person.fullName, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold))),
            if (_congregationName != null)
              Center(
                child: Text(
                  _congregationName!,
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
              ),
            if (activeStatuses.isNotEmpty || activeRoles.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  ...activeStatuses.map((s) => Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(PersonStatus.labelFor(s['StatusType'] as int), style: const TextStyle(fontSize: 12)),
                      )),
                  ...activeRoles.map((r) => Chip(
                        visualDensity: VisualDensity.compact,
                        backgroundColor: primary.withValues(alpha: 0.1),
                        label: Text(PersonRole.labelFor(r['RoleType'] as int), style: const TextStyle(fontSize: 12)),
                      )),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.s20),

            if (hasPhone)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(onPressed: _call, icon: const Icon(Icons.call, size: 18), style: outlineButtonStyle, label: Text(i18n().person_call)),
                  const SizedBox(width: AppSpacing.s12),
                  OutlinedButton.icon(onPressed: _sms, icon: const Icon(JwIcons.speech_balloon, size: 18), style: outlineButtonStyle, label: Text(i18n().person_message)),
                ],
              ),
            const SizedBox(height: AppSpacing.s24),

            _sectionTitle(context, i18n().person_contact_details),
            if (hasPhone)
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(person.phoneNumber!),
                onTap: _call,
              ),
            if (hasAddress)
              ListTile(
                leading: const Icon(JwIcons.compass),
                title: Text(person.address!),
                trailing: const Icon(JwIcons.chevron_right),
                onTap: _openMap,
              ),
            if (hasEmail)
              ListTile(
                leading: const Icon(JwIcons.envelope),
                title: Text(person.email!),
                onTap: _openEmail,
              ),
            ListTile(
              leading: const Icon(JwIcons.kingdom_hall),
              title: Text(_congregationName ?? i18n().person_no_congregation),
              subtitle: Text(i18n().person_congregation),
              trailing: const Icon(JwIcons.pencil),
              onTap: _pickCongregation,
            ),

            // Heures prêchées avec cette personne (pas pour les étudiants de la Bible)
            if (!_isStudent) ...[
              const SizedBox(height: AppSpacing.s16),
              _sectionTitle(context, i18n().person_preaching_together),
              ListTile(
                leading: const Icon(JwIcons.clock),
                title: Text(
                  _outingsTogether == 0 ? i18n().person_no_outings_together : _formatHours(_hoursTogether),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  _outingsTogether == 0
                      ? i18n().person_add_as_companion_hint
                      : (_outingsTogether == 1
                          ? i18n().person_hours_together_outings_one
                          : i18n().person_hours_together_outings_other(_outingsTogether.toString())),
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.s16),
            _sectionTitle(context, i18n().person_statuses, onAdd: () => _showPeriodDialog(isRole: false)),
            if (_statuses.isEmpty) Text(i18n().person_no_status, style: const TextStyle(color: Colors.grey)),
            ..._statuses.map((s) => _periodTile(
                  s,
                  isRole: false,
                  label: PersonStatus.labelFor(s['StatusType'] as int),
                )),

            const SizedBox(height: AppSpacing.s16),
            _sectionTitle(context, i18n().person_roles, onAdd: () => _showPeriodDialog(isRole: true)),
            if (_roles.isEmpty) Text(i18n().person_no_role, style: const TextStyle(color: Colors.grey)),
            ..._roles.map((r) => _periodTile(
                  r,
                  isRole: true,
                  label: PersonRole.labelFor(r['RoleType'] as int),
                )),
            const SizedBox(height: AppSpacing.s24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _periodTile(Map<String, dynamic> row, {required bool isRole, required String label}) {
    final active = _isActive(row);
    final hasNoEnd = row['EndDate'] == null;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        active ? JwIcons.check_circle__fill : JwIcons.circle,
        color: active ? Colors.green : Colors.grey,
      ),
      title: Text(label),
      subtitle: Text(_periodText(row)),
      onTap: () => _showPeriodDialog(isRole: isRole, existing: row),
      trailing: PopupMenuButton<String>(
        icon: const Icon(JwIcons.three_dots_vertical),
        onSelected: (value) {
          if (value == 'edit') _showPeriodDialog(isRole: isRole, existing: row);
          if (value == 'end') _endRow(row, isRole: isRole);
          if (value == 'delete') _deleteRow(row, isRole: isRole);
        },
        itemBuilder: (_) => [
          AppPopupMenuItem(
            value: 'edit',
            child: Row(children: [const Icon(JwIcons.pencil), const SizedBox(width: AppSpacing.s8), Text(i18n().action_edit)]),
          ),
          if (active && hasNoEnd)
            AppPopupMenuItem(
              value: 'end',
              child: Row(children: [const Icon(JwIcons.calendar_x), const SizedBox(width: AppSpacing.s8), Text(i18n().person_end_today)]),
            ),
          AppPopupMenuItem(
            value: 'delete',
            child: Row(children: [const Icon(JwIcons.trash), const SizedBox(width: AppSpacing.s8), Text(i18n().action_delete)]),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title, {VoidCallback? onAdd}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
          if (onAdd != null) IconButton(icon: const Icon(JwIcons.plus), onPressed: onAdd),
        ],
      ),
    );
  }
}