import 'package:flutter_contacts/flutter_contacts.dart' show Contact;
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/workship/pages/contact_multi_picker_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';

/// Choix des personnes avec qui on prêche : annuaire, nouveau nom ou contact du téléphone.
/// Renvoie les identifiants cochés, ou null si annulé. [allPersons] est rechargé après un ajout.
Future<List<int>?> showPersonsPickerDialog(
  BuildContext context, {
  required PredicationRepository repository,
  required List<Map<String, dynamic>> allPersons,
  required List<int> selected,
  void Function(int id)? onAdded,
}) async {
    List<int> tempSelectedIds = List<int>.from(selected);
    final TextEditingController searchController = TextEditingController();
    List<Map<String, dynamic>> filteredPersons = List.from(allPersons);

    final List<int>? result = await showAppDialog<List<int>>(
      context: context,
      titleText: i18n().predication_select_people,
      maxWidth: kMaxDialogWidth,
      content: StatefulBuilder(
        builder: (context, localSetState) {
          /// Recharge l'annuaire depuis la base (source de vérité), coche la
          /// nouvelle personne et réaffiche toute la liste dans le dialog.
          Future<void> onPersonAdded(int newId) async {
            final fresh = await repository.getPersonsDirectory();
            // Les noms saisis librement (identifiants négatifs) restent dans la liste
            final free = allPersons.where((p) => (p['PersonId'] as int) < 0).toList();
            allPersons
              ..clear()
              ..addAll(fresh)
              ..addAll(free);
            searchController.clear();
            if (newId >= 0 && !tempSelectedIds.contains(newId)) tempSelectedIds.add(newId);
            if (newId >= 0) onAdded?.call(newId);
            localSetState(() {
              filteredPersons = List.from(allPersons);
            });
          }

          bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
          final Color dividerColor = isDarkMode
              ? AppColors.black
              : AppColors.greyF1F1F1;

          final double screenHeight = MediaQuery.of(context).size.height;

          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenHeight * 0.75),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Barre de recherche et bouton d'ajout rapide
                DialogSearchField(controller: searchController, hintText: i18n().search_hint, onChanged: (value) {
                            localSetState(() {
                              final keyword = value.toLowerCase().trim();
                              filteredPersons = allPersons.where((p) {
                                final name =
                                    '${p['FirstName']} ${p['LastName']}'
                                        .toLowerCase();
                                return name.contains(keyword);
                              }).toList();
                            });
                          }),

                Divider(color: dividerColor),

                // Liste des personnes scrollable
                Flexible(
                  child: filteredPersons.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.s20),
                            child: Text(i18n().predication_no_person_found),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          separatorBuilder: (context, index) =>
                              Divider(color: dividerColor, height: 0),
                          itemCount: filteredPersons.length,
                          itemBuilder: (context, index) {
                            final person = filteredPersons[index];
                            final id = person['PersonId'] as int;
                            final name =
                                '${person['FirstName']} ${person['LastName']}'
                                    .trim();
                            final isSelected = tempSelectedIds.contains(id);

                            return Material(
                              color: Colors.transparent, // Résout l'erreur des effets du CheckboxListTile
                              child: CheckboxListTile(
                                title: Text(
                                  name,
                                  style: TextStyle(
                                    color: isDarkMode
                                        ? AppColors.linkBlueDark
                                        : AppColors.linkBlueLight,
                                    fontSize: 16.0,
                                  ),
                                ),
                                value: isSelected,
                                activeColor: Theme.of(context).primaryColor,
                                onChanged: (bool? checked) {
                                  localSetState(() {
                                    if (checked == true) {
                                      tempSelectedIds.add(id);
                                    } else {
                                      tempSelectedIds.remove(id);
                                    }
                                  });
                                },
                              ),
                            );
                          },
                        ),
                ),
                Divider(color: dividerColor),
                if (searchController.text.trim().isNotEmpty &&
                    !allPersons.any((p) =>
                        '${p['FirstName']} ${p['LastName']}'.trim().toLowerCase() ==
                        searchController.text.trim().toLowerCase()))
                  TextButton.icon(
                    icon: const Icon(JwIcons.person_plus),
                    label: Text(i18n().predication_create_named(searchController.text.trim())),
                    onPressed: () => _createCompanionFromName(
                      name: searchController.text,
                      onPersonAdded: onPersonAdded,
                      repository: repository,
                    ),
                  ),
                if (supportsDeviceContacts())
                  TextButton.icon(
                    icon: const Icon(JwIcons.contact_card),
                    label: Text(i18n().predication_add_from_contacts),
                    onPressed: () => _addCompanionFromContacts(
                      dialogContext: context,
                      query: searchController.text,
                      tempSelectedIds: tempSelectedIds,
                      onPersonAdded: onPersonAdded,
                      repository: repository,
                      allPersons: allPersons,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
        ),
        AppDialogButton(
          label: i18n().action_done_uppercase,
          closeDialog:
              false, // Géré manuellement pour renvoyer la liste modifiée
          onPressed: (buildContext) {
            Navigator.of(buildContext).pop(tempSelectedIds);
          },
        ),
      ],
    );
  return result;
}

