import 'package:material_ui/material_ui.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/features/widgets/services/home_widget_sync.dart';
import 'package:everary/i18n/i18n.dart';

/// Page qui liste tous les widgets de l'écran d'accueil et permet de les épingler.
class WidgetsPage extends StatelessWidget {
  const WidgetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final items = <_WidgetEntry>[
      _WidgetEntry(HomeWidgetType.dailyText, i18n().widget_daily_text, i18n().widget_daily_text_desc, JwIcons.calendar),
      _WidgetEntry(HomeWidgetType.reading, i18n().w_reading_title, i18n().w_reading_desc, JwIcons.bible),
      _WidgetEntry(HomeWidgetType.meeting, i18n().widget_meeting, i18n().widget_meeting_desc, JwIcons.kingdom_hall),
      _WidgetEntry(HomeWidgetType.ministry, i18n().widget_ministry, i18n().widget_ministry_desc, JwIcons.hourglass),
      _WidgetEntry(HomeWidgetType.visits, i18n().predication_new_visits, i18n().widget_visits_desc, JwIcons.persons_doorstep),
      _WidgetEntry(HomeWidgetType.studies, i18n().predication_bible_studies, i18n().widget_studies_desc, JwIcons.persons_bible_study),
      _WidgetEntry(HomeWidgetType.memorial, i18n().widget_memorial, i18n().widget_memorial_desc, JwIcons.wine_bread),
      _WidgetEntry(HomeWidgetType.yearText, i18n().widget_yeartext, i18n().widget_yeartext_desc, JwIcons.star),
      _WidgetEntry(HomeWidgetType.quickOpen, i18n().widget_quick_open, i18n().widget_quick_open_desc, JwIcons.grid_squares),
      _WidgetEntry(HomeWidgetType.publication, i18n().widget_publication, i18n().widget_publication_desc, JwIcons.article),
    ];

    return AppPage(
      appBar: MainAppBar(title: i18n().widget_page_title),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
        children: [
          // Liste plate comme les réglages : lignes séparées par un trait fin, sans cartes ni couleurs
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            _WidgetRow(entry: items[i], isDark: isDark),
          ],
          const SizedBox(height: AppSpacing.s16),
          Text(
            i18n().widget_help_manual,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B),
          ),
          const SizedBox(height: AppSpacing.s8),
        ],
      ),
    );
  }
}

class _WidgetEntry {
  final HomeWidgetType type;
  final String title;
  final String description;
  final IconData icon;

  const _WidgetEntry(this.type, this.title, this.description, this.icon);
}

class _WidgetRow extends StatelessWidget {
  final _WidgetEntry entry;
  final bool isDark;

  const _WidgetRow({required this.entry, required this.isDark});

  Future<void> _pin(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final service = HomeWidgetService();

    if (!service.isSupported) {
      messenger.showSnackBar(SnackBar(content: Text(i18n().widget_unsupported)));
      return;
    }
    final ok = await HomeWidgetSync().pin(entry.type);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(i18n().widget_pin_failed)));
  }

  @override
  Widget build(BuildContext context) {
    final Color iconColor = Theme.of(context).primaryColor;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _pin(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
          child: Row(
            children: [
              SizedBox(width: 32, child: Icon(entry.icon, color: iconColor, size: 26)),
              const SizedBox(width: AppSpacing.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.title, style: const TextStyle(fontSize: 16)),
                    Text(
                      entry.description,
                      style: TextStyle(fontSize: 14, color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Icon(JwIcons.plus, color: iconColor, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
