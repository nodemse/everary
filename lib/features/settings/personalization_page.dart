import 'package:everary/shared/widgets/color_picker_host.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/shared/widgets/app_switch.dart';
import 'package:everary/shared/widgets/settings_widget.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Ligne de réglage à choix unique, dans un dialogue.
Widget settingChoice(BuildContext context, String title, int value, List<int> values, String Function(int) label, Future<void> Function(int) save, {String? resetKey}) {
  return SettingsTile(
    title: title,
    onReset: _resetter(resetKey),
    subtitle: label(value),
    onTap: () => showAppDialog(
      context: context,
      titleText: title,
      buttonAxisAlignment: MainAxisAlignment.end,
      content: RadioGroup<int>(
        groupValue: value,
        onChanged: (selected) {
          if (selected == null) return;
          save(selected);
          Navigator.of(context, rootNavigator: true).pop();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in values)
              Material(
                color: Colors.transparent,
                child: RadioListTile<int>(title: Text(label(option)), value: option),
              ),
          ],
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel.toUpperCase())],
    ),
  );
}

/// Action « Réinitialiser » d'un réglage, absente tant qu'il a sa valeur d'origine.
VoidCallback? _resetter(String? key) => key != null && Personalization.isChanged(key) ? () => Personalization.resetKeys([key]) : null;

const List<int> _accents = [
  0, 0xFF3F7FD6, 0xFF00897B, 0xFF43A047, 0xFF8E6CD0, 0xFFD6457F, 0xFFE53935, 0xFFEF6C00, 0xFFC79400, 0xFF8D6E63, 0xFF607D8B,
];

/// Choix de la couleur d'accent parmi des pastilles.
Widget _accentTile(BuildContext context) => SettingsTile(
      title: i18n().set_accent,
      onReset: _resetter('accent'),
      trailing: CircleAvatar(radius: 12, backgroundColor: Personalization.accentColor ?? Theme.of(context).primaryColor),
      onTap: () {
        var custom = Personalization.accentColor ?? Theme.of(context).primaryColor;
        showAppDialog(
        context: context,
        titleText: i18n().set_accent,
        useHorizontalPadding: true,
        buttonAxisAlignment: MainAxisAlignment.end,
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final color in _accents)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        Personalization.setAccent(color);
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: color == 0 ? Theme.of(context).dividerColor : Color(color),
                        child: Personalization.accent == color
                            ? const Icon(JwIcons.check, color: Colors.white)
                            : color == 0
                                ? const Icon(JwIcons.arrows_circular)
                                : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              // La barre de teintes : n'importe quelle couleur, pas seulement les pastilles
              Center(
                child: ColorPickerHost(child: ColorPicker(
                  pickerColor: custom,
                  onColorChanged: (color) => custom = color,
                  labelTypes: const [],
                  enableAlpha: false,
                  hexInputBar: true,
                  portraitOnly: true,
                  colorPickerWidth: (MediaQuery.sizeOf(context).width * 0.7).clamp(200.0, 300.0),
                  pickerAreaHeightPercent: 0.5,
                )),
              ),
            ],
          ),
        ),
        buttons: [
          AppDialogButton(label: i18n().action_cancel.toUpperCase()),
          AppDialogButton(label: i18n().action_ok.toUpperCase(), onPressed: (_) => Personalization.setAccent(custom.toARGB32())),
        ],
      );
      },
    );

class PersonalizationPage extends StatelessWidget {
  const PersonalizationPage({super.key, this.highlight});

  /// Titre du réglage à montrer.
  final String? highlight;

  Widget _toggle(String title, bool value, Future<void> Function(bool) save, String resetKey) => SettingsTile(
        title: title,
        onReset: _resetter(resetKey),
        onTap: () => save(!value),
        trailing: AppSwitch(value: value, onChanged: save),
      );

  Widget _header(String title) => SettingsSectionHeader(title.toUpperCase());

