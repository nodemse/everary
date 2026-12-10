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
}
