import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class JwHubApplication {
  final String title;
  final String details;
  final String status;
  final DateTime? submittedOn;
  final DateTime? expiresOn;
  final DateTime? dueDate;

  const JwHubApplication({required this.title, this.details = '', this.status = '', this.submittedOn, this.expiresOn, this.dueDate});
}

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
/// La session (cookies) est gardée par la WebView : ni le mot de passe ni les
/// cookies ne sont enregistrés par l'application (voir jwhub_api.dart).
class JwHubService extends ChangeNotifier {
  static final JwHubService instance = JwHubService._();

  JwHubService._() {
    ready = _load();
  }

  /// Terminé quand le compte enregistré a été relu.
  late final Future<void> ready;

  static const String _storageKey = 'jwhub_account';
  static const Duration _staleAfter = Duration(hours: 6);
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  Map<String, dynamic>? _data;

  bool get isConnected => _data != null;

  /// Navigateur de la Webview qui a ouvert la session.
  String? get userAgent => _data?['userAgent']?.toString();

  DateTime? get syncedAt => DateTime.tryParse(_data?['syncedAt']?.toString() ?? '');

  bool get isStale {
    final date = syncedAt;
    // Compte enregistré avant l'ajout d'une rubrique : on actualise sans attendre
    return isConnected && (date == null || !_data!.containsKey('errors') || DateTime.now().difference(date) > _staleAfter);
  }

  /// Dernière actualisation silencieuse échouée : la session doit être rouverte.
  bool get needsLogin => _needsLogin;
  bool _needsLogin = false;

