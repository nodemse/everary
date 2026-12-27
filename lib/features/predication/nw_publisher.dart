import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Envoi d'un rapport à l'application NW Publisher.
abstract final class NwPublisher {
  static const MethodChannel _channel = MethodChannel('com.application.app/content_resolver');
  static const String _package = 'com.jwscheduler.jws';
  static const String _webPrefix = 'https://nwpublisher.com/report/';

  /// Renvoie false si NW Publisher n'est pas installé.
  static Future<bool> send(String report) async {
    if (Platform.isAndroid) {
      return await _channel.invokeMethod<bool>('shareTextToPackage', {'package': _package, 'text': report}) ?? false;
    }
    if (Platform.isIOS) {
      final link = Uri.parse(report.replaceFirst(_webPrefix, 'jwspublisherapp://report/'));
      try {
        return await launchUrl(link, mode: LaunchMode.externalApplication);
      } on PlatformException {
        return false;
      }
    }
    await SharePlus.instance.share(ShareParams(text: report));
    return true;
  }
}