  void _confirmReset(BuildContext context) => showAppDialog(
        context: context,
        titleText: i18n().perso_reset,
        buttonAxisAlignment: MainAxisAlignment.end,
        content: const SizedBox.shrink(),
        buttons: [
          AppDialogButton(label: i18n().action_cancel.toUpperCase()),
          AppDialogButton(label: 'OK', onPressed: (_) => Personalization.reset()),
        ],
      );

  @override
  Widget build(BuildContext context) {
    String percent(int v) => '$v %';
    String count(int v) => '$v';

    return EveraryPage(
      title: i18n().perso_title,
      body: SettingsHighlight(
        title: highlight,
        child: ValueListenableBuilder<int>(
        valueListenable: Personalization.changes,
        // Tout est construit d'un coup : un réglage cherché peut être atteint où qu'il soit
        builder: (context, _, _) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(i18n().perso_section_appearance),
            settingChoice(context, i18n().perso_text_size, Personalization.textScale, const [70, 85, 90, 100, 110, 115, 130, 150], percent, Personalization.setTextScale, resetKey: 'text_scale'),
            _toggle(i18n().perso_reduce_motion, Personalization.reduceMotion, Personalization.setReduceMotion, 'reduce_motion'),

            _accentTile(context),

            _header(i18n().perso_section_lists),
            settingChoice(context, i18n().perso_thumbnail_size, Personalization.thumbnailScale, const [70, 85, 100, 115, 130, 150], percent, Personalization.setThumbnailScale, resetKey: 'thumbnail_scale'),
            _toggle(i18n().perso_file_size, Personalization.showFileSize, Personalization.setShowFileSize, 'show_file_size'),
            _toggle(i18n().perso_year_symbol, Personalization.showYearSymbol, Personalization.setShowYearSymbol, 'show_year_symbol'),

            _header(i18n().navigation_home),
            _toggle(i18n().set_greeting, Personalization.greeting, Personalization.setGreeting, 'greeting'),
            if (EverarySettings().isNewDesign) ...[
              settingChoice(context, i18n().perso_tile_size, Personalization.tileScale, const [60, 75, 85, 100, 120, 140], percent, Personalization.setTileScale, resetKey: 'tile_scale'),
              _toggle(i18n().perso_home_dividers, Personalization.homeDividers, Personalization.setHomeDividers, 'home_dividers'),
            ],
            settingChoice(context, i18n().perso_tile_title_lines, Personalization.tileTitleLines, const [1, 2, 3, 4], count, Personalization.setTileTitleLines, resetKey: 'tile_title_lines'),
            settingChoice(context, i18n().perso_resume_count, Personalization.resumeCount, const [0, 1, 2, 3, 5, 10], (v) => v == 0 ? i18n().label_off : '$v', Personalization.setResumeCount, resetKey: 'resume_count'),

            _header(i18n().navigation_personal),
            settingChoice(context, i18n().perso_notes_count, Personalization.personalNotes, const [2, 4, 6, 10, 20], count, Personalization.setPersonalNotes, resetKey: 'personal_notes'),
            settingChoice(context, i18n().perso_tags_count, Personalization.personalTags, const [5, 10, 20, 50], count, Personalization.setPersonalTags, resetKey: 'personal_tags'),

            _header(i18n().perso_section_pages),
            for (final layout in [PageLayout.home, PageLayout.online, PageLayout.library, PageLayout.personal, PageLayout.predication, PageLayout.worship])
              ListTile(
                title: Text('${i18n().layout_customize} · ${layout.title}'),
                trailing: const Icon(JwIcons.chevron_right),
                onTap: () => showPage(CustomizeLayoutPage(layout)),
              ),

            const Divider(),
            ListTile(
              title: Text(i18n().perso_reset),
              trailing: const Icon(JwIcons.arrows_circular),
              onTap: () => _confirmReset(context),
            ),
          ],
          ),
        ),
        ),
      ),
    );
  }
}
