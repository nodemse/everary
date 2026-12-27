import 'package:everary/core/api/web_proxy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('relais web : seuls les hôtes fermés aux navigateurs y passent', () {
    const proxy = 'https://relais.example.dev/';
    expect(
      proxiedUrl(Uri.parse('https://app.jw-cdn.org/catalogs/v4/manifest.json?a=1'), proxy: proxy),
      'https://relais.example.dev/app.jw-cdn.org/catalogs/v4/manifest.json?a=1',
    );
    expect(proxiedUrl(Uri.parse('https://b.jw-cdn.org/apis/mediator/v1'), proxy: proxy), isNull);
    expect(proxiedUrl(Uri.parse('https://app.jw-cdn.org/x'), proxy: ''), isNull);
  });
}
