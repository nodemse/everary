import 'package:everary/data/repositories/person_repository.dart';
import 'dart:convert';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/features/search/models/suggestion.dart';

/// Résultat complet d'une récupération de détails (API) d'une assemblée.
class CongregationDetails {
  final Congregation congregation;
  final String? phoneNumber;
  final List<dynamic> groupMeetings;

  const CongregationDetails({
    required this.congregation,
    this.phoneNumber,
    this.groupMeetings = const [],
  });
}

/// Service centralisant la logique métier des assemblées locales :
/// recherche API, récupération des détails, persistance et mise à jour.
///
/// Aucune dépendance à un `State` ou à un `BuildContext` : utilisable depuis
/// n'importe quelle page ou boîte de dialogue.
class CongregationService {
  CongregationService._();

  // ---------------------------------------------------------------------------
  // API
  // ---------------------------------------------------------------------------

  /// Recherche basique (GUID + nom) pour alimenter une liste de suggestions.
  /// Retourne une liste vide si la requête est vide ou en cas d'erreur.
  static Future<List<SuggestionItem>> fetchSuggestions(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      final url = JwApi.getCongregationsUri(congregationName: query);
      final response = await JwApi.httpGetUri(url);

      if (response.statusCode == 200 && response.data is List) {
        final List<dynamic> list = response.data;

        return list.map((item) {
          return SuggestionItem(
            type: 'congregation',
            query: item['congregationGuid'],
            title: item['formattedName'],
            icon: JwIcons.kingdom_hall,
          );
        }).toList();
      }
    } catch (e) {
      debugPrint('Erreur lors de la recherche de suggestions : $e');
    }
    return [];
  }

  /// Récupère les détails complets (horaires, adresse, coordonnées, groupes)
  /// d'une assemblée via son GUID. Retourne `null` en cas d'échec.
  static Future<CongregationDetails?> fetchDetails(String guid) async {
    try {
      final url = JwApi.getMeetingsSearchUri(meetingLocationEventGuid: guid);
      final response = await JwApi.httpGetUri(url);

      if (response.statusCode == 200 && response.data['items'] is List) {
        final List<dynamic> items = response.data['items'];
        if (items.isNotEmpty) {
          final firstItem = items.first;
          final latitude = firstItem['latitude'];
          final longitude = firstItem['longitude'];

          final List<dynamic> meetings = firstItem['congregationMeetings'] ?? [];
          final details = meetings.firstWhereOrNull((m) => m['id'] == guid);

          if (details != null) {
            final cleanAddress =
                (details['address'] as String?)?.replaceAll('\r\n', ' ').trim() ?? '';
            String cleanTime(String? time) =>
                (time != null && time.length >= 5) ? time.substring(0, 5) : '00:00';

            final model = Congregation.fromMap({
              'Guid': details['id'],
              'Name': details['name'],
              'Address': cleanAddress,
              'LanguageCode': details['languageGuid'],
              'Latitude': latitude,
              'Longitude': longitude,
              'WeekendWeekday': details['weekendMeetingDay'],
              'WeekendTime': cleanTime(details['weekendMeetingTime']),
              'MidweekWeekday': details['midweekMeetingDay'],
              'MidweekTime': cleanTime(details['midweekMeetingTime']),
            });

            return CongregationDetails(
              congregation: model,
              phoneNumber: details['phoneNumber'],
              groupMeetings: details['groupMeetings'] ?? [],
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Erreur lors de la récupération des détails : $e');
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Mon assemblée
  // ---------------------------------------------------------------------------

  static const String _hubCacheKey = 'jwhub_congregation';
  static const Duration _hubCacheAge = Duration(days: 7);

  /// Les assemblées enregistrées ; s'il n'y en a aucune, celle du compte JW Hub connecté
  /// (non enregistrée : elle disparaît à la déconnexion ou dès qu'on en ajoute une).
  static Future<List<Congregation>> getMine() async {
    final saved = await UserdataDatabase().getCongregations();
    if (saved.isNotEmpty) return saved;
    final hub = await _fromJwHub();
    return [?hub];
  }

  static const _selectedKey = 'selected_congregation';

  /// Change à chaque choix d'assemblée : les horaires affichés se rechargent.
  static final ValueNotifier<int> selection = ValueNotifier(0);

  /// Assemblée choisie dans Culte (appui long) : ses horaires servent partout. Le choix vaut tant que
  /// « mon assemblée » du profil ne change pas.
  static Future<void> select(Congregation congregation) async {
    int? mine;
    try {
      mine = (await PersonRepository().getOrCreateMePerson()).congregationId;
    } catch (_) {}
    await AppSharedPreferences().sharedPreferences.setStringList(_selectedKey, [congregation.guid, '$mine']);
    selection.value++;
  }

  /// L'assemblée choisie, sinon « mon assemblée » (celle de mon profil), sinon la première de la liste.
  static Future<Congregation?> preferred([List<Congregation>? mine]) async {
    final congregations = mine ?? await getMine();
    if (congregations.length < 2) return congregations.firstOrNull;
    try {
      final me = await PersonRepository().getOrCreateMePerson();
      final selected = AppSharedPreferences().sharedPreferences.getStringList(_selectedKey);
      if (selected != null && selected.length == 2 && selected[1] == '${me.congregationId}') {
        final chosen = congregations.firstWhereOrNull((c) => c.guid == selected[0]);
        if (chosen != null) return chosen;
      }
      if (me.congregationId != null) {
        // getCongregationsRaw() ne renvoie pas la colonne Guid : lecture directe de la table
        final rows = await UserdataDatabase().database.query(
          'Congregation',
          columns: ['Guid'],
          where: 'CongregationId = ?',
          whereArgs: [me.congregationId],
          limit: 1,
        );
        final found = congregations.firstWhereOrNull((c) => c.guid == rows.firstOrNull?['Guid']);
        if (found != null) return found;
      }
    } catch (_) {}
    return congregations.first;
  }

  static Future<Congregation?> _fromJwHub() async {
    try {
      final account = JwHubService.instance;
      await account.ready;
      if (!account.isConnected) return null;
      final guid = account.congregationGuid;
      final name = account.congregationShortName;
      final owner = guid.isNotEmpty ? guid : name;
      if (owner.isEmpty) return null;

      final preferences = AppSharedPreferences().sharedPreferences;
      Congregation? cached;
      final raw = preferences.getString(_hubCacheKey);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        if (map['Owner'] == owner) {
          cached = Congregation.fromMap(map);
          final date = DateTime.tryParse('${map['Date']}');
          if (date != null && DateTime.now().difference(date) < _hubCacheAge) return cached;
        }
      }

      var details = guid.isEmpty ? null : await fetchDetails(guid);
      if (details == null && name.isNotEmpty) {
        // Identifiant inconnu de la recherche publique : recherche par le nom (sans ambiguïté)
        final found = await fetchSuggestions(name);
        final exact = found.where((s) => s.title.toLowerCase().startsWith(name.toLowerCase())).toList();
        final match = found.length == 1 ? found.first : (exact.length == 1 ? exact.first : null);
        if (match != null) details = await fetchDetails('${match.query}');
      }
      if (details == null) return cached;

      await preferences.setString(
        _hubCacheKey,
        jsonEncode({...details.congregation.toMap(), 'Owner': owner, 'Date': DateTime.now().toIso8601String()}),
      );
      return details.congregation;
    } catch (e) {
      debugPrint('Assemblée JW Hub indisponible : $e');
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Persistance locale
  // ---------------------------------------------------------------------------

  /// `true` si l'assemblée est déjà enregistrée en base locale.
  static Future<bool> isFavorite(String guid) async {
    try {
      final saved = await UserdataDatabase().getCongregations();
      return saved.any((c) => c.guid == guid);
    } catch (e) {
      debugPrint('Erreur lors de la vérification des favoris : $e');
      return false;
    }
  }

  /// Enregistre l'assemblée en base locale et notifie le workship.
  /// Retourne `true` en cas de succès.
  static Future<bool> saveToDatabase(Congregation congregation) async {
    try {
      await UserdataDatabase().insertCongregation(congregation);
      GlobalKeyService.workShipKey.currentState?.fetchFirstCongregation();
      return true;
    } catch (e) {
      debugPrint('Erreur lors de l\'enregistrement en BDD : $e');
      return false;
    }
  }

  /// Persiste localement les modifications d'une assemblée déjà enregistrée
  /// (ex. édition manuelle du nom ou de l'adresse). Retourne `true` si OK.
  static Future<bool> saveLocalChanges(Congregation congregation) async {
    try {
      await UserdataDatabase().updateCongregation(congregation.guid, congregation);
      return true;
    } catch (e) {
      debugPrint('Erreur lors de la modification locale : $e');
      return false;
    }
  }

  /// Supprime l'assemblée de la base locale. Retourne `true` si OK.
  static Future<bool> deleteFromDatabase(Congregation congregation) async {
    try {
      await UserdataDatabase().deleteCongregation(congregation.guid);
      return true;
    } catch (e) {
      debugPrint('Erreur lors de la suppression : $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Mise à jour depuis l'API
  // ---------------------------------------------------------------------------

  /// Rafraîchit une assemblée existante à partir de son GUID.
  /// Retourne le modèle mis à jour, ou `null` si la mise à jour a échoué.
  static Future<Congregation?> updateCongregation(Congregation congregation) async {
    final details = await fetchDetails(congregation.guid);
    if (details == null) return null;

    try {
      final updated = details.congregation;
      await UserdataDatabase().updateCongregation(congregation.guid, updated);
      debugPrint('Congrégation ${congregation.name} actualisée.');
      return updated;
    } catch (e) {
      debugPrint('Erreur lors de la mise à jour : $e');
      return null;
    }
  }

  /// Met à jour toutes les assemblées de la liste (séquentiellement).
  /// Retourne une liste de même taille et même ordre : le modèle mis à jour
  /// quand la mise à jour a réussi, l'original sinon.
  static Future<List<Congregation>> updateAllCongregations(
      List<Congregation> congregations) async {
    final result = <Congregation>[];
    for (final congregation in List<Congregation>.of(congregations)) {
      result.add(await updateCongregation(congregation) ?? congregation);
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Formatage (partagé entre la liste et le dialog de détails)
  // ---------------------------------------------------------------------------

  /// Nom du jour localisé (1 = lundi … 7 = dimanche).
  static String localizedWeekday(int weekday) {
    final now = DateTime.now();
    final date = now.add(Duration(days: weekday - now.weekday));
    return DateFormat.EEEE(getSafeLocale()).format(date);
  }

  /// Heure "HH:mm" formatée selon la locale, ou `--:--` si absente.
  static String formatTime(String? rawTime) {
    if (rawTime == null || rawTime.isEmpty) return '--:--';
    try {
      final parsed = DateFormat('HH:mm').parse(rawTime);
      return DateFormat('HH:mm', getSafeLocale()).format(parsed);
    } catch (_) {
      return rawTime;
    }
  }
}