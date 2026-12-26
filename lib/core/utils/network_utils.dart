
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// Durée de l'accord « Juste cette fois » du mode hors ligne : FIXE (jamais prolongée).
/// Elle couvre seulement les vérifications enchaînées d'une même action
/// (dialog puis requête), pas le reste de l'application.
const Duration _offlineModeGrace = Duration(seconds: 8);

/// Après l'acceptation d'un contenu en ligne (document, extrait, article, sous-titres…),
/// ses images peuvent être téléchargées pendant ce délai. Les images n'ont jamais de dialog.
const Duration _offlineImagesGrace = Duration(seconds: 90);

/// Anti-doublon : un même geste de l'utilisateur traverse souvent 2 vérifications
/// (ex. menu puis lecteur). Pendant ce très court délai suivant un « oui », le dialog
/// n'est pas répété. Passé ce délai, TOUTE nouvelle action redemande systématiquement.
const Duration _offlineDialogDedupe = Duration(seconds: 3);

DateTime? _offlineDialogDedupeUntil;
DateTime? _offlineModeAllowedUntil;
DateTime? _offlineImagesAllowedUntil;

/// Nombre de pages « en ligne » ouvertes (document, menu de publication, livre biblique…).
/// L'utilisateur a déjà accepté d'y utiliser Internet : tant qu'une de ces pages est
/// ouverte, ses requêtes (versets, images, liens, médias…) passent sans redemander.
/// Aucun chrono : la session suit la durée de vie de la page.
int _onlineSessions = 0;

/// À appeler dans `initState` d'une page ouverte en ligne (après l'accord de l'utilisateur).
void enterOnlineSession() => _onlineSessions++;

/// À appeler une seule fois, quand la page se ferme (ou ne lit plus en ligne).
void leaveOnlineSession() {
  if (_onlineSessions > 0) _onlineSessions--;
}

bool get _isOfflineModeGraceActive {
  if (_onlineSessions > 0) return true;
  final until = _offlineModeAllowedUntil;
  return until != null && DateTime.now().isBefore(until);
}

bool get _isOfflineImagesGraceActive {
  final until = _offlineImagesAllowedUntil;
  return until != null && DateTime.now().isBefore(until);
}

/// Levée quand une requête réseau est refusée parce que le mode hors ligne est activé.
class OfflineModeException implements Exception {
  const OfflineModeException();

  @override
  String toString() => 'OfflineModeException: accès à Internet désactivé (mode hors ligne)';
}

/// `true` si le mode hors ligne interdit actuellement toute requête réseau.
bool get isNetworkBlockedByOfflineMode => EverarySettings().offlineMode && !_isOfflineModeGraceActive;

/// Garde-fou central appelé AVANT toute requête réseau (Dio, http, téléchargements, cloud…).
/// Lève une [OfflineModeException] si le mode hors ligne est actif et qu'aucun accord
/// ponctuel n'est en cours. L'accord n'est jamais prolongé par les requêtes autorisées.
/// Pour une image ([image] = true), l'accord de contenu en ligne suffit aussi.
void ensureNetworkAllowed({bool image = false}) {
  if (!EverarySettings().offlineMode) return;
  if (_isOfflineModeGraceActive) return;
  if (image && _isOfflineImagesGraceActive) return;
  throw const OfflineModeException();
}

/// Client HTTP qui applique le mode hors ligne. À fournir aux bibliothèques qui font leurs
/// propres requêtes (ex. Supabase) : la requête est refusée avant de partir.
class OfflineGuardClient extends http.BaseClient {
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    ensureNetworkAllowed(); // lève OfflineModeException en mode hors ligne
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}

/// Vérifie qu'une connexion réseau est utilisable pour l'action demandée.
///
/// - Sans [context] (appel « silencieux » : arrière-plan, mises à jour, état de l'UI) :
///   aucun dialog n'est affiché. En mode hors ligne, la réponse est `false` sauf si
///   l'utilisateur vient d'autoriser une connexion ponctuelle.
/// - Avec [context] : affiche les dialogs adaptés (pas de connexion, mode hors ligne,
///   données cellulaires selon [type] = 'download' | 'stream').
/// Type de connexion du système. Certains Linux ne savent pas répondre (pas de NetworkManager) : on suppose
/// alors le réseau présent, et ce sont les requêtes qui échoueront, au lieu d'un chargement sans fin.
Future<List<ConnectivityResult>> currentConnectivity() async {
  try {
    return await Connectivity().checkConnectivity().timeout(const Duration(seconds: 3));
  } catch (_) {
    return const [ConnectivityResult.other];
  }
}

Future<bool> hasInternetConnection({BuildContext? context, String? type}) async {
  // Mode hors ligne : aucune activité réseau sans accord explicite de l'utilisateur
  if (EverarySettings().offlineMode && context == null && !_isOfflineModeGraceActive) {
    return false;
  }

  final List<ConnectivityResult> connectivityResult = await currentConnectivity();
  if (connectivityResult.contains(ConnectivityResult.none)) {
    if(context != null && context.mounted) {
      showNoConnectionDialog(context);
    }
    return false;
  }

  final bool dedupe = _onlineSessions > 0 ||
      (_offlineDialogDedupeUntil != null && DateTime.now().isBefore(_offlineDialogDedupeUntil!));
  if (EverarySettings().offlineMode && context != null && !dedupe) {
    if (!context.mounted) return false;
    final bool result = await showOfflineModeDialog(context) ?? false;
    if (!result) return false;
    // « Juste cette fois » : on mémorise l'accord pour les vérifications qui suivent
    final now = DateTime.now();
    _offlineDialogDedupeUntil = now.add(_offlineDialogDedupe);
    _offlineModeAllowedUntil = now.add(_offlineModeGrace);
    _offlineImagesAllowedUntil = now.add(_offlineImagesGrace);
  }

  if (connectivityResult.contains(ConnectivityResult.mobile)) {
    if(context != null && context.mounted && type == 'download' && !EverarySettings().downloadUsingCellularData) {
      return (await showDownloadCellularConnectionDialog(context) ?? false);
    }
    else if(context != null && context.mounted && type == 'stream' && !EverarySettings().streamUsingCellularData) {
      return (await showStreamCellularConnectionDialog(context) ?? false);
    }
    return true;
  }
  else {
    return true;
  }
}
