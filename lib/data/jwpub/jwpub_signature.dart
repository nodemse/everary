// ignore_for_file: constant_identifier_names
import 'dart:convert';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart' show Digest, sha512;
import 'package:flutter/foundation.dart' show compute;

/// Vérification de la signature "JASPER" d'un fichier .jwpub.
///
/// Reconstitué depuis le code décompilé de l'app JW Library officielle :
///   - pb/h.java, pb/a.java..pb/k.java  : format du bloc de signature dans le
///     commentaire de fin d'archive ZIP (End Of Central Directory).
///   - p319z9/a.java                    : clé publique racine de confiance.
///
/// Ne vérifie QUE l'authenticité/intégrité (Ed25519 + Ed25519ph), à l'aide de
/// la clé racine PUBLIQUE embarquée dans l'app officielle. Il n'y a ici aucune
/// clé privée : cette classe ne peut donc jamais signer un fichier, seulement
/// vérifier une signature déjà présente.

/// Résultats possibles, mêmes noms que l'enum `pb.j` de l'app officielle.
enum JwpubSignatureStatus {
  success,
  signatureBlockNotFound,
  invalidSignatureBlockFormat,
  invalidIdentifyingMark,
  signatureBlockTooSmall,
  invalidBlockSize,
  unsupportedSchemaVersion,
  invalidRootKeyRevocationList,
  availableRootKeyRevoked,
  unsupportedLinkedFileSkrl,
  invalidSigningKeyRevocationBlock,
  invalidSigningKeyRevocationList,
  invalidSigningKeyRevocationListSignature,
  untrustedSigningPublicKeySignature,
  revokedSigningKey,
  invalidFileSignature,
  unexpectedError,
}

class JwpubSignatureResult {
  final JwpubSignatureStatus status;

  /// Trace lisible de chaque étape de contrôle (utile pour un écran de debug/log).
  final List<String> steps;

  const JwpubSignatureResult(this.status, this.steps);

  /// true uniquement si la chaîne de confiance ET la signature du fichier sont valides.
  bool get isOfficial => status == JwpubSignatureStatus.success;

  /// true si le fichier n'a tout simplement pas de bloc JASPER (pas forcément malveillant :
  /// un .jwpub généré localement par l'éditeur de publication n'en a jamais).
  bool get hasNoSignature => status == JwpubSignatureStatus.signatureBlockNotFound;

  @override
  String toString() => 'JwpubSignatureResult($status)';
}

const String _trustedRootKeyB64 = '9SBJdes0kGnd70KqaFYaV/DynBtJGvCk0EvfxWtJrBg=';
final List<int> _mark = [0x4A, 0x41, 0x53, 0x50, 0x45, 0x52, 0x00]; // "JASPER\0"
final List<int> _eocdSig = [0x50, 0x4B, 0x05, 0x06]; // "PK\x05\x06"
const int _maxTail = 65557; // 22 + 65535 (taille EOCD fixe + commentaire max)

