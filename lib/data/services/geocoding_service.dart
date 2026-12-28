import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/everary/sensitive_fields.dart';

typedef Coordinates = (double, double);

/// Formes successives d'une adresse à essayer : telle quelle sur une ligne, puis sans les compléments
/// (bâtiment, étage, appartement, « chez »…) qu'OpenStreetMap ne connaît pas.
List<String> addressVariants(String address) {
  final parts = [
    for (final part in address.split(RegExp(r'[\n\r,;]+')))
      if (part.trim().isNotEmpty) part.trim(),
  ];
  if (parts.isEmpty) return const [];
  final complement = RegExp(
    r'^(b[âa]t(iment)?\b|[ée]tage\b|app(t|artement)?\b|porte\b|chez\b|esc(alier)?\b|r[ée]s(idence)?\b|bp\b|c/o\b|\d+(er|e|ème)\s+[ée]tage)',
    caseSensitive: false,
  );
  final main = parts.where((p) => !complement.hasMatch(p)).toList();
  final simple = <String>{
    parts.join(', '),
    if (main.isNotEmpty) main.join(', '),
    // La rue et la ville seulement (première et dernière parties)
    if (main.length > 2) '${main.first}, ${main.last}',
  };
  // Écritures d'une même rue : OpenStreetMap écrit « Deuxième » là où l'on saisit « 2ème » ou « 2e »
  final base = simple.last;
  final spelled = base.replaceAllMapped(RegExp(r'\b(\d{1,2})\s?(?:ère|ere|er|ème|eme|ième|ieme|e)(?![\p{L}\d])', caseSensitive: false, unicode: true), (m) {
    final n = int.parse(m[1]!);
    return n >= 1 && n <= _ordinals.length ? _ordinals[n - 1] : m[0]!;
  });
  // « 6c », « 12 bis » : le complément du numéro est souvent inconnu, puis le numéro entier
  String plainNumber(String value) => value.replaceFirstMapped(RegExp(r'^(\d+)\s?(?:bis|ter|quater|[a-h])\b', caseSensitive: false), (m) => m[1]!);
  String noNumber(String value) => value.replaceFirst(RegExp(r'^\d+\s?(?:bis|ter|quater|[a-h])?\b[\s,]*', caseSensitive: false), '');
  return {
    ...simple,
    spelled,
    plainNumber(base),
    plainNumber(spelled),
    // Au pire la rue, sans le numéro
    noNumber(spelled),
  }.where((v) => v.isNotEmpty).toList();
}

const List<String> _ordinals = [
  'Première', 'Deuxième', 'Troisième', 'Quatrième', 'Cinquième', 'Sixième', 'Septième', 'Huitième', 'Neuvième', 'Dixième',
  'Onzième', 'Douzième', 'Treizième', 'Quatorzième', 'Quinzième', 'Seizième', 'Dix-septième', 'Dix-huitième', 'Dix-neuvième', 'Vingtième',
];

/// Positions des adresses, gardées chiffrées sur l'appareil. Seules les réussites sont mémorisées :
/// une adresse introuvable ou corrigée est retentée à la prochaine ouverture.
class GeocodingService {
  GeocodingService._();
  static final GeocodingService instance = GeocodingService._();

  static const String _key = 'everary_geocode_cache';

  Map<String, dynamic>? _cache;
  /// Introuvables depuis le démarrage : pas de nouvelle requête à chaque ouverture de la carte.
  final Set<String> _failed = {};
  DateTime _lastRequest = DateTime(0);

  Map<String, dynamic> get _entries {
    if (_cache case final cache?) return cache;
    final cache = <String, dynamic>{};
    try {
      final stored = SensitiveFields.open(AppSharedPreferences().sharedPreferences.getString(_key));
      if (stored != null) cache.addAll(jsonDecode(stored) as Map<String, dynamic>);
    } catch (_) {}
    return _cache = cache;
  }

  Coordinates? cached(String address) {
    final found = _entries[address];
    return found is List ? ((found[0] as num).toDouble(), (found[1] as num).toDouble()) : null;
  }

  bool shouldSearch(String address) => address.trim().isNotEmpty && cached(address) == null && !_failed.contains(address);

  void retry() => _failed.clear();

  /// La dernière recherche n'a pas pu joindre OpenStreetMap (réseau coupé ou service refusé).
  bool unreachable = false;

  /// Coffre verrouillé : la position reste en mémoire pour cette fois, sans être écrite en clair.
  Future<void> _remember() async {
    try {
      await AppSharedPreferences().sharedPreferences.setString(_key, SensitiveFields.seal(jsonEncode(_entries))!);
    } catch (_) {}
  }

  Future<Coordinates?> search(String address) async {
    var offline = false;
    unreachable = false;
    for (final variant in addressVariants(address)) {
      // Règle d'usage d'OpenStreetMap : une recherche par seconde au plus
      final wait = const Duration(milliseconds: 1100) - DateTime.now().difference(_lastRequest);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      _lastRequest = DateTime.now();
      try {
        final response = await Dio().get<List<dynamic>>(
          'https://nominatim.openstreetmap.org/search',
          queryParameters: {'q': variant, 'format': 'json', 'limit': 1},
          // Règle d'usage de Nominatim : un nom d'application et un moyen de la contacter
          options: Options(
            headers: {'User-Agent': 'Everary (https://github.com/nodemse/everary)'},
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
          ),
        );
        final first = response.data?.firstOrNull as Map?;
        if (first == null) continue;
        final found = (double.parse('${first['lat']}'), double.parse('${first['lon']}'));
        _entries[address] = [found.$1, found.$2];
        await _remember();
        return found;
      } catch (_) {
        offline = true;
      }
    }
    unreachable = offline;
    if (!offline) _failed.add(address);
    return null;
  }
}
