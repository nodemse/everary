import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/maps_utils.dart';
import 'package:everary/data/services/calendar_export.dart';
import 'package:everary/features/jwhub/jwhub_page.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// Ouvre l'agenda du téléphone avec l'événement déjà rempli.
Future<void> addHubEventToCalendar(JwHubEvent event) => exportToCalendar([
      (
        uid: 'jwhub-${event.type}-${event.start.millisecondsSinceEpoch}',
        title: event.label,
        start: event.start,
        duration: event.isAllDay
            ? Duration(days: DateUtils.dateOnly(event.end).difference(DateUtils.dateOnly(event.start)).inDays + 1)
            : event.end.difference(event.start),
        location: event.location,
        weekly: false,
      ),
    ]);

/// Détail d'un événement de JW Hub, avec ce qu'on peut en faire.
Future<void> showHubEventDialog(BuildContext context, JwHubEvent event, {List<AppDialogButton> buttons = const []}) {
  final dates = formatJwHubEventDates(event);
  final details = [event.label, dates, event.location].where((s) => s.isNotEmpty).join('\n');
  Widget action(IconData icon, String label, VoidCallback onTap) => Builder(
        builder: (dialogContext) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon),
          title: Text(label),
          onTap: () {
            Navigator.pop(dialogContext);
            onTap();
          },
        ),
      );
  return showAppDialog<void>(
    context: context,
    titleText: event.label,
    useHorizontalPadding: true,
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (event.title.isNotEmpty && event.title != event.label)
            Text(event.title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.s8),
          SelectableText([dates, event.location].where((s) => s.isNotEmpty).join('\n')),
          const SizedBox(height: AppSpacing.s8),
          action(JwIcons.calendar, i18n().cal_add, () => addHubEventToCalendar(event)),
          if (event.location.isNotEmpty) action(JwIcons.compass, i18n().terr_go, () => openDirections(event.location)),
          action(JwIcons.share, i18n().action_share, () => SharePlus.instance.share(ShareParams(text: details))),
        ],
      ),
    ),
    buttons: [AppDialogButton(label: i18n().action_cancel_uppercase), ...buttons],
  );
}
