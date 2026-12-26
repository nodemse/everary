import 'package:everary/data/online/wol_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart';

void main() {
  bool home(String canonical) => isJwOrgHomePage(parse('<link rel="canonical" href="$canonical">'));

  test('l\'accueil de jw.org n\'est pas pris pour une publication', () {
    expect(home('https://www.jw.org/fr/'), isTrue);
    expect(home('https://www.jw.org/fr/biblioth%C3%A8que/livres/vivez-pour-toujours/'), isFalse);
  });
}
