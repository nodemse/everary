import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/features/document/widgets/document_dialogs.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/features/settings/personalization_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/app_switch.dart';
import 'package:everary/shared/widgets/settings_widget.dart';

/// Arrête la lecture (audio ou vidéo) après la durée choisie ; oublié à la fermeture de l'application.
class SleepTimer {
  SleepTimer._();

  static final ValueNotifier<DateTime?> endsAt = ValueNotifier<DateTime?>(null);
  static Timer? _timer;

  static void start(int minutes) {
    _timer?.cancel();
    endsAt.value = null;
    if (minutes == 0) return;
    final duration = Duration(minutes: minutes);
    endsAt.value = DateTime.now().add(duration);
    _timer = Timer(duration, () {
      endsAt.value = null;
      // Le gestionnaire partagé met en pause le lecteur qui joue
      MediaPlayer().audioHandler?.pause();
    });
  }
}

const List<double> _speeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

SettingsTile _switchTile(String title, bool value, ValueChanged<bool> onChanged) => SettingsTile(
      title: title,
      onTap: () => onChanged(!value),
      trailing: AppSwitch(value: value, onChanged: onChanged),
    );

/// Démarrage, onglets du bas, rotation, veille et sortie de l'application.
class NavigationOptions extends StatelessWidget {
  const NavigationOptions({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = EverarySettings();
    return ListenableBuilder(
      listenable: Listenable.merge([Personalization.changes, settings.showPreachingTab, settings.showWorshipTab]),
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          settingChoice(context, i18n().perso_start_tab, Personalization.startTab,
              [0, 1, 2, if (settings.showWorshipTab.value) 3, if (settings.showPreachingTab.value) 4, 5], Personalization.startTabLabel, Personalization.setStartTab),
          _switchTile(i18n().perso_nav_labels, Personalization.navLabels, Personalization.setNavLabels),
          _switchTile(i18n().navigation_workship, settings.showWorshipTab.value, (value) {
            AppSharedPreferences().setShowWorshipTab(value);
            settings.showWorshipTab.value = value;
          }),
          _switchTile(i18n().settings_show_preaching_tab, settings.showPreachingTab.value, (value) {
            AppSharedPreferences().setShowPreachingTab(value);
            settings.showPreachingTab.value = value;
          }),
          if (isMobile()) ...[
            settingChoice(
              context,
              i18n().set_orientation,
              Personalization.orientation,
              const [0, 1, 2],
              (v) => [i18n().set_orientation_auto, i18n().set_orientation_portrait, i18n().set_orientation_landscape][v],
              Personalization.setOrientation,
            ),
            _switchTile(i18n().set_confirm_quit, Personalization.confirmQuit, Personalization.setConfirmQuit),
          ],
          _switchTile(i18n().set_keep_screen_on, Personalization.keepScreenOn, Personalization.setKeepScreenOn),
        ],
      ),
    );
  }
}

/// Les mêmes options d'affichage que le menu d'un document, appliquées aux pages déjà ouvertes.
class ReadingOptions extends StatefulWidget {
  const ReadingOptions({super.key});

  @override
  State<ReadingOptions> createState() => _ReadingOptionsState();
}

class _ReadingOptionsState extends State<ReadingOptions> {
  Widget _option(String title, bool value, Future<void> Function(bool) save) => _switchTile(title, value, (newValue) async {
        await save(newValue);
        if (mounted) setState(() {});
      });

  @override
  Widget build(BuildContext context) {
    final reader = WebViewSettingsService();
    final prefs = AppSharedPreferences();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsTile(
          title: i18n().set_text_size,
          subtitle: '${reader.fontSize.toInt()} px',
          onTap: () async {
            await showFontSizeDialog(context, null);
            if (mounted) setState(() {});
          },
        ),
        _option(i18n().action_reading_mode, reader.isReadingMode, (value) async {
          await prefs.setReadingMode(value);
          reader.updateReadingMode(value);
        }),
        _option(i18n().action_hide_highlights, reader.hideHighlights, (value) async {
          await prefs.setHideHighlights(value);
          reader.updateHideHighlights(value);
        }),
        if (isMobile()) ...[
          _option(i18n().action_full_screen, reader.isFullScreenMode, (value) async {
            await prefs.setFullscreenMode(value);
            reader.updateFullscreen(value);
          }),
          _option(i18n().action_keep_system_bars, reader.keepSystemBars.value, (value) async {
            await prefs.setKeepSystemBars(value);
            reader.keepSystemBars.value = value;
          }),
          _option(i18n().action_blocking_horizontally_mode, reader.isBlockingHorizontallyMode, (value) async {
            await prefs.setBlockingHorizontallyMode(value);
            reader.updatePreparingMode(value);
          }),
        ],
        _option(i18n().set_meeting_times, Personalization.meetingTimes, Personalization.setMeetingTimes),
        SettingsSectionHeader(i18n().set_layout.toUpperCase()),
        _option(i18n().set_hide_par_numbers, Personalization.hideParagraphNumbers, Personalization.setHideParagraphNumbers),
        _option(i18n().set_hide_images, Personalization.hideIllustrations, Personalization.setHideIllustrations),
        _option(i18n().set_dim_images, Personalization.dimImages, Personalization.setDimImages),
      ],
    );
  }
}

