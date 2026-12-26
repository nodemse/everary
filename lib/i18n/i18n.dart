import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/i18n/localization.dart';

/// Textes chargés par la tâche d'arrière-plan, où aucune page n'existe.
AppLocalizations? i18nBackground;

AppLocalizations i18n({BuildContext? context}) {
  context ??= GlobalKeyService.mainPageKey.currentState?.context;
  if (context == null) return i18nBackground!;
  return AppLocalizations.of(context)!;
}

// Classe de service (sans widget)
class LocalizationService {
  // Note: Ceci doit être un Future car le chargement est asynchrone
  static Future<AppLocalizations> getLocalizationsFor(Locale locale) async {
    // Appelle directement le délégué pour charger la locale souhaitée
    return AppLocalizations.delegate.load(locale);
  }
}

// Exemple : Utilisation dans une classe de service/modèle
Future<AppLocalizations> i18nLocale(Locale locale) {
  return AppLocalizations.delegate.load(locale);
}
