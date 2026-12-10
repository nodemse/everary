import 'package:material_ui/material_ui.dart';

// Remplacez par le chemin exact vers votre fichier app_dimens.dart
import 'package:everary/core/ui/app_dimens.dart';

 

class AppSafeArea extends StatelessWidget {
  final Widget child;
  final bool top;
  final bool bottom;

  const AppSafeArea({
    super.key,
    required this.child,
    this.top = true,
    this.bottom = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: top ? AppDimensions.getTopPadding() : 0.0,
        bottom: bottom ? AppDimensions.getBottomPadding() : 0.0,
      ),
      child: child,
    );
  }
}
