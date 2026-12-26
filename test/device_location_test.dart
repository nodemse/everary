import 'package:everary/app/services/system/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  test('le fuseau retenu donne la même heure que le système, été comme hiver', () {
    tz.initializeTimeZones();
    final location = deviceLocation();
    for (final month in [1, 7]) {
      final at = DateTime.utc(DateTime.now().year, month, 15, 12);
      expect(tz.TZDateTime.from(at, location).timeZoneOffset, at.toLocal().timeZoneOffset);
    }
  });
}
