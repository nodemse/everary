import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:sqflite/sqflite.dart';

import 'package:everary/data/everary/secure_vault.dart';
import 'package:everary/data/everary/sensitive_fields.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/ministry_goal_status.dart';
import 'package:everary/data/models/userdata/bible_study.dart';
import 'package:everary/data/models/userdata/new_visit.dart';
import 'package:everary/data/models/userdata/person.dart';
import 'package:everary/data/models/userdata/person_role.dart';
import 'package:everary/data/models/userdata/person_status.dart';
import 'package:everary/data/repositories/person_repository.dart';
import 'package:everary/features/predication/pages/publication_picker.dart';
import 'package:everary/i18n/i18n.dart';

/// Toute la logique d'accès BDD pour la section "Prédication"
/// (Frères & sœurs / Cours bibliques / Nouvelles visites).
///
/// Chemin conseillé : lib/data/repositories/PredicationRepository.dart
///
/// IMPORTANT : nécessite le getter `Database get database => _database;`
/// dans UserdataDatabase.
///
/// v4 : simplifie radicalement la création d'une séance. Il n'y a plus de
/// dialog pour choisir la publication ou le paragraphe/verset dans l'app :
/// ces informations arrivent TOUTES PRÊTES depuis la page de lecture d'un
/// document (document_page), via reading_session_actions.dart. Ici,
/// `addBibleStudySession` / `addVisitSession` se contentent d'enregistrer
/// ce qu'on leur donne. Les méthodes `addManualBibleStudySession` /
/// `addManualVisitSession` restent pour un ajout "à la main" sans
/// publication précise (juste date/durée/notes), via le bouton "+" des
/// pages de détail.
class PredicationRepository {
  static final PredicationRepository _instance =
      PredicationRepository._internal();
  factory PredicationRepository() => _instance;
  PredicationRepository._internal();

  Database get _db => UserdataDatabase().database;

  /// Les opérations sur les personnes / statuts / rôles vivent dans [PersonRepository].
  final PersonRepository _persons = PersonRepository();

  // ---------------------------------------------------------------------
  // Personnes / Annuaire (Frères & sœurs)
  // ---------------------------------------------------------------------

  Future<Person> getOrCreateMePerson() => _persons.getOrCreateMePerson(firstName: 'Moi');

  Future<int> insertPerson(Person person) => _persons.insertPerson(person);

  Future<void> updatePerson(Person person) => _persons.updatePerson(person);

  Future<void> deletePerson(int personId) => _persons.deletePerson(personId);

  Future<void> deletePersons(List<int> personIds) async {
    if (personIds.isEmpty) return;

    // Crée les placeholders SQLite (?, ?, ?)
    final placeholders = List.filled(personIds.length, '?').join(', ');

    await _db.transaction((txn) async {
      await txn.delete(
        'PersonContactLink',
        where: 'PersonId IN ($placeholders)',
        whereArgs: personIds,
      );
      await txn.delete(
        'PersonStatus',
        where: 'PersonId IN ($placeholders)',
        whereArgs: personIds,
      );
      await txn.delete(
        'PersonRole',
        where: 'PersonId IN ($placeholders)',
        whereArgs: personIds,
      );
      await txn.delete(
        'Person',
        where: 'PersonId IN ($placeholders)',
        whereArgs: personIds,
      );
    });
  }

  Future<Person?> getPersonById(int personId) => _persons.getPersonById(personId);

  Future<List<Map<String, dynamic>>> getPersonsDirectory({
    String? search,
    int? congregationId,
  }) async {
    final where = <String>['p.Me = 0'];
    final args = <dynamic>[];

    if (search != null && search.trim().isNotEmpty) {
      where.add('(p.FirstName LIKE ? OR p.LastName LIKE ?)');
      args.addAll(['%${search.trim()}%', '%${search.trim()}%']);
    }
    if (congregationId != null) {
      where.add('p.CongregationId = ?');
      args.add(congregationId);
    }

    return SensitiveFields.openRows(await _db.rawQuery('''
      SELECT p.*, c.Name AS CongregationName, pcl.DeviceContactId,
        (SELECT s.StatusType FROM PersonStatus s
          WHERE s.PersonId = p.PersonId
            AND (s.StartDate IS NULL OR s.StartDate <= date('now'))
            AND (s.EndDate IS NULL OR s.EndDate >= date('now'))
          ORDER BY s.StatusType DESC LIMIT 1) AS CurrentStatusType,
        (SELECT GROUP_CONCAT(r.RoleType) FROM PersonRole r
          WHERE r.PersonId = p.PersonId
            AND (r.StartDate IS NULL OR r.StartDate <= date('now'))
            AND (r.EndDate IS NULL OR r.EndDate >= date('now'))) AS ActiveRoleTypes
      FROM Person p
      LEFT JOIN Congregation c ON c.CongregationId = p.CongregationId
      LEFT JOIN PersonContactLink pcl ON pcl.PersonId = p.PersonId
      WHERE ${where.join(' AND ')}
      ORDER BY p.LastName ASC, p.FirstName ASC
    ''', args));
  }

  Future<List<Map<String, dynamic>>> getBibleStudentsDirectory({
    String? search,
  }) async {
    final where = <String>[
      'p.Me = 0',
      'EXISTS (SELECT 1 FROM BibleStudy bs WHERE bs.StudentId = p.PersonId)',
    ];
    final args = <dynamic>[];

    if (search != null && search.trim().isNotEmpty) {
      where.add('(p.FirstName LIKE ? OR p.LastName LIKE ?)');
      args.addAll(['%${search.trim()}%', '%${search.trim()}%']);
    }

    return SensitiveFields.openRows(await _db.rawQuery('''
      SELECT 
        p.*, 
        c.Name AS CongregationName, 
        pcl.DeviceContactId,
        (SELECT COUNT(*) FROM BibleStudy bs WHERE bs.StudentId = p.PersonId) AS TotalStudiesCount
      FROM Person p
      LEFT JOIN Congregation c ON c.CongregationId = p.CongregationId
      LEFT JOIN PersonContactLink pcl ON pcl.PersonId = p.PersonId
      WHERE ${where.join(' AND ')}
      ORDER BY p.LastName ASC, p.FirstName ASC
    ''', args));
  }

  Future<List<Map<String, dynamic>>> getCongregationsRaw() async {
    return SensitiveFields.openRows(await _db.query(
      'Congregation',
      columns: ['CongregationId', 'Name'],
      orderBy: 'Name ASC',
    ));
  }

  Future<void> linkPersonToDeviceContact(
    int personId,
    String deviceContactId,
  ) async {
    await _db.insert('PersonContactLink', {
      'PersonId': personId,
      'DeviceContactId': deviceContactId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> unlinkPersonContact(int personId) async {
    await _db.delete(
      'PersonContactLink',
      where: 'PersonId = ?',
      whereArgs: [personId],
    );
  }

  Future<String?> getLinkedDeviceContactId(int personId) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'PersonContactLink',
      where: 'PersonId = ?',
      whereArgs: [personId],
      limit: 1,
    ));
    return rows.isEmpty ? null : rows.first['DeviceContactId'] as String?;
  }

