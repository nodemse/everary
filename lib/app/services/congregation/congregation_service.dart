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