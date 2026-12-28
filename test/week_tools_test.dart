import 'package:everary/data/services/calendar_export.dart';
import 'package:everary/data/services/geocoding_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adresses : une ligne, puis sans les compléments', () {
    expect(addressVariants('12 rue des Lilas\nBâtiment B\n2ème étage\n67000 Strasbourg'), [
      '12 rue des Lilas, Bâtiment B, 2ème étage, 67000 Strasbourg',
      '12 rue des Lilas, 67000 Strasbourg',
      'rue des Lilas, 67000 Strasbourg',
    ]);
    expect(addressVariants('  '), isEmpty);
    expect(addressVariants('1 place Kléber, Strasbourg'), ['1 place Kléber, Strasbourg', 'place Kléber, Strasbourg']);
  });

  test('calendrier : heures locales, répétition et échappement', () {
    final ics = buildIcs([
      (
        uid: 'a',
        title: 'Réunion, salle; A',
        start: DateTime(2026, 12, 30, 19, 30),
        duration: const Duration(hours: 1, minutes: 45),
        location: '1 rue du Test',
        weekly: true,
      ),
    ], now: DateTime.utc(2026, 12, 27, 12));
    expect(ics, contains('DTSTART:20261230T193000\r\n'));
    expect(ics, contains('DTEND:20261230T211500\r\n'));
    expect(ics, contains('RRULE:FREQ=WEEKLY'));
    expect(ics, contains(r'SUMMARY:Réunion\, salle\; A'));
    expect(ics, endsWith('END:VCALENDAR\r\n'));
  });
}
