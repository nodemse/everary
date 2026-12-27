import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:flutter/services.dart';

/// Linux + AppImage : "installe" l'application pour l'utilisateur au lancement.
///
/// Crée (ou rafraîchit) l'icône et le lanceur du menu des applications dans ~/.local/share.
/// Le lanceur pointe sur le chemin de l'AppImage ($APPIMAGE) ; comme la mise à jour automatique
/// remplace le fichier au même chemin, l'entrée reste valable après chaque mise à jour.
/// Sans effet hors AppImage (flutter run, build local) et hors Linux.
class LinuxDesktopIntegration {
  static const _appId = 'nodemse.app.everary'; // = APPLICATION_ID dans linux/CMakeLists.txt

  static Future<void> ensureInstalled() async {
    if (!Platform.isLinux) return;
    final appImage = Platform.environment['APPIMAGE'];
    final home = Platform.environment['HOME'];
    if (appImage == null || appImage.isEmpty || home == null) return;

    try {
      final data = Platform.environment['XDG_DATA_HOME'] ?? '$home/.local/share';

      // Icône : nom "everary" (celui demandé par gtk_window_set_icon_name).
      final iconFile = File('$data/icons/hicolor/512x512/apps/everary.png');
      if (!await iconFile.exists()) {
        final bytes = await rootBundle.load('assets/icons/everary_desktop.png');
        await iconFile.parent.create(recursive: true);
        await iconFile.writeAsBytes(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
      }

      // Lanceur : réécrit seulement s'il a changé (déplacement de l'AppImage, etc.).
      final desktop = File('$data/applications/$_appId.desktop');
      final content = '[Desktop Entry]\n'
          'Type=Application\n'
          'Name=Everary\n'
          'Exec="$appImage" %U\n'
          'Icon=everary\n'
          'Terminal=false\n'
          'Categories=Education;Utility;\n'
          'StartupWMClass=$_appId\n';
      if (await desktop.exists() && await desktop.readAsString() == content) return;

      await desktop.parent.create(recursive: true);
      await desktop.writeAsString(content);
      await Process.run('update-desktop-database', [desktop.parent.path]);
    }
    catch (_) {
      // Non bloquant : l'app fonctionne sans entrée de menu.
    }
  }
}
