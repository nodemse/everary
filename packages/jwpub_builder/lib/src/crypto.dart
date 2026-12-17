import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

/// Constante XOR commune à toutes les publications (même valeur que `xorKey` dans Everary).
const List<int> kJwpubXorKey = [
  0x11, 0xcb, 0xb5, 0x58, 0x7e, 0x32, 0x84, 0x6d, 0x4c, 0x26, 0x79, 0x0c, 0x63, 0x3d, 0xa2, 0x89,
  0xf6, 0x6f, 0xe5, 0x84, 0x2a, 0x3a, 0x58, 0x5c, 0xe1, 0xbc, 0x3a, 0x29, 0x4a, 0xf5, 0xad, 0xa7,
];

/// Clé AES-128 + IV d'une publication.
class PubKey {
  final Uint8List key;
  final Uint8List iv;
  const PubKey(this.key, this.iv);
}

/// `"{langue}_{symbole}_{année}"` (+ `_{issueTagNumber}` si ≠ 0).
String publicationCard(int languageIndex, String symbol, int year, int issueTagNumber) =>
    issueTagNumber == 0 ? '${languageIndex}_${symbol}_$year' : '${languageIndex}_${symbol}_${year}_$issueTagNumber';

PubKey derivePubKey(int languageIndex, String symbol, int year, int issueTagNumber) {
  final sha = sha256.convert(utf8.encode(publicationCard(languageIndex, symbol, year, issueTagNumber))).bytes;
  final h = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    h[i] = sha[i] ^ kJwpubXorKey[i];
  }
  return PubKey(Uint8List.sublistView(h, 0, 16), Uint8List.sublistView(h, 16, 32));
}

/// HTML -> UTF-8 -> zlib -> AES-128-CBC (PKCS7).  ⚠️ compresser D'ABORD, chiffrer ENSUITE.
Uint8List encryptContent(String content, PubKey k) {
  final compressed = const ZLibEncoder().encode(Uint8List.fromList(utf8.encode(content)));
  final cipher = enc.Encrypter(enc.AES(enc.Key(k.key), mode: enc.AESMode.cbc));
  return cipher.encryptBytes(compressed, iv: enc.IV(k.iv)).bytes;
}

/// Opération inverse (identique au décodeur d'Everary).
String decryptContent(Uint8List blob, PubKey k) {
  final cipher = enc.Encrypter(enc.AES(enc.Key(k.key), mode: enc.AESMode.cbc));
  final plain = cipher.decryptBytes(enc.Encrypted(blob), iv: enc.IV(k.iv));
  return utf8.decode(const ZLibDecoder().decodeBytes(plain));
}
