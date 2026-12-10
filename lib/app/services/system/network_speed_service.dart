import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:everary/core/utils/network_utils.dart';

/// Mesure rapide du débit réseau (en Mbit/s) en téléchargeant un petit échantillon
/// (premiers octets d'un fichier, via l'en-tête HTTP Range).
///
/// - Le résultat est mis en cache quelques minutes : on ne re-mesure pas à chaque vidéo.
/// - Si deux appelants mesurent en même temps, ils partagent la même mesure.
/// - Renvoie `null` si la mesure est impossible (web, hors-ligne, timeout...) :
///   l'appelant doit alors garder son comportement par défaut.
class NetworkSpeedService {
  static final NetworkSpeedService _instance = NetworkSpeedService._();
  factory NetworkSpeedService() => _instance;
  NetworkSpeedService._();

  static const int _sampleBytes = 256 * 1024;      // 256 Ko suffisent pour estimer le débit
  static const int _minValidBytes = 48 * 1024;     // en dessous, la mesure n'est pas fiable
  static const Duration _validity = Duration(minutes: 2);
  static const Duration _timeout = Duration(seconds: 6);

  double? _lastMbps;
  DateTime? _lastAt;
  Future<double?>? _inFlight;

  /// Dernier débit connu (Mbit/s), même ancien. null si jamais mesuré.
  double? get lastKnownMbps => _lastMbps;

  bool get _hasFreshValue =>
      _lastMbps != null && _lastAt != null && DateTime.now().difference(_lastAt!) < _validity;

  /// Débit estimé en Mbit/s à partir de [url] (un fichier distant quelconque).
  Future<double?> measure(String url, {bool forceRefresh = false}) {
    if (kIsWeb) return Future.value(null);
    if (isNetworkBlockedByOfflineMode) return Future.value(null);
    if (!forceRefresh && _hasFreshValue) return Future.value(_lastMbps);

    return _inFlight ??= _measure(url).whenComplete(() => _inFlight = null);
  }

  Future<double?> _measure(String url) async {
    final HttpClient client = HttpClient()..connectionTimeout = const Duration(seconds: 4);

    try {
      final HttpClientRequest request = await client.getUrl(Uri.parse(Uri.encodeFull(url))).timeout(_timeout);
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=0-${_sampleBytes - 1}');

      final HttpClientResponse response = await request.close().timeout(_timeout);
      if (response.statusCode >= 400) return null;

      // On chronomètre à partir de la réponse (la latence de connexion n'est pas du débit).
      final Stopwatch watch = Stopwatch()..start();
      int received = 0;

      await for (final List<int> chunk in response.timeout(_timeout)) {
        received += chunk.length;
        if (received >= _sampleBytes) break;
      }
      watch.stop();

      if (received < _minValidBytes) return null;

      final double seconds = watch.elapsedMicroseconds / 1000000.0;
      if (seconds <= 0) return null;

      final double mbps = (received * 8) / seconds / 1000000.0;
      _lastMbps = mbps;
      _lastAt = DateTime.now();
      return mbps;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