  /// Importe plusieurs contacts du téléphone. Chaque nouvelle personne reçoit
  /// l'assemblée choisie et le statut "Proclamateur baptisé" (date de début
  /// inconnue). Retourne les PersonId créés (les contacts déjà liés sont ignorés).
  Future<List<int>> importPersonsFromDeviceContacts(
    List<Map<String, dynamic>> contacts, {
    int? congregationId,
  }) async {
    final importedIds = <int>[];
    for (final contact in contacts) {
      final deviceId = contact['deviceContactId'] as String;
      if (await _isDeviceContactAlreadyLinked(deviceId)) continue;

      final row = await importSinglePersonFromDeviceContact(
        deviceContactId: deviceId,
        firstName: contact['firstName'] as String? ?? '',
        lastName: contact['lastName'] as String? ?? '',
        phoneNumber: contact['phoneNumber'] as String?,
        email: contact['email'] as String?,
        address: contact['address'] as String?,
        congregationId: congregationId,
        setDefaultStatus: true,
      );
      importedIds.add(row['PersonId'] as int);
    }
    return importedIds;
  }

  Future<bool> _isDeviceContactAlreadyLinked(String deviceContactId) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'PersonContactLink',
      where: 'DeviceContactId = ?',
      whereArgs: [deviceContactId],
      limit: 1,
    ));
    return rows.isNotEmpty;
  }

  /// Point d'entrée COMMUN pour "ajouter une personne à partir d'un contact
  /// du téléphone", utilisable depuis n'importe quel écran ou dialog
  /// (import multiple dans Frères & sœurs, ajout à la volée dans un
  /// sélecteur de personnes, etc.).
  ///
  /// - Si le contact est déjà lié à une [Person] existante, on renvoie
  ///   cette personne (pas de doublon).
  /// - Sinon on crée la [Person], on la lie au contact, et on renvoie
  ///   directement une ligne au format "annuaire" (mêmes clés que
  ///   [getPersonsDirectory]) afin de pouvoir l'injecter dans une liste
  ///   déjà chargée en mémoire sans avoir à tout recharger depuis la BDD.
  Future<Map<String, dynamic>> importSinglePersonFromDeviceContact({
    required String deviceContactId,
    required String firstName,
    String lastName = '',
    String? phoneNumber,
    String? email,
    String? address,
    int? congregationId,
    bool setDefaultStatus = false,
  }) async {
    final existingLink = await _db.query(
      'PersonContactLink',
      where: 'DeviceContactId = ?',
      whereArgs: [deviceContactId],
      limit: 1,
    );

    if (existingLink.isNotEmpty) {
      final personId = existingLink.first['PersonId'] as int;
      final person = await getPersonById(personId);
      return {
        'PersonId': personId,
        'FirstName': person?.firstName ?? firstName,
        'LastName': person?.lastName ?? lastName,
        'PhoneNumber': person?.phoneNumber ?? phoneNumber,
        'Email': person?.email ?? email,
        'Address': person?.address ?? address,
        'CongregationName': null,
        'DeviceContactId': deviceContactId,
      };
    }

    final personId = await insertPerson(
      Person(
        firstName: firstName,
        lastName: lastName,
        phoneNumber: phoneNumber,
        email: email,
        address: address,
        congregationId: congregationId,
      ),
    );
    await linkPersonToDeviceContact(personId, deviceContactId);
    if (setDefaultStatus) await ensureDefaultStatus(personId);

    return {
      'PersonId': personId,
      'FirstName': firstName,
      'LastName': lastName,
      'PhoneNumber': phoneNumber,
      'Email': email,
      'Address': address,
      'CongregationId': congregationId,
      'CongregationName': null,
      'DeviceContactId': deviceContactId,
    };
  }

  Future<void> updatePersonCongregation(
    int personId,
    int? congregationId,
  ) async {
    await _db.update(
      'Person',
      {'CongregationId': congregationId}, // null = retire l'assemblée
      where: 'PersonId = ?',
      whereArgs: [personId],
    );
  }

  // ---------------------------------------------------------------------
  // Rôles / Statuts
  // ---------------------------------------------------------------------

  Future<List<PersonStatus>> getPersonStatuses(int personId) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'PersonStatus',
      where: 'PersonId = ?',
      whereArgs: [personId],
      orderBy: 'StartDate DESC',
    ));
    return rows.map(PersonStatus.fromMap).toList();
  }

  /// Les dates sont optionnelles : `startDate == null` = date de début inconnue
  /// (ex. date de baptême non connue).
  Future<int> addPersonStatus(
    int personId,
    int statusType, {
    String? startDate,
    String? endDate,
  }) async {
    return _db.insert('PersonStatus', {
      'PersonId': personId,
      'StatusType': statusType,
      'StartDate': startDate,
      'EndDate': endDate,
    });
  }

  /// Donne le statut "Proclamateur baptisé" (sans date de début) si la
  /// personne n'a encore aucun statut.
  Future<void> ensureDefaultStatus(int personId) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'PersonStatus',
      where: 'PersonId = ?',
      whereArgs: [personId],
      limit: 1,
    ));
    if (rows.isEmpty) await addPersonStatus(personId, defaultStatusType);
  }

  Future<List<Map<String, dynamic>>> getPersonStatusRows(int personId) async {
    return SensitiveFields.openRows(await _db.query(
      'PersonStatus',
      where: 'PersonId = ?',
      whereArgs: [personId],
      orderBy: 'EndDate IS NULL DESC, StartDate DESC',
    ));
  }

  Future<List<Map<String, dynamic>>> getPersonRoleRows(int personId) async {
    return SensitiveFields.openRows(await _db.query(
      'PersonRole',
      where: 'PersonId = ?',
      whereArgs: [personId],
      orderBy: 'EndDate IS NULL DESC, StartDate DESC',
    ));
  }

  Future<void> updatePersonStatusPeriod(
    int personStatusId, {
    String? startDate,
    String? endDate,
  }) async {
    await _db.update(
      'PersonStatus',
      {'StartDate': startDate, 'EndDate': endDate},
      where: 'PersonStatusId = ?',
      whereArgs: [personStatusId],
    );
  }

  Future<void> updatePersonRolePeriod(
    int personRoleId, {
    String? startDate,
    String? endDate,
  }) async {
    await _db.update(
      'PersonRole',
      {'StartDate': startDate, 'EndDate': endDate},
      where: 'PersonRoleId = ?',
      whereArgs: [personRoleId],
    );
  }

  Future<void> endPersonStatus(int personStatusId, {String? endDate}) =>
      _persons.endPersonStatus(personStatusId, endDate: endDate);

  Future<void> deletePersonStatus(int personStatusId) async {
    await _db.delete(
      'PersonStatus',
      where: 'PersonStatusId = ?',
      whereArgs: [personStatusId],
    );
  }

  Future<List<PersonRole>> getPersonRoles(int personId) => _persons.getPersonRoles(personId);

  Future<int> addPersonRole(int personId, int roleType, {String? startDate, String? endDate}) =>
      _persons.addPersonRole(personId, roleType, startDate: startDate, endDate: endDate);

  Future<void> endPersonRole(int personRoleId, {String? endDate}) =>
      _persons.endPersonRole(personRoleId, endDate: endDate);

  Future<void> deletePersonRole(int personRoleId) async {
    await _db.delete(
      'PersonRole',
      where: 'PersonRoleId = ?',
      whereArgs: [personRoleId],
    );
  }

  // ---------------------------------------------------------------------
  // Location (publication réelle OU texte libre pour l'ajout manuel)
  // ---------------------------------------------------------------------

  Future<int> _getOrCreateDocumentLocation(
    PublicationDocumentSelection selection,
  ) async {
    final whereClauses = <String>[
      'KeySymbol = ?',
      'IssueTagNumber = ?',
      'DocumentId = ?',
      'Type = 0',
    ];
    final whereArgs = <dynamic>[
      selection.keySymbol,
      selection.issueTagNumber,
      selection.documentId,
    ];

    if (selection.mepsLanguageId != null) {
      whereClauses.add('MepsLanguage = ?');
      whereArgs.add(selection.mepsLanguageId);
    } else {
      whereClauses.add('MepsLanguage IS NULL');
    }

    final existing = await _db.query(
      'Location',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['LocationId'] as int;

    return _db.insert('Location', {
      'DocumentId': selection.documentId,
      'IssueTagNumber': selection.issueTagNumber,
      'KeySymbol': selection.keySymbol,
      'MepsLanguage': selection.mepsLanguageId,
      'Type': 0,
      'Title': selection.displayTitle,
    });
  }

  Future<int> _insertFreeTextLocation(String label) async {
    final title = label.trim().isEmpty ? null : label.trim();
    return _db.insert('Location', {
      'Type': 10, // type "libre", non contraint par les CHECK de la table
      'Title': title,
      'IssueTagNumber': 0,
    });
  }

  /// Reconstruit une sélection publication/document à partir d'une ligne de
  /// séance déjà jointe à Location (affichage uniquement).
  PublicationDocumentSelection? selectionFromSessionRow(
    Map<String, dynamic>? row,
  ) {
    if (row == null) return null;
    final keySymbol = row['KeySymbol'] as String?;
    final documentId = row['DocumentId'] as int?;
    if (keySymbol == null || documentId == null) return null;

    final locationTitle = (row['LocationTitle'] as String?) ?? '';
    final parts = locationTitle.split(' — ');
    final publicationTitle = parts.isNotEmpty ? parts.first : keySymbol;
    final documentTitle = parts.length > 1 ? parts.sublist(1).join(' — ') : '';

    return PublicationDocumentSelection(
      keySymbol: keySymbol,
      issueTagNumber: (row['IssueTagNumber'] as int?) ?? 0,
      mepsLanguageId: row['MepsLanguage'] as int?,
      documentId: documentId,
      publicationTitle: publicationTitle,
      documentTitle: documentTitle,
    );
  }

  // ---------------------------------------------------------------------
  // Cours bibliques (BibleStudy / BibleStudyMap)
  // ---------------------------------------------------------------------

  Future<int> getBibleStudyCount() async {
    final rows = SensitiveFields.openRows(await _db.rawQuery('SELECT COUNT(*) AS c FROM BibleStudy'));
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<List<Map<String, dynamic>>> getBibleStudiesWithStudents() async {
    return SensitiveFields.openRows(await _db.rawQuery('''
      SELECT bs.*, p.FirstName, p.LastName, p.Address, p.PhoneNumber,
        (SELECT l.Title FROM BibleStudyMap bsm
         JOIN Location l ON l.LocationId = bsm.LocationId
         WHERE bsm.BibleStudyId = bs.BibleStudyId
         ORDER BY bsm.Date DESC, bsm.BibleStudyMapId DESC LIMIT 1) AS LastLocationTitle
      FROM BibleStudy bs
      JOIN Person p ON p.PersonId = bs.StudentId
      ORDER BY bs.Date DESC, p.LastName ASC
    '''));
  }

  /// Crée (ou récupère si déjà existant) le cours biblique d'une personne.
  Future<int> createOrGetBibleStudyForPerson(int personId) async {
    final existing = await _db.query(
      'BibleStudy',
      where: 'StudentId = ?',
      whereArgs: [personId],
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['BibleStudyId'] as int;

    final me = await getOrCreateMePerson();
    final now = DateTime.now().toIso8601String();
    await addPersonStatus(
      personId,
      0, // 0 = Étudiant biblique
      startDate: DateTime.now().toIso8601String().split('T').first,
    );
    final bibleStudy = BibleStudy(
      studentId: personId,
      teacherId: me.personId!,
      durationTicks: 0,
      date: now,
    );
    return _db.insert('BibleStudy', bibleStudy.toMap(includeId: false));
  }

  Future<int> createBibleStudyForNewStudent({
    required String firstName,
    required String lastName,
    String? address,
    String? phoneNumber,
    int? congregationId,
  }) async {
    final personId = await insertPerson(
      Person(
        firstName: firstName,
        lastName: lastName,
        address: address,
        phoneNumber: phoneNumber,
        congregationId: congregationId,
      ),
    );
    return createOrGetBibleStudyForPerson(personId);
  }

  Future<List<Map<String, dynamic>>> getBibleStudySessions(
    int bibleStudyId,
  ) async {
    return SensitiveFields.openRows(await _db.rawQuery(
      '''
      SELECT bsm.*, l.Title AS LocationTitle, l.KeySymbol, l.IssueTagNumber, l.MepsLanguage, l.DocumentId
      FROM BibleStudyMap bsm
      JOIN Location l ON l.LocationId = bsm.LocationId
      WHERE bsm.BibleStudyId = ?
      ORDER BY bsm.Date DESC, bsm.BibleStudyMapId DESC
    ''',
      [bibleStudyId],
    ));
  }

  /// Enregistre une séance dont la publication/document/repère viennent
  /// TOUS PRÊTS de la page de lecture (voir reading_session_actions.dart).
  /// C'est la méthode appelée pour un cours biblique en train d'être lu.
  Future<void> addBibleStudySession({
    required int bibleStudyId,
    required PublicationDocumentSelection publication,
    required int blockType, // 1 = paragraphe, 2 = verset
    required int blockId,
    DateTime? dateTime,
    Duration duration = defaultBibleStudyDuration,
    String? notes,
    bool isCompleted = false,
  }) async {
    final locationId = await _getOrCreateDocumentLocation(publication);

    await _db.insert(
      'BibleStudyMap',
      BibleStudyMap(
        bibleStudyId: bibleStudyId,
        locationId: locationId,
        blockType: blockType,
        blockIdentifier: blockId,
        durationTicks: durationToTicks(duration),
        date: (dateTime ?? DateTime.now()).toIso8601String(),
        isCompleted: isCompleted,
        notes: notes,
      ).toMap(includeId: false),
    );

    await _recomputeBibleStudyAggregates(bibleStudyId);
  }

  /// Ajout manuel (bouton "+" de la page de détail) : pas de publication
  /// précise, juste date/heure, durée et notes libres.
  Future<void> addManualBibleStudySession({
    required int bibleStudyId,
    required DateTime dateTime,
    Duration duration = defaultBibleStudyDuration,
    String? notes,
    bool isCompleted = false,
  }) async {
    final locationId = await _insertFreeTextLocation(SecureVault.activeKeyId == null ? notes ?? 'Séance' : 'Séance');

    await _db.insert(
      'BibleStudyMap',
      BibleStudyMap(
        bibleStudyId: bibleStudyId,
        locationId: locationId,
        blockType: 0,
        durationTicks: durationToTicks(duration),
        date: dateTime.toIso8601String(),
        isCompleted: isCompleted,
        notes: notes,
      ).toMap(includeId: false),
    );

    await _recomputeBibleStudyAggregates(bibleStudyId);
  }

  /// Modifie une séance existante : uniquement date/heure, durée, notes et
  /// statut "terminé" — la publication et le repère ne sont plus modifiables
  /// depuis l'app (ils viennent de la page de lecture au moment de l'ajout).
  Future<void> updateBibleStudySession({
    required int bibleStudyMapId,
    required int bibleStudyId,
    required DateTime dateTime,
    required Duration duration,
    String? notes,
    bool isCompleted = false,
  }) async {
    await _db.update(
      'BibleStudyMap',
      {
        'Date': dateTime.toIso8601String(),
        'DurationTicks': durationToTicks(duration),
        'IsCompleted': isCompleted ? 1 : 0,
        'Notes': SensitiveFields.seal(notes),
      },
      where: 'BibleStudyMapId = ?',
      whereArgs: [bibleStudyMapId],
    );

    await _recomputeBibleStudyAggregates(bibleStudyId);
  }

  Future<void> deleteBibleStudySession(
    int bibleStudyMapId,
    int bibleStudyId,
  ) async {
    await _db.delete(
      'BibleStudyMap',
      where: 'BibleStudyMapId = ?',
      whereArgs: [bibleStudyMapId],
    );
    await _recomputeBibleStudyAggregates(bibleStudyId);
  }

  Future<void> _recomputeBibleStudyAggregates(int bibleStudyId) async {
    final rows = SensitiveFields.openRows(await _db.rawQuery(
      '''
      SELECT COALESCE(SUM(DurationTicks), 0) AS total, MAX(Date) AS lastDate
      FROM BibleStudyMap WHERE BibleStudyId = ?
    ''',
      [bibleStudyId],
    ));

    final total = (rows.first['total'] as int?) ?? 0;
    final lastDate = rows.first['lastDate'] as String?;

    if (lastDate != null) {
      await _db.update(
        'BibleStudy',
        {'DurationTicks': total, 'Date': lastDate},
        where: 'BibleStudyId = ?',
        whereArgs: [bibleStudyId],
      );
    } else {
      await _db.update(
        'BibleStudy',
        {'DurationTicks': 0},
        where: 'BibleStudyId = ?',
        whereArgs: [bibleStudyId],
      );
    }
  }

  Future<void> deleteBibleStudy(int bibleStudyId) async {
    await _db.delete(
      'BibleStudyMap',
      where: 'BibleStudyId = ?',
      whereArgs: [bibleStudyId],
    );
    await _db.delete(
      'BibleStudy',
      where: 'BibleStudyId = ?',
      whereArgs: [bibleStudyId],
    );
  }

  // ---------------------------------------------------------------------
  // Nouvelles visites (NewVisit / NewVisitMap)
  // ---------------------------------------------------------------------

  Future<int> getNewVisitCount() async {
    final rows = SensitiveFields.openRows(await _db.rawQuery('SELECT COUNT(*) AS c FROM NewVisit'));
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<List<Map<String, dynamic>>> getVisitsWithPersons() async {
    return SensitiveFields.openRows(await _db.rawQuery('''
      SELECT nv.*, p.FirstName, p.LastName, p.Address, p.PhoneNumber,
        (SELECT MAX(Date) FROM NewVisitMap WHERE NewVisitId = nv.NewVisitId) AS LastVisitDate,
        (SELECT COUNT(*) FROM NewVisitMap WHERE NewVisitId = nv.NewVisitId) AS VisitCount,
        (SELECT l.Title FROM NewVisitMap nvm
         JOIN Location l ON l.LocationId = nvm.LocationId
         WHERE nvm.NewVisitId = nv.NewVisitId
         ORDER BY nvm.Date DESC, nvm.NewVisitMapId DESC LIMIT 1) AS LastLocationTitle
      FROM NewVisit nv
      JOIN Person p ON p.PersonId = nv.PersonId
      ORDER BY LastVisitDate DESC, p.LastName ASC
    '''));
  }

  Future<int> createOrGetVisitForPerson(int personId) async {
    final existing = await _db.query(
      'NewVisit',
      where: 'PersonId = ?',
      whereArgs: [personId],
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['NewVisitId'] as int;

    final me = await getOrCreateMePerson();
    final visit = NewVisit(personId: personId, proclaimerId: me.personId!);
    return _db.insert('NewVisit', visit.toMap(includeId: false));
  }

  Future<int> createVisitForNewPerson({
    required String firstName,
    required String lastName,
    String? address,
    String? phoneNumber,
    int? congregationId,
  }) async {
    final personId = await insertPerson(
      Person(
        firstName: firstName,
        lastName: lastName,
        address: address,
        phoneNumber: phoneNumber,
        congregationId: congregationId,
      ),
    );
    return createOrGetVisitForPerson(personId);
  }

  /// Récupère tous les statuts programmés pour l'avenir (commençant après aujourd'hui)
  Future<List<Map<String, dynamic>>> getFutureStatuses() async {
    final me = await getOrCreateMePerson();
    final todayStr = DateTime.now().toIso8601String().split('T').first;

    return SensitiveFields.openRows(await _db.query(
      'PersonStatus',
      where: 'PersonId = ? AND StartDate > ?',
      whereArgs: [me.personId, todayStr],
      orderBy: 'StartDate ASC',
    ));
  }

  Future<List<Map<String, dynamic>>> getVisitSessions(int newVisitId) async {
    return SensitiveFields.openRows(await _db.rawQuery(
      '''
      SELECT nvm.*, l.Title AS LocationTitle, l.KeySymbol, l.IssueTagNumber, l.MepsLanguage, l.DocumentId
      FROM NewVisitMap nvm
      JOIN Location l ON l.LocationId = nvm.LocationId
      WHERE nvm.NewVisitId = ?
      ORDER BY nvm.Date DESC, nvm.NewVisitMapId DESC
    ''',
      [newVisitId],
    ));
  }

  /// Enregistre une visite dont la publication/document/repère viennent
  /// TOUS PRÊTS de la page de lecture (voir reading_session_actions.dart).
  Future<void> addVisitSession({
    required int newVisitId,
    required PublicationDocumentSelection publication,
    required int blockType, // 1 = paragraphe, 2 = verset
    required int blockId,
    DateTime? dateTime,
    String? notes,
  }) async {
    final locationId = await _getOrCreateDocumentLocation(publication);

    await _db.insert(
      'NewVisitMap',
      NewVisitMap(
        newVisitId: newVisitId,
        date: (dateTime ?? DateTime.now()).toIso8601String(),
        locationId: locationId,
        blockType: blockType,
        blockIdentifier: blockId,
        notes: notes,
      ).toMap(includeId: false),
    );
  }

  /// Ajout manuel (bouton "+" de la page de détail) : pas de publication
  /// précise, juste date/heure et notes libres.
  Future<void> addManualVisitSession({
    required int newVisitId,
    required DateTime dateTime,
    String? notes,
  }) async {
    final locationId = await _insertFreeTextLocation(SecureVault.activeKeyId == null ? notes ?? 'Visite' : 'Visite');

    await _db.insert(
      'NewVisitMap',
      NewVisitMap(
        newVisitId: newVisitId,
        date: dateTime.toIso8601String(),
        locationId: locationId,
        blockType: 0,
        notes: notes,
      ).toMap(includeId: false),
    );
  }

  /// Modifie une visite existante : uniquement date/heure et notes.
  Future<void> updateVisitSession({
    required int newVisitMapId,
    required DateTime dateTime,
    String? notes,
  }) async {
    await _db.update(
      'NewVisitMap',
      {'Date': dateTime.toIso8601String(), 'Notes': SensitiveFields.seal(notes)},
      where: 'NewVisitMapId = ?',
      whereArgs: [newVisitMapId],
    );
  }

  Future<void> deleteVisitSession(int newVisitMapId) async {
    await _db.delete(
      'NewVisitMap',
      where: 'NewVisitMapId = ?',
      whereArgs: [newVisitMapId],
    );
  }

  Future<void> deleteVisit(int newVisitId) async {
    await _db.delete(
      'NewVisitMap',
      where: 'NewVisitId = ?',
      whereArgs: [newVisitId],
    );
    await _db.delete(
      'NewVisit',
      where: 'NewVisitId = ?',
      whereArgs: [newVisitId],
    );
  }

  // ---------------------------------------------------------------------
  // Statuts de prédicateur (Étudiant / Proclamateur / Pionnier...)
  // ---------------------------------------------------------------------

  /// Libellés affichables des statuts (StatusType de PersonStatus).
  static Map<int, String> get statusLabels => {
    0: i18n().person_status_bible_student,
    1: i18n().person_status_unbaptized_publisher,
    2: i18n().person_status_baptized_publisher,
    3: i18n().predication_auxiliary_pioneer,
    4: i18n().predication_permanent_pioneer,
    5: i18n().predication_special_pioneer,
  };

  /// Objectif par défaut (en heures) pour un statut donné.
  /// - null  => pas d'objectif (juste du suivi de temps).
  /// - Pionnier auxiliaire / spécial => objectif MENSUEL.
  /// - Pionnier permanent => objectif ANNUEL (année de service).
  static const Map<int, double> _defaultGoalHours = {
    3: 30.0, // Pionnier auxiliaire
    4: 600.0, // Pionnier permanent (année de service)
    5: 100.0, // Pionnier spécial
  };

  /// StatusType par défaut si aucun PersonStatus n'est renseigné : Proclamateur baptisé.
  static const int defaultStatusType = 2;

  /// Renvoie la ligne PersonStatus active à une date donnée (aujourd'hui par
  /// défaut) pour une personne, sous forme de Map brute (permet de lire la
  /// colonne "GoalHours" sans dépendre du modèle PersonStatus).
  Future<Map<String, dynamic>?> getCurrentStatusRow(int personId, {DateTime? at}) =>
      _persons.getCurrentStatusRow(personId, at: at);

  /// StatusType actif d'une personne (2 = Proclamateur baptisé si rien n'est renseigné).
  Future<int> getCurrentStatusType(int personId, {DateTime? at}) async {
    final row = await getCurrentStatusRow(personId, at: at);
    return (row?['StatusType'] as int?) ?? defaultStatusType;
  }

  /// Change mon statut (personne "Me"). Ferme le statut actif la veille de la nouvelle date,
  /// puis ouvre le nouveau statut avec la configuration personnalisée (objectif, prorata, persistance).
  Future<int> changeMyStatus(
    int statusType, {
    double? goalHours,
    DateTime? effectiveDate,
    bool isNextServiceYear = false,
    bool isIndefinite = false,
  }) =>
      _persons.changeMyStatus(
        statusType,
        goalHours: goalHours,
        effectiveDate: effectiveDate,
        isNextServiceYear: isNextServiceYear,
        isIndefinite: isIndefinite,
      );

  /// Met à jour uniquement l'objectif personnalisé du statut actif de "Me",
  /// sans changer de statut ni de dates.
  Future<void> updateMyCurrentGoalHours(double? goalHours) async {
    final me = await getOrCreateMePerson();
    final current = await getCurrentStatusRow(me.personId!);
    if (current == null) return;
    await _db.update(
      'PersonStatus',
      {'GoalHours': goalHours},
      where: 'PersonStatusId = ?',
      whereArgs: [current['PersonStatusId']],
    );
  }

  // ---------------------------------------------------------------------
  // Temps de prédication (MinistryTimeEntry) : mes sessions + objectifs
  // ---------------------------------------------------------------------

  /// Nombre de ticks .NET (100 ns) par heure, même convention que le reste
  /// du schéma JW Library pour les durées (DurationTicks).
  /// Incrémenté à chaque ajout / modification / suppression d'une période de service :
  /// le widget « Service » de l'écran d'accueil l'écoute pour se mettre à jour.
  static final ValueNotifier<int> ministryRevision = ValueNotifier<int>(0);
  static void _notifyMinistryChanged() => ministryRevision.value++;

  static const int _ticksPerHour = 36000000000; // 10 000 000 ticks/s * 3600

  static int _ticksFromHoursMinutes(int hours, int minutes) =>
      (hours * 3600 + minutes * 60) * 10000000;

  static double ticksToHours(int ticks) => ticks / _ticksPerHour;

  /// Ajoute une session/entrée de temps de prédication pour une date donnée.
  /// Par défaut sur "Me", mais `personId` permet de logger pour quelqu'un
  /// d'autre si besoin (accompagnement, etc.).
  /// Ajoute une entrée de prédication épurée avec crédit d'heures et liste de compagnons
  Future<int> addMinistryTimeEntry({
    required DateTime date,
    int hours = 0,
    int minutes = 0,
    int creditHours = 0,
    int creditMinutes = 0,
    int? bibleStudentId,
    List<int> companionPersonIds = const [],
    String? notes,
    int? personId,
  }) async {
    final pid = personId ?? (await getOrCreateMePerson()).personId!;

    final entryId = await _db.insert('MinistryTimeEntry', {
      'PersonId': pid,
      'Date': date.toIso8601String(),
      'DurationTicks': _ticksFromHoursMinutes(hours, minutes),
      'CreditTicks': _ticksFromHoursMinutes(creditHours, creditMinutes),
      'Notes': SensitiveFields.seal(notes),
    });

    // Insertion des compagnons avec qui on a prêché
    for (final companionId in companionPersonIds) {
      await _db.insert('MinistryTimeEntryPerson', {
        'MinistryTimeEntryId': entryId,
        'PersonId': companionId,
      });
    }

    // Insertion de l'étudiant biblique associé à cette période (le cas échéant)
    if (bibleStudentId != null) {
      await _db.insert('MinistryTimeEntryBibleStudent', {
        'MinistryTimeEntryId': entryId,
        'PersonId': bibleStudentId,
      });
    }

    _notifyMinistryChanged();
    return entryId;
  }

  /// Met à jour l'entrée existante
  Future<void> updateMinistryTimeEntry({
    required int ministryTimeEntryId,
    required DateTime date,
    int hours = 0,
    int minutes = 0,
    int creditHours = 0,
    int creditMinutes = 0,
    int? bibleStudentId,
    List<int> companionPersonIds = const [],
    String? notes,
  }) async {
    await _db.update(
      'MinistryTimeEntry',
      {
        'Date': date.toIso8601String(),
        'DurationTicks': _ticksFromHoursMinutes(hours, minutes),
        'CreditTicks': _ticksFromHoursMinutes(creditHours, creditMinutes),
        'Notes': SensitiveFields.seal(notes),
      },
      where: 'MinistryTimeEntryId = ?',
      whereArgs: [ministryTimeEntryId],
    );

    // Mise à jour des compagnons
    await _db.delete(
      'MinistryTimeEntryPerson',
      where: 'MinistryTimeEntryId = ?',
      whereArgs: [ministryTimeEntryId],
    );
    for (final companionId in companionPersonIds) {
      await _db.insert('MinistryTimeEntryPerson', {
        'MinistryTimeEntryId': ministryTimeEntryId,
        'PersonId': companionId,
      });
    }

    // Mise à jour de l'étudiant biblique
    await _db.delete(
      'MinistryTimeEntryBibleStudent',
      where: 'MinistryTimeEntryId = ?',
      whereArgs: [ministryTimeEntryId],
    );
    if (bibleStudentId != null) {
      await _db.insert('MinistryTimeEntryBibleStudent', {
        'MinistryTimeEntryId': ministryTimeEntryId,
        'PersonId': bibleStudentId,
      });
    }
    _notifyMinistryChanged();
  }

  /// Récupère la liste des IDs des personnes accompagnantes pour une entrée
  Future<List<int>> getCompanionsForEntry(int ministryTimeEntryId) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'MinistryTimeEntryPerson',
      columns: ['PersonId'],
      where: 'MinistryTimeEntryId = ?',
      whereArgs: [ministryTimeEntryId],
    ));
    return rows.map((r) => r['PersonId'] as int).toList();
  }

  /// Récupère l'ID de l'étudiant biblique associé à une entrée (s'il y en a un)
  Future<int?> getBibleStudentForEntry(int ministryTimeEntryId) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'MinistryTimeEntryBibleStudent',
      columns: ['PersonId'],
      where: 'MinistryTimeEntryId = ?',
      whereArgs: [ministryTimeEntryId],
      limit: 1,
    ));
    return rows.isEmpty ? null : rows.first['PersonId'] as int;
  }

  /// Modifie la méthode de génération du rapport texte (sans les éléments supprimés)
  Future<String> buildMonthlyReportText(int year, int month, {bool? roundUp}) async {
    final entries = await getMinistryEntriesForMonth(year, month);

    final totalTicks = entries.fold<int>(
      0,
      (sum, e) => sum + ((e['DurationTicks'] as int?) ?? 0),
    );
    final creditTicks = entries.fold<int>(
      0,
      (sum, e) => sum + ((e['CreditTicks'] as int?) ?? 0),
    );

    final hours = _roundHours((ticksToHours(totalTicks) * 60).round(), roundUp);
    final credits = _roundHours((ticksToHours(creditTicks) * 60).round(), roundUp);
    final studies = await getMonthlyBibleStudiesCount(year, month);
    final sharedInMinistry = (hours + credits) > 0 || studies > 0;

    final monthLabel = _monthYearLabel(year, month);

    final buffer = StringBuffer();
    buffer.writeln('Rapport du service de prédication - $monthLabel');
    buffer.writeln(
      '• Participation au ministère : ${sharedInMinistry ? "Oui" : "Non"}',
    );
    buffer.writeln('• Heures : $hours');
    if (credits > 0) {
      buffer.writeln('• Crédits d\'heures : $credits');
    }
    buffer.writeln('• Cours bibliques : $studies');

    return buffer.toString();
  }

  /// Heures entières d'un rapport : au plus proche, sauf si [roundUp] impose le sens.
  static int _roundHours(int minutes, bool? roundUp) =>
      roundUp == null ? (minutes / 60).round() : (roundUp ? (minutes + 59) ~/ 60 : minutes ~/ 60);

  /// Temps du mois avant arrondi, pour proposer de l'arrondir avant l'envoi.
  Future<({bool pioneer, int minutes, int creditMinutes})> getMonthlyReportTime(int year, int month) async {
    final r = await _monthlyReportFigures(year, month);
    return (pioneer: r.pioneer, minutes: r.minutes, creditMinutes: r.creditMinutes);
  }

  /// Chiffres de mon rapport mensuel, envoyés aux applications de rapports.
  /// Les heures et le crédit ne concernent que les pionniers.
  Future<({bool shared, bool pioneer, int minutes, int creditMinutes, int studies})> _monthlyReportFigures(
    int year,
    int month,
  ) async {
    final me = (await getOrCreateMePerson()).personId!;
    final entries = await getMinistryEntriesForMonth(year, month);
    int ticks(String column) => entries.fold<int>(0, (sum, e) => sum + ((e[column] as int?) ?? 0));
    final studies = await getMonthlyBibleStudiesCount(year, month);
    return (
      shared: entries.isNotEmpty || studies > 0,
      pioneer: await getCurrentStatusType(me, at: DateTime(year, month + 1, 0)) >= 3,
      minutes: (ticksToHours(ticks('DurationTicks')) * 60).round(),
      creditMinutes: (ticksToHours(ticks('CreditTicks')) * 60).round(),
      studies: studies,
    );
  }

  /// Mon rapport au format que NW Publisher lit quand on le lui partage :
  /// https://nwpublisher.com/report/sharedInMinistry=true:bibleStudies=3:hours=12
  /// Le mois est choisi dans NW Publisher.
  Future<String> buildNwPublisherReport(int year, int month, {bool? roundUp}) async {
    final r = await _monthlyReportFigures(year, month);
    final credits = _roundHours(r.creditMinutes, roundUp);
    final fields = [
      'sharedInMinistry=${r.shared}',
      if (r.studies > 0) 'bibleStudies=${r.studies}',
      if (r.pioneer) 'hours=${_roundHours(r.minutes, roundUp)}',
      if (r.pioneer && credits > 0) 'credit=$credits',
    ];
    return 'https://nwpublisher.com/report/${fields.join(':')}';
  }

  /// Lien qui ouvre le formulaire de rapport de Hourglass déjà rempli.
  /// minutes=1 signifie « a participé à la prédication » quand aucun temps n'est à rapporter.
  Future<Uri> buildHourglassReportUrl(int year, int month, {bool? roundUp}) async {
    final r = await _monthlyReportFigures(year, month);
    final time = roundUp == null ? r.minutes : _roundHours(r.minutes, roundUp) * 60;
    final credits = _roundHours(r.creditMinutes, roundUp);
    final minutes = r.pioneer && time > 0 ? time : (r.shared ? 1 : 0);
    return Uri.https('app.hourglass-app.com', '/report/submit', {
      'month': '$month',
      'year': '$year',
      'minutes': '$minutes',
      if (r.studies > 0) 'studies': '${r.studies}',
      if (r.pioneer && credits > 0) 'credithours': '$credits',
    });
  }

  Future<void> deleteMinistryTimeEntry(int ministryTimeEntryId) async {
    await _db.delete(
      'MinistryTimeEntry',
      where: 'MinistryTimeEntryId = ?',
      whereArgs: [ministryTimeEntryId],
    );
    _notifyMinistryChanged();
  }

  Future<Map<String, dynamic>?> getMinistryTimeEntry(
    int ministryTimeEntryId,
  ) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'MinistryTimeEntry',
      where: 'MinistryTimeEntryId = ?',
      whereArgs: [ministryTimeEntryId],
      limit: 1,
    ));
    return rows.isEmpty ? null : rows.first;
  }

  /// Toutes mes entrées pour un mois calendaire donné (1-12), triées par date.
  Future<List<Map<String, dynamic>>> getMinistryEntriesForMonth(
    int year,
    int month, {
    int? personId,
  }) async {
    final pid = personId ?? (await getOrCreateMePerson()).personId!;
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return SensitiveFields.openRows(await _db.query(
      'MinistryTimeEntry',
      where: 'PersonId = ? AND Date >= ? AND Date < ?',
      whereArgs: [pid, start.toIso8601String(), end.toIso8601String()],
      orderBy: 'Date ASC',
    ));
  }

  /// Nombre d'étudiants bibliques DIFFÉRENTS avec qui une période de service a été notée ce mois-ci
  /// (c'est la définition du « nombre de cours bibliques » du rapport mensuel).
  Future<int> getMonthlyBibleStudiesCount(int year, int month, {int? personId}) async {
    final pid = personId ?? (await getOrCreateMePerson()).personId!;
    final rows = SensitiveFields.openRows(await _db.rawQuery(
      '''
      SELECT COUNT(DISTINCT bs.PersonId) AS total
      FROM MinistryTimeEntryBibleStudent bs
      JOIN MinistryTimeEntry e ON e.MinistryTimeEntryId = bs.MinistryTimeEntryId
      WHERE e.PersonId = ? AND e.Date >= ? AND e.Date < ?
    ''',
      [pid, DateTime(year, month, 1).toIso8601String(), DateTime(year, month + 1, 1).toIso8601String()],
    ));
    return (rows.first['total'] as int?) ?? 0;
  }

  Future<double> _sumHours(int personId, DateTime start, DateTime end) async {
    final rows = SensitiveFields.openRows(await _db.rawQuery(
      '''
      SELECT COALESCE(SUM(DurationTicks + COALESCE(CreditTicks, 0)), 0) AS total
      FROM MinistryTimeEntry
      WHERE PersonId = ? AND Date >= ? AND Date < ?
    ''',
      [personId, start.toIso8601String(), end.toIso8601String()],
    ));
    final ticks = (rows.first['total'] as int?) ?? 0;
    return ticksToHours(ticks);
  }

  (DateTime, DateTime) getServiceYearBounds({DateTime? at}) {
    final now = at ?? DateTime.now();
    final startYear = now.month >= 9 ? now.year : now.year - 1;
    return (DateTime(startYear, 9, 1), DateTime(startYear + 1, 9, 1));
  }

  Future<double> getServiceYearHours({DateTime? at, int? personId}) async {
    final pid = personId ?? (await getOrCreateMePerson()).personId!;
    final (start, end) = getServiceYearBounds(at: at);
    return _sumHours(pid, start, end);
  }

  /// Total d'heures effectuées sur un mois calendaire spécifique
  Future<double> getMonthlyHours(int year, int month, {int? personId}) async {
    final pid = personId ?? (await getOrCreateMePerson()).personId!;
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return _sumHours(pid, start, end);
  }

  Future<double> getMonthHours(int year, int month, {int? personId}) async {
    return getMonthlyHours(year, month, personId: personId);
  }

  /// Calcule mon statut + mon objectif (mensuel ou annuel selon le statut) +
  /// mes heures déjà faites sur la période correspondante.
  ///
  /// - Étudiant / Proclamateur : pas d'objectif (targetHours == null), la
  ///   période affichée est simplement le mois en cours pour information.
  /// - Pionnier auxiliaire / spécial : objectif MENSUEL (30h / 100h par défaut).
  /// - Pionnier permanent : objectif ANNUEL, année de service sept -> sept (600h).
  Future<MinistryGoalStatus> getMyMinistryStatus({DateTime? at}) async {
    final me = await getOrCreateMePerson();
    final now = at ?? DateTime.now();
    final row = await getCurrentStatusRow(me.personId!, at: now);

    final statusType = (row?['StatusType'] as int?) ?? defaultStatusType;
    final customGoal = (row?['GoalHours'] as num?)?.toDouble();

    if (statusType == 4) {
      // Pionnier permanent : objectif annuel.
      final target = customGoal ?? _defaultGoalHours[4]!;
      final (start, end) = getServiceYearBounds(at: now);
      final achieved = await _sumHours(me.personId!, start, end);
      return MinistryGoalStatus(
        statusType: statusType,
        statusLabel: statusLabels[statusType]!,
        targetHours: target,
        achievedHours: achieved,
        periodStart: start,
        periodEnd: end,
        isAnnual: true,
      );
    }

    if (statusType == 3 || statusType == 5) {
      // Pionnier auxiliaire / spécial : objectif mensuel.
      final target = customGoal ?? _defaultGoalHours[statusType]!;
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 1);
      final achieved = await _sumHours(me.personId!, start, end);
      return MinistryGoalStatus(
        statusType: statusType,
        statusLabel: statusLabels[statusType]!,
        targetHours: target,
        achievedHours: achieved,
        periodStart: start,
        periodEnd: end,
        isAnnual: false,
      );
    }

    // Étudiant biblique / Proclamateur : pas d'objectif, juste le suivi du mois.
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);
    final achieved = await _sumHours(me.personId!, start, end);
    return MinistryGoalStatus(
      statusType: statusType,
      statusLabel: statusLabels[statusType] ?? 'Proclamateur baptisé',
      targetHours: null,
      achievedHours: achieved,
      periodStart: start,
      periodEnd: end,
      isAnnual: false,
    );
  }

  // ---------------------------------------------------------------------
  // Statistiques de prédication
  // ---------------------------------------------------------------------

  Future<bool> isBibleStudent(int personId) async {
    final rows = SensitiveFields.openRows(await _db.query(
      'BibleStudy',
      where: 'StudentId = ?',
      whereArgs: [personId],
      limit: 1,
    ));
    return rows.isNotEmpty;
  }

  /// Heures (hors crédit) et nombre de sorties faites avec une personne.
  Future<({double hours, int outings})> getPreachingWithPerson(int personId) async {
    final me = await getOrCreateMePerson();
    final rows = SensitiveFields.openRows(await _db.rawQuery('''
      SELECT COALESCE(SUM(e.DurationTicks), 0) AS total, COUNT(*) AS cnt
      FROM MinistryTimeEntry e
      JOIN MinistryTimeEntryPerson ep ON ep.MinistryTimeEntryId = e.MinistryTimeEntryId
      WHERE ep.PersonId = ? AND e.PersonId = ?
    ''', [personId, me.personId]));
    final ticks = (rows.first['total'] as int?) ?? 0;
    final count = (rows.first['cnt'] as int?) ?? 0;
    return (hours: ticksToHours(ticks), outings: count);
  }

  /// Classement des compagnons de prédication (le plus d'heures en premier).
  Future<List<Map<String, dynamic>>> getCompanionStats({DateTime? start, DateTime? end}) async {
    final me = await getOrCreateMePerson();
    final where = <String>['e.PersonId = ?'];
    final args = <dynamic>[me.personId];
    if (start != null) {
      where.add('e.Date >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.add('e.Date < ?');
      args.add(end.toIso8601String());
    }
    return SensitiveFields.openRows(await _db.rawQuery('''
      SELECT p.PersonId, p.FirstName, p.LastName,
        COALESCE(SUM(e.DurationTicks), 0) AS TotalTicks,
        COUNT(*) AS Outings,
        MAX(e.Date) AS LastDate,
        EXISTS (SELECT 1 FROM BibleStudy bs WHERE bs.StudentId = p.PersonId) AS IsStudent
      FROM MinistryTimeEntry e
      JOIN MinistryTimeEntryPerson ep ON ep.MinistryTimeEntryId = e.MinistryTimeEntryId
      JOIN Person p ON p.PersonId = ep.PersonId
      WHERE ${where.join(' AND ')}
      GROUP BY p.PersonId
      ORDER BY TotalTicks DESC, Outings DESC
    ''', args));
  }

  /// Détail mensuel (clé "YYYY-MM") : ticks de prédication, crédit, sorties, jours actifs.
  Future<List<Map<String, dynamic>>> getMonthlyBreakdown(DateTime start, DateTime end) async {
    final me = await getOrCreateMePerson();
    return SensitiveFields.openRows(await _db.rawQuery('''
      SELECT substr(Date, 1, 7) AS Month,
        COALESCE(SUM(DurationTicks), 0) AS Ticks,
        COALESCE(SUM(CreditTicks), 0) AS Credit,
        COUNT(*) AS Outings,
        COUNT(DISTINCT substr(Date, 1, 10)) AS Days
      FROM MinistryTimeEntry
      WHERE PersonId = ? AND Date >= ? AND Date < ?
      GROUP BY Month
      ORDER BY Month ASC
    ''', [me.personId, start.toIso8601String(), end.toIso8601String()]));
  }

  /// Ticks de prédication passés sur des périodes liées à un étudiant biblique.
  Future<int> getBibleStudyMinistryTicks(DateTime start, DateTime end) async {
    final me = await getOrCreateMePerson();
    final rows = SensitiveFields.openRows(await _db.rawQuery('''
      SELECT COALESCE(SUM(e.DurationTicks), 0) AS total
      FROM MinistryTimeEntry e
      WHERE e.PersonId = ? AND e.Date >= ? AND e.Date < ?
        AND EXISTS (SELECT 1 FROM MinistryTimeEntryBibleStudent b
                    WHERE b.MinistryTimeEntryId = e.MinistryTimeEntryId)
    ''', [me.personId, start.toIso8601String(), end.toIso8601String()]));
    return (rows.first['total'] as int?) ?? 0;
  }

  /// Supprime les séances planifiées automatiquement (avec repère, non
  /// terminées, dans le futur) pour éviter les doublons quand on en replanifie une.
  Future<void> deletePlannedBibleStudySessions(int bibleStudyId) async {
    await _db.delete(
      'BibleStudyMap',
      where: 'BibleStudyId = ? AND IsCompleted = 0 AND BlockType != 0 AND Date > ?',
      whereArgs: [bibleStudyId, DateTime.now().toIso8601String()],
    );
    await _recomputeBibleStudyAggregates(bibleStudyId);
  }

  /// Prochain créneau du cours : même jour de semaine et même heure que
  /// [slot], une semaine plus tard au minimum, toujours après aujourd'hui.
  DateTime _nextClassSlot(DateTime slot) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var next = DateTime(slot.year, slot.month, slot.day, slot.hour, slot.minute)
        .add(const Duration(days: 7));
    while (!DateTime(next.year, next.month, next.day).isAfter(today)) {
      next = next.add(const Duration(days: 7));
    }
    return next;
  }

  /// Études ayant une séance "à faire" dans la même publication que
  /// [publication] (permet d'attribuer automatiquement la lecture suivante).
  Future<List<Map<String, dynamic>>> getActiveStudiesForPublication(
    PublicationDocumentSelection publication,
  ) async {
    return SensitiveFields.openRows(await _db.rawQuery(
      '''
      SELECT DISTINCT bs.BibleStudyId AS BibleStudyId, p.FirstName, p.LastName
      FROM BibleStudyMap bsm
      JOIN Location l ON l.LocationId = bsm.LocationId
      JOIN BibleStudy bs ON bs.BibleStudyId = bsm.BibleStudyId
      JOIN Person p ON p.PersonId = bs.StudentId
      WHERE bsm.IsCompleted = 0 AND bsm.BlockType != 0
        AND l.KeySymbol = ? AND l.IssueTagNumber = ?
      ''',
      [publication.keySymbol, publication.issueTagNumber],
    ));
  }

  /// Enregistre un clic sur un paragraphe / verset pour un cours biblique.
  ///
  /// - Premier clic (aucune séance "à faire") : crée la séance qui commence
  ///   à ce repère.
  /// - Clic plus loin : la séance "à faire" devient effectuée (sa portion va de
  ///   son repère jusqu'au repère précédent celui cliqué) et une nouvelle
  ///   séance est planifiée à l'heure fixe du cours, à partir du repère cliqué.
  /// - Clic avant / sur le repère de départ : on déplace simplement le départ.
  ///
  /// Retourne le type d'action : 'started', 'moved' ou 'completed', ainsi que
  /// le repère de début de la portion terminée et la date de la prochaine séance.
  Future<({String kind, int? doneFrom, DateTime? next})> registerBibleStudyReading({
    required int bibleStudyId,
    required PublicationDocumentSelection publication,
    required int blockType,
    required int blockId,
  }) async {
    final now = DateTime.now();
    final locationId = await _getOrCreateDocumentLocation(publication);

    final planned = await _db.query(
      'BibleStudyMap',
      where: 'BibleStudyId = ? AND IsCompleted = 0 AND BlockType != 0',
      whereArgs: [bibleStudyId],
      orderBy: 'Date DESC, BibleStudyMapId DESC',
      limit: 1,
    );

    if (planned.isEmpty) {
      // Première séance, ou toutes terminées : on programme la suivante.
      final last = await getBibleStudySessions(bibleStudyId);
      final lastDate = last.isEmpty ? null : DateTime.tryParse((last.first['Date'] as String?) ?? '');
      final date = lastDate == null ? now : _nextClassSlot(lastDate);
      await addBibleStudySession(
        bibleStudyId: bibleStudyId,
        publication: publication,
        blockType: blockType,
        blockId: blockId,
        dateTime: date,
      );
      return (kind: 'started', doneFrom: null, next: date);
    }

    final cur = planned.first;
    final curStart = cur['BlockIdentifier'] as int?;
    final curDate = DateTime.tryParse((cur['Date'] as String?) ?? '') ?? now;
    final sameDoc = cur['LocationId'] == locationId && cur['BlockType'] == blockType;

    if (sameDoc && curStart != null && blockId <= curStart) {
      await _db.update(
        'BibleStudyMap',
        {'BlockIdentifier': blockId},
        where: 'BibleStudyMapId = ?',
        whereArgs: [cur['BibleStudyMapId']],
      );
      return (kind: 'moved', doneFrom: null, next: curDate);
    }

    // Séance effectuée (date réelle si elle a eu lieu plus tôt que prévu).
    await _db.update(
      'BibleStudyMap',
      {
        'IsCompleted': 1,
        'Date': (curDate.isAfter(now) ? now : curDate).toIso8601String(),
      },
      where: 'BibleStudyMapId = ?',
      whereArgs: [cur['BibleStudyMapId']],
    );

    final next = _nextClassSlot(curDate);
    await addBibleStudySession(
      bibleStudyId: bibleStudyId,
      publication: publication,
      blockType: blockType,
      blockId: blockId,
      dateTime: next,
    );
    return (kind: 'completed', doneFrom: curStart, next: next);
  }

  String _monthYearLabel(int year, int month) {
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    return '${months[month - 1]} $year';
  }
}