import 'dart:async';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Chrono de prédication : l'heure de départ est mémorisée, il continue application fermée.
abstract final class PreachingTimer {
  static const String _startKey = 'everary_timer_start';
  static const String _savedKey = 'everary_timer_saved';

  static int? get _start => AppSharedPreferences().sharedPreferences.getInt(_startKey);
  static int get _saved => AppSharedPreferences().sharedPreferences.getInt(_savedKey) ?? 0;
  static bool get running => _start != null;

  static Duration get elapsed {
    final start = _start;
    final current = start == null ? 0 : DateTime.now().millisecondsSinceEpoch - start;
    return Duration(milliseconds: _saved + current);
  }

  static Future<void> resume() async {
    if (running) return;
    await AppSharedPreferences().sharedPreferences.setInt(_startKey, DateTime.now().millisecondsSinceEpoch);
    await syncWidget();
  }

  static Future<void> pause() async {
    final total = elapsed.inMilliseconds;
    await AppSharedPreferences().sharedPreferences.remove(_startKey);
    await AppSharedPreferences().sharedPreferences.setInt(_savedKey, total);
    await syncWidget();
  }

  static Future<void> reset() async {
    await AppSharedPreferences().sharedPreferences.remove(_startKey);
    await AppSharedPreferences().sharedPreferences.remove(_savedKey);
    await syncWidget();
  }

  static String format(Duration d) =>
      '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  /// Widget de l'écran d'accueil (Android).
  static Future<void> syncWidget() async {
    if (!HomeWidgetService().isSupported) return;
    try {
      final time = elapsed;
      await HomeWidget.saveWidgetData<String>('timer_running', running ? '1' : '0');
      await HomeWidget.saveWidgetData<String>('timer_base', '${DateTime.now().millisecondsSinceEpoch - time.inMilliseconds}');
      await HomeWidget.saveWidgetData<String>('timer_text', format(time));
      await HomeWidget.saveWidgetData<String>('timer_label', i18n().tm_title);
      await HomeWidget.saveWidgetData<String>(
        'timer_state',
        running ? i18n().tm_running : (time == Duration.zero ? i18n().tm_start : i18n().tm_paused),
      );
      await HomeWidget.updateWidget(qualifiedAndroidName: 'nodemse.app.everary.TimerWidgetProvider');
    } catch (_) {}
  }
}

class PreachingTimerPage extends StatefulWidget {
  const PreachingTimerPage({super.key});

  @override
  State<PreachingTimerPage> createState() => _PreachingTimerPageState();
}

class _PreachingTimerPageState extends State<PreachingTimerPage> {
  late final Timer _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
    if (mounted && PreachingTimer.running) setState(() {});
  });

  @override
  void initState() {
    super.initState();
    _ticker.isActive;
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _finish() async {
    await PreachingTimer.pause();
    if (!mounted) return;
    setState(() {});
    final minutes = (PreachingTimer.elapsed.inSeconds / 60).round();
    final values = await showEveraryForm(
      context,
      title: i18n().tm_finish,
      fields: [
        FormFieldSpec('hours', i18n().tm_hours, kind: FieldKind.number, initial: minutes ~/ 60),
        FormFieldSpec('minutes', i18n().tm_minutes, kind: FieldKind.number, initial: minutes % 60),
        FormFieldSpec('note', i18n().tm_note),
      ],
    );
    if (values == null) return;
    final note = '${values['note']}'.trim();
    await PredicationRepository().addMinistryTimeEntry(
      date: DateTime.now(),
      hours: num.tryParse('${values['hours']}')?.toInt() ?? 0,
      minutes: num.tryParse('${values['minutes']}')?.toInt() ?? 0,
      notes: note.isEmpty ? null : note,
    );
    await PreachingTimer.reset();
    showBottomMessage(i18n().tm_added);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final running = PreachingTimer.running;
    final elapsed = PreachingTimer.elapsed;
    final started = elapsed > Duration.zero;
    return EveraryPage(
      title: i18n().tm_title,
      subTitle: i18n().tm_subtitle,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                PreachingTimer.format(elapsed),
                style: TextStyle(
                  fontSize: 68,
                  fontWeight: FontWeight.w300,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: running ? Theme.of(context).primaryColor : null,
                ),
              ),
              Text(
                running ? i18n().tm_running : (started ? i18n().tm_paused : ''),
                style: TextStyle(color: subduedColor(context)),
              ),
              const SizedBox(height: AppSpacing.s20),
              FilledButton.icon(
                icon: Icon(running ? JwIcons.pause : JwIcons.play),
                label: Text(running ? i18n().tm_pause : (started ? i18n().tm_resume : i18n().tm_start)),
                style: FilledButton.styleFrom(minimumSize: const Size(220, 56)),
                onPressed: () async {
                  running ? await PreachingTimer.pause() : await PreachingTimer.resume();
                  if (mounted) setState(() {});
                },
              ),
              if (started) ...[
                const SizedBox(height: AppSpacing.s12),
                OutlinedButton.icon(icon: const Icon(JwIcons.check), label: Text(i18n().tm_finish), onPressed: _finish),
                TextButton(
                  onPressed: () async {
                    await PreachingTimer.reset();
                    if (mounted) setState(() {});
                  },
                  child: Text(i18n().tm_discard),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
