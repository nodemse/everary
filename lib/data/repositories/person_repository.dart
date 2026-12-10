import 'package:sqflite/sqflite.dart';

import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/models/userdata/person_role.dart';
import 'package:everary/i18n/i18n.dart';

class PersonRepository {
  static final PersonRepository _instance = PersonRepository._internal();
  factory PersonRepository() => _instance;
  PersonRepository._internal();

  Database get _db => UserdataDatabase().database;

  // ---------------------------------------------------------------------
  // 2. Gestion de l'utilisateur (Profil "Me")
  // ---------------------------------------------------------------------

  /// Récupère ou crée la fiche de l'utilisateur principal (`Me = 1`)
  Future<Person> getOrCreateMePerson({String firstName = ''}) async {
    final rows = await _db.query('Person', where: 'Me = 1', limit: 1);
    if (rows.isNotEmpty) {
      return Person.fromMap(rows.first);
    }

    final me = Person(firstName: firstName, lastName: '', me: true);
    final id = await _db.insert('Person', me.toMap(includeId: false));
    return me.copyWith(personId: id);
  }

  /// Permet de modifier TOUTES mes informations personnelles (nom, baptême, téléphone, etc.)
  Future<void> updateMePerson(Person mePerson) async {
    final updatedPerson = mePerson.copyWith(me: true);
    await _db.update(
      'Person',
      updatedPerson.toMap(includeId: false),
      where: 'Me = 1 OR PersonId = ?',
      whereArgs: [mePerson.personId],
    );
  }

  // ---------------------------------------------------------------------
  // 3. Gestion générale des Personnes (CRUD)
  // ---------------------------------------------------------------------

  Future<int> insertPerson(Person person) async {
    return _db.insert('Person', person.toMap(includeId: false));
  }

  Future<void> updatePerson(Person person) async {
    await _db.update(
      'Person',
      person.toMap(includeId: false),
      where: 'PersonId = ?',
      whereArgs: [person.personId],
    );
  }

  Future<Person?> getPersonById(int personId) async {
    final rows = await _db.query('Person', where: 'PersonId = ?', whereArgs: [personId], limit: 1);
    return rows.isEmpty ? null : Person.fromMap(rows.first);
  }

  Future<void> deletePerson(int personId) async {
    await _db.transaction((txn) async {
      await txn.delete('PersonContactLink', where: 'PersonId = ?', whereArgs: [personId]);
      await txn.delete('PersonStatus', where: 'PersonId = ?', whereArgs: [personId]);
      await txn.delete('PersonRole', where: 'PersonId = ?', whereArgs: [personId]);
      await txn.delete('Person', where: 'PersonId = ?', whereArgs: [personId]);
    });
  }

  // ---------------------------------------------------------------------
  // 4. Gestion des Statuts de Prédication (Auxiliaire, Permanent, etc.)
  // ---------------------------------------------------------------------

  static Map<int, String> get statusLabels => {
        0: i18n().person_status_bible_student,
        1: i18n().person_status_unbaptized_publisher,
        2: i18n().person_status_baptized_publisher,
        3: i18n().predication_auxiliary_pioneer,
        4: i18n().predication_permanent_pioneer,
        5: i18n().predication_special_pioneer,
      };

