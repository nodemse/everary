import 'package:everary/core/utils/verse_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seul le lien qui contient le verset cherché est mis en couleur', () {
    const html = '<p>Voir <a href="jwpub://b/NWTR/43:3:14-43:3:18">Jean 3:14-18</a> et '
        '<a href="jwpub://b/NWTR/45:5:8-45:5:8">Romains 5:8</a>.</p>';
    final cited = splitByCitation(html, 43, 3, 16).where((p) => p.cited).map((p) => p.text);
    expect(cited, ['Jean 3:14-18']);
    expect(splitByCitation(html, 43, 3, 16).map((p) => p.text).join(), 'Voir Jean 3:14-18 et Romains 5:8.');
    expect(linkCitesVerse('jwpub://b/NWTR/45:5:8', 45, 5, 8), isTrue);
    expect(linkCitesVerse('jwpub://p/F:1', 45, 5, 8), isFalse);
  });

  test('garde le passage autour de la citation', () {
    final parts = excerptAroundCitation([
      (text: 'mot ' * 100, cited: false),
      (text: 'Jean 3:16', cited: true),
      (text: ' suite' * 100, cited: false),
    ]);
    final text = parts.map((p) => p.text).join();
    expect(text, contains('Jean 3:16'));
    expect(text.startsWith('…'), isTrue);
    expect(text.endsWith('…'), isTrue);
    expect(text.length, lessThan(460));
  });
}
