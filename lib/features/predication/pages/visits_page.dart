import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/pages/visits_detail_page.dart';
import 'package:everary/features/predication/widgets/predication_tiles.dart';
import 'package:everary/features/workship/dialogs/person_form_dialog.dart';
import 'package:everary/features/workship/pages/person_picker_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';
import 'package:everary/shared/widgets/app_safe_area.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class VisitsPage extends StatefulWidget {
  const VisitsPage({super.key});

  @override
  VisitsPageState createState() => VisitsPageState();
}

class VisitsPageState extends State<VisitsPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _visits = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadVisits();
  }

  Future<void> _loadVisits() async {
    setState(() => _loading = true);
    final visits = await _repository.getVisitsWithPersons();
    if (!mounted) return;
    setState(() {
      _visits = visits;
      _loading = false;
    });
  }

  void _showAddOptions() {
    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      builder: (context) => AppSafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(JwIcons.contact_card),
              title: Text(i18n().predication_choose_existing_contact),
              onTap: () {
                Navigator.pop(context);
                _startFromExistingPerson();
              },
            ),
            ListTile(
              leading: const Icon(JwIcons.person_plus),
              title: Text(i18n().predication_new_contact),
              onTap: () {
                Navigator.pop(context);
                _startWithNewPerson();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startFromExistingPerson() async {
    final person = await showPage(PersonPickerPage());
    if (person == null) return;
    final newVisitId = await _repository.createOrGetVisitForPerson(person.personId!);
    await _loadVisits();
    if (mounted) {
      showPage(VisitDetailPage(newVisitId: newVisitId, personName: person.fullName));
    }
  }

  Future<void> _startWithNewPerson() async {
    final result = await showPersonFormDialog(context);
    if (result == null) return;

    final personId = await _repository.insertPerson(result.person);
    if (result.deviceContactId != null) {
      await _repository.linkPersonToDeviceContact(personId, result.deviceContactId!);
    }
    final newVisitId = await _repository.createOrGetVisitForPerson(personId);
    await _loadVisits();
    if (mounted) {
      showPage(VisitDetailPage(newVisitId: newVisitId, personName: result.person.fullName));
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> visit) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_visit_title,
      contentText: i18n().predication_delete_visit_content(visit['FirstName'].toString(), visit['LastName'].toString()),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteVisit(visit['NewVisitId'] as int);
      await _loadVisits();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final double itemSpacing = AppDimensions.itemSpacing();

    return AppPage(
      appBar: MainAppBar(
        title: i18n().predication_new_visits,
        actions: const [],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddOptions,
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
                : _visits.isEmpty
                    ? emptyStateWidget(i18n().predication_no_visits, JwIcons.persons_doorstep)
                    : AppRefreshIndicator(
                        onRefresh: _loadVisits,
                        child: ListView.separated(
                          padding: EdgeInsets.all(contentPadding),
                          itemCount: _visits.length,
                          separatorBuilder: (context, index) => SizedBox(height: itemSpacing),
                          itemBuilder: (context, index) => _buildVisitTile(context, _visits[index]),
                        ),
                      ),
          ),
        ),
      ),
    );
  }

  Widget _buildVisitTile(BuildContext context, Map<String, dynamic> visit) {
    final firstName = (visit['FirstName'] as String?) ?? '';
    final lastName = (visit['LastName'] as String?) ?? '';
    final address = (visit['Address'] as String?) ?? '';
    final lastVisitDate = visit['LastVisitDate'] as String?;
    final visitCount = (visit['VisitCount'] as int?) ?? 0;
    final lastLocationTitle = visit['LastLocationTitle'] as String?;

    String subtitle;
    if (lastVisitDate == null) {
      subtitle = address.isNotEmpty ? address : i18n().predication_no_visits_recorded;
    } else {
      final date = DateTime.tryParse(lastVisitDate);
      final locale = getSafeLocale();
      final formatted = date != null ? DateFormat('d MMMM y', locale).format(date) : lastVisitDate;
      subtitle = i18n().predication_last_visit(formatted.toString(), visitCount.toString());
    }

    final initials = firstName.isNotEmpty ? firstName[0].toUpperCase() : '?';

    return PredicationPersonTile(
      initials: initials,
      title: '$firstName $lastName'.trim(),
      highlightedSubtitle: lastLocationTitle,
      subtitle: subtitle,
      menuItems: [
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
        if (value == 'delete') _confirmDelete(visit);
      },
      onTap: () {
        showPage(VisitDetailPage(
          newVisitId: visit['NewVisitId'] as int,
          personName: '$firstName $lastName'.trim(),
        ));
      },
    );
  }
}