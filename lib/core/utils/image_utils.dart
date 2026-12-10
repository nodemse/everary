import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/ui/app_colors.dart';

Future<Color> getDominantColorFromFile(File file) async {
  try {
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 40,
      targetHeight: 40,
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;

    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) return AppColors.greyD8D8D8;

    final pixels = byteData.buffer.asUint8List();

    Map<String, int> colorFrequency = {};

    // Échantillonner tous les 4 pixels pour optimiser
    for (int i = 0; i < pixels.length; i += 16) {
      if (i + 3 < pixels.length) {
        final r = pixels[i];
        final g = pixels[i + 1];
        final b = pixels[i + 2];

        // Grouper les couleurs similaires (réduire la précision)
        final groupedR = (r ~/ 32) * 32;
        final groupedG = (g ~/ 32) * 32;
        final groupedB = (b ~/ 32) * 32;

        final colorKey = '$groupedR,$groupedG,$groupedB';
        colorFrequency[colorKey] = (colorFrequency[colorKey] ?? 0) + 1;
      }
    }

    final dominantColorKey = colorFrequency.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    final parts = dominantColorKey.split(',');
    return Color.fromARGB(
      255,
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  } 
  catch (e) {
    AppLogger.logger.e('Erreur lors de la récupération du color dominant', error: e);
    return AppColors.greyD8D8D8;
  }
}

img.Image resizeAndCropCenter(img.Image originalImage, int targetSize) {
  // 1) Redimensionner l'image pour que la hauteur soit targetSize, garder ratio
  int newHeight = targetSize;
  int newWidth = (originalImage.width * newHeight / originalImage.height).round();

  img.Image resized = img.copyResize(originalImage, width: newWidth, height: newHeight);

  // 2) Si la largeur est plus grande que targetSize, crop au centre horizontalement
  if (newWidth > targetSize) {
    int left = (newWidth - targetSize) ~/ 2;
    return img.copyCrop(resized, x: left, y: 0, width: targetSize, height: targetSize);
  }

  // Si la largeur est déjà <= targetSize, retourner l'image redimensionnée telle quelle
  return resized;
}

String toHex(Color color) {
  return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
}

Color textColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black;
}
