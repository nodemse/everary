import 'package:flutter_test/flutter_test.dart';
import 'package:everary/features/jwhub/jwhub_file_groups.dart';

void main() {
  String url(String name) => 'https://example.org/a/$name?token=1';

  test('les résolutions d\'une vidéo ne font qu\'une entrée', () {
    final files = groupJwFiles([
      for (final r in ['1080', '720', '480', '144']) url('CO-v25_F_181_r${r}P.mp4'),
      url('CO-v25_s-Vad_F_181_r240P.mp4'),
      url('S-191b_F.pdf'),
    ]);

    expect(files.map((f) => f.name), ['CO-v25_F_181', 'CO-v25_s-Vad_F_181', 'S-191b_F.pdf']);
    expect(files.first.url, contains('r720P'));
    expect(files.map((f) => f.video), [true, true, false]);
    expect(files.map((f) => f.audioDescription), [false, true, false]);
  });
}
