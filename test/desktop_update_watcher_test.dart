import 'dart:io';

import 'package:everary/app/services/system/desktop_update_watcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Exécute le script Linux avec une fausse commande `notify-send` et une configuration locale.
  Future<String> run(String current, String config, {int times = 1}) async {
    final dir = Directory.systemTemp.createTempSync('everary_update');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/config.json').writeAsStringSync(config);
    File('${dir.path}/notify-send').writeAsStringSync('#!/bin/sh\necho "\$@" >> "${dir.path}/sent"\n');
    await Process.run('chmod', ['+x', '${dir.path}/notify-send']);
    final script = File('${dir.path}/check.sh')
      ..writeAsStringSync(DesktopUpdateWatcher.linuxScript(
        version: current,
        exe: Platform.resolvedExecutable,
        url: 'file://${dir.path}/config.json',
        title: "Mise à jour d'Everary",
        body: 'La version %V% est disponible',
      ));
    for (var i = 0; i < times; i++) {
      await Process.run('sh', [script.path], environment: {'PATH': '${dir.path}:${Platform.environment['PATH']}'});
    }
    final sent = File('${dir.path}/sent');
    return sent.existsSync() ? sent.readAsStringSync() : '';
  }

  test('le script Linux notifie une nouvelle version une seule fois', () async {
    final sent = await run('2.9.9', '{"app": {"adminOnlyUpdate": false, "lastVersion": "2.10.0"}}', times: 2);
    expect(sent.trim().split('\n'), hasLength(1));
    expect(sent, contains("Mise à jour d'Everary La version 2.10.0 est disponible"));
  }, skip: !Platform.isLinux);

  test('le script Linux ne dit rien si la version est à jour ou réservée', () async {
    expect(await run('2.9.9', '{"app": {"lastVersion": "2.9.9"}}'), isEmpty);
    expect(await run('2.10.0', '{"app": {"lastVersion": "2.9.9"}}'), isEmpty);
    expect(await run('2.9.9', '{"app": {"adminOnlyUpdate": true, "lastVersion": "3.0.0"}}'), isEmpty);
  }, skip: !Platform.isLinux);

  test('le script Windows double les apostrophes et reconnaît un paquet MSIX', () {
    final script = DesktopUpdateWatcher.windowsScript(
      version: '2.9.9',
      exe: r'C:\Program Files\WindowsApps\app.everary_2.9.9.0_x64__abc\everary.exe',
      url: 'https://example.org/app_config.json',
      title: 'Mise à jour d’Everary',
      body: 'La version %V% est disponible',
    );
    expect(script, contains("'Mise à jour d’’Everary'"));
    expect(script, contains("Get-AppxPackage -Name 'app.everary'"));
  });
}
