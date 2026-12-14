import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// Hauteur du contenu d'un message du bas (texte ou texte + action).
const double _kBottomMessageContentHeight = 24;

void showBottomMessageWithAction(String message, SnackBarAction? action) {
  final snackBarContext = GlobalKeyService.mainPageKey.currentContext!;

  final isDark = Theme.of(snackBarContext).brightness == Brightness.dark;
  final messenger = ScaffoldMessenger.of(snackBarContext);

  // Calculs de padding identiques à ton code
  final isAudioPlayerVisible = GlobalKeyService.mainPageKey.currentState?.audioWidgetVisible.value;
  final isNoteWidgetVisible = GlobalKeyService.mainPageKey.currentState?.noteWidgetVisible.value;
  final double screenWidth = MediaQuery.of(snackBarContext).size.width;
  final double dynamicPadding = (isAudioPlayerVisible! ? kAudioWidgetHeight : 0) + (isNoteWidgetVisible! ? kNoteHeight : 0);
  final double bottomNavigationPadding = isDesktop() && screenWidth >= kLargeScreenWidth ? 0 : (kBottomNavigationBarHeight + AppDimensions.getBottomPadding());
  final double startPadding = isDesktop() && screenWidth >= kLargeScreenWidth ? kNavigationBarWidth : 0;
  final double finalBottomPadding = dynamicPadding + bottomNavigationPadding;
  final double? width = AppDimensions.isLargeScreen() && isMobile() ? 350 : null;

  messenger.clearSnackBars();

  final bool hasCustomWidth = width != null;

  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      // On n'utilise JAMAIS 'width' ici pour éviter l'assertion
      margin: EdgeInsetsDirectional.fromSTEB(
        hasCustomWidth ? 0 : startPadding + 10,
        0,
        hasCustomWidth ? 0 : 10,
        finalBottomPadding + 10,
      ),
      // Si width est défini, on déporte le style visuel sur le Container enfant
      padding: hasCustomWidth
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: AppSpacing.s15, vertical: AppSpacing.s12),
      shape: hasCustomWidth
          ? null
          : RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRoundedBorderRadius)),
      backgroundColor: hasCustomWidth
          ? Colors.transparent
          : (isDark ? AppColors.greyF1F1F1 : AppColors.grey333333),
      elevation: hasCustomWidth ? 0 : null,
      content: Align(
        alignment: AlignmentDirectional.center,
        heightFactor: 1.0,
        child: Container(
          width: width, // C'est ici que ta largeur s'applique sans bloquer le margin !
          padding: hasCustomWidth
              ? const EdgeInsets.symmetric(horizontal: AppSpacing.s15, vertical: AppSpacing.s12)
              : EdgeInsets.zero,
          decoration: hasCustomWidth
              ? BoxDecoration(
                  color: isDark ? AppColors.greyF1F1F1 : AppColors.grey333333,
                  borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                )
              : null,
          // Hauteur fixe : tous les messages font la même hauteur, avec ou sans action (« Ouvrir »...),
          // y compris avec le nouveau design (dont le TextButton est plus haut que le texte).
          child: SizedBox(
            height: _kBottomMessageContentHeight,
            child: Row(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: isDark ? AppColors.black : AppColors.white,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (action != null)
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, _kBottomMessageContentHeight),
                      maximumSize: const Size(double.infinity, _kBottomMessageContentHeight),
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () {
                      action.onPressed();
                      messenger.hideCurrentSnackBar();
                    },
                    child: Text(
                      action.label,
                      style: TextStyle(
                        color: action.textColor ?? Theme.of(snackBarContext).primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showBottomMessage(String message) {
  showBottomMessageWithAction(message, null);
}

Future<void> showErrorDialog(BuildContext context, String title, String message) {
  return showAppDialog(
    context: context,
    titleText: title,
    contentText: message,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n(context: context).action_ok
      ),
    ],
  );
}
