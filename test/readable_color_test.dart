import 'dart:ui';

import 'package:everary/core/utils/readable_color.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('un fond clair est assombri pour le texte blanc, un fond sombre reste tel quel', () {
    for (final light in const [Color(0xFFF5E9D6), Color(0xFFFFFFFF), Color(0xFFFFE000)]) {
      final result = readableBackground(light);
      expect(1.05 / (result.computeLuminance() + 0.05), greaterThanOrEqualTo(4.5));
    }
    expect(readableBackground(const Color(0xFF203040)), const Color(0xFF203040));
  });
}
