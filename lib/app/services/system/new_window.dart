import 'dart:io' hide Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/platform/platform.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/core/uri/jworg_uri.dart';

/// « Nouvelle fenêtre », comme JW Library : une seconde fenêtre de l'application,
/// ouverte directement sur l'élément quand on donne son lien jw.org.
/// Windows : seconde instance (windows/runner/main.cpp). Android : WindowActivity.
class NewWindow {
  static const MethodChannel _channel = MethodChannel('app.nodemse.everary/window');

  static bool get available => !kIsWeb && (Platform.isWindows || Platform.isAndroid);

  static Future<void> open([String? link]) async {
    final String url = link ?? '';
    try {
      if (Platform.isAndroid) {
        await _channel.invokeMethod<void>('open', {'link': url});
      } else {
        await Process.start(
          Platform.resolvedExecutable,
          ['--new-window', if (url.isNotEmpty) url],
          mode: ProcessStartMode.detached,
        );
      }
    } catch (e, s) {
      AppLogger.logger.e('Nouvelle fenêtre impossible', error: e, stackTrace: s);
    }
  }
}

AppPopupMenuItem _newWindowItem(Future<void> Function() open) => AppPopupMenuItem(
      onTap: open,
      child: const Row(
        children: [
          Icon(JwIcons.square_arrow_up_right),
          SizedBox(width: AppSpacing.s16),
          Text('Nouvelle fenêtre'),
        ],
      ),
    );

AppPopupMenuItem getPubNewWindowItem(Publication publication) =>
    _newWindowItem(() => NewWindow.open(publication.shareLink(hide: true)));

AppPopupMenuItem getMediaNewWindowItem(Media media) => _newWindowItem(() async {
      final String key = await media.getNaturalKey();
      await NewWindow.open(
        key.isEmpty ? null : JwOrgUri.mediaItem(wtlocale: media.mepsLanguage.symbol, lank: key).toString(),
      );
    });

/// Pour tout élément dont on connaît le lien (document, verset, article...).
AppPopupMenuItem getLinkNewWindowItem(String link) => _newWindowItem(() => NewWindow.open(link));
