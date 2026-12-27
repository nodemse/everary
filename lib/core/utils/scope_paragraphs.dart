/// Lecture de la colonne `ScopeParagraphData` des publications : le paragraphe de chaque mot
/// d'un article, pour la recherche « dans le même paragraphe ».
///
/// C'est une suite de bits, un par mot, à 1 sur le dernier mot de chaque paragraphe : le numéro
/// du paragraphe d'un mot est le nombre de bits à 1 placés avant lui. Le format est : le nombre de
/// bits, la taille du masque (0 sans compression), les compteurs par blocs de 256 puis de 32 bits,
/// et enfin les octets, dont les octets nuls sont omis quand un masque les indique.
library;

import 'dart:typed_data';

class ScopeParagraphs {
  ScopeParagraphs(Uint8List data) : this._(data, 0);

  ScopeParagraphs._(this._data, int offset) {
    var at = offset;
    int number() {
      var value = 0;
      for (var shift = 0; ; shift += 7) {
        final byte = _data[at++];
        value |= (byte & 0x7F) << shift;
        if (byte & 0x80 != 0) return value;
      }
    }

    length = number();
    final maskSize = number();
    final superBlocks = (length + 255) ~/ 256;
    final blocks = (length + 31) ~/ 32;
    _superRanks = at;
    _blockRanks = _superRanks + (superBlocks - 1) * 4;
    final end = _blockRanks + blocks - superBlocks;
    _mask = maskSize > 0 ? ScopeParagraphs._(_data, end) : null;
    _bytes = maskSize > 0 ? end + maskSize : end;
  }

  final Uint8List _data;

  /// Nombre de mots décrits.
  late final int length;
  late final int _superRanks, _blockRanks, _bytes;
  late final ScopeParagraphs? _mask;

  /// Numéro (à partir de 0) du paragraphe du mot de rang `word`.
  int paragraphOf(int word) => _rank(word.clamp(0, length - 1));

  int _byte(int index) {
    final mask = _mask;
    if (mask == null) return _data[_bytes + index];
    return mask._bit(index) ? _data[_bytes + mask._rank(index)] : 0;
  }

  bool _bit(int index) => _byte(index ~/ 8) & (1 << (index % 8)) != 0;

  /// Nombre de bits à 1 avant `index`.
  int _rank(int index) {
    final superBlock = index ~/ 256;
    final block = index ~/ 32;
    var count = 0;
    if (superBlock > 0) {
      count = ByteData.sublistView(_data).getUint32(_superRanks + (superBlock - 1) * 4, Endian.little);
    }
    if (block % 8 != 0) count += _data[_blockRanks + block - superBlock - 1];
    for (var i = block * 4; i < index ~/ 8; i++) {
      count += _ones(_byte(i));
    }
    final rest = index % 8;
    if (rest != 0) count += _ones(_byte(index ~/ 8) & ((1 << rest) - 1));
    return count;
  }

  static int _ones(int byte) {
    var count = 0;
    for (var value = byte; value != 0; value &= value - 1) {
      count++;
    }
    return count;
  }
}
