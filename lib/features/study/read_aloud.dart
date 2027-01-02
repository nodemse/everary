import 'package:everary/core/ui/jw_design_theme.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show Media, Playlist;
import 'package:path_provider/path_provider.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/study/join_audio.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Lecture vocale (synthèse du système) du texte affiché dans une WebView.
class ReadAloud {
  ReadAloud._(this._controller, this._paragraphs);

  static ReadAloud? _active;
  static OverlayEntry? _entry;
  static const String _rateKey = 'everary_tts_rate';

  /// Le moteur du système n'existe pas sous Linux.
  static bool get supported => isWeb() || !Platform.isLinux;

  final WebviewPlusController _controller;
  final List<({int pid, String text})> _paragraphs;
  final FlutterTts _tts = FlutterTts();
  final ValueNotifier<bool> playing = ValueNotifier(false);
  int _position = 0;
  int _run = 0;
  double rate = AppSharedPreferences().sharedPreferences.getDouble(_rateKey) ?? 0.5;

  /// Sur ces systèmes le texte devient des fichiers audio, joués par le lecteur de l'application.
  static bool get _asAudio => !isWeb() && (Platform.isAndroid || Platform.isIOS);

  /// Change à chaque nouvelle lecture ou arrêt : une synthèse en cours s'interrompt.
  static int _session = 0;
  static StreamSubscription<Playlist?>? _follow;
  static StreamSubscription<Duration>? _followPosition;

  static Future<void> start(
    BuildContext context,
    WebviewPlusController controller,
    String language, {
    String title = '',
    String? artwork,
  }) async {
    await stop();
    final raw = await controller.evaluateJavascript('JSON.stringify(getReadingText())');
    // Selon la plateforme, le résultat revient encodé une ou deux fois
    Object? decoded = raw;
    while (decoded is String) {
      decoded = jsonDecode(decoded);
    }
    if (decoded is! List) return;
    final paragraphs = [
      for (final p in decoded) (pid: (p['pid'] as num).toInt(), text: p['text'] as String),
    ];
    if (paragraphs.isEmpty) {
      showBottomMessage(i18n().tts_nothing);
      return;
    }
    if (!context.mounted) return;
    final reader = ReadAloud._(controller, paragraphs);
    await reader._tts.awaitSpeakCompletion(true);
    if (language.isNotEmpty) await reader._tts.setLanguage(language);
    await applyVoice(reader._tts, language);
    if (_asAudio) {
      await reader._playAsAudio(title, artwork);
      return;
    }
    if (!context.mounted) return;
    _active = reader;
    _entry = OverlayEntry(builder: (_) => _Player(reader: reader));
    Overlay.of(context, rootOverlay: true).insert(_entry!);
    reader.play();
  }

  static String _voiceKey(String language) => 'everary_tts_voice_${language.split(RegExp('[-_]')).first.toLowerCase()}';

  /// Voix choisie dans les réglages pour la langue [language] (null = voix du système).
  static Map<String, String>? savedVoice(String language) {
    if (language.isEmpty) return null;
    final raw = AppSharedPreferences().sharedPreferences.getString(_voiceKey(language));
    return raw == null ? null : Map<String, String>.from(jsonDecode(raw) as Map);
  }

  static Future<void> saveVoice(String language, Map<String, String>? voice) async {
    final preferences = AppSharedPreferences().sharedPreferences;
    if (voice == null) {
      await preferences.remove(_voiceKey(language));
    } else {
      await preferences.setString(_voiceKey(language), jsonEncode(voice));
    }
  }

  /// Seules des voix d'homme sont proposées et utilisées. Android n'indique pas le genre : les voix de Google
  /// sont reconnues à leur code (« fr-fr-x-frb-local » → « frb »).
  static const Set<String> _googleMaleCodes = {
    'frb', 'frd', 'cab', 'cad', // français
    'iol', 'iom', 'tpd', 'gbb', 'gbd', 'rjs', 'aub', 'aud', 'end', 'ene', // anglais
    'eed', 'eef', 'esd', 'esf', // espagnol
    'deb', 'deg', // allemand
    'itc', 'itd', // italien
    'ptd', 'jmn', // portugais
    'bmh', 'dma', // néerlandais
  };

