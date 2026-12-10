import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/congregation/congregation_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Affiche les détails d'une assemblée et propose de l'ajouter aux favoris[cite: 3].
///
/// - [isAlreadyFavorite] : si `null`, la base locale est interrogée[cite: 3].
/// - Retourne l'assemblée ajoutée si l'utilisateur a validé "AJOUTER" et que
///   l'enregistrement a réussi, sinon `null`[cite: 3].
Future<Congregation?> showCongregationDetailsDialog(
  BuildContext context, {
  required CongregationDetails details,
  bool? isAlreadyFavorite,
}) async {
  final congregation = details.congregation;
  final isFavorite =
      isAlreadyFavorite ?? await CongregationService.isFavorite(congregation.guid);

  if (!context.mounted) return null;

  final phone = details.phoneNumber?.trim() ?? '';
  final address = congregation.address ?? '';

  final shouldAdd = await showAppDialog<bool>(
    context: context,
    titleText: congregation.name.toUpperCase(),
    maxWidth: kMaxDialogWidth,
    useHorizontalPadding: true,
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(JwIcons.kingdom_hall, color: AppColors.white, size: 28),
              const SizedBox(width: AppSpacing.s10),
              Expanded(
                child: Text(
                  congregation.name.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ],
          ),
          const Divider(),
          if (address.isNotEmpty) _InfoSection(label: 'Adresse :', value: address),
          if (phone.isNotEmpty) _InfoSection(label: 'Téléphone :', value: phone),
          if (congregation.midweekWeekday != null)
            _InfoSection(
              label: 'Réunion de semaine :',
              value: '${CongregationService.localizedWeekday(congregation.midweekWeekday!)}'
                  ' à ${CongregationService.formatTime(congregation.midweekTime)}',
            ),
          if (congregation.weekendWeekday != null)
            _InfoSection(
              label: 'Réunion de week-end :',
              value: '${CongregationService.localizedWeekday(congregation.weekendWeekday!)}'
                  ' à ${CongregationService.formatTime(congregation.weekendTime)}',
            ),
          if (details.groupMeetings.isNotEmpty) _buildGroups(context, details),
        ],
      ),
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
        result: false,
      ),
      if(!isFavorite)
        AppDialogButton(
          label: i18n().action_add_uppercase,
          closeDialog: true,
          result: true,
          onPressed: isFavorite ? (context) {} : null, // Désactive l'action si déjà favori
        ),
    ],
  );

  if (shouldAdd != true) return null;

  final saved = await CongregationService.saveToDatabase(congregation);
  showBottomMessage(saved
      ? 'Congrégation ajoutée à vos favoris.'
      : 'Impossible d\'enregistrer cette congrégation.');

  return saved ? congregation : null;
}

Widget _buildGroups(BuildContext context, CongregationDetails details) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Groupes associés (${details.groupMeetings.length}) :',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).primaryColor,
        ),
      ),
      const SizedBox(height: AppSpacing.s6),
      ...details.groupMeetings.map((group) {
        final groupId = (group['id'] as String? ?? '').split('-').first.toUpperCase();
        final isPrivate = group['isPrivateHome'] ?? false;

        return Padding(
          padding: const EdgeInsets.only(left: AppSpacing.s8, bottom: AppSpacing.s6),
          child: Row(
            children: [
              const Icon(Icons.group, size: 16, color: Colors.purple),
              const SizedBox(width: AppSpacing.s6),
              Text(
                'Groupe $groupId${isPrivate ? "(Privé)" : ""}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );
      }),
    ],
  );
}

class _InfoSection extends StatelessWidget {
  final String label;
  final String value;

  const _InfoSection({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
          ),
          Text(value),
        ],
      ),
    );
  }
}