/// Vérifie la signature JASPER d'un .jwpub déjà chargé en mémoire.
///
/// Exécuté sur le thread appelant (quelques millisecondes). Pour un très gros
/// fichier (vidéo, etc.), préférer [verifyJwpubSignatureAsync] qui bascule
/// dans un isolate, comme le fait déjà `decodeBlobContentsAsync` dans
/// jwpub_decode.dart pour les gros documents.
JwpubSignatureResult verifyJwpubSignature(Uint8List bytes) {
  final steps = <String>[];
  void step(String s) => steps.add(s);
  JwpubSignatureResult fail(JwpubSignatureStatus st, String msg) {
    step('ÉCHEC : $msg');
    return JwpubSignatureResult(st, steps);
  }

  try {
    final root = base64.decode(_trustedRootKeyB64);
    step('clé racine de confiance : ${root.length} octets');

    // -- 1. Retrouver la fin d'archive (EOCD) --------------------------------
    final size = bytes.length;
    final tailLen = size < _maxTail ? size : _maxTail;
    final tail = Uint8List.sublistView(bytes, size - tailLen, size);

    int? eRel;
    int pos = tail.length;
    while (true) {
      pos = _rfind(tail, _eocdSig, pos);
      if (pos < 0) break;
      if (pos + 22 <= tail.length) {
        final declared = _le16(tail, pos + 20);
        if (pos + 22 + declared <= tail.length) {
          eRel = pos;
          break;
        }
      }
    }
    if (eRel == null) {
      return fail(JwpubSignatureStatus.signatureBlockNotFound, "fin de zip (PK\\x05\\x06) introuvable");
    }
    final eAbs = size - tailLen + eRel;
    final eocd = Uint8List.sublistView(tail, eRel);
    step('fin de zip trouvée à l\'offset $eAbs (commentaire : ${eocd.length - 22} octets)');

    // -- 2. Marqueur JASPER ----------------------------------------------------
    final idx = _indexOf(eocd, _mark);
    if (idx < 0) {
      return fail(JwpubSignatureStatus.signatureBlockNotFound, 'marqueur JASPER\\0 absent du commentaire');
    }
    final text = Uint8List.sublistView(eocd, idx + _mark.length);
    step('marqueur JASPER\\0 présent (${text.length} octets de Base64)');

    // -- 3. Format Base64 + taille -----------------------------------------------
    if (!_b64FormatOk(text)) {
      return fail(JwpubSignatureStatus.invalidSignatureBlockFormat, 'caractères invalides dans le Base64');
    }
    Uint8List decoded;
    try {
      decoded = base64.decode(String.fromCharCodes(text));
    } catch (e) {
      return fail(JwpubSignatureStatus.invalidSignatureBlockFormat, 'Base64 invalide : $e');
    }
    final full = Uint8List.fromList([..._mark, ...decoded]);
    step('Base64 valide -> ${decoded.length} octets (bloc complet : ${full.length})');
    if (decoded.length < 182 - _mark.length) {
      return fail(JwpubSignatureStatus.signatureBlockTooSmall, 'bloc trop petit (${decoded.length})');
    }
    final blockSize = _le32(full, 7);
    if (decoded.length - 4 != blockSize) {
      return fail(JwpubSignatureStatus.invalidBlockSize, 'taille annoncée $blockSize != ${decoded.length - 4}');
    }

    // -- 4. Champs du bloc ---------------------------------------------------------
    final schema = full[11];
    if (schema != 2) {
      return fail(JwpubSignatureStatus.unsupportedSchemaVersion, 'version de schéma $schema non supportée (attendu 2)');
    }
    step('version de schéma = 2');
    final signingKey = Uint8List.sublistView(full, 12, 44);
    final keySig = Uint8List.sublistView(full, 44, 108);

    final nRev = _le32(full, 108);
    if (nRev * 64 > full.length - 182) {
      return fail(JwpubSignatureStatus.invalidRootKeyRevocationList, 'liste de clés racines révoquées incohérente (n=$nRev)');
    }
    final revokedRoot = List.generate(nRev, (i) => Uint8List.sublistView(full, 112 + i * 64, 112 + (i + 1) * 64));
    step('$nRev clé(s) racine révoquée(s) annoncée(s)');

    final ia = nRev * 64 + 4;
    final i10 = ia + 108;
    if (i10 + 6 > full.length) {
      return fail(JwpubSignatureStatus.invalidSignatureBlockFormat, 'bloc SKRL manquant');
    }
    final skrl = Uint8List.sublistView(full, i10);
    if (_le16(skrl, 0) != 0) {
      return fail(JwpubSignatureStatus.unsupportedLinkedFileSkrl, 'version SKRL non supportée');
    }
    final skrlSize = _le32(skrl, 2);
    if (skrlSize > (full.length - (ia + 114)) - 64) {
      return fail(JwpubSignatureStatus.invalidSigningKeyRevocationBlock, 'bloc SKRL de taille incohérente ($skrlSize)');
    }

    Uint8List? skrlContents, skrlSig;
    List<Uint8List> revokedSigning = [];
    int fileSigOff;
    if (skrlSize == 0) {
      fileSigOff = i10 + 6;
      step('aucune liste de révocation de clés de signature');
    } else {
      if (skrlSize < 100) {
        return fail(JwpubSignatureStatus.invalidSigningKeyRevocationBlock, 'bloc SKRL de taille invalide ($skrlSize)');
      }
      final body = Uint8List.sublistView(skrl, 6);
      final cnt = _le32(body, 0);
      final i11 = cnt * 32;
      final i12 = i11 + 4;
      final i13 = i11 + 68;
      if (skrlSize < i13) {
        return fail(JwpubSignatureStatus.invalidSigningKeyRevocationList, 'liste SKRL incohérente');
      }
      revokedSigning = List.generate(cnt, (k) => Uint8List.sublistView(body, 4 + k * 32, 36 + k * 32));
      skrlContents = Uint8List.sublistView(body, 0, i12);
      skrlSig = Uint8List.sublistView(body, i12, i13);
      fileSigOff = i10 + i12 + 6 + 64;
      step('liste SKRL : $cnt clé(s) de signature révoquée(s)');
    }
    if (fileSigOff + 64 > full.length) {
      return fail(JwpubSignatureStatus.invalidBlockSize, 'signature du fichier tronquée');
    }
    final fileSig = Uint8List.sublistView(full, fileSigOff, fileSigOff + 64);

    // -- 5. Chaîne cryptographique ------------------------------------------------
    for (final rs in revokedRoot) {
      if (ed25519Verify(root, root, rs)) {
        return fail(JwpubSignatureStatus.availableRootKeyRevoked, 'la clé racine de confiance est RÉVOQUÉE par le bloc');
      }
    }
    if (skrlContents != null) {
      if (!ed25519Verify(root, skrlContents, skrlSig!)) {
        return fail(JwpubSignatureStatus.invalidSigningKeyRevocationListSignature, 'signature de la liste SKRL invalide');
      }
      step('signature de la liste SKRL valide');
    }
    if (!ed25519Verify(root, signingKey, keySig)) {
      return fail(JwpubSignatureStatus.untrustedSigningPublicKeySignature, "la clé de signature n'est pas signée par la clé racine de confiance");
    }
    step('clé de signature signée par la clé racine (Ed25519)');
    if (revokedSigning.any((k) => const ListEquality<int>().equals(k, signingKey))) {
      return fail(JwpubSignatureStatus.revokedSigningKey, 'la clé de signature est révoquée');
    }

    // -- 6. Signature du fichier (Ed25519ph) ------------------------------------
    // Flux signé = zip avant EOCD || 20 premiers octets EOCD || longueur du commentaire (LE16)
    //              || bloc complet dont les 64 derniers octets sont mis à zéro.
    final newClen = _mark.length + ((full.length - _mark.length + 2) ~/ 3) * 4;
    final sink = _DigestSink();
    final byteSink = sha512.startChunkedConversion(sink);
    byteSink.add(Uint8List.sublistView(bytes, 0, eAbs));
    byteSink.add(Uint8List.sublistView(eocd, 0, 20));
    byteSink.add(Uint8List.fromList([newClen & 0xFF, (newClen >> 8) & 0xFF]));
    byteSink.add(Uint8List.sublistView(full, 0, full.length - 64));
    byteSink.add(Uint8List(64));
    byteSink.close();
    final digest = Uint8List.fromList(sink.value!.bytes);

    if (!ed25519Verify(signingKey, digest, fileSig, prehash: true)) {
      return fail(JwpubSignatureStatus.invalidFileSignature, 'la signature du fichier ne correspond pas au contenu (fichier modifié ?)');
    }
    step('signature du fichier valide (Ed25519ph sur $eAbs octets de zip)');
    return JwpubSignatureResult(JwpubSignatureStatus.success, steps);
  } catch (e) {
    return fail(JwpubSignatureStatus.unexpectedError, 'bloc de signature illisible ($e)');
  }
}

