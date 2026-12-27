import 'dart:typed_data';

import 'package:everary/core/utils/scope_paragraphs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('paragraphe de chaque mot', () {
    // Article de 52 mots : un bit à 1 sur le dernier mot de chaque paragraphe (rangs 11, 19, 30, 51)
    final scope = ScopeParagraphs(Uint8List.fromList([180, 128, 3, 0, 8, 8, 64, 0, 0, 8]));
    expect(scope.length, 52);
    expect([for (final word in [0, 11, 12, 19, 20, 30, 31, 51]) scope.paragraphOf(word)], [0, 0, 1, 1, 2, 2, 3, 3]);
  });
}
