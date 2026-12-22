import 'dart:convert';
import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Lecture vocale (synthèse du système) du texte affiché dans une WebView.
class ReadAloud {
  ReadAloud._(this._controller, this._paragraphs);

  static ReadAloud? _active;
  static OverlayEntry? _entry;
  static const String _rateKey = 'everary_tts_rate';

  /// Le moteur du système n'existe pas sous Linux.
  static bool get supported => isWeb() || !Platform.isLinux;

  final WebviewPlusController _controller;
  final List<({int index, String text})> _paragraphs;
  final FlutterTts _tts = FlutterTts();
  final ValueNotifier<bool> playing = ValueNotifier(false);
  int _position = 0;
  int _run = 0;
  double rate = AppSharedPreferences().sharedPreferences.getDouble(_rateKey) ?? 0.5;

  static Future<void> start(BuildContext context, WebviewPlusController controller, String language) async {
    await stop();
    final raw = await controller.evaluateJavascript('JSON.stringify(getReadingText())');
    // Selon la plateforme, le résultat revient encodé une ou deux fois
    Object? decoded = raw;
    while (decoded is String) {
      decoded = jsonDecode(decoded);
    }
    if (decoded is! List) return;
    final paragraphs = [
      for (final p in decoded) (index: (p['index'] as num).toInt(), text: p['text'] as String),
    ];
    if (paragraphs.isEmpty) {
      showBottomMessage(i18n().tts_nothing);
      return;
    }
    if (!context.mounted) return;
    final reader = ReadAloud._(controller, paragraphs);
    await reader._tts.awaitSpeakCompletion(true);
    if (language.isNotEmpty) await reader._tts.setLanguage(language);
    if (!context.mounted) return;
    _active = reader;
    _entry = OverlayEntry(builder: (_) => _Player(reader: reader));
    Overlay.of(context, rootOverlay: true).insert(_entry!);
    reader.play();
  }

  static Future<void> stop() async {
    final reader = _active;
    _active = null;
    _entry?.remove();
    _entry = null;
    if (reader == null) return;
    await reader.pause();
    await reader._mark(-1);
  }

  Future<void> _mark(int index) async {
    try {
      await _controller.evaluateJavascript('highlightReading($index)');
    } catch (_) {
      // la page a été fermée
    }
  }

  Future<void> play() async {
    final run = ++_run;
    playing.value = true;
    await _tts.setSpeechRate(rate);
    while (run == _run && _position < _paragraphs.length) {
      final paragraph = _paragraphs[_position];
      await _mark(paragraph.index);
      await _tts.speak(paragraph.text);
      if (run != _run) return;
      _position++;
    }
    if (run == _run) await stop();
  }

  Future<void> pause() async {
    _run++;
    playing.value = false;
    await _tts.stop();
  }

  Future<void> skip(int delta) async {
    final wasPlaying = playing.value;
    await pause();
    _position = (_position + delta).clamp(0, _paragraphs.length - 1);
    if (wasPlaying) {
      play();
    } else {
      await _mark(_paragraphs[_position].index);
    }
  }

  Future<void> changeRate() async {
    const rates = [0.35, 0.5, 0.65, 0.8];
    rate = rates[(rates.indexWhere((r) => r >= rate - 0.01) + 1) % rates.length];
    await AppSharedPreferences().sharedPreferences.setDouble(_rateKey, rate);
    if (playing.value) {
      await pause();
      play();
    }
  }
}

class _Player extends StatefulWidget {
  const _Player({required this.reader});
  final ReadAloud reader;

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  @override
  Widget build(BuildContext context) {
    final reader = widget.reader;
    return Positioned(
      left: AppSpacing.s16,
      right: AppSpacing.s16,
      bottom: MediaQuery.paddingOf(context).bottom + 90,
      child: Center(
        child: Material(
          elevation: 6,
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(AppRadius.r16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
            child: ValueListenableBuilder<bool>(
              valueListenable: reader.playing,
              builder: (context, playing, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(onPressed: () => reader.skip(-1), icon: const Icon(JwIcons.chevron_left)),
                  IconButton(
                    onPressed: playing ? reader.pause : reader.play,
                    icon: Icon(playing ? JwIcons.pause : JwIcons.play),
                  ),
                  IconButton(onPressed: () => reader.skip(1), icon: const Icon(JwIcons.chevron_right)),
                  TextButton(
                    onPressed: () async {
                      await reader.changeRate();
                      if (mounted) setState(() {});
                    },
                    child: Text('${i18n().tts_speed} ×${(reader.rate * 2).toStringAsFixed(1)}'),
                  ),
                  IconButton(onPressed: ReadAloud.stop, icon: const Icon(JwIcons.x)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
