import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';

Widget buildEmptyMessage(BuildContext context, IconData icon, String message, {bool top = true, bool bottom = true}) {
  bool isDark = Theme.of(context).brightness == Brightness.dark;
  return Center(
    child: Padding(
      padding: EdgeInsets.only(top: top ? 20 : 0, bottom: bottom ? 20 : 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 50,
            color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
          ),
          SizedBox(width: AppSpacing.s20),
          SizedBox(
            width: 200,
            child: Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
