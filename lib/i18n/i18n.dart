import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/i18n/localization.dart';

AppLocalizations i18n({BuildContext? context}) {
  context ??= GlobalKeyService.mainPageKey.currentState!.context;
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
