import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Événement du calendrier JW Hub (assemblée, visite, Mémorial...).
class JwHubEvent {
  final String type;
  final String title;
  final String location;
  final DateTime start;
  final DateTime end;
  final bool isAllDay;

  const JwHubEvent({
    required this.type,
    required this.title,
    required this.location,
    required this.start,
    required this.end,
    required this.isAllDay,
  });

  static const Map<String, String> _labels = {
    'circuitOverseerCongregationVisit': 'Visite du responsable de circonscription',
    'circuitAssemblyBranchRepresentative': 'Assemblée de circonscription (Filiale)',
    'circuitAssemblyCircuitOverseer': 'Assemblée de circonscription (RC)',
    'memorial': 'Mémorial',
    'convention': 'Assemblée régionale',
    'regionalConvention': 'Assemblée régionale',
    'designConstructionEvent': 'Construction / Rénovation',
  };

  String get label => _labels[type] ?? type;

  bool get isCircuitAssemblyBr => type == 'circuitAssemblyBranchRepresentative';
  bool get isCircuitAssemblyCo => type == 'circuitAssemblyCircuitOverseer';
  bool get isConvention => type == 'convention' || type == 'regionalConvention';

  /// Assemblée : le programme remplace les réunions de la semaine.
  bool get isAssembly => isCircuitAssemblyBr || isCircuitAssemblyCo || isConvention;

  /// Vrai si l'événement touche la semaine (lundi → dimanche) de [date].
  bool isInWeekOf(DateTime date) {
    final monday = DateTime(date.year, date.month, date.day - (date.weekday - 1));
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    return start.isBefore(nextMonday) && !end.isBefore(monday);
  }

  static JwHubEvent? fromJson(Map<String, dynamic> json) {
    final start = DateTime.tryParse(json['startDateTime']?.toString() ?? '')?.toLocal();
    if (start == null) return null;
    return JwHubEvent(
      type: json['type']?.toString() ?? '',
      title: (json['title'] ?? json['details'] ?? '').toString(),
      location: json['location']?.toString() ?? '',
      start: start,
      end: DateTime.tryParse(json['endDateTime']?.toString() ?? '')?.toLocal() ?? start,
      isAllDay: json['isAllDay'] == true,
    );
  }
}

/// Compte JW Hub : dernières données lues, gardées chiffrées sur l'appareil.
///
/// La session elle-même (cookies) reste dans la WebView : ni le mot de passe ni
/// les cookies ne passent par le code Dart.
class JwHubService extends ChangeNotifier {
  static final JwHubService instance = JwHubService._();

  JwHubService._() {
    _load();
  }

  static const String _storageKey = 'jwhub_account';
  static const Duration _staleAfter = Duration(hours: 6);
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  Map<String, dynamic>? _data;

  bool get isConnected => _data != null;

  DateTime? get syncedAt => DateTime.tryParse(_data?['syncedAt']?.toString() ?? '');

  bool get isStale {
    final date = syncedAt;
    return isConnected && (date == null || DateTime.now().difference(date) > _staleAfter);
  }

  /// Dernière actualisation silencieuse échouée : la session doit être rouverte.
  bool get needsLogin => _needsLogin;
  bool _needsLogin = false;

  void markNeedsLogin() {
    _needsLogin = true;
    notifyListeners();
  }

