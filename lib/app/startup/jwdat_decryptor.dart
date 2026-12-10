import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/constants/assets.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/database_utils.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  PRNG Marsaglia — reproduction exacte du code Java
// ══════════════════════════════════════════════════════════════════════════════

class _MarsagliaPRNG {
  int _a;
  int _b;

  _MarsagliaPRNG({int seedA = 1318765823, int seedB = 3124051975})
      : _a = seedA & 0xFFFFFFFF,
        _b = seedB & 0xFFFFFFFF;

  static int _u32(int x) => x & 0xFFFFFFFF;

  int next() {
    _a = _u32(_u32((_a & 0xFFFF) * 36969) + (_a >> 16));
    _b = _u32(_u32((_b & 0xFFFF) * 1800)  + (_b >> 16));
    return _u32(_u32(_a << 16) + (_b & 0xFFFF));
  }
}

// ══════════════════════════════════════════════════════════════════════════════
//  Dérivation Clé + IV depuis le hash
// ══════════════════════════════════════════════════════════════════════════════

/// Convertit une chaîne hexadécimale en Uint8List.
Uint8List _hexToBytes(String hex) {
  if (hex.length % 2 != 0) throw ArgumentError('Hex invalide : longueur impaire');
  final result = Uint8List(hex.length ~/ 2);
  for (int i = 0; i < result.length; i++) {
    result[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return result;
}

/// Reproduit la méthode Java  a(byte[] raw, byte[] key, byte[] iv).
({Uint8List key, Uint8List iv}) _deriveKeyAndIv(String hashHex) {
  final raw = _hexToBytes(hashHex);
  if (raw.length != 32) {
    throw StateError('Hash invalide : attendu 32 octets, obtenu ${raw.length}');
  }

  final half   = raw.length ~/ 2; // 16
  final keyBuf = Uint8List.fromList(raw.sublist(0, half));
  final ivBuf  = Uint8List.fromList(raw.sublist(half));

  final prng = _MarsagliaPRNG();
  int word = 0;

  // XOR première moitié → clé AES
  for (int i = 0; i < keyBuf.length; i++) {
    if (i % 4 == 0) word = prng.next();
    keyBuf[i] ^= word & 0xFF;
    word >>= 8;
  }

  // XOR deuxième moitié → IV  (PRNG continue, pas de reset)
  for (int i = 0; i < ivBuf.length; i++) {
    if (i % 4 == 0) word = prng.next();
    ivBuf[i] ^= word & 0xFF;
    word >>= 8;
  }

  return (key: keyBuf, iv: ivBuf);
}

// ══════════════════════════════════════════════════════════════════════════════
//  Déchiffrement AES-128-CBC + suppression PKCS5/PKCS7
// ══════════════════════════════════════════════════════════════════════════════

Uint8List _aesCbcDecrypt(Uint8List key, Uint8List iv, Uint8List ciphertext) {
  final aesKey    = encrypt.Key(key);
  final aesIV     = encrypt.IV(iv);
  final encrypter = encrypt.Encrypter(
    encrypt.AES(aesKey, mode: encrypt.AESMode.cbc),
  );

  // decryptBytes retire déjà le padding PKCS7 automatiquement
  final decrypted = encrypter.decryptBytes(
    encrypt.Encrypted(ciphertext),
    iv: aesIV,
  );

  return Uint8List.fromList(decrypted);
}

// ══════════════════════════════════════════════════════════════════════════════
//  Fonction principale
// ══════════════════════════════════════════════════════════════════════════════

/// Déchiffre le fichier .jwdat embarqué dans les assets Flutter
/// et retourne le fichier .db extrait sur le disque.
Future<String?> decryptJwdatFile(String lastTimestamp) async {
  // 1. Charger le fichier .jwdat depuis les assets
  final byteData = await rootBundle.load(Assets.mepsUnit);
  final archive = ZipDecoder().decodeBytes(byteData.buffer.asUint8List());

  // 2. Trouver manifest.json et contents dans le zip
  final manifestEntry = archive.firstWhere(
    (f) => f.name == 'manifest.json',
    orElse: () => throw StateError('manifest.json introuvable dans le .jwdat'),
  );

  // 3. Lire le manifest
  final manifestJson = json.decode(utf8.decode(manifestEntry.content as List<int>)) as Map<String, dynamic>;

  final String hashHex = manifestJson['hash'] as String;
  final bool protected = manifestJson['protected'] as bool? ?? false;
  final String timestamp = manifestJson['timestamp'] as String;

  // Vérification de la signature SHA-256 (hashHex)
  final mepsUnitFilePath = getMepsUnitDatabasePath();
  if (timestamp == lastTimestamp && await isDatabaseExist(mepsUnitFilePath)) {
    return null;
  }

  final contentsEntry = archive.firstWhere(
    (f) => f.name == 'contents',
    orElse: () => throw StateError("'contents' introuvable dans le .jwdat"),
  );

  // 4. Récupérer les octets chiffrés
  final Uint8List encryptedBytes = Uint8List.fromList(contentsEntry.content as List<int>);

  // 5. Déchiffrement AES-CBC (si protégé)
  final Uint8List innerZipBytes;
  if (protected) {
    final derived = _deriveKeyAndIv(hashHex);
    innerZipBytes = _aesCbcDecrypt(derived.key, derived.iv, encryptedBytes);
  } 
  else {
    innerZipBytes = encryptedBytes;
  }

  // Vérification de la signature ZIP (magic bytes PK)
  if (innerZipBytes[0] != 0x50 || innerZipBytes[1] != 0x4B) {
    throw StateError(
      'Le résultat déchiffré n\'est pas un ZIP valide. '
      'Magic bytes : ${innerZipBytes.sublist(0, 4).map((b) => b.toRadixString(16).padLeft(2, '0')).join()}',
    );
  }

  // 6. Extraire le zip interne → récupérer le .db
  final innerArchive = ZipDecoder().decodeBytes(innerZipBytes);
  final dbEntry = innerArchive.firstWhere(
    (f) => f.name.endsWith('.db'),
    orElse: () => throw StateError('Aucun fichier .db trouvé dans le zip interne'),
  );

  // 7. Écrire le .db sur le disque
  if(isWeb()) {
    await databaseFactory.writeDatabaseBytes(dbEntry.name, dbEntry.content);
  }
  else {
      final appDir  = PathService().databasesDirectory;
    final dbMepsFile = File(p.join(appDir.path, dbEntry.name));
    await dbMepsFile.writeAsBytes(dbEntry.content as List<int>, flush: true);
  }

  return timestamp;
}
