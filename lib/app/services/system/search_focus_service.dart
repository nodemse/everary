// lib/app/services/system/search_focus_service.dart
import 'package:flutter/foundation.dart';

/// Demande de focus sur la barre de recherche de la page d'accueil (Ctrl + F).
/// Incrémenté à chaque demande ; la barre de recherche l'écoute.
class SearchFocusService {
  SearchFocusService._();

  static final ValueNotifier<int> requests = ValueNotifier<int>(0);

  static void request() => requests.value++;
}