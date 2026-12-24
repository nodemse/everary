import 'dart:io';
import 'dart:typed_data';

/// Met bout à bout des fichiers produits par la synthèse vocale (WAV sur Android, CAF sur iOS), tous dans le
/// même format, et renvoie l'instant où commence chacun dans le fichier [output].
Future<List<Duration>> joinAudio(List<File> parts, File output) async {
  final first = _AudioPart.parse(await parts.first.readAsBytes());
  final starts = <Duration>[];
  final data = BytesBuilder(copy: false);
  for (final file in parts) {
    final part = _AudioPart.parse(await file.readAsBytes());
    starts.add(Duration(microseconds: (data.length * 1000000 / first.bytesPerSecond).round()));
    data.add(part.data);
  }
  await output.writeAsBytes(first.build(data.takeBytes()), flush: true);
  return starts;
}

/// En-tête d'un fichier audio non compressé et ses échantillons.
class _AudioPart {
  _AudioPart(this.header, this.data, this.bytesPerSecond, this.caf);

  /// Tout ce qui précède les échantillons (la taille y est réécrite à l'assemblage).
  final Uint8List header;
  final Uint8List data;
  final double bytesPerSecond;
  final bool caf;

  static _AudioPart parse(Uint8List bytes) {
    final view = ByteData.sublistView(bytes);
    String id(int offset) => String.fromCharCodes(bytes, offset, offset + 4);
    final caf = id(0) == 'caff';
    if (!caf && (id(0) != 'RIFF' || id(8) != 'WAVE')) throw const FormatException('Format audio inconnu');
    var offset = caf ? 8 : 12;
    var rate = 0.0;
    while (offset + 8 <= bytes.length) {
      final name = id(offset);
      // CAF : taille sur 64 bits gros-boutiste ; WAV : sur 32 bits petit-boutiste
      final body = offset + (caf ? 12 : 8);
      var size = caf ? view.getInt64(offset + 4) : view.getUint32(offset + 4, Endian.little);
      if (size < 0 || body + size > bytes.length) size = bytes.length - body;
      if (name == 'fmt ') rate = view.getUint32(body + 8, Endian.little).toDouble();
      if (name == 'desc') rate = view.getFloat64(body) * view.getUint32(body + 16) / view.getUint32(body + 20);
      if (name == 'data') {
        // CAF : les échantillons sont précédés d'un compteur de modifications de 4 octets
        final start = body + (caf ? 4 : 0);
        if (rate <= 0) break;
        return _AudioPart(bytes.sublist(0, start), Uint8List.sublistView(bytes, start, body + size), rate, caf);
      }
      // Les blocs WAV sont alignés sur 2 octets
      offset = body + size + (caf ? 0 : size % 2);
    }
    throw const FormatException('Fichier audio sans échantillons');
  }

  Uint8List build(Uint8List samples) {
    final result = Uint8List(header.length + samples.length)
      ..setAll(0, header)
      ..setAll(header.length, samples);
    final view = ByteData.sublistView(result);
    if (caf) {
      view.setInt64(header.length - 12, samples.length + 4);
    } else {
      view.setUint32(4, result.length - 8, Endian.little);
      view.setUint32(header.length - 4, samples.length, Endian.little);
    }
    return result;
  }
}