/// Recherche un contact du téléphone qui n'est pas encore dans l'annuaire
/// et l'ajoute à la volée comme "compagnon" possible, sans quitter le dialog
/// de sélection : la nouvelle personne est insérée en base, ajoutée à
/// allPersons (donc disponible pour les prochaines ouvertures de ce
/// dialog) et directement cochée comme sélectionnée.
///
/// Même mécanisme que l'import utilisé dans "Frères et sœurs"
/// (voir PredicationRepository.importSinglePersonFromDeviceContact), donc
/// réutilisable tel quel dans n'importe quel autre sélecteur de personnes.
Future<void> _addCompanionFromContacts({
  required BuildContext dialogContext,
  required String query,
  required List<int> tempSelectedIds,
  required Future<void> Function(int newPersonId) onPersonAdded,
  required PredicationRepository repository,
  required List<Map<String, dynamic>> allPersons,
}) async {
  final alreadyLinkedDeviceIds = allPersons
      .map((p) => p['DeviceContactId'] as String?)
      .whereType<String>()
      .toSet();

  final selected = await Navigator.push<List<Contact>>(
    dialogContext,
    MaterialPageRoute(
      builder: (_) => ContactMultiPickerPage(
        singleSelection: true,
        initialQuery: query,
        excludeContactIds: alreadyLinkedDeviceIds,
      ),
    ),
  );
  if (selected == null || selected.isEmpty) return;

  final contact = selected.first;
  final displayName = contact.displayName ?? '';
  final parts = displayName.split(' ');

  int? newPersonId;
  try {
    final newPerson = await repository
        .importSinglePersonFromDeviceContact(
          deviceContactId: contact.id ?? '',
          firstName: parts.isNotEmpty ? parts.first : displayName,
          lastName: parts.length > 1 ? parts.sublist(1).join(' ') : '',
          phoneNumber: contact.phones.isNotEmpty
              ? contact.phones.first.number
              : null,
          setDefaultStatus: true,
        );
    newPersonId = newPerson['PersonId'] as int?;
  } catch (e, stack) {
    AppLogger.logger.e('Erreur import contact depuis le dialog de sélection', error: e, stackTrace: stack);
  }

  // Pas de test `mounted` ici : onPersonAdded recharge l'annuaire depuis la
  // base et met à jour le dialog (localSetState ignore un dialog déjà fermé).
  // Même en cas d'erreur, on relit la base : la personne a pu être insérée
  // avant l'échec et doit apparaître dans la liste sans recharger la page.
  await onPersonAdded(newPersonId ?? -1);
  if (newPersonId != null && dialogContext.mounted) {
    Navigator.of(dialogContext).pop(tempSelectedIds);
  }
}

/// Crée une personne à partir d'un simple nom tapé dans la recherche
/// (elle n'existe ni dans l'annuaire ni dans les contacts du téléphone).
Future<void> _createCompanionFromName({
  required String name,
  required Future<void> Function(int newPersonId) onPersonAdded,
  required PredicationRepository repository,
}) async {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return;
  final firstName = parts.first;
  final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

  final personId = await repository.insertPerson(
    Person(firstName: firstName, lastName: lastName),
  );
  await repository.ensureDefaultStatus(personId);

  final newPerson = <String, dynamic>{
    'PersonId': personId,
    'FirstName': firstName,
    'LastName': lastName,
    'PhoneNumber': null,
    'Email': null,
    'Address': null,
    'CongregationName': null,
    'DeviceContactId': null,
  };

  await onPersonAdded(newPerson['PersonId'] as int);
}