  Future<void> _load() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw == null) return;
      _data = jsonDecode(raw) as Map<String, dynamic>;
      notifyListeners();
    } catch (e) {
      debugPrint('JW Hub : lecture du compte impossible ($e)');
    }
  }

  /// Enregistre la réponse des API récupérée par la WebView.
  Future<void> save(Map<String, dynamic> payload) async {
    // Une API secondaire en échec ne doit pas effacer ce qu'on avait déjà
    final data = <String, dynamic>{
      'whoami': payload['whoami'],
      'overview': payload['overview'] ?? _data?['overview'],
      'events': payload['events'] ?? _data?['events'],
      'access': payload['access'] ?? _data?['access'],
      'syncedAt': DateTime.now().toIso8601String(),
      'photoPath': _data?['photoPath'],
    };
    _data = data;
    _needsLogin = false;
    data['photoPath'] = await _downloadPhoto() ?? data['photoPath'];
    try {
      await _storage.write(key: _storageKey, value: jsonEncode(data));
    } catch (e) {
      debugPrint('JW Hub : enregistrement impossible ($e)');
    }
    notifyListeners();
  }

  Future<void> disconnect() async {
    final photo = photoFile;
    _data = null;
    _needsLogin = false;
    notifyListeners();
    await _storage.delete(key: _storageKey);
    if (photo != null) await photo.delete();
  }

  /// La photo est une URL signée et temporaire : on la télécharge pour la garder.
  Future<String?> _downloadPhoto() async {
    final url = (_person['primaryPhotoUrl']?.toString() ?? _claim('profile-photo-url')).replaceAll('&amp;', '&');
    if (url.isEmpty) return null;
    try {
      final directory = await getApplicationSupportDirectory();
      // Nom daté : sinon Flutter continue d'afficher l'ancienne image en cache
      final path = p.join(directory.path, 'jwhub_photo_${DateTime.now().millisecondsSinceEpoch}');
      await Dio().download(url, path);
      final previous = photoFile;
      if (previous != null) await previous.delete();
      return path;
    } catch (e) {
      debugPrint('JW Hub : photo non téléchargée ($e)');
      return null;
    }
  }

  // ─── Lecture des données ──────────────────────────────────────────────────

  File? get photoFile {
    final path = _data?['photoPath']?.toString();
    if (path == null) return null;
    final file = File(path);
    return file.existsSync() ? file : null;
  }

  Map<String, dynamic> get _overview => _map(_data?['overview']);
  Map<String, dynamic> get _person => _map(_overview['person']);

  static Map<String, dynamic> _map(dynamic value) => value is Map ? value.cast<String, dynamic>() : const {};

  static List<Map<String, dynamic>> _maps(dynamic value) =>
      value is List ? value.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];

  static List<String> _strings(dynamic value) =>
      value is List ? value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() : const [];

  List<String> _claims(String type) => [
        for (final claim in _maps(_map(_data?['whoami'])['claims']))
          if (claim['type'] == type) claim['value']?.toString() ?? '',
      ];

  String _claim(String type) => _claims(type).firstOrNull ?? '';

  String get displayName {
    final legal = _map(_person['legalName']);
    final name = '${legal['firstName'] ?? ''} ${legal['lastName'] ?? ''}'.trim();
    if (name.isNotEmpty) return name;
    return _map(_data?['whoami'])['displayName']?.toString() ?? _claim('displayname');
  }

  String get congregationName {
    final congregation = _map(_person['congregation']);
    final name = congregation['name']?.toString() ?? '';
    if (name.isEmpty) return _claim('congregation-name');
    final number = congregation['number']?.toString() ?? '';
    return number.isEmpty ? name : '$name ($number)';
  }

  static const Map<String, String> _roleLabels = {
    'ministerial-servant': 'Assistant ministériel',
    'ministerialServant': 'Assistant ministériel',
    'elder': 'Ancien',
    'publisher': 'Proclamateur',
    'pioneer': 'Pionnier',
    'applicant': 'Candidat',
    'construction-volunteer': 'Volontaire construction',
  };

  List<String> get roles {
    final guid = _claim('congregation-guid');
    final spiritual = _person['spiritualStatus']?.toString() ?? '';
    return {
      if (_person['isRegularPioneer'] == true) 'Pionnier permanent',
      if (spiritual.isNotEmpty) _roleLabels[spiritual] ?? spiritual,
      for (final role in [..._strings(_map(_data?['whoami'])['roles']), if (guid.isNotEmpty) ..._claims('cong:$guid:role')])
        _roleLabels[role] ?? role,
    }.toList();
  }

  String get identificationNumber => _person['identificationNumber']?.toString() ?? '';

  List<String> get emails => {
        ..._strings(_person['emails']),
        ..._claims('http://schemas.xmlsoap.org/ws/2005/05/identity/claims/emailaddress'),
      }.toList();

  List<String> get phones => [..._strings(_person['mobiles']), ..._strings(_person['phones'])];

  List<String> get addresses => [
        for (final address in _maps(_person['addresses']))
          if (address['formattedAddress'] != null) address['formattedAddress'].toString(),
      ];

  static const Map<String, String> _proficiencyLabels = {
    'native': 'Langue maternelle',
    'goodCommand': 'Bonne maîtrise',
    'workingKnowledge': 'Connaissance pratique',
    'limitedCommand': 'Notions',
  };

  List<String> get languages {
    final names = {for (final l in _maps(_overview['languages'])) l['languageGuid']: l['name']?.toString()};
    return [
      for (final l in _maps(_person['languages']))
        [
          names[l['languageGuid']] ?? 'Langue',
          _proficiencyLabels[l['speakingProficiency']] ?? l['speakingProficiency']?.toString() ?? '',
        ].where((e) => e.isNotEmpty).join(' · '),
    ];
  }

  /// Domaines auxquels le compte a accès : (nom, type).
  List<(String, String)> get domains => [
        for (final d in _maps(_map(_data?['access'])['domains']))
          (d['domainName']?.toString() ?? '', d['domainTypeName']?.toString() ?? ''),
      ];

  List<JwHubEvent> get events =>
      _maps(_data?['events']).map(JwHubEvent.fromJson).nonNulls.toList()..sort((a, b) => a.start.compareTo(b.start));

  List<JwHubEvent> get upcomingEvents {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return events.where((e) => !e.end.isBefore(today)).toList();
  }

  JwHubEvent? assemblyInWeekOf(DateTime date) => events.where((e) => e.isAssembly && e.isInWeekOf(date)).firstOrNull;
}
