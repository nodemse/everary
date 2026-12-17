import 'dart:typed_data';

/// Largeur/hauteur d'une image JPEG, PNG, GIF, WebP ou SVG, lues dans l'en-tête (sans décodage complet).
({int width, int height})? readImageSize(Uint8List b) {
  if (b.length < 24) return null;
  // PNG
  if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4e && b[3] == 0x47) {
    final d = ByteData.sublistView(b);
    return (width: d.getUint32(16), height: d.getUint32(20));
  }
  // GIF
  if (b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) {
    final d = ByteData.sublistView(b);
    return (width: d.getUint16(6, Endian.little), height: d.getUint16(8, Endian.little));
  }
  // JPEG
  if (b[0] == 0xff && b[1] == 0xd8) {
    var i = 2;
    while (i + 9 < b.length) {
      if (b[i] != 0xff) {
        i++;
        continue;
      }
      final marker = b[i + 1];
      if (marker == 0xff) {
        i++;
        continue;
      }
      if (marker == 0xd8 || marker == 0x01 || (marker >= 0xd0 && marker <= 0xd7)) {
        i += 2;
        continue;
      }
      final len = (b[i + 2] << 8) | b[i + 3];
      final isSof = marker >= 0xc0 && marker <= 0xcf && marker != 0xc4 && marker != 0xc8 && marker != 0xcc;
      if (isSof) return (height: (b[i + 5] << 8) | b[i + 6], width: (b[i + 7] << 8) | b[i + 8]);
      i += 2 + len;
    }
    return null;
  }
  // WebP (RIFF....WEBP)
  if (b[0] == 0x52 && b[1] == 0x49 && b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
    final d = ByteData.sublistView(b);
    final fmt = String.fromCharCodes(b.sublist(12, 16));
    if (fmt == 'VP8X') {
      final w = 1 + (b[24] | (b[25] << 8) | (b[26] << 16));
      final h = 1 + (b[27] | (b[28] << 8) | (b[29] << 16));
      return (width: w, height: h);
    }
    if (fmt == 'VP8L') {
      final v = d.getUint32(21, Endian.little);
      return (width: (v & 0x3fff) + 1, height: ((v >> 14) & 0x3fff) + 1);
    }
    if (fmt == 'VP8 ') {
      return (width: d.getUint16(26, Endian.little) & 0x3fff, height: d.getUint16(28, Endian.little) & 0x3fff);
    }
  }
  return null;
}

/// MIME d'après l'extension du nom de fichier.
String mimeForFileName(String name) {
  final ext = name.toLowerCase().split('.').last;
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'gif':
      return 'image/gif';
    case 'webp':
      return 'image/webp';
    case 'svg':
      return 'image/svg+xml';
    default:
      return 'application/octet-stream';
  }
}
