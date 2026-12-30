import 'package:material_ui/material_ui.dart';

import 'package:everary/data/databases/history_database.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/confirm_dialog.dart';

/// Appui long sur une recherche passée : propose de la retirer de l'historique.
Future<void> confirmRemoveSearch(BuildContext context, String query, VoidCallback onRemoved) => showConfirmDialog(
      context,
      title: query,
      content: i18n().search_history_remove,
      confirmText: i18n().action_delete,
      cancelText: i18n().action_cancel,
      onConfirm: () => HistoryDatabase().removeSearch(query).then((_) => onRemoved()),
    );
