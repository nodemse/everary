import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/everary/app_lock.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

class LockPage extends StatefulWidget {
  const LockPage({super.key});

  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  bool _working = false;
  late final Future<bool> _biometricAvailable = AppLock.biometricAvailable;

  @override
  void initState() {
    super.initState();
    AppLock.adopt().then((_) {
      if (mounted) setState(() {});
    });
  }

  /// Demande un ou plusieurs codes masqués ; null si annulé.
  Future<List<String>?> _ask(String title, List<String> labels, {String? warning}) async {
    final controllers = [for (final _ in labels) TextEditingController()];
    final ok = await showAppDialog<bool>(
      context: context,
      titleText: title,
      useHorizontalPadding: true,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (warning != null) Text(warning),
            if (warning != null) const SizedBox(height: AppSpacing.s16),
            for (var i = 0; i < labels.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s8),
                child: TextField(controller: controllers[i], obscureText: true, decoration: InputDecoration(labelText: labels[i])),
              ),
          ],
        ),
      ),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_ok.toUpperCase(), result: true),
      ],
    );
    return ok == true ? [for (final c in controllers) c.text] : null;
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _working = true);
    try {
      await task();
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _enable() async {
    final codes = await _ask(i18n().lock_enable, [i18n().lock_code, i18n().lock_code_again], warning: i18n().lock_warning);
    if (codes == null) return;
    if (codes[0].length < 4) return showBottomMessage(i18n().lock_short);
    if (codes[0] != codes[1]) return showBottomMessage(i18n().lock_mismatch);
    await _run(() => AppLock.enable(codes[0]));
  }

  Future<void> _disable() async {
    final codes = await _ask(i18n().lock_disable, [i18n().lock_current]);
    if (codes == null) return;
    await _run(() async {
      if (!await AppLock.disable(codes[0])) showBottomMessage(i18n().lock_wrong);
    });
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().lock_title,
      body: ValueListenableBuilder<bool>(
        valueListenable: AppLock.unlocked,
        builder: (context, unlocked, _) => ListView(
          padding: const EdgeInsets.only(bottom: 30),
          children: [
            EveraryCard(child: Text(i18n().lock_scope)),
            EveraryCard(child: Text(i18n().lock_warning, style: const TextStyle(fontWeight: FontWeight.bold))),
            if (_working)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s20),
                child: Column(children: [const CircularProgressIndicator(), Text(i18n().lock_working)]),
              )
            else if (!AppLock.enabled)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: FilledButton(onPressed: _enable, child: Text(i18n().lock_enable)),
              )
            else ...[
              SwitchListTile(
                title: Text(i18n().lock_predication),
                value: AppLock.protectPredication,
                // Les réglages ne changent qu'une fois le code donné
                onChanged: unlocked ? (v) async => AppLock.setProtectPredication(v).then((_) => setState(() {})) : null,
              ),
              SwitchListTile(
                title: Text(i18n().lock_notes),
                value: AppLock.protectNotes,
                onChanged: unlocked ? (v) async => AppLock.setProtectNotes(v).then((_) => setState(() {})) : null,
              ),
              FutureBuilder<bool>(
                future: _biometricAvailable,
                builder: (context, snapshot) => snapshot.data != true
                    ? const SizedBox.shrink()
                    : SwitchListTile(
                        title: Text(i18n().lock_biometric),
                        value: AppLock.biometric,
                        onChanged: unlocked ? (v) async => AppLock.setBiometric(v).then((_) => setState(() {})) : null,
                      ),
              ),
              if (!unlocked)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: OutlinedButton(
                    onPressed: () async {
                      final codes = await _ask(i18n().lock_unlock, [i18n().lock_current]);
                      if (codes == null) return;
                      if (!await AppLock.unlockWithCode(codes[0])) showBottomMessage(i18n().lock_wrong);
                      if (mounted) setState(() {});
                    },
                    child: Text(i18n().lock_unlock),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: OutlinedButton(onPressed: AppLock.lock, child: Text(i18n().lock_now)),
                ),
              TextButton(onPressed: _disable, child: Text(i18n().lock_disable)),
            ],
          ],
        ),
      ),
    );
  }
}
