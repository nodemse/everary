import 'package:everary/core/utils/watch_now_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chaînes diffusées en continu', () {
    expect(
      watchNowChannels({
        'subcategories': [
          {'key': 'VODFamily', 'tags': ['StreamThisChannelEnabled']},
          {'key': 'VODAudioDescriptions', 'tags': ['StreamThisChannelEnabled', 'WatchNowExclude']},
          {'key': 'Autre', 'tags': []},
        ],
      }),
      ['VODFamily'],
    );
    expect(watchNowChannels(null), isEmpty);
  });

  test('vidéos de toutes les sous-catégories, sans doublon ni audio', () {
    expect(
      videoKeys({
        'media': [{'languageAgnosticNaturalKey': 'a', 'type': 'video'}],
        'subcategories': [
          {'media': [
            {'languageAgnosticNaturalKey': 'a', 'type': 'video'},
            {'languageAgnosticNaturalKey': 'b', 'type': 'video'},
            {'languageAgnosticNaturalKey': 'son', 'type': 'audio'},
          ]},
        ],
      }),
      {'a', 'b'},
    );
  });
}
