import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/workship/dialogs/person_form_dialog.dart';
import 'package:everary/features/workship/pages/person_picker_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Résultat du choix d'attribution : soit un cours/visite déjà existant
/// (existingId), soit un nouveau contact à créer (newPersonResult), soit un
/// contact déjà dans l'annuaire mais sans cours/visite en cours
/// (pickedPersonId).
class AttributionTarget {
  final int? existingId;
  final PersonFormResult? newPersonResult;
  final int? pickedPersonId;

  AttributionTarget.existing(int id)
      : existingId = id,
        newPersonResult = null,
        pickedPersonId = null;

  AttributionTarget.newPerson(PersonFormResult result)
      : existingId = null,
        newPersonResult = result,
        pickedPersonId = null;

  AttributionTarget.pickedPerson(int personId)
      : existingId = null,
        newPersonResult = null,
        pickedPersonId = personId;
}

/// Page "Attribuer à qui ?" : liste les cours/visites déjà en cours (pour y
/// rattacher directement la nouvelle séance lue), + options pour un nouveau
/// contact ou un contact de l'annuaire qui n'a pas encore de cours/visite.
Future<AttributionTarget?> showAttributionPicker(  
  BuildContext context, {  
  required String title,  
  required List<Map<String, dynamic>> existingItems,  
  required String idKey,  
}) {  
  return showPage<AttributionTarget>(  
    _AttributionPickerPage(title: title, existingItems: existingItems, idKey: idKey),  
  );  
}

class _AttributionPickerPage extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> existingItems;
  final String idKey;

  const _AttributionPickerPage({required this.title, required this.existingItems, required this.idKey});

  @override
  State<_AttributionPickerPage> createState() => _AttributionPickerPageState();
}

class _AttributionPickerPageState extends State<_AttributionPickerPage> {
  String _search = '';

  List<Map<String, dynamic>> get _filtered {
    if (_search.trim().isEmpty) return widget.existingItems;
    final query = _search.trim().toLowerCase();
    return widget.existingItems.where((row) {
      final name = '${row['FirstName'] ?? ''} ${row['LastName'] ?? ''}'.toLowerCase();
      return name.contains(query);
    }).toList();
  }

  Future<void> _createNewPerson() async {
    final result = await showPersonFormDialog(context);
    if (result != null && mounted) Navigator.pop(context, AttributionTarget.newPerson(result));
  }

  Future<void> _pickFromDirectory() async {
    final person = await showPage(PersonPickerPage());
    if (person != null && mounted) Navigator.pop(context, AttributionTarget.pickedPerson(person.personId!));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    return AppPage(
      appBar: MainAppBar(title: widget.title),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s12),
                child: TextField(
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: i18n().search_bar_search,
                    hintStyle: TextStyle(color: greyColor),
                    prefixIcon: Icon(JwIcons.magnifying_glass, color: greyColor),
                    contentPadding: const EdgeInsets.all(AppSpacing.s10),
                    visualDensity: VisualDensity.compact,
                    border: UnderlineInputBorder(
                      borderSide: BorderSide(color: greyColor),
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: greyColor),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: greyColor),
                    ),
                  ),
                  cursorColor: theme.primaryColor,
                  onChanged: (value) => setState(() => _search = value),
                ),
              ),
              ListTile(
                leading: const Icon(JwIcons.person_plus),
                title: Text(i18n().predication_new_contact),
                onTap: _createNewPerson,
              ),
              ListTile(
                leading: const Icon(JwIcons.contact_card),
                title: Text(i18n().predication_choose_existing_contact),
                onTap: _pickFromDirectory,
              ),
              const Divider(),
              Expanded(
                child: _filtered.isEmpty
                    ? Center(child: Padding(padding: const EdgeInsets.all(AppSpacing.s24), child: Text(i18n().attribution_no_studies)))
                    : ListView.separated(
                        itemCount: _filtered.length,
                        separatorBuilder: (context, index) => const Divider(height: 1, indent: 72),
                        itemBuilder: (context, index) {
                          final row = _filtered[index];
                          final firstName = (row['FirstName'] as String?) ?? '';
                          final lastName = (row['LastName'] as String?) ?? '';
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                              child: Text(
                                firstName.isNotEmpty ? firstName[0].toUpperCase() : '?',
                                style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text('$firstName $lastName'.trim()),
                            onTap: () => Navigator.pop(context, AttributionTarget.existing(row[widget.idKey] as int)),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