/// Vitesses et sous-titres appliqués aux prochaines lectures.
class MediaOptions extends StatefulWidget {
  const MediaOptions({super.key});

  @override
  State<MediaOptions> createState() => _MediaOptionsState();
}

class _MediaOptionsState extends State<MediaOptions> {
  Widget _volume(String title, double value, Future<void> Function(double) save) => settingChoice(
        context,
        title,
        value.round(),
        const [25, 50, 75, 100],
        (v) => '$v %',
        (v) async {
          await save(v.toDouble());
          if (mounted) setState(() {});
        },
      );

  Widget _speed(String title, double value, Future<void> Function(double) save) => settingChoice(
        context,
        title,
        (value * 100).round(),
        [for (final speed in _speeds) (speed * 100).round()],
        (v) => '${v / 100} ×',
        (v) async {
          await save(v / 100);
          if (mounted) setState(() {});
        },
      );

  @override
  Widget build(BuildContext context) {
    final prefs = AppSharedPreferences();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _speed(i18n().set_video_speed, prefs.getVideoPlaybackSpeed(), prefs.setVideoPlaybackSpeed),
        _speed(i18n().set_audio_speed, prefs.getAudioPlaybackSpeed(), (speed) async {
          await prefs.setAudioPlaybackSpeed(speed);
          MediaPlayer().playbackSpeed = speed;
        }),
        settingChoice(context, i18n().set_seek_back, Personalization.seekBack, const [5, 10, 15, 30], (v) => '$v s', (v) async {
          await Personalization.setSeekBack(v);
          if (mounted) setState(() {});
        }),
        settingChoice(context, i18n().set_seek_forward, Personalization.seekForward, const [5, 10, 15, 30, 60], (v) => '$v s', (v) async {
          await Personalization.setSeekForward(v);
          if (mounted) setState(() {});
        }),
        ValueListenableBuilder<DateTime?>(
          valueListenable: SleepTimer.endsAt,
          builder: (context, end, _) => settingChoice(
            context,
            i18n().set_sleep_timer,
            0,
            const [0, 5, 15, 30, 45, 60, 90],
            (v) => v > 0
                ? '$v min'
                : end == null
                    ? i18n().label_off
                    : i18n().set_sleep_until(TimeOfDay.fromDateTime(end).format(context)),
            (v) async => SleepTimer.start(v),
          ),
        ),
        settingChoice(context, i18n().set_video_loop, prefs.getVideoLoopMode().clamp(0, 2), const [0, 1, 2], (v) => [i18n().label_off, i18n().set_loop_one, i18n().set_loop_all][v], (v) async {
          await prefs.setVideoLoopMode(v);
          if (mounted) setState(() {});
        }),
        settingChoice(context, i18n().set_audio_loop, prefs.getAudioLoopMode().clamp(0, 2), const [0, 1, 2], (v) => [i18n().label_off, i18n().set_loop_one, i18n().set_loop_all][v], (v) async {
          await prefs.setAudioLoopMode(v);
          MediaPlayer().currentLoopMode = PlaylistMode.values[v];
          if (mounted) setState(() {});
        }),
        _volume(i18n().set_video_volume, prefs.getVideoVolume(), prefs.setVideoVolume),
        _volume(i18n().set_audio_volume, prefs.getAudioVolume(), (volume) async {
          await prefs.setAudioVolume(volume);
          MediaPlayer().audioVolume = volume;
        }),
        _switchTile(i18n().set_subtitles, prefs.getVideoSubtitlesEnabled(), (value) async {
          await prefs.setVideoSubtitlesEnabled(value);
          if (mounted) setState(() {});
        }),
      ],
    );
  }
}
