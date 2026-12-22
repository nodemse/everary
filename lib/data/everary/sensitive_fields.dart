import 'package:everary/data/everary/secure_vault.dart';

/// Chiffrement des colonnes sensibles des tables de la prédication (contacts, notes de visite).
abstract final class SensitiveFields {
  static const List<String> personColumns = ['Address', 'PhoneNumber', 'Email', 'Comment'];

  static String? seal(String? value) {
    if (value == null || value.isEmpty || SecureVault.activeKeyId == null || SecureVault.isEncrypted(value)) return value;
    return SecureVault.encryptText(value);
  }

  /// Un contenu illisible (coffre verrouillé) est rendu tel quel : le réécrire ne le détruit pas.
  static String? open(String? value) => value == null ? null : SecureVault.decryptText(value) ?? value;

  static Map<String, dynamic> openRow(Map<String, dynamic> row) => {
    for (final entry in row.entries)
      entry.key: entry.value is String && SecureVault.isEncrypted(entry.value as String) ? open(entry.value as String) : entry.value,
  };

  static List<Map<String, dynamic>> openRows(List<Map<String, dynamic>> rows) => rows.map(openRow).toList();
}
