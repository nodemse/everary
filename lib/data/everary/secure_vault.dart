import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:everary/core/platform/background.dart';

/// Chiffrement AES-256-GCM des données sensibles.
///
/// La clé des données est aléatoire. Elle est « emballée » avec une clé dérivée du code de l'utilisateur
/// (PBKDF2) et stockée dans userData.db : une sauvegarde restaurée sur un autre appareil reste lisible avec
/// le même code. Sans le code, rien n'est lisible.
abstract final class SecureVault {
  static const String prefix = 'enc1:';
  static const int iterations = 120000;

  /// Clés déverrouillées pendant la session : identifiant de clé -> clé.
  static final Map<String, Uint8List> _keys = {};

  /// Clé utilisée pour chiffrer (null : chiffrement désactivé ou coffre verrouillé).
  static String? activeKeyId;

  static bool get canEncrypt => activeKeyId != null && _keys.containsKey(activeKeyId);

  static bool isEncrypted(String value) => value.startsWith(prefix);

  static Uint8List randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => random.nextInt(256)));
  }

  static void unlock(String keyId, Uint8List key) => _keys[keyId] = key;

  static Uint8List? keyOf(String keyId) => _keys[keyId];

  static void lock() => _keys.clear();

  static String encryptText(String clear) {
    final keyId = activeKeyId;
    final key = keyId == null ? null : _keys[keyId];
    if (key == null) throw StateError('Coffre verrouillé : écriture chiffrée impossible.');
    return '$prefix$keyId:${_seal(key, utf8.encode(clear))}';
  }

  /// Renvoie null si la clé n'est pas disponible ou si le contenu a été altéré.
  static String? decryptText(String value) {
    if (!isEncrypted(value)) return value;
    final parts = value.substring(prefix.length).split(':');
    if (parts.length != 3) return null;
    final key = _keys[parts[0]];
    if (key == null) return null;
    final clear = _open(key, '${parts[1]}:${parts[2]}');
    return clear == null ? null : utf8.decode(clear);
  }

  static String _seal(Uint8List key, List<int> clear) {
    final iv = enc.IV(randomBytes(12));
    final encrypter = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.gcm));
    final sealed = encrypter.encryptBytes(clear, iv: iv);
    return '${iv.base64}:${sealed.base64}';
  }

  static Uint8List? _open(Uint8List key, String sealed) {
    try {
      final parts = sealed.split(':');
      final encrypter = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.gcm));
      return Uint8List.fromList(encrypter.decryptBytes(enc.Encrypted.fromBase64(parts[1]), iv: enc.IV.fromBase64(parts[0])));
    } catch (_) {
      return null;
    }
  }

  /// PBKDF2-HMAC-SHA256, un bloc de 32 octets.
  static Uint8List deriveKey(String code, List<int> salt, int rounds) {
    final hmac = Hmac(sha256, utf8.encode(code));
    var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(block);
    for (var i = 1; i < rounds; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= block[j];
      }
    }
    return result;
  }

  /// Emballe [dataKey] avec le code. Calcul lourd : exécuté dans un isolate.
  static Future<Map<String, dynamic>> wrapKey(Uint8List dataKey, String code) async {
    final salt = randomBytes(16);
    final wrapping = await runInBackground(() => deriveKey(code, salt, iterations));
    return {'salt': base64Encode(salt), 'rounds': iterations, 'wrapped': _seal(wrapping, dataKey)};
  }

  /// Renvoie la clé des données, ou null si le code est faux.
  static Future<Uint8List?> unwrapKey(Map<String, dynamic> keyring, String code) async {
    final salt = base64Decode(keyring['salt'] as String);
    final rounds = (keyring['rounds'] as num).toInt();
    final wrapping = await runInBackground(() => deriveKey(code, salt, rounds));
    return _open(wrapping, keyring['wrapped'] as String);
  }
}
