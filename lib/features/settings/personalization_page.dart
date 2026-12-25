import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

class PersonalizationPage extends StatelessWidget {
  const PersonalizationPage({super.key});

  Widget _choice(BuildContext context, String title, int value, List<int> values, String Function(int) label, Future<void> Function(int) save) {
    return ListTile(
      title: Text(title),
      subtitle: Text(label(value)),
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

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().perso_title,
      body: ValueListenableBuilder<int>(
        valueListenable: Personalization.changes,
        builder: (context, _, _) => ListView(
          children: [
            _choice(
              context,
              i18n().perso_start_tab,
              Personalization.startTab,
              [0, 1, 2, 3, if (EverarySettings().showPreachingTab.value) 4, 5],
              Personalization.startTabLabel,
              Personalization.setStartTab,
            ),
            _choice(context, i18n().perso_text_size, Personalization.textScale, const [85, 100, 115, 130], (v) => '$v %', Personalization.setTextScale),
            _choice(context, i18n().perso_thumbnail_size, Personalization.thumbnailScale, const [85, 100, 115, 130], (v) => '$v %', Personalization.setThumbnailScale),
            _choice(context, i18n().perso_notes_count, Personalization.personalNotes, const [2, 4, 6, 10, 20], (v) => '$v', Personalization.setPersonalNotes),
            _choice(context, i18n().perso_tags_count, Personalization.personalTags, const [5, 10, 20, 50], (v) => '$v', Personalization.setPersonalTags),
            // Onglets de la barre du bas
            for (final (label, notifier, save) in [
              (i18n().settings_show_preaching_tab, EverarySettings().showPreachingTab, AppSharedPreferences().setShowPreachingTab),
              (i18n().settings_show_search_tab, EverarySettings().showSearchTab, AppSharedPreferences().setShowSearchTab),
            ])
              ValueListenableBuilder<bool>(
                valueListenable: notifier,
                builder: (context, value, _) => SwitchListTile(
                  title: Text(label),
                  value: value,
                  onChanged: (newValue) {
                    save(newValue);
                    notifier.value = newValue;
                  },
                ),
              ),
            const Divider(),
            for (final layout in [PageLayout.home, PageLayout.online, PageLayout.library, PageLayout.personal, PageLayout.predication, PageLayout.worship])
              ListTile(
                title: Text('${i18n().layout_customize} · ${layout.title}'),
                trailing: const Icon(JwIcons.chevron_right),
                onTap: () => showPage(CustomizeLayoutPage(layout)),
              ),
          ],
        ),
      ),
    );
  }
}
