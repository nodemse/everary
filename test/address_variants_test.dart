import 'package:everary/data/services/geocoding_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("une rue est aussi cherchée avec l'ordinal en toutes lettres et sans complément de numéro", () {
    final variants = addressVariants('6c Rue de la 2ème Division Blindée, 67202 Wolfisheim');
    expect(variants.first, '6c Rue de la 2ème Division Blindée, 67202 Wolfisheim');
    expect(variants, contains('6c Rue de la Deuxième Division Blindée, 67202 Wolfisheim'));
    expect(variants, contains('6 Rue de la Deuxième Division Blindée, 67202 Wolfisheim'));
    expect(variants.last, 'Rue de la Deuxième Division Blindée, 67202 Wolfisheim');
  });

  test('une adresse ordinaire reste inchangée en tête', () {
    expect(addressVariants('12 rue des Fleurs\nBât. B\n67000 Strasbourg'), contains('12 rue des Fleurs, 67000 Strasbourg'));
    expect(addressVariants(''), isEmpty);
  });
}
