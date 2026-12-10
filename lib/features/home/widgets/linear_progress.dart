import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/services/app_data_service.dart';

class LinearProgress extends StatelessWidget {
  const LinearProgress({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppDataService().isRefreshing,
      builder: (context, isRefreshing, child) {
        final bool mobile = isMobile();
        final bool isDark = Theme.of(context).brightness == Brightness.dark;

        // 1. Cas : En cours de rafraîchissement
        if (isRefreshing) {
          return SizedBox(
            height: mobile ? 6 : 2, // Hauteur totale du widget
            child: Center(
              child: SizedBox(
                height: 2, // La barre fait toujours 2
                child: LinearProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                  backgroundColor: Colors.transparent,
                ),
              ),
            ),
          );
        }

        // 2. Cas : Pas de rafraîchissement
        if (mobile && AppDataService().alerts.value.isEmpty) {
          // Sur mobile : Espace de 6 vide
          return const SizedBox(height: AppSpacing.s6);
        } else {
          // Sur Windows : Container de 2 de la couleur du fond (scaffoldBackgroundColor)
          return Container(
            height: 2,
            color: isDark ? AppColors.black : Theme.of(context).scaffoldBackgroundColor,
          );
        }
      },
    );
  }
}
