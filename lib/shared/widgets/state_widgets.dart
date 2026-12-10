import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';

Widget getLoadingWidget(Color color, {double? size = 45, double? strokeWidth = 5}) {
  return Center(
    child: SizedBox(
      width: size,
      height: size,
      // Le RepaintBoundary crée une couche (layer) séparée sur le GPU
      child: RepaintBoundary(
        child: CircularProgressIndicator(
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    ),
  );
}

Widget emptyStateWidget(String title, IconData icon) {
  return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 100,
              color: Colors.grey.withValues(alpha: 0.3),
            ),
            const SizedBox(height: AppSpacing.s20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
}
