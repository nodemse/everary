import 'package:everary/app/services/system/news_links.dart';
import 'package:everary/data/online/jworg_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("la page « Nouveautés » donne l'adresse d'un article tout juste publié", () {
    const html = '<div class="synopsis news docId-702026120"><h3><a href="/fr/actualites/region/russie/titre/">T</a></h3></div>'
        '<div class="synopsis docId-1"><h3><a href="https://ailleurs.example/x">X</a></h3></div>';
    expect('${JwOrgClient.articleLinkIn(html, '702026120')}', 'https://www.jw.org/fr/actualites/region/russie/titre/');
    expect(JwOrgClient.articleLinkIn(html, '999'), isNull);
    expect(JwOrgClient.articleLinkIn(html, '1'), isNull);
  });

  test('une notification de nouveauté garde de quoi ouvrir le contenu', () {
    final payload = NewsLinks.document(language: 'F', title: 'Titre', docId: 42, type: 'NewsArticlePage');
    expect(NewsLinks.parse(payload)?['d'], 42);
    expect(NewsLinks.parse(NewsLinks.media(language: 'F', naturalKey: 'pub-imc_8_AUDIO'))?['m'], 'pub-imc_8_AUDIO');
    expect(NewsLinks.parse('everary-home'), isNull);
    expect(NewsLinks.parse('${NewsLinks.prefix}pas du json'), isNull);
  });

  test("un extrait d'article ne garde que les paragraphes visés", () {
    expect(JwOrgClient.paragraphRange(Uri.parse('https://www.jw.org/finder?docid=1&par=3-5')), (3, 5));
    expect(JwOrgClient.paragraphRange(Uri.parse('https://www.jw.org/fr/a/#p7')), (7, 7));
    expect(JwOrgClient.paragraphRange(Uri.parse('https://www.jw.org/fr/a/#h=2:0-4:12')), (2, 4));
    expect(JwOrgClient.paragraphRange(Uri.parse('https://www.jw.org/fr/a/#footnote1')), isNull);
    const html = '<article class="jwac"><p data-pid="1">un</p><p data-pid="2">deux</p><p id="p3">trois</p></article>';
    final kept = JwOrgClient.keepParagraphs(html, 2, 3);
    expect(kept, allOf(contains('deux'), contains('trois'), contains('class="jwac"')));
    expect(kept, isNot(contains('un<')));
    expect(JwOrgClient.keepParagraphs(html, 9, 9), html);
  });
}
