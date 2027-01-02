import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/pages/bible_study_detail_page.dart';
import 'package:everary/features/workship/dialogs/person_form_dialog.dart';
import 'package:everary/features/workship/pages/person_picker_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/app_safe_area.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class BibleStudyPage extends StatefulWidget {
  const BibleStudyPage({super.key});

  @override
  BibleStudyPageState createState() => BibleStudyPageState();
}

class BibleStudyPageState extends State<BibleStudyPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _studies = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStudies();
  }

  Future<void> _loadStudies() async {
    setState(() => _loading = true);
    final studies = await _repository.getBibleStudiesWithStudents();
    if (!mounted) return;
    setState(() {
      _studies = studies;
      _loading = false;
    });
  }

  void _showAddOptions() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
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
    final bibleStudyId = await _repository.createOrGetBibleStudyForPerson(person.personId!);
    await _loadStudies();
    if (mounted) {
      showPage(BibleStudyDetailPage(bibleStudyId: bibleStudyId, studentName: person.fullName));
    }
  }

  Future<void> _startWithNewPerson() async {
    final result = await showPersonFormDialog(context);
    if (result == null) return;

    final personId = await _repository.insertPerson(result.person);
    if (result.deviceContactId != null) {
      await _repository.linkPersonToDeviceContact(personId, result.deviceContactId!);
    }
    final bibleStudyId = await _repository.createOrGetBibleStudyForPerson(personId);
    await _loadStudies();
    if (mounted) {
      showPage(BibleStudyDetailPage(bibleStudyId: bibleStudyId, studentName: result.person.fullName));
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> study) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_bible_study_title,
      contentText: i18n().predication_delete_bible_study_content(study['FirstName'].toString(), study['LastName'].toString()),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_delete_uppercase, result: true),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteBibleStudy(study['BibleStudyId'] as int);
      await _loadStudies();
    }
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().predication_bible_studies,
      onAdd: _showAddOptions,
      body: _loading
          ? getLoadingWidget(Theme.of(context).primaryColor)
          : _studies.isEmpty
              ? emptyStateWidget(i18n().predication_no_bible_studies, JwIcons.persons_bible_study)
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: _studies.length,
                  itemBuilder: (context, index) => _buildStudentTile(context, _studies[index]),
                ),
    );
  }

  Widget _buildStudentTile(BuildContext context, Map<String, dynamic> study) {
    final firstName = (study['FirstName'] as String?) ?? '';
    final lastName = (study['LastName'] as String?) ?? '';
    final durationTicks = (study['DurationTicks'] as int?) ?? 0;
    final date = study['Date'] as String?;
    final lastLocationTitle = study['LastLocationTitle'] as String?;

    String subtitle;
    if (date == null || date.isEmpty || durationTicks == 0) {
      subtitle = i18n().predication_no_sessions_recorded;
    } else {
      final studyDate = DateTime.tryParse(date);
      if (studyDate == null) {
        subtitle = 'Date invalide : $date';
      } else {
        final formattedDate = DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(studyDate);
        final isPast = studyDate.isBefore(DateTime.now());
        final prefix = isPast ? i18n().predication_last_study : i18n().predication_next_study;
        
        subtitle = '$prefix $formattedDate';
      }
    }

    final accent = Theme.of(context).primaryColor;
    return EveraryCard(
      padding: EdgeInsets.zero,
      child: EveraryTile(
      padding: const EdgeInsets.all(12),
      title: '$firstName $lastName'.trim(),
      subtitle: [
        if (lastLocationTitle != null && lastLocationTitle.isNotEmpty) lastLocationTitle,
        subtitle,
      ].join('\n'),
      leading: Container(
        width: kPredicationCardHeight,
        height: kPredicationCardHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(AppRadius.r10)),
        child: Text(
          firstName.isNotEmpty ? firstName[0].toUpperCase() : '?',
          style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 24),
        ),
      ),
      trailing: EveraryMenu(entries: {i18n().action_delete: () => _confirmDelete(study)}),
      onTap: () {
        showPage(BibleStudyDetailPage(
          bibleStudyId: study['BibleStudyId'] as int,
          studentName: '$firstName $lastName'.trim(),
        ));
      },
    ),
    );
  }
}
