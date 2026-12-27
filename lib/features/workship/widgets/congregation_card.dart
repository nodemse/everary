import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/features/predication/pages/territory_page.dart' show openDirections;
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

/// « Aujourd'hui », « Demain » ou « Dans 3 jours », par jours de calendrier.
String relativeDay(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final days = DateTime.utc(date.year, date.month, date.day).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  return switch (days) {
    0 => i18n().day_today,
    1 => i18n().day_tomorrow,
    > 1 && < 7 => i18n().day_in('$days'),
    _ => '',
  };
}

/// « mercredi 30 déc. · 19:30 »
String meetingLabel(DateTime date) {
  final locale = getSafeLocale();
  return '${DateFormat('EEEE d MMM', locale).format(date)} · ${DateFormat.Hm(locale).format(date)}';
}

String? congregationDestination(Congregation congregation) {
  if (congregation.latitude != null && congregation.longitude != null) {
    return '${congregation.latitude},${congregation.longitude}';
  }
  final address = (congregation.address ?? '').trim();
  return address.isEmpty ? null : address;
}

/// Mon assemblée sur la page Culte : icône, nom, les deux prochaines réunions et l'itinéraire.
class CongregationCard extends StatelessWidget {
  const CongregationCard({
    super.key,
    required this.congregation,
    required this.meetings,
    required this.icon,
    required this.onTap,
    required this.onLongPress,
    this.showCountdown = true,
  });

  final Congregation congregation;
  /// Les prochaines réunions, la plus proche en premier.
  final List<DateTime> meetings;
  final IconData icon;
  final VoidCallback onTap;
  final void Function(Offset position) onLongPress;
  final bool showCountdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grey = theme.brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final soon = showCountdown && meetings.isNotEmpty ? relativeDay(meetings.first) : '';
    final destination = congregationDestination(congregation);
    var position = Offset.zero;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s15),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTapDown: (details) => position = details.globalPosition,
          onTap: onTap,
          onLongPress: () => onLongPress(position),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s5),
            child: Row(
              children: [
                Icon(icon, color: theme.primaryColor, size: 44),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        congregation.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: grey),
                      ),
                      for (final date in meetings)
                        // Une réunion tient sur une ligne, quitte à réduire un peu les caractères
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(meetingLabel(date), maxLines: 1, style: TextStyle(fontSize: 15, color: grey)),
                        ),
                      if (soon.isNotEmpty)
                        Text(soon, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: theme.primaryColor)),
                    ],
                  ),
                ),
                if (destination != null)
                  IconButton(
                    tooltip: i18n().congregations_go_there,
                    icon: Icon(JwIcons.compass, color: theme.primaryColor, size: 28),
                    onPressed: () => openDirections(destination),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Place du bloc pendant sa lecture.
class CongregationSkeleton extends StatelessWidget {
  const CongregationSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 5, bottom: 20),
    child: Row(
      children: [
        SkeletonBox(width: 44, height: 44, radius: 22),
        SizedBox(width: 16),
        Expanded(child: SkeletonLines(lines: 3)),
      ],
    ),
  );
}
