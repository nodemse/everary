import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/i18n/i18n.dart';

/// « Ajouter à l'écran d'accueil » : un widget (couverture + titre) qui ouvre un contenu précis
/// (publication, document, vidéo, audio…) par son lien jw.org.
///
/// Les images peuvent être locales (publication téléchargée) ou en ligne : les images en ligne sont
/// d'abord copiées dans le cache de l'app, car le widget ne lit que des fichiers.
class HomeWidgetPin {
  HomeWidgetPin._();

  /// Chemin local d'une image ([source] = chemin ou URL http). Chaîne vide si indisponible.
  static Future<String> _localImage(String? source) async {
    if (source == null || source.isEmpty) return '';
    try {
      if (!source.startsWith('http')) {
        final path = source.startsWith('file://') ? Uri.parse(source).toFilePath() : source;
        return await File(path).exists() ? path : '';
      }
      final dir = Directory(p.join((await getApplicationCacheDirectory()).path, 'widget_images'));
      if (!await dir.exists()) await dir.create(recursive: true);
      final ext = p.extension(Uri.parse(source).path);
      final file = File(p.join(dir.path, '${md5.convert(source.codeUnits)}${ext.isEmpty ? '.jpg' : ext}'));
      if (await file.exists() && await file.length() > 0) return file.path;

      final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      try {
        final response = await (await client.getUrl(Uri.parse(source))).close();
        if (response.statusCode != 200) return '';
        final sink = file.openWrite();
        await response.pipe(sink);
        return file.path;
      } finally {
        client.close();
      }
    } catch (e) {
      debugPrint('HomeWidgetPin: image indisponible ($source): $e');
      return '';
    }
  }

  /// Épingle un widget qui ouvre [link]. [squareImage] = vignette carrée, [wideImage] = image paysage / portrait.
  static Future<void> pin(
    BuildContext context, {
    required String title,
    required String link,
    String? squareImage,
    String? wideImage,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failed = SnackBar(content: Text(i18n().widget_pin_failed));
    if (!HomeWidgetService().isSupported) {
      messenger?.showSnackBar(SnackBar(content: Text(i18n().widget_unsupported)));
      return;
    }
    try {
      final sqr = await _localImage(squareImage);
      final wide = await _localImage(wideImage);

      await HomeWidget.saveWidgetData<String>('pending_title', title);
      await HomeWidget.saveWidgetData<String>('pending_image', sqr);
      await HomeWidget.saveWidgetData<String>('pending_wide', wide);
      await HomeWidget.saveWidgetData<String>('pending_link', link);

      final ok = await HomeWidgetService().pin(HomeWidgetType.publication);
      if (!ok) messenger?.showSnackBar(failed);
    } catch (e) {
      debugPrint('HomeWidgetPin.pin: $e');
      messenger?.showSnackBar(failed);
    }
  }

  static Future<void> pinPublication(BuildContext context, Publication pub) => pin(
        context,
        title: pub.getShortTitle(),
        link: pub.shareLink(hide: true),
        squareImage: pub.imageSqr ?? pub.networkImageSqr,
        wideImage: pub.imageLsr ?? pub.networkImageLsr ?? pub.imagePnr ?? pub.networkImagePnr,
      );

  /// Un document (article, chapitre…) : couverture de sa publication, titre du document.
  static Future<void> pinDocument(BuildContext context, Publication pub, Document document) => pin(
        context,
        title: document.getDisplayTitle(),
        link: document.share(hide: true),
        squareImage: pub.imageSqr ?? pub.networkImageSqr,
        wideImage: pub.imageLsr ?? pub.networkImageLsr ?? pub.imagePnr ?? pub.networkImagePnr,
      );

  /// Une vidéo / un audio.
  static Future<void> pinMedia(BuildContext context, Media media) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final key = await media.getNaturalKey();
    if (key.isEmpty || !context.mounted) {
      messenger?.showSnackBar(SnackBar(content: Text(i18n().widget_pin_failed)));
      return;
    }
    final link = JwOrgUri.mediaItem(wtlocale: media.mepsLanguage.symbol, lank: key).toString();
    await pin(
      context,
      title: media.title,
      link: link,
      squareImage: media.imagePath ?? media.images?.squareImageUrl ?? media.images?.squareFullSizeImageUrl,
      wideImage: media.images?.wideImageUrl ?? media.images?.wideFullSizeImageUrl,
    );
  }
}
