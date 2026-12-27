import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/everary/secure_vault.dart';
import 'package:everary/data/everary/sensitive_fields.dart';

/// Verrouillage par code ou biométrie, et activation du chiffrement.
abstract final class AppLock {
  static const String _keyPref = 'everary_lock_key';
  static const String _predicationPref = 'everary_lock_predication';
  static const String _notesPref = 'everary_lock_notes';
  static const String _bioPref = 'everary_lock_bio';
  static const Duration _grace = Duration(minutes: 1);

  static const FlutterSecureStorage _secure = FlutterSecureStorage();

  static final ValueNotifier<bool> unlocked = ValueNotifier<bool>(false);
  static DateTime? _leftAt;

  static bool get enabled => SecureVault.activeKeyId != null;
  static bool get protectPredication => AppSharedPreferences().sharedPreferences.getBool(_predicationPref) ?? true;
  static bool get protectNotes => AppSharedPreferences().sharedPreferences.getBool(_notesPref) ?? true;
  static bool get biometric => AppSharedPreferences().sharedPreferences.getBool(_bioPref) ?? false;

  static Future<void> setProtectPredication(bool value) => AppSharedPreferences().sharedPreferences.setBool(_predicationPref, value);
  static Future<void> setProtectNotes(bool value) => AppSharedPreferences().sharedPreferences.setBool(_notesPref, value);

  /// Au démarrage, avant toute écriture : sinon des données sensibles partiraient en clair.
  static void init() {
    SecureVault.activeKeyId = AppSharedPreferences().sharedPreferences.getString(_keyPref);
  }

  /// Trousseau venu d'une sauvegarde restaurée ou d'une synchronisation : le verrouillage est repris.
  static Future<void> adopt() async {
    if (enabled) return;
    final keyrings = await EveraryStore.instance.list(EveraryTypes.keyring);
    if (keyrings.isEmpty) return;
    SecureVault.activeKeyId = keyrings.last.guid;
    await AppSharedPreferences().sharedPreferences.setString(_keyPref, keyrings.last.guid);
  }

  static void onPaused() => _leftAt = DateTime.now();

  static void onResumed() {
    final left = _leftAt;
    _leftAt = null;
    if (left != null && DateTime.now().difference(left) > _grace) lock();
  }

  static void lock() {
    SecureVault.lock();
    unlocked.value = false;
  }

  static Future<void> enable(String code) async {
    final keyId = const Uuid().v4().substring(0, 8);
    final key = SecureVault.randomBytes(32);
    final keyring = await SecureVault.wrapKey(key, code);
    await EveraryStore.instance.save(EveraryItem(guid: keyId, type: EveraryTypes.keyring, data: keyring));
    SecureVault.unlock(keyId, key);
    SecureVault.activeKeyId = keyId;
    await AppSharedPreferences().sharedPreferences.setString(_keyPref, keyId);
    unlocked.value = true;
    await _rewrite();
  }

  static Future<bool> unlockWithCode(String code) async {
    var opened = false;
    for (final keyring in await EveraryStore.instance.list(EveraryTypes.keyring)) {
      final key = await SecureVault.unwrapKey(keyring.data, code);
      if (key == null) continue;
      SecureVault.unlock(keyring.guid, key);
      opened = true;
    }
    if (opened) {
      unlocked.value = true;
      EveraryStore.instance.refresh();
    }
    return opened;
  }

  /// Déchiffre tout puis supprime le trousseau. Le code est redemandé.
  static Future<bool> disable(String code) async {
    if (!await unlockWithCode(code)) return false;
    SecureVault.activeKeyId = null;
    await _rewrite();
    for (final keyring in await EveraryStore.instance.list(EveraryTypes.keyring)) {
      await _forgetBiometricKey(keyring.guid);
      await EveraryStore.instance.delete(keyring.guid);
    }
    await AppSharedPreferences().sharedPreferences.remove(_keyPref);
    await AppSharedPreferences().sharedPreferences.setBool(_bioPref, false);
    SecureVault.lock();
    unlocked.value = false;
    return true;
  }

  static Future<bool> get biometricAvailable async {
    try {
      // Avant Android 9, la fenêtre d'empreinte exige un thème AppCompat que l'app n'utilise pas
      if (Platform.isAndroid && (await DeviceInfoPlugin().androidInfo).version.sdkInt < 28) return false;
      final auth = LocalAuthentication();
      return await auth.isDeviceSupported() && await auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _authenticate() async {
    try {
      return await LocalAuthentication().authenticate(localizedReason: 'Everary');
    } catch (e) {
      AppLogger.logger.w('Biométrie : $e');
      return false;
    }
  }

  /// Le trousseau du système peut manquer (Linux sans service de secrets) : ce n'est pas bloquant.
  static Future<void> _forgetBiometricKey(String keyId) async {
    // Jamais sans biométrie : sous Linux sans service de secrets, l'appel arrête l'application
    if (!biometric) return;
    try {
      await _secure.delete(key: 'everary_bio_$keyId');
    } catch (e) {
      AppLogger.logger.w('Trousseau du système : $e');
    }
  }

  static Future<bool> setBiometric(bool value) async {
    final keyId = SecureVault.activeKeyId;
    if (keyId == null) return false;
    if (value) {
      final key = SecureVault.keyOf(keyId);
      if (key == null || !await _authenticate()) return false;
      try {
        await _secure.write(key: 'everary_bio_$keyId', value: base64Encode(key));
      } catch (e) {
        AppLogger.logger.w('Trousseau du système : $e');
        return false;
      }
    } else {
      await _forgetBiometricKey(keyId);
    }
    await AppSharedPreferences().sharedPreferences.setBool(_bioPref, value);
    return true;
  }

  static Future<bool> unlockWithBiometric() async {
    final keyId = SecureVault.activeKeyId;
    if (keyId == null || !biometric || !await _authenticate()) return false;
    final stored = await _secure.read(key: 'everary_bio_$keyId');
    if (stored == null) return false;
    SecureVault.unlock(keyId, base64Decode(stored));
    unlocked.value = true;
    EveraryStore.instance.refresh();
    return true;
  }

  /// Chiffre (ou déchiffre, si le chiffrement vient d'être désactivé) toutes les données sensibles.
  static Future<void> _rewrite() async {
    await EveraryStore.instance.rewriteSensitive();
    final db = UserdataDatabase().database;
    Future<void> table(String name, String id, List<String> columns) async {
      final rows = await db.query(name, columns: [id, ...columns]);
      final batch = db.batch();
      for (final row in rows) {
        final changes = <String, Object?>{};
        for (final column in columns) {
          final value = row[column] as String?;
          if (value == null || value.isEmpty) continue;
          final clear = SensitiveFields.open(value);
          final next = SecureVault.activeKeyId == null ? clear : SensitiveFields.seal(clear);
          if (next != value) changes[column] = next;
        }
        if (changes.isNotEmpty) batch.update(name, changes, where: '$id = ?', whereArgs: [row[id]]);
      }
      await batch.commit(noResult: true);
    }

    await table('Person', 'PersonId', SensitiveFields.personColumns);
    await table('NewVisitMap', 'NewVisitMapId', ['Notes']);
    await table('BibleStudyMap', 'BibleStudyMapId', ['Notes']);
    await table('MinistryTimeEntry', 'MinistryTimeEntryId', ['Notes']);
  }
}