  /// Cookies de session par rubrique. Ils donnent accès au compte : ne pas les journaliser.
  Map<String, String> get cookies => (_data?['cookies'] as Map?)?.cast<String, String>() ?? const {};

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
      'personal': payload['personal'] ?? _data?['personal'],
      'availability': payload['availability'] ?? _data?['availability'],
      'applications': _slimApplications(payload['applications']) ?? _data?['applications'],
      'errors': payload['errors'],
      'userAgent': payload['userAgent'] ?? _data?['userAgent'],
      'cookies': payload['cookies'] ?? _data?['cookies'],
      'syncedAt': DateTime.now().toIso8601String(),
      'photoPath': _data?['photoPath'],
      'fullPhotoPath': _data?['fullPhotoPath'],
    };
    _data = data;
    _needsLogin = false;
    final primary = _person['primaryPhotoUrl'] ?? _personal['primaryPhotoUrl'] ?? _claim('profile-photo-url');
    data['photoPath'] = await _downloadPhoto(primary.toString(), 'jwhub_photo', photoFile) ?? data['photoPath'];
    final full = _personal['fullFrontPhotoUrl']?.toString() ?? '';
    data['fullPhotoPath'] = await _downloadPhoto(full, 'jwhub_full_photo', fullPhotoFile) ?? data['fullPhotoPath'];
    try {
      await _storage.write(key: _storageKey, value: jsonEncode(data));
    } catch (e) {
      debugPrint('JW Hub : enregistrement impossible ($e)');
    }
    notifyListeners();
  }

  /// Des demandes, on ne garde que ce qui est affiché.
  static Map<String, dynamic>? _slimApplications(dynamic value) {
    if (value is! Map) return null;
    return {
      'applications': value['applications'],
      'applicationTypes': [
        for (final type in _maps(value['applicationTypes']))
          if (type['isEligible'] == true && type['isEnabledForUser'] == true)
            {
              'applicationTypeGuid': type['applicationTypeGuid'],
              'description': type['description'],
              'details': type['translatedOverviewDescription'],
              'dueDate': type['applicationDueDate'],
            },
      ],
    };
  }

  Future<void> disconnect() async {
    final photos = [photoFile, fullPhotoFile];
    _data = null;
    _needsLogin = false;
    notifyListeners();
    await _storage.delete(key: _storageKey);
    for (final photo in photos.nonNulls) {
      await photo.delete();
    }
  }

  /// Les photos sont des URL signées et temporaires : on les télécharge pour les garder.
  Future<String?> _downloadPhoto(String url, String name, File? previous) async {
    url = url.replaceAll('&amp;', '&');
    if (url.isEmpty) return null;
    try {
      final directory = await getApplicationSupportDirectory();
      // Nom daté : sinon Flutter continue d'afficher l'ancienne image en cache
      final path = p.join(directory.path, '${name}_${DateTime.now().millisecondsSinceEpoch}');
      await Dio().download(url, path);
      if (previous != null) await previous.delete();
      return path;
    } catch (e) {
      debugPrint('JW Hub : photo non téléchargée ($e)');
      return null;
    }
  }

  // ─── Lecture des données ──────────────────────────────────────────────────

  File? get photoFile => _file('photoPath');

  File? get fullPhotoFile => _file('fullPhotoPath');

  File? _file(String key) {
    final path = _data?[key]?.toString();
    if (path == null) return null;
    final file = File(path);
    return file.existsSync() ? file : null;
  }

  Map<String, dynamic> get _overview => _map(_data?['overview']);
  Map<String, dynamic> get _person => _map(_overview['person']);
  Map<String, dynamic> get _personal => _map(_data?['personal']);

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

  /// Identifiant de mon assemblée (vide si le compte ne l'indique pas).
  String get congregationGuid => _claim('congregation-guid');

  /// Nom seul, sans le numéro : pour la rechercher sur jw.org.
  String get congregationShortName => _map(_person['congregation'])['name']?.toString() ?? _claim('congregation-name');

  String get congregationName {
    final congregation = _map(_person['congregation']);
    final name = congregation['name']?.toString() ?? '';
    if (name.isEmpty) return _claim('congregation-name');
    final number = congregation['number']?.toString() ?? '';
    return number.isEmpty ? name : '$name ($number)';
  }

  /// Seulement le statut de pionnier permanent et la nomination.
  List<String> get roles {
    final guid = _claim('congregation-guid');
    final all = {
      _person['spiritualStatus']?.toString() ?? '',
      ..._strings(_map(_data?['whoami'])['roles']),
      if (guid.isNotEmpty) ..._claims('cong:$guid:role'),
    };
    return [
      if (_person['isRegularPioneer'] == true) 'Pionnier permanent',
      if (all.contains('elder'))
        'Ancien'
      else if (all.contains('ministerialServant') || all.contains('ministerial-servant'))
        'Assistant ministériel',
    ];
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

  // ─── Informations personnelles ────────────────────────────────────────────

  static DateTime? _date(dynamic value) => DateTime.tryParse(value?.toString() ?? '');

  DateTime? get birthDate => _date(_personal['birthDate']);
  DateTime? get baptismDate => _date(_personal['baptismDate']);
  DateTime? get marriageDate => _date(_personal['marriageDate']);

  static const Map<String, String> _maritalLabels = {
    'single': 'Célibataire',
    'married': 'Marié(e)',
    'widowed': 'Veuf / veuve',
    'divorced': 'Divorcé(e)',
    'separated': 'Séparé(e)',
  };

  String get maritalStatus {
    final status = _personal['maritalStatus']?.toString() ?? '';
    return _maritalLabels[status] ?? status;
  }

  String get spouseName {
    final spouse = _personal['spouse'];
    if (spouse is! Map) return spouse?.toString() ?? '';
    final legal = _map(spouse['legalName']);
    return spouse['displayName']?.toString() ?? '${legal['firstName'] ?? ''} ${legal['lastName'] ?? ''}'.trim();
  }

  Map<dynamic, String> get _countryNames =>
      {for (final country in _maps(_overview['countries'])) country['countryGuid']: country['name']?.toString() ?? ''};

  String get birthCountry => _countryNames[_person['birthCountryGuid']] ?? '';

  List<String> get nationalities => [
        for (final citizenship in _maps(_person['citizenships'])) _countryNames[citizenship['countryGuid']] ?? '',
      ].where((e) => e.isNotEmpty).toList();

  // ─── Disponibilités ───────────────────────────────────────────────────────

  Map<String, dynamic> get _availability => _map(_data?['availability']);

  bool? get constructionAvailable => _map(_availability['constructionAvailability'])['isAvailable'] as bool?;

  /// Indisponibilités à venir, jours consécutifs réunis en périodes.
  List<(DateTime, DateTime)> get unavailablePeriods {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = _strings(_map(_availability['constructionAvailability'])['unavailableDates'])
        .map(DateTime.tryParse)
        .nonNulls
        .where((day) => !day.isBefore(today))
        .toList()
      ..sort();
    final periods = <(DateTime, DateTime)>[];
    for (final day in days) {
      if (periods.isNotEmpty && DateTime(periods.last.$2.year, periods.last.$2.month, periods.last.$2.day + 1) == day) {
        periods.last = (periods.last.$1, day);
      } else {
        periods.add((day, day));
      }
    }
    return periods;
  }

  static const Map<String, String> _serviceLabels = {
    'longTermVolunteer': 'Volontaire à long terme',
    'shortTermVolunteer': 'Volontaire temporaire',
    'commuter': 'Volontaire non résident',
    'remoteVolunteer': 'Télévolontaire',
    'bethelConsultant': 'Consultant du Béthel',
    'foreignService': 'Service à l’étranger',
    'need': 'Là où le besoin est plus grand',
  };

  List<String> get serviceAvailabilities {
    final service = _map(_availability['serviceAvailability']);
    return [for (final entry in _serviceLabels.entries) if (service[entry.key] == true) entry.value];
  }

  List<(String, DateTime?, DateTime?, bool)> get eventAvailabilities => [
        for (final e in _maps(_availability['eventAvailabilities']))
          (e['name']?.toString() ?? '', _date(e['startDate']), _date(e['endDate']), e['isAvailable'] == true),
      ];

  // ─── Demandes ─────────────────────────────────────────────────────────────

  static const Map<String, String> _statusLabels = {'active': 'Active', 'expired': 'Expirée', 'draft': 'Brouillon'};

  List<JwHubApplication> get applications => [
        for (final a in _maps(_map(_data?['applications'])['applications']))
          JwHubApplication(
            title: a['applicationTypeDescription']?.toString() ?? '',
            status: _statusLabels[a['status']] ?? a['status']?.toString() ?? '',
            submittedOn: _date(a['submittedOn'])?.toLocal(),
            expiresOn: _date(a['expiresOn']),
          ),
      ];

  /// Demandes ouvertes que la personne n'a pas encore remplies.
  List<JwHubApplication> get availableApplications {
    final data = _map(_data?['applications']);
    final submitted = {for (final a in _maps(data['applications'])) a['applicationTypeGuid']};
    return [
      for (final t in _maps(data['applicationTypes']))
        if (!submitted.contains(t['applicationTypeGuid']))
          JwHubApplication(
            title: t['description']?.toString() ?? '',
            details: t['details']?.toString() ?? '',
            dueDate: _date(t['dueDate']),
          ),
    ];
  }

  static const Map<String, String> _sectionLabels = {
    'events': 'Événements',
    'access': 'Accès',
    'overview': 'Profil',
    'personal': 'Informations personnelles',
    'availability': 'Disponibilités',
    'applications': 'Demandes',
  };

  /// Rubriques illisibles à la dernière actualisation, avec la raison.
  List<String> get syncErrors => [
        for (final entry in _map(_data?['errors']).entries) '${_sectionLabels[entry.key] ?? entry.key} (${entry.value})',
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
