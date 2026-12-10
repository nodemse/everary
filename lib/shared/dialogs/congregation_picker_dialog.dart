import 'package:material_ui/material_ui.dart';

import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/congregation_picker_content.dart';

/// Dialog de sélection d'une assemblée (recherche locale + en ligne, 1 seule
/// sélection). Partagé entre la fiche d'une personne et l'import de contacts.
///
/// Retourne :
/// - `null` si l'utilisateur annule,
/// - `-1` s'il valide sans sélection (= aucune assemblée),
/// - l'id de l'assemblée sinon.
Future<int?> showCongregationPickerDialog(
  BuildContext context, {
  int? initialId,
  String title = 'Assemblées locales',
}) async {
  final repository = PredicationRepository();

  Future<List<Map<String, dynamic>>> loadLocal() async {
    final list = List<Map<String, dynamic>>.of(await repository.getCongregationsRaw());
    list.sort((a, b) => ((a['Name'] as String?) ?? '')
        .toLowerCase()
        .compareTo(((b['Name'] as String?) ?? '').toLowerCase()));
    return list;
  }

  final congregations = await loadLocal();
  if (!context.mounted) return null;

  final selection = CongregationPickerSelection(initialId);

  return showAppDialog<int>(
    context: context,
    titleText: title,
    content: CongregationPickerContent(
      initialCongregations: congregations,
      reload: loadLocal,
      selection: selection,
    ),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase),
      AppDialogButton(
        label: i18n().action_done_uppercase,
        closeDialog: false,
        onPressed: (buildContext) async {
          Navigator.of(buildContext).pop(selection.id ?? -1);
          return true;
        },
      ),
    ],
  );
}
