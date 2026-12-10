
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_theme.dart';

class LoadingWidget extends StatefulWidget {
  const LoadingWidget({super.key});

  @override
  State<LoadingWidget> createState() => LoadingWidgetState();
}

// J'ai enlevé le "_" devant LoadingWidgetState pour que ta GlobalKey 
// puisse accéder à la méthode loadingFinish() depuis l'extérieur.
class LoadingWidgetState extends State<LoadingWidget> {
  bool isLoadingPage = true;

  void loadingFinish() {
    if (mounted && isLoadingPage) {
      setState(() {
        isLoadingPage = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Si fini, on retourne un widget vide immédiatement
    if (!isLoadingPage) {
      return const SizedBox.shrink();
    }

    return Positioned.fill(
      child: Container(
        color: AppTheme.getWebviewBackgroundColor(Theme.of(context).brightness == Brightness.dark),
        child: const _StaticSpinner(),
      ),
    );
  }
}

/// Widget interne isolé pour l'animation
/// Le but est de sortir le composant animé du cycle de vie du parent
class _StaticSpinner extends StatelessWidget {
  const _StaticSpinner();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 45,
        height: 45,
        child: RepaintBoundary(
          // adaptive() utilise UIActivityIndicatorView sur iOS (très fluide)
          // et le CircularProgressIndicator standard sur Android.
          child: CircularProgressIndicator.adaptive(
            strokeWidth: 5,
            // On récupère la couleur du thème via le contexte de l'enfant
            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
          ),
        ),
      ),
    );
  }
}