/// Seuil au-delà duquel la vérification bascule dans un isolate (même logique
/// que `_kDecodeIsolateThresholdBytes` dans jwpub_decode.dart).
const int _kSignatureIsolateThresholdBytes = 8 * 1024 * 1024;

JwpubSignatureResult _verifyInIsolate(Uint8List bytes) => verifyJwpubSignature(bytes);

/// Variante asynchrone : bascule dans un isolate pour les gros fichiers afin de ne pas
/// geler l'UI (l'arithmétique Ed25519 en Dart pur coûte quelques dizaines de ms, le hash
/// SHA-512 du fichier entier est ce qui devient coûteux sur un gros .jwpub).
Future<JwpubSignatureResult> verifyJwpubSignatureAsync(Uint8List bytes) async {
  if (bytes.length < _kSignatureIsolateThresholdBytes) {
    return verifyJwpubSignature(bytes);
  }
  return compute(_verifyInIsolate, bytes);
}

// ============================================================================
// Ed25519 (RFC 8032) — vérification seule, aucune clé privée. Port direct et
// validé (vecteurs officiels RFC 8032 §7.1 et §7.3)
// ============================================================================

final BigInt _p = (BigInt.one << 255) - BigInt.from(19);
final BigInt _q = (BigInt.one << 252) + BigInt.parse('27742317777372353535851937790883648493');

