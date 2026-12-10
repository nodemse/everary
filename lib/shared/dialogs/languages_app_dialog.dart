import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/dialogs/language_dialog.dart';

/// Contenu du dialogue de choix de la langue de l'application.
///
/// Plus de logique propre : c'est [LanguageDialogContent] en mode
/// [kLanguageDialogTypeApp]. Ce fichier ne sert qu'à garder l'ancien nom
/// (il peut être supprimé si plus rien ne l'importe).
class LanguagesAppDialogContent extends StatelessWidget {
  const LanguagesAppDialogContent({super.key});

  @override
  Widget build(BuildContext context) => const LanguageDialogContent(type: kLanguageDialogTypeApp);
}