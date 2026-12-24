import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:everary/features/study/join_audio.dart';

/// WAV mono 16 bits à 8 000 Hz (16 000 octets par seconde).
Uint8List wav(int length, int value) {
  final header = ByteData(44);
  void text(int offset, String s) {
    for (var i = 0; i < 4; i++) {
      header.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  header.setUint32(4, 36 + length, Endian.little);
  text(8, 'WAVE');
  text(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, 8000, Endian.little);
  header.setUint32(28, 16000, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  text(36, 'data');
  header.setUint32(40, length, Endian.little);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...List.filled(length, value)]);
}

void main() {
  test('les paragraphes deviennent un seul fichier, avec leurs instants', () async {
    final directory = await Directory.systemTemp.createTemp('join_audio');
    addTearDown(() => directory.delete(recursive: true));
    final a = await File('${directory.path}/a.wav').writeAsBytes(wav(16000, 1));
    final b = await File('${directory.path}/b.wav').writeAsBytes(wav(8000, 2));
    final output = File('${directory.path}/all.wav');

    final starts = await joinAudio([a, b], output);

    expect(starts, [Duration.zero, const Duration(seconds: 1)]);
    final bytes = await output.readAsBytes();
    final view = ByteData.sublistView(bytes);
    expect(bytes.length, 44 + 24000);
    expect(view.getUint32(4, Endian.little), bytes.length - 8);
    expect(view.getUint32(40, Endian.little), 24000);
    expect([bytes[44], bytes[44 + 16000]], [1, 2]);
  });
}
