import 'package:material_ui/material_ui.dart';
import 'package:flutter_contacts/flutter_contacts.dart' show Contact;

import 'package:everary/app/services/congregation/contact_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';

class PersonFormResult {
  final Person person;
  final String? deviceContactId;

  const PersonFormResult({required this.person, this.deviceContactId});
}

/// Formulaire réutilisable de création/édition d'une personne, avec un
/// bouton "Importer depuis mes contacts" qui préremplit prénom/nom/téléphone
/// depuis un contact du téléphone (flutter_contacts) et mémorise son id pour
/// pouvoir lier la fiche (voir PredicationRepository.linkPersonToDeviceContact).
Future<PersonFormResult?> showPersonFormDialog(
  BuildContext context, {
  Person? existing,
  String? existingDeviceContactId,
}) async {
  final repository = PredicationRepository();
  final firstNameController = TextEditingController(text: existing?.firstName ?? '');
  final lastNameController = TextEditingController(text: existing?.lastName ?? '');
  final addressController = TextEditingController(text: existing?.address ?? '');
  final phoneController = TextEditingController(text: existing?.phoneNumber ?? '');
  final emailController = TextEditingController(text: existing?.email ?? '');
  final formKey = GlobalKey<FormState>();

  int? selectedCongregationId = existing?.congregationId;
  String? deviceContactId = existingDeviceContactId;
  List<Map<String, dynamic>> congregations = await repository.getCongregationsRaw();

  if (!context.mounted) return null;

  final bool? result = await showAppDialog<bool>(
    context: context,
    useHorizontalPadding: true,
    titleText: existing == null ? i18n().predication_new_contact : i18n().people_edit_contact,
    maxWidth: kMaxDialogWidth,
    content: StatefulBuilder(
      builder: (context, setDialogState) {
        final outlienButtonStyle = OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
        );

        return SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (supportsDeviceContacts()) ...[
                  OutlinedButton.icon(
                    icon: const Icon(Icons.contact_phone_outlined, size: 18),
                    label: Text(deviceContactId == null ? i18n().people_import_from_contacts : i18n().people_linked_contact),
                    style: outlienButtonStyle,
                    onPressed: () async {
                      final Contact? contact = await ContactService.pickSingleContact();
                      if (contact == null) return;
                      final parts = (contact.displayName ?? '').split(' ');
                      setDialogState(() {
                        firstNameController.text = (parts.isNotEmpty ? parts.first : contact.displayName) ?? '';
                        lastNameController.text = parts.length > 1 ? parts.sublist(1).join(' ') : '';
                        phoneController.text = ContactService.primaryPhone(contact) ?? phoneController.text;
                        emailController.text = ContactService.primaryEmail(contact) ?? emailController.text;
                        addressController.text = ContactService.primaryAddress(contact) ?? addressController.text;
                        deviceContactId = contact.id;
                      });
                    },
                  ),
                  const SizedBox(height: AppSpacing.s12),
                ],
                TextFormField(
                  controller: firstNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: i18n().forebears_type_firstname),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Prénom requis' : null,
                ),
                const SizedBox(height: AppSpacing.s16),
                TextFormField(
                  controller: lastNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: i18n().people_last_name),
                ),
                const SizedBox(height: AppSpacing.s16),
                TextFormField(
                  controller: phoneController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: i18n().people_phone),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.s16),
                TextFormField(
                  controller: emailController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: i18n().people_email_optional),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: AppSpacing.s16),
                TextFormField(
                  controller: addressController,
                  decoration: InputDecoration(labelText: i18n().people_address_optional),
                ),
                const SizedBox(height: AppSpacing.s16),
                AppDropdownMenu<int?>(
                  initialSelection: selectedCongregationId,
                  label: Text(i18n().congregation_optional),
                  expandedInsets: EdgeInsets.zero,
                  dropdownMenuEntries: [
                    DropdownMenuEntry<int?>(value: null, label: i18n().congregation_none),
                    ...congregations.map((c) => DropdownMenuEntry<int?>(
                          value: c['CongregationId'] as int,
                          label: c['Name'] as String,
                        )),
                  ],
                  onSelected: (value) => setDialogState(() => selectedCongregationId = value),
                ),
              ],
            ),
          ),
        );
      },
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
        result: false,
      ),
      AppDialogButton(
        label: existing == null ? i18n().action_create.toUpperCase() : i18n().action_done_uppercase ,
        closeDialog: false,
        onPressed: (buildContext) {
          if (formKey.currentState!.validate()) {
            Navigator.of(buildContext).pop(true);
          }
        },
      ),
    ],
  );

  if (result != true) return null;

  final person = (existing ?? const Person(firstName: '', lastName: '')).copyWith(
    firstName: firstNameController.text.trim(),
    lastName: lastNameController.text.trim(),
    address: addressController.text.trim().isEmpty ? null : addressController.text.trim(),
    phoneNumber: phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
    email: emailController.text.trim().isEmpty ? null : emailController.text.trim(),
    congregationId: selectedCongregationId,
  );

  return PersonFormResult(person: person, deviceContactId: deviceContactId);
}