BigInt _mod(BigInt a, BigInt m) {
  final r = a % m;
  return r.isNegative ? r + m : r;
}

late final BigInt _d = _mod(BigInt.from(-121665) * BigInt.from(121666).modInverse(_p), _p);
late final BigInt _sqrtM1 = BigInt.two.modPow((_p - BigInt.one) ~/ BigInt.from(4), _p);

class _Point {
  final BigInt x, y, z, t;
  const _Point(this.x, this.y, this.z, this.t);
}

BigInt? _recoverX(BigInt y, int sign) {
  if (y >= _p) return null;
  final inv = _mod(_d * y * y + BigInt.one, _p).modInverse(_p);
  BigInt x2 = _mod((y * y - BigInt.one) * inv, _p);
  if (x2 == BigInt.zero) {
    return sign == 1 ? null : BigInt.zero;
  }
  BigInt x = x2.modPow((_p + BigInt.from(3)) ~/ BigInt.from(8), _p);
  if (_mod(x * x - x2, _p) != BigInt.zero) {
    x = _mod(x * _sqrtM1, _p);
  }
  if (_mod(x * x - x2, _p) != BigInt.zero) return null;
  if ((x & BigInt.one).toInt() != sign) {
    x = _p - x;
  }
  return x;
}

late final _Point _g = () {
  final gy = _mod(BigInt.from(4) * BigInt.from(5).modInverse(_p), _p);
  final gx = _recoverX(gy, 0)!;
  return _Point(gx, gy, BigInt.one, _mod(gx * gy, _p));
}();

_Point _pointAdd(_Point p, _Point q) {
  final a = _mod((p.y - p.x) * (q.y - q.x), _p);
  final b = _mod((p.y + p.x) * (q.y + q.x), _p);
  final c = _mod(BigInt.two * p.t * q.t * _d, _p);
  final dd = _mod(BigInt.two * p.z * q.z, _p);
  final e = b - a, f = dd - c, g = dd + c, h = b + a;
  return _Point(_mod(e * f, _p), _mod(g * h, _p), _mod(f * g, _p), _mod(e * h, _p));
}

