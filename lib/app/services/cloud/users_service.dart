import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/models/supabase_user.dart';

class UsersService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // --- RÉCUPÉRER LE PROFIL ACTUEL ---
  static Future<UserProfile?> getCurrentProfile(String userId) async {
    try {
      final data = await Supabase.instance.client
          .from('Users')
          .select()
          .eq('UserId', userId)
          .maybeSingle();

      if (data == null) return null;

      return UserProfile(
        userId: data['UserId'],
        firstName: data['FirstName'],
        lastName: data['LastName'],
        // tryParse + valeur par défaut : plus de crash si la date est mal formatée
        birthDate: DateTime.tryParse('${data['BirthDate']}') ?? DateTime(2000),
      );
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la récupération du profil', error: e);
      return null;
    }
  }

  // --- EST-CE UN ADMIN ? (flag calculé côté base par un trigger) ---
  static Future<bool> isAdmin(String userId) async {
    try {
      final data = await Supabase.instance.client
          .from('Users')
          .select('IsAdmin')
          .eq('UserId', userId)
          .maybeSingle();
      return data?['IsAdmin'] == true;
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la vérification admin', error: e);
      return false;
    }
  }

  // Échappe les caractères spéciaux de LIKE pour une comparaison exacte insensible à la casse
  String _escapeLike(String value) =>
      value.replaceAll('\\', '\\\\').replaceAll('%', '\\%').replaceAll('_', '\\_');

  // --- RECHERCHER UN UTILISATEUR EXISTANT (Identification unique) ---
  /// Cherche un utilisateur par Prénom, Nom (sans tenir compte de la casse)
  /// et Date de naissance.
  Future<Map<String, dynamic>?> findExistingUser({
    required String firstName,
    required String lastName,
    required DateTime birthDate,
  }) async {
    return await _supabase
        .from('Users')
        .select()
        .ilike('FirstName', _escapeLike(firstName))
        .ilike('LastName', _escapeLike(lastName))
        // On formate la date en YYYY-MM-DD pour la comparaison SQL
        .eq('BirthDate', birthDate.toIso8601String().split('T')[0])
        .maybeSingle();
  }

  // --- ENREGISTRER OU RÉCUPÉRER LE PROFIL ---
  Future<void> saveProfile({
    required String firstName,
    required String lastName,
    required DateTime birthDate,
  }) async {
    try {
      final String cleanFirstName = firstName.trim();
      final String cleanLastName = lastName.trim();

      // 1. VÉRIFICATION : Est-ce que cet utilisateur existe déjà ?
      final existingUser = await findExistingUser(
        firstName: cleanFirstName,
        lastName: cleanLastName,
        birthDate: birthDate,
      );

      String userId;

      if (existingUser != null) {
        // SCÉNARIO A : L'utilisateur existe déjà (Changement d'appareil)
        userId = existingUser['UserId'];
        AppLogger.logger.i('Utilisateur existant trouvé. Reconnexion automatique.');
      } else {
        // SCÉNARIO B : Nouvel utilisateur
        // (le flag IsAdmin est calculé automatiquement par le trigger SQL)
        userId = const Uuid().v4();

        await _supabase.from('Users').insert({
          'UserId': userId,
          'FirstName': cleanFirstName,
          'LastName': cleanLastName,
          'BirthDate': birthDate.toIso8601String().split('T')[0],
        });
      }

      // 2. SAUVEGARDE LOCALE (Settings & SharedPreferences)
      EverarySettings().userId = userId;
      await AppSharedPreferences().setUserId(userId);
    } catch (e) {
      AppLogger.logger.e('Erreur lors de la sauvegarde du profil', error: e);
      rethrow;
    }
  }
}
