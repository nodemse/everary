import 'package:everary/i18n/localization_fr.dart';
import 'package:flutter_test/flutter_test.dart';

/// Les paramètres des phrases générées sont rangés par ordre alphabétique, pas par ordre d'apparition.
/// Ces exemples fixent l'ordre attendu aux appels : une phrase modifiée fera échouer le test.
void main() {
  test('ordre des paramètres des phrases à plusieurs valeurs', () {
    final t = AppLocalizationsFr();
    expect(t.predication_service_year_title('2027', '2026'), 'Année de service 2026-2027');
    expect(t.predication_last_visit('2', '23 décembre'), 'Dernière visite : 23 décembre (2)');
    expect(t.predication_goal_remaining('10 h', '50 h'), 'Objectif : 50 h — reste 10 h');
    expect(t.person_period_from_to('mars', 'janvier'), 'Du janvier au mars');
    expect(t.predication_marker_verses_range('9', '3'), 'Versets 3 à 9');
    expect(t.message_meeting_week_download_title('10', '4'), 'Semaine du 4 au 10 non téléchargée');
  });
}