_Point _pointMul(BigInt s, _Point p) {
  _Point q = _Point(BigInt.zero, BigInt.one, BigInt.one, BigInt.zero); // élément neutre
  var base = p;
  var scalar = s;
  while (scalar > BigInt.zero) {
    if (scalar.isOdd) q = _pointAdd(q, base);
    base = _pointAdd(base, base);
    scalar >>= 1;
  }
  return q;
}

bool _pointEq(_Point p, _Point q) {
  return _mod(p.x * q.z - q.x * p.z, _p) == BigInt.zero && _mod(p.y * q.z - q.y * p.z, _p) == BigInt.zero;
}

_Point? _decompress(List<int> s) {
  if (s.length != 32) return null;
  final yFull = _leBytesToBigInt(s);
  final sign = ((yFull >> 255) & BigInt.one).toInt();
  final y = yFull & ((BigInt.one << 255) - BigInt.one);
  final x = _recoverX(y, sign);
  if (x == null) return null;
  return _Point(x, y, BigInt.one, _mod(x * y, _p));
}

/// Vérifie une signature Ed25519 détachée. [prehash]=true -> Ed25519ph
/// (RFC 8032 §5.1, [msg] doit alors déjà être le SHA-512 du message, contexte vide).
bool ed25519Verify(List<int> pk, List<int> msg, List<int> sig, {bool prehash = false}) {
  if (pk.length != 32 || sig.length != 64) return false;
  final a = _decompress(pk);
  final r = _decompress(sig.sublist(0, 32));
  if (a == null || r == null) return false;
  final s = _leBytesToBigInt(sig.sublist(32, 64));
  if (s >= _q) return false;
  final dom = prehash ? _dom2Ph : const <int>[];
  final hInput = <int>[...dom, ...sig.sublist(0, 32), ...pk, ...msg];
  final hBytes = sha512.convert(hInput).bytes;
  final h = _mod(_leBytesToBigInt(hBytes), _q);
  return _pointEq(_pointMul(s, _g), _pointAdd(r, _pointMul(h, a)));
}

final List<int> _dom2Ph = [...utf8.encode('SigEd25519 no Ed25519 collisions'), 1, 0];

BigInt _leBytesToBigInt(List<int> bytes) {
  BigInt result = BigInt.zero;
  for (int i = bytes.length - 1; i >= 0; i--) {
    result = (result << 8) | BigInt.from(bytes[i]);
  }
  return result;
}

// ============================================================================
// Petits utilitaires bas niveau (recherche binaire, lecture little-endian).
// ============================================================================

int _le16(Uint8List b, int off) => b[off] | (b[off + 1] << 8);

int _le32(Uint8List b, int off) => b[off] | (b[off + 1] << 8) | (b[off + 2] << 16) | (b[off + 3] << 24);

int _indexOf(Uint8List hay, List<int> needle) {
  for (int i = 0; i + needle.length <= hay.length; i++) {
    bool match = true;
    for (int j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) {
        match = false;
        break;
      }
    }
    if (match) return i;
  }
  return -1;
}

/// Équivalent de `hay[:before].rfind(needle)` en Python.
int _rfind(Uint8List hay, List<int> needle, int before) {
  for (int i = before - needle.length; i >= 0; i--) {
    bool match = true;
    for (int j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) {
        match = false;
        break;
      }
    }
    if (match) return i;
  }
  return -1;
}

/// pb/b.b : uniquement des caractères Base64, et `=` seulement sur les 2 derniers rangs.
bool _b64FormatOk(Uint8List text) {
  final n = text.length;
  for (int i = 0; i < n; i++) {
    final c = text[i];
    final isAsciiAlnum = (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122);
    if (isAsciiAlnum || c == 43 /* + */ || c == 47 /* / */) continue;
    if (c == 61 /* = */ && i >= n - 2) continue;
    return false;
  }
  return true;
}

class _DigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
