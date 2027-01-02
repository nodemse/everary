
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_theme.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class LoadingWidget extends StatefulWidget {
  const LoadingWidget({super.key});

  @override
  State<LoadingWidget> createState() => LoadingWidgetState();
}

// J'ai enlevé le "_" devant LoadingWidgetState pour que ta GlobalKey 
// puisse accéder à la méthode loadingFinish() depuis l'extérieur.
class LoadingWidgetState extends State<LoadingWidget> {
  bool isLoadingPage = true;

  /// Le voile s'efface en fondu une fois la page prête, puis disparaît.
  bool _gone = false;

  void loadingFinish() {
    if (mounted && isLoadingPage) {
      setState(() {
        isLoadingPage = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return const SizedBox.shrink();

    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !isLoadingPage,
        child: AnimatedOpacity(
          opacity: isLoadingPage ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          onEnd: () {
            if (mounted && !isLoadingPage) setState(() => _gone = true);
          },
          child: Container(
            color: AppTheme.getWebviewBackgroundColor(Theme.of(context).brightness == Brightness.dark),
            child: const _StaticSpinner(),
          ),
        ),
      ),
    );
  }
}

/// Widget interne isolé pour l'animation
/// Le but est de sortir le composant animé du cycle de vie du parent
class _StaticSpinner extends StatelessWidget {
  const _StaticSpinner();

  @override
  Widget build(BuildContext context) => const Center(child: JwSpinner());
}
