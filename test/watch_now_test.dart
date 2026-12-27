import 'package:everary/core/utils/watch_now_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('le programme garde l’ordre du serveur', () {
    final items = watchNowItems({
      'media': [
        {'languageAgnosticNaturalKey': 'pub-b_1_VIDEO'},
        {'title': 'sans clé'},
        {'languageAgnosticNaturalKey': 'pub-a_1_VIDEO'},
      ],
    });
    expect(items.map((item) => item['languageAgnosticNaturalKey']), ['pub-b_1_VIDEO', 'pub-a_1_VIDEO']);
    expect(watchNowItems(null), isEmpty);
  });

  test('lit la publication et la piste dans la clé', () {
    expect(mediaKeyParts('pub-jwb_201702_9_VIDEO'), (keySymbol: 'jwb', documentId: null, issue: 201702, track: 9));
    expect(mediaKeyParts('pub-sjjm_1_VIDEO'), (keySymbol: 'sjjm', documentId: null, issue: null, track: 1));
    expect(mediaKeyParts('docid-502014331_1_VIDEO'), (keySymbol: null, documentId: 502014331, issue: null, track: 1));
  });
}
