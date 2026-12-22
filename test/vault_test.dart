import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:everary/data/everary/secure_vault.dart';
import 'package:everary/data/everary/sensitive_fields.dart';

void main() {
  test('chiffrement : aller-retour, mauvais code, coffre verrouillé', () async {
    final key = SecureVault.randomBytes(32);
    final keyring = await SecureVault.wrapKey(key, '1234');
    expect(await SecureVault.unwrapKey(keyring, '0000'), isNull);
    expect(await SecureVault.unwrapKey(keyring, '1234'), key);

    SecureVault.unlock('k', key);
    SecureVault.activeKeyId = 'k';
    final sealed = SensitiveFields.seal('12 rue des Lilas')!;
    expect(sealed, startsWith('enc1:k:'));
    expect(SensitiveFields.seal(sealed), sealed);
    expect(SensitiveFields.open(sealed), '12 rue des Lilas');

    SecureVault.lock();
    // Illisible : rendu tel quel, et jamais réécrit en clair
    expect(SensitiveFields.open(sealed), sealed);
    expect(() => SensitiveFields.seal('secret'), throwsStateError);

    SecureVault.activeKeyId = null;
    expect(SensitiveFields.seal('clair'), 'clair');
    expect(base64Decode(keyring['salt'] as String).length, 16);
  });
}
