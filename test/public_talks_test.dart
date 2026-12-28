import 'package:everary/data/everary/public_talks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tous les jours d\'une semaine désignent le même discours', () {
    for (final day in [DateTime(2026, 12, 28), DateTime(2026, 12, 31), DateTime(2027, 1, 3)]) {
      expect(PublicTalks.weekKey(day), '2026-12-28');
    }
    expect(PublicTalks.weekKey(DateTime(2027, 1, 4)), '2027-01-04');
  });
}
