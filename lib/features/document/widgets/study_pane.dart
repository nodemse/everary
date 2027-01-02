import 'package:flutter/foundation.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';

const String _floatingKey = 'study_button_floating';

/// Bouton qui commande le volet d'étude : flottant (true) ou losange de la barre du haut
/// (false, comme JW Library). En écran large, le volet s'ouvre tout seul dans les deux cas.
final ValueNotifier<bool> studyButtonFloating = ValueNotifier(AppSharedPreferences().sharedPreferences.getBool(_floatingKey) ?? false);

Future<void> setStudyButtonFloating(bool value) async {
  studyButtonFloating.value = value;
  await AppSharedPreferences().sharedPreferences.setBool(_floatingKey, value);
}