  static bool isMale(Map<String, String> voice) {
    final gender = voice['gender']?.toLowerCase() ?? '';
    if (gender.isNotEmpty && gender != 'unspecified') return gender == 'male';
    final name = (voice['name'] ?? '').toLowerCase();
    if (name.contains('female')) return false;
    if (RegExp(r'(^|[^a-z])male').hasMatch(name)) return true;
    final code = RegExp(r'-x-([a-z]+)').firstMatch(name)?.group(1);
    return code != null && _googleMaleCodes.contains(code);
  }

  /// Voix d'homme installées pour [language], celles qui marchent hors connexion en premier.
  static Future<List<Map<String, String>>> maleVoices(FlutterTts tts, String language) async {
    final parts = language.toLowerCase().split(RegExp('[-_]'));
    if (parts.first.isEmpty) return [];
    var voices = <Map<String, String>>[];
    try {
      voices = [
        for (final voice in await tts.getVoices as List)
          {for (final entry in (voice as Map).entries) '${entry.key}': '${entry.value}'},
      ].where((v) => (v['locale'] ?? '').toLowerCase().split(RegExp('[-_]')).first == parts.first && isMale(v)).toList();
    } catch (_) {}
    int rank(Map<String, String> v) =>
        ((v['locale'] ?? '').toLowerCase().replaceAll('_', '-') == parts.join('-') ? 0 : 2) +
        ((v['name'] ?? '').contains('network') ? 1 : 0);
    return voices..sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : (a['name'] ?? '').compareTo(b['name'] ?? ''));
  }

  /// Voix choisie si c'est une voix d'homme, sinon la première disponible.
  static Future<void> applyVoice(FlutterTts tts, String language) async {
    final voices = await maleVoices(tts, language);
    final saved = savedVoice(language)?['name'];
    final voice = voices.where((v) => v['name'] == saved).firstOrNull ?? voices.firstOrNull;
    if (voice == null) {
      // Aucune voix d'homme reconnue sur l'appareil : la voix du système, rendue plus grave
      await tts.setPitch(0.75);
      return;
    }
    await tts.setPitch(1.0);
    await tts.setVoice({'name': voice['name']!, 'locale': voice['locale']!});
  }

  Future<void> _playAsAudio(String title, String? artwork) async {
    final session = ++_session;
    final directory = Directory('${(await getTemporaryDirectory()).path}/everary_tts');
    if (await directory.exists()) await directory.delete(recursive: true);
    await directory.create(recursive: true);
    await _tts.awaitSynthCompletion(true);
    // Vitesse normale : elle se règle ensuite dans le lecteur
    await _tts.setSpeechRate(0.5);

    showBottomMessage(i18n().tts_preparing);
    final extension = Platform.isIOS ? 'caf' : 'wav';
    final parts = <File>[];
    final pids = <int>[];
    for (var i = 0; i < _paragraphs.length; i++) {
      final file = File('${directory.path}/${session}_$i.$extension');
      await _tts.synthesizeToFile(_paragraphs[i].text, file.path, true);
      if (session != _session) return;
      if (!await file.exists()) continue;
      parts.add(file);
      pids.add(_paragraphs[i].pid);
    }
    if (parts.isEmpty) {
      showBottomMessage(i18n().tts_nothing);
      return;
    }

    // Un seul audio : les paragraphes mis bout à bout, avec l'instant où chacun commence
    final path = '${directory.path}/${session}_document.$extension';
    final starts = await joinAudio(parts, File(path));
    if (session != _session) return;
    final media = Media(path, extras: {
      'tts': true,
      'title': title.isEmpty ? i18n().tts_listen : title,
      'album': i18n().tts_listen,
      'artworkUri': artwork ?? '',
      'stream': false,
    });
    await MediaPlayer().playSpeech([media]);

    int? shown;
    var started = false;
    await _stopFollowing();
    bool mine(Playlist playlist) =>
        playlist.index >= 0 && playlist.index < playlist.medias.length && playlist.medias[playlist.index].uri == media.uri;
    _follow = MediaPlayer().playlistStream.listen((playlist) {
      if (playlist == null) return;
      if (mine(playlist)) {
        started = true;
      } else if (started) {
        // Lecteur fermé ou autre audio lancé
        _session++;
        _stopFollowing();
        _mark(-1);
      }
    });
    started = mine(MediaPlayer().player.state.playlist);
    _followPosition = MediaPlayer().player.stream.position.listen((position) {
      if (!mine(MediaPlayer().player.state.playlist)) return;
      final index = starts.lastIndexWhere((start) => start <= position);
      if (index >= 0 && pids[index] != shown) _mark(shown = pids[index]);
    });
  }

  static Future<void> _stopFollowing() async {
    final playlist = _follow;
    final position = _followPosition;
    _follow = null;
    _followPosition = null;
    await playlist?.cancel();
    await position?.cancel();
  }

  static Future<void> stop() async {
    _session++;
    await _stopFollowing();
    final reader = _active;
    _active = null;
    _entry?.remove();
    _entry = null;
    if (reader == null) return;
    await reader.pause();
    await reader._mark(-1);
  }

  Future<void> _mark(int pid) async {
    try {
      await _controller.evaluateJavascript('highlightReading($pid)');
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
      await _mark(paragraph.pid);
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
      await _mark(_paragraphs[_position].pid);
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
                  IconButton(onPressed: () => reader.skip(-1), icon: Icon(JwIcons.chevron_left, color: jwAccentFill(context))),
                  IconButton(
                    onPressed: playing ? reader.pause : reader.play,
                    icon: Icon(playing ? JwIcons.pause : JwIcons.play),
                  ),
                  IconButton(onPressed: () => reader.skip(1), icon: Icon(JwIcons.chevron_right, color: jwAccentFill(context))),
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

/// Choix de la voix, parmi celles installées sur l'appareil pour la langue [language].
class VoicePage extends StatefulWidget {
  const VoicePage({super.key, required this.language});
  final String language;

  @override
  State<VoicePage> createState() => _VoicePageState();
}

class _VoicePageState extends State<VoicePage> {
  final FlutterTts _tts = FlutterTts();
  List<Map<String, String>>? _voices;
  late Map<String, String>? _selected = ReadAloud.savedVoice(widget.language);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final voices = await ReadAloud.maleVoices(_tts, widget.language);
    if (mounted) setState(() => _voices = voices);
  }

  Future<void> _choose(Map<String, String> voice) async {
    await ReadAloud.saveVoice(widget.language, voice);
    if (!mounted) return;
    setState(() => _selected = voice);
    // Écoute immédiate de la voix choisie
    await _tts.stop();
    await ReadAloud.applyVoice(_tts, widget.language);
    await _tts.speak(i18n().tts_sample);
  }

  @override
  Widget build(BuildContext context) {
    final voices = _voices;
    return EveraryPage(
      title: i18n().tts_voice,
      body: voices == null
          ? getLoadingWidget(Theme.of(context).primaryColor)
          : ListView(
              children: [
                for (final (i, voice) in voices.indexed)
                  EveraryTile(
                    title: '${i18n().tts_voice_number('${i + 1}')} · ${voice['locale']}',
                    subtitle: voice['name']!,
                    dense: true,
                    icon: JwIcons.speaker,
                    trailing: voice['name'] == (voices.any((v) => v['name'] == _selected?['name']) ? _selected!['name'] : voices.first['name'])
                        ? Icon(JwIcons.check, color: Theme.of(context).primaryColor) : null,
                    onTap: () => _choose(voice),
                  ),
                if (voices.isEmpty) Padding(padding: const EdgeInsets.all(AppSpacing.s20), child: Text(i18n().tts_no_voice, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}
