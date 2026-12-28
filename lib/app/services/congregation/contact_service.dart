import 'package:everary/data/everary/secure_vault.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

/// Fine couche au-dessus de flutter_contacts.
///
/// Dépendance à ajouter dans pubspec.yaml : flutter_contacts: ^1.1.9+2
/// Permissions à ajouter (voir INSTRUCTIONS.md) :
/// - Android : READ_CONTACTS / WRITE_CONTACTS dans AndroidManifest.xml
/// - iOS : NSContactsUsageDescription dans Info.plist
class ContactService {
  static Future<PermissionStatus> requestPermission() => FlutterContacts.permissions.request(PermissionType.readWrite);

  /// Ouvre le sélecteur natif de contacts (un seul contact), avec ses
  /// téléphones/emails déjà chargés. Retourne null si annulé ou refusé.
  static Future<Contact?> pickSingleContact() async {
    PermissionStatus? status = await requestPermission();
    if (status == PermissionStatus.granted) {
      return await FlutterContacts.native.showPicker(
        properties: {
          ContactProperty.name,
          ContactProperty.phone,
          ContactProperty.email,
          ContactProperty.address,
          ContactProperty.photoThumbnail,
        },
      );
    }
    return null;
  }

  /// Charge tous les contacts (avec téléphones) pour un multi-sélecteur
  /// interne (voir contact_multi_picker_page.dart) — utile pour importer
  /// plusieurs frères/sœurs d'un coup.
  static Future<List<Contact>> getAllContactsWithPhones() async {
    PermissionStatus? status = await requestPermission();
    if (status != PermissionStatus.granted) return [];
    final contacts = await FlutterContacts.getAll(properties: {
          ContactProperty.name,
          ContactProperty.phone,
          ContactProperty.email,
          ContactProperty.address,
          ContactProperty.photoThumbnail,
        }
    );
    contacts.sort((a, b) => (a.displayName ?? '').toLowerCase().compareTo((b.displayName ?? '').toLowerCase()));
    return contacts;
  }

  static Future<Contact?> getContactById(String id) => FlutterContacts.get(id);

  static String? primaryPhone(Contact contact) {
    if (contact.phones.isEmpty) return null;
    return contact.phones.first.number;
  }

  static String? primaryEmail(Contact contact) {
    if (contact.emails.isEmpty) return null;
    return contact.emails.first.address;
  }

  static String? primaryAddress(Contact contact) {
    if (contact.addresses.isEmpty) return null;
    return contact.addresses.first.formatted;
  }

  /// Reporte sur les fiches de l'annuaire ce qui a changé dans les contacts du téléphone (adresse, téléphone,
  /// e-mail). Une fiche est reliée par son contact d'origine, sinon par un nom identique et unique.
  /// Une valeur absente du contact n'efface jamais celle de la fiche. Retourne le nombre de fiches modifiées.
  static Future<int> refreshDirectory(PredicationRepository repository) async {
    final contacts = await getAllContactsWithPhones();
    if (contacts.isEmpty) return 0;
    String key(String name) => name.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList().join(' ');
    final byId = {for (final c in contacts) if (c.id != null) c.id!: c};
    final byName = <String, List<Contact>>{};
    for (final contact in contacts) {
      byName.putIfAbsent(key(contact.displayName ?? ''), () => []).add(contact);
    }

    var updated = 0;
    for (final row in await repository.getPersonsDirectory()) {
      final personId = row['PersonId'] as int;
      final person = await repository.getPersonById(personId);
      if (person == null) continue;
      // Coffre verrouillé : on n'écrit rien par-dessus des valeurs qu'on ne sait pas lire
      if ([person.address, person.phoneNumber, person.email].any((v) => v != null && SecureVault.isEncrypted(v))) continue;

      var contact = byId[row['DeviceContactId']];
      if (contact == null) {
        final same = {
          ...?byName[key('${person.firstName} ${person.lastName}')],
          ...?byName[key('${person.lastName} ${person.firstName}')],
        };
        if (same.length != 1) continue;
        contact = same.first;
        if (contact.id != null) await repository.linkPersonToDeviceContact(personId, contact.id!);
      }

      String? changed(String? fresh, String? current) {
        final value = fresh?.trim();
        return value == null || value.isEmpty || value == (current ?? '').trim() ? null : value;
      }

      final address = changed(primaryAddress(contact), person.address);
      final phone = changed(primaryPhone(contact), person.phoneNumber);
      final email = changed(primaryEmail(contact), person.email);
      if (address == null && phone == null && email == null) continue;
      try {
        await repository.updatePerson(person.copyWith(address: address, phoneNumber: phone, email: email));
        updated++;
      } catch (_) {
        // Coffre verrouillé : la fiche reste telle quelle plutôt que d'écrire en clair
      }
    }
    return updated;
  }
}