  /// Modifie le statut de prédication avec gestion des cas particuliers :
  /// - Pionnier auxiliaire (3) : Sélection du mois de début, choix de l'objectif (30h/15h),
  ///   et option pour le maintenir jusqu'à nouvel ordre (isIndefinite).
  /// - Pionnier permanent (4) : Choix entre l'année de service en cours (avec prorata du nombre de mois restant) 
  ///   ou l'année de service suivante.
  Future<int> changeMyStatus(
    int statusType, {
    double? goalHours,
    DateTime? effectiveDate,
    bool isNextServiceYear = false, // Vrai si on s'inscrit pour l'année de service suivante
    bool isIndefinite = false,      // Vrai si le statut auxiliaire reste actif jusqu'à nouvel ordre
  }) async {
    final me = await getOrCreateMePerson();
    final now = effectiveDate ?? DateTime.now();
    DateTime startDate;
    DateTime? endDate;
    double? computedGoal = goalHours;

    if (statusType == 3) {
      // --- PIONNIER AUXILIAIRE ---
      // Début le 1er du mois sélectionné (ou mois courant par défaut)
      startDate = DateTime(now.year, now.month, 1);
      
      // Si la case n'est pas cochée pour rester auxiliaire, le statut s'arrête à la fin du mois
      if (!isIndefinite) {
        endDate = DateTime(now.year, now.month + 1, 0); // Dernier jour du mois
      }
      
      // Objectif par défaut à 30h si non précisé
      computedGoal ??= 30.0;
    } else if (statusType == 4) {
      // --- PIONNIER PERMANENT ---
      final currentStartYear = now.month >= 9 ? now.year : now.year - 1;
      final targetStartYear = isNextServiceYear ? currentStartYear + 1 : currentStartYear;
      
      if (isNextServiceYear) {
        // Début officiel au 1er septembre de la prochaine année de service
        startDate = DateTime(targetStartYear, 9, 1);
        computedGoal ??= 600.0;
      } else {
        // Année en cours : début au mois sélectionné/courant
        startDate = DateTime(now.year, now.month, 1);
        
        // Calcul du prorata si l'inscription se fait en cours d'année (ex: Octobre -> 11 mois)
        final serviceYearEnd = DateTime(currentStartYear + 1, 9, 1);
        final monthsRemaining = (serviceYearEnd.year - startDate.year) * 12 + (serviceYearEnd.month - startDate.month);
        
        // Prorata d'heures (50h/mois au lieu de 600h fixes)
        computedGoal ??= (600.0 / 12.0) * monthsRemaining;
      }
    } else {
      startDate = now;
    }

    final startDateStr = startDate.toIso8601String().split('T').first;
    final endDateStr = endDate?.toIso8601String().split('T').first;

    // Clôturer le statut précédent à la veille
    final current = await getCurrentStatusRow(me.personId!, at: startDate);
    if (current != null) {
      final currentId = current['PersonStatusId'] as int;
      final dayBefore = startDate.subtract(const Duration(days: 1)).toIso8601String().split('T').first;
      await endPersonStatus(currentId, endDate: dayBefore);
    }

    return _db.insert('PersonStatus', {
      'PersonId': me.personId,
      'StatusType': statusType,
      'StartDate': startDateStr,
      'EndDate': endDateStr,
      'GoalHours': computedGoal,
    });
  }

  Future<Map<String, dynamic>?> getCurrentStatusRow(int personId, {DateTime? at}) async {
    final date = (at ?? DateTime.now()).toIso8601String().split('T').first;
    final rows = await _db.query(
      'PersonStatus',
      where: 'PersonId = ? AND (StartDate IS NULL OR StartDate <= ?) AND (EndDate IS NULL OR EndDate >= ?)',
      whereArgs: [personId, date, date],
      orderBy: 'StartDate DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> endPersonStatus(int personStatusId, {String? endDate}) async {
    await _db.update(
      'PersonStatus',
      {'EndDate': endDate ?? DateTime.now().toIso8601String().split('T').first},
      where: 'PersonStatusId = ?',
      whereArgs: [personStatusId],
    );
  }

  // ---------------------------------------------------------------------
  // 5. Gestion des Rôles (Ancien, Assistant Ministériel, etc.)
  // ---------------------------------------------------------------------

  Future<List<PersonRole>> getPersonRoles(int personId) async {
    final rows = await _db.query('PersonRole', where: 'PersonId = ?', whereArgs: [personId], orderBy: 'StartDate DESC');
    return rows.map(PersonRole.fromMap).toList();
  }

  /// Les dates sont optionnelles : null = date inconnue / rôle toujours en cours.
  Future<int> addPersonRole(int personId, int roleType, {String? startDate, String? endDate}) async {
    return _db.insert('PersonRole', {
      'PersonId': personId,
      'RoleType': roleType,
      'StartDate': startDate,
      'EndDate': endDate,
    });
  }

  Future<void> endPersonRole(int personRoleId, {String? endDate}) async {
    await _db.update(
      'PersonRole',
      {'EndDate': endDate ?? DateTime.now().toIso8601String().split('T').first},
      where: 'PersonRoleId = ?',
      whereArgs: [personRoleId],
    );
  }
}
