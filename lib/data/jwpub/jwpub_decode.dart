import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart' show compute;

/// XOR constant`getPubKeyIv`
const List<int> xorKey = [
  0x11, 0xcb, 0xb5, 0x58, 0x7e, 0x32, 0x84, 0x6d, 0x4c, 0x26, 0x79, 0x0c, 0x63, 0x3d, 0xa2, 0x89,
  0xf6, 0x6f, 0xe5, 0x84, 0x2a, 0x3a, 0x58, 0x5c, 0xe1, 0xbc, 0x3a, 0x29, 0x4a, 0xf5, 0xad, 0xa7,
];

/// Formate la chaîne d'identification de la publication (omettant l'issue si vide ou 0)
String publicationCard(int languageId, String symbol, int year, int issueTagNumber) {
  final issueStr = issueTagNumber.toString();
  if (issueStr.isEmpty || issueStr == "0") {
    return "${languageId}_${symbol}_$year";
  } else {
    return "${languageId}_${symbol}_${year}_$issueTagNumber";
  }
}

/// Calcule le hash SHA-256 à partir des identifiants donnés
String computeSha256Hash(int languageId, String symbol, int year, int issueTagNumber) {
  final card = publicationCard(languageId, symbol, year, issueTagNumber);
  final hashBytes = sha256.convert(utf8.encode(card)).bytes;
  return bytesToHex(hashBytes);
}

/// Effectue l'opération XOR entre la chaîne de hachage et la constante [xorKey]
String xorWithKey(String hashString) {
  final hashBytes = hexToBytes(hashString);
  final xorResult = List<int>.generate(hashBytes.length, (index) => hashBytes[index] ^ xorKey[index]);

  return bytesToHex(xorResult);
}

/// Fonction principale pour calculer le hash de la publication
String getPublicationHash(int languageId, String symbol, int year, int issueTagNumber) {
  final publicationHash = computeSha256Hash(languageId, symbol, year, issueTagNumber);
  return xorWithKey(publicationHash);
}

/// Décrypte et décompresse le contenu du blob en String (UTF-8)
String decryptContent(Uint8List encryptedContent, Uint8List key, Uint8List iv) {
  final aesCipher = encrypt.Encrypter(encrypt.AES(
    encrypt.Key(key),
    mode: encrypt.AESMode.cbc,
  ));

  final decryptedBytes = aesCipher.decryptBytes(encrypt.Encrypted(encryptedContent), iv: encrypt.IV(iv));

  return utf8.decode(ZLibDecoder().decodeBytes(decryptedBytes));
}

/// Fonction principale pour décoder le blob en HTML
String decodeBlobContent(Uint8List contentBlob, String hashPublication) {
  final key = hexToBytes(hashPublication.substring(0, 32));
  final iv = hexToBytes(hashPublication.substring(32));
  return decryptContent(contentBlob, Uint8List.fromList(key), Uint8List.fromList(iv));
}

/// Taille (octets chiffrés) à partir de laquelle le décodage part dans un isolate : en dessous, le coût de
/// création de l'isolate dépasserait celui du déchiffrement.
const int _kDecodeIsolateThresholdBytes = 48 * 1024;

List<String> _decodeBlobsInIsolate(List<Object> args) {
  final blobs = args[0] as List<Uint8List>;
  final hash = args[1] as String;
  return [for (final blob in blobs) decodeBlobContent(blob, hash)];
}

/// Décode un ou plusieurs blobs (ex. un chapitre de Bible en plusieurs morceaux) et renvoie leur HTML concaténé.
///
/// AES-CBC + zlib + UTF-8 sont en Dart pur : le coût est proportionnel à la taille du document. Sur un gros
/// document, le faire sur le thread UI gelait l'interface (spinner saccadé) pendant le chargement ; au-delà de
/// [_kDecodeIsolateThresholdBytes], le décodage est donc fait dans un isolate. Résultat identique à
/// `decodeBlobContent` appelé sur chaque blob.
Future<String> decodeBlobContentsAsync(List<Uint8List> blobs, String hashPublication) async {
  int total = 0;
  for (final blob in blobs) {
    total += blob.length;
  }
  if (total < _kDecodeIsolateThresholdBytes) {
    final buffer = StringBuffer();
    for (final blob in blobs) {
      buffer.write(decodeBlobContent(blob, hashPublication));
    }
    return buffer.toString();
  }
  final parts = await compute(_decodeBlobsInIsolate, <Object>[blobs, hashPublication]);
  return parts.join();
}

/// Décrypte et décompresse le contenu du blob en octets bruts (paragraphe)
List<int> decryptContentParagraph(Uint8List encryptedContent, Uint8List key, Uint8List iv) {
  final aesCipher = encrypt.Encrypter(encrypt.AES(
    encrypt.Key(key),
    mode: encrypt.AESMode.cbc,
  ));

  final decryptedBytes = aesCipher.decryptBytes(encrypt.Encrypted(encryptedContent), iv: encrypt.IV(iv));

  return ZLibDecoder().decodeBytes(decryptedBytes);
}

/// Fonction principale pour décoder le paragraphe du blob
List<int> decodeBlobParagraph(Uint8List contentBlob, String hashPublication) {
  final key = hexToBytes(hashPublication.substring(0, 32));
  final iv = hexToBytes(hashPublication.substring(32));
  return decryptContentParagraph(contentBlob, Uint8List.fromList(key), Uint8List.fromList(iv));
}

/// Encrypte et compresse le contenu du blob
Uint8List encryptContent(String content, Uint8List key, Uint8List iv) {
  final aesCipher = encrypt.Encrypter(encrypt.AES(
    encrypt.Key(key),
    mode: encrypt.AESMode.cbc,
  ));

  final contentBytes = utf8.encode(content);
  final encryptedContent = aesCipher.encryptBytes(Uint8List.fromList(contentBytes), iv: encrypt.IV(iv));
  final compressedContent = ZLibEncoder().encode(encryptedContent.bytes);

  return Uint8List.fromList(compressedContent);
}

/// Fonction principale pour coder le HTML avec le hash de la publication en Blob
Uint8List encodeContent(String content, String hashPublication) {
  final key = hexToBytes(hashPublication.substring(0, 32));
  final iv = hexToBytes(hashPublication.substring(32));
  return encryptContent(content, Uint8List.fromList(key), Uint8List.fromList(iv));
}

/// Utilitaires pour la conversion hexadécimale
List<int> hexToBytes(String hex) {
  final length = hex.length ~/ 2;
  return List.generate(length, (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16));
}

String bytesToHex(List<int> bytes) {
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}