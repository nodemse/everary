import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

bool isPortrait(BuildContext context) {
  return MediaQuery.of(context).orientation == Orientation.portrait;
}

bool isLandscape(BuildContext context) {
  return MediaQuery.of(context).orientation == Orientation.landscape;
}

bool isTablet(BuildContext context) {
  return MediaQuery.of(context).size.shortestSide >= 600;
}

bool isMobile() {
  if (isWeb()) return false;
  
  return Platform.isAndroid || Platform.isIOS;
}

bool isDesktop() {
  if (isWeb()) return true;
  
  return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
}

/// Accès aux contacts du téléphone (flutter_contacts) : Android, iOS et macOS uniquement
/// (pas Windows, Linux ni Web).
bool supportsDeviceContacts() {
  if (isWeb()) return false;

  return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
}

String getCurrentPlatform() {
  if (kIsWeb) return 'web';
  
  switch (defaultTargetPlatform) {
    case TargetPlatform.android: return 'android';
    case TargetPlatform.iOS:     return 'ios';
    case TargetPlatform.macOS:   return 'macos';
    case TargetPlatform.windows: return 'windows';
    case TargetPlatform.linux:   return 'linux';
    default:                     return 'unknown';
  }
}

bool isWeb() {
  return kIsWeb;
}


/// Vue Flutter de la fenêtre principale.
/// macOS : le moteur est en mode multi-vues (voir macos/Runner/MainFlutterWindow.swift) ;
/// la vue implicite (id 0) n'est attachée à aucune fenêtre, la fenêtre principale
/// est la 1re vue non implicite. Ailleurs : la vue implicite.
ui.FlutterView? mainFlutterView() {
  final dispatcher = ui.PlatformDispatcher.instance;
  if (!isWeb() && Platform.isMacOS) {
    final int? implicitId = dispatcher.implicitView?.viewId;
    for (final view in dispatcher.views) {
      if (view.viewId != implicitId) return view;
    }
    return null;
  }
  return dispatcher.implicitView ?? (dispatcher.views.isNotEmpty ? dispatcher.views.first : null);
}
