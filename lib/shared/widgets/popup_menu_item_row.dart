import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Entrée de menu contextuel « icône + libellé ».
AppPopupMenuItem buildPopupMenuItem(IconData icon, String text, VoidCallback onTap) {
  return AppPopupMenuItem(
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: AppSpacing.s10),
        Text(text),
      ],
    ),
  );
}
