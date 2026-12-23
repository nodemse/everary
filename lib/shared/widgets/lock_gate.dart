import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/app_lock.dart';
import 'package:everary/i18n/i18n.dart';

/// Masque [child] tant que le code (ou l'empreinte) n'a pas été donné.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child, this.notes = false, this.always = false});

  final Widget child;

  /// true : protège les notes ; false : la prédication.
  final bool notes;

  /// Page qui affiche des données chiffrées : sans code elle ne pourrait montrer que du texte illisible.
  final bool always;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> {
  final TextEditingController _code = TextEditingController();
  bool _wrong = false;
  bool _working = false;

  bool get _protected => AppLock.enabled && (widget.always || (widget.notes ? AppLock.protectNotes : AppLock.protectPredication));

  @override
  void initState() {
    super.initState();
    AppLock.adopt().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (_working || _code.text.isEmpty) return;
    setState(() => _working = true);
    final ok = await AppLock.unlockWithCode(_code.text);
    if (!mounted) return;
    setState(() {
      _working = false;
      _wrong = !ok;
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLock.unlocked,
      builder: (context, unlocked, _) {
        if (unlocked || !_protected) return widget.child;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.s20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(JwIcons.lock, size: 56),
                      const SizedBox(height: AppSpacing.s16),
                      Text(i18n().lock_enter, style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: AppSpacing.s16),
                      TextField(
                        controller: _code,
                        obscureText: true,
                        textAlign: TextAlign.center,
                        onSubmitted: (_) => _unlock(),
                        decoration: InputDecoration(errorText: _wrong ? i18n().lock_wrong : null),
                      ),
                      const SizedBox(height: AppSpacing.s16),
                      if (_working)
                        const CircularProgressIndicator()
                      else
                        FilledButton(onPressed: _unlock, child: Text(i18n().lock_unlock)),
                      if (AppLock.biometric)
                        TextButton(onPressed: AppLock.unlockWithBiometric, child: Text(i18n().lock_biometric, textAlign: TextAlign.center)),
                      if (Navigator.of(context).canPop())
                        TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(i18n().action_close_upper)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
