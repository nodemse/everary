import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_tables.dart';
import 'package:everary/core/platform/background.dart';

// =============================================================================
//  DELTAS DE LA BASE userData.db
//
//  Principe :
//   - Aucun changement de version de schéma (la base reste en v16, compatible
//     avec l'autre application). Les colonnes `Guid` manquantes sont ajoutées
//     à l'exécution par [UserdataDeltaService.ensureGuids].
//   - Chaque ligne est identifiée par une clé STABLE (GUID ou clé naturelle),
//     jamais par son id auto-incrémenté (qui diffère d'un appareil à l'autre).
//   - Rien ne tourne pendant l'utilisation : le delta est calculé uniquement
//     quand on le demande, en comparant l'état actuel à un instantané
//     (hash par ligne) pris lors du dernier échange.
//   - Playlists / médias indépendants / PersonContactLink sont exclus.
// =============================================================================

enum DeltaConflictPolicy { newest, mine, theirs }

class DeltaCategory {
  final String id;
  final String label;
  final List<String> entities;
  const DeltaCategory(this.id, this.label, this.entities);
}

class _Spec {
  final String entity;
  final String table;
  final String? idCol; // null => clé primaire composite (table de liaison)
  final String guidCol;
  final List<String> cols; // colonnes copiées telles quelles
  final Map<String, String> refs; // colonne FK -> entité cible
  final Set<String> optional; // FK pouvant rester NULL si la cible manque
  final List<String> keyCols; // vide => la clé est le GUID
  final String? tsCol;
  final String? where;
  final bool noDelete;
  final List<List<String>> cascade; // [table, colonne] supprimés avec la ligne

  const _Spec({
    required this.entity,
    required this.table,
    this.idCol,
    this.guidCol = 'Guid',
    this.cols = const [],
    this.refs = const {},
    this.optional = const {},
    this.keyCols = const [],
    this.tsCol,
    this.where,
    this.noDelete = false,
    this.cascade = const [],
  });

  bool get hasGuid => keyCols.isEmpty;
}

const List<String> _locCols = [
  'Type', 'BookNumber', 'ChapterNumber', 'DocumentId', 'Track',
  'IssueTagNumber', 'KeySymbol', 'MepsLanguage', 'Specialty', 'Edition',
];

// Ordre = ordre de dépendance (les cibles des FK avant les lignes qui les utilisent)
final List<_Spec> _specs = [
  const _Spec(entity: 'Location', table: 'Location', idCol: 'LocationId', cols: [..._locCols, 'Title'], keyCols: _locCols, noDelete: true),
  _Spec(entity: 'Tag', table: 'Tag', idCol: 'TagId', cols: ['Type', 'Name'], keyCols: ['Type', 'Name'], where: 'Type IN (0, 1)', cascade: [['TagMap', 'TagId']]),
  _Spec(entity: 'UserMark', table: 'UserMark', idCol: 'UserMarkId', guidCol: 'UserMarkGuid', cols: ['ColorIndex', 'StyleIndex', 'Version'], refs: {'LocationId': 'Location'}, cascade: [['BlockRange', 'UserMarkId']]),
  _Spec(entity: 'BlockRange', table: 'BlockRange', idCol: 'BlockRangeId', cols: ['BlockType', 'Identifier', 'StartToken', 'EndToken'], refs: {'UserMarkId': 'UserMark'}, keyCols: ['UserMarkId', 'BlockType', 'Identifier', 'StartToken', 'EndToken']),
  _Spec(entity: 'Note', table: 'Note', idCol: 'NoteId', cols: ['Title', 'Content', 'LastModified', 'Created', 'BlockType', 'BlockIdentifier'], refs: {'UserMarkId': 'UserMark', 'LocationId': 'Location'}, optional: {'UserMarkId', 'LocationId'}, tsCol: 'LastModified', cascade: [['TagMap', 'NoteId']]),
  _Spec(entity: 'NoteTag', table: 'TagMap', idCol: 'TagMapId', cols: ['Position'], refs: {'TagId': 'Tag', 'NoteId': 'Note'}, keyCols: ['TagId', 'NoteId'], where: 'NoteId IS NOT NULL'),
  _Spec(entity: 'LocationTag', table: 'TagMap', idCol: 'TagMapId', cols: ['Position'], refs: {'TagId': 'Tag', 'LocationId': 'Location'}, keyCols: ['TagId', 'LocationId'], where: 'LocationId IS NOT NULL'),
  _Spec(entity: 'Bookmark', table: 'Bookmark', idCol: 'BookmarkId', cols: ['Slot', 'Title', 'Snippet', 'BlockType', 'BlockIdentifier'], refs: {'LocationId': 'Location', 'PublicationLocationId': 'Location'}, keyCols: ['PublicationLocationId', 'Slot']),
  _Spec(entity: 'InputField', table: 'InputField', cols: ['TextTag', 'Value'], refs: {'LocationId': 'Location'}, keyCols: ['LocationId', 'TextTag']),
  _Spec(entity: 'Congregation', table: 'Congregation', idCol: 'CongregationId', cols: ['Name', 'FormattedName', 'Address', 'LanguageCode', 'Latitude', 'Longitude', 'WeekendWeekday', 'WeekendTime', 'MidweekWeekday', 'MidweekTime']),
  _Spec(entity: 'Person', table: 'Person', idCol: 'PersonId', cols: ['FirstName', 'LastName', 'DateOfBirthDay', 'Address', 'PhoneNumber', 'Email', 'DateBaptism', 'Comment', 'Me'], refs: {'CongregationId': 'Congregation'}, optional: {'CongregationId'}, cascade: [['PersonStatus', 'PersonId'], ['PersonRole', 'PersonId'], ['PersonContactLink', 'PersonId']]),
  _Spec(entity: 'PersonStatus', table: 'PersonStatus', idCol: 'PersonStatusId', cols: ['StatusType', 'StartDate', 'EndDate', 'GoalHours'], refs: {'PersonId': 'Person'}),
  _Spec(entity: 'PersonRole', table: 'PersonRole', idCol: 'PersonRoleId', cols: ['RoleType', 'StartDate', 'EndDate'], refs: {'PersonId': 'Person'}),
  _Spec(entity: 'NewVisit', table: 'NewVisit', idCol: 'NewVisitId', refs: {'PersonId': 'Person', 'ProclaimerId': 'Person'}, cascade: [['NewVisitMap', 'NewVisitId']]),
  _Spec(entity: 'NewVisitMap', table: 'NewVisitMap', idCol: 'NewVisitMapId', cols: ['Date', 'BlockType', 'BlockIdentifier', 'Notes'], refs: {'NewVisitId': 'NewVisit', 'LocationId': 'Location', 'AccompanyingPerson': 'Person'}, optional: {'AccompanyingPerson'}),
  _Spec(entity: 'BibleStudy', table: 'BibleStudy', idCol: 'BibleStudyId', cols: ['DurationTicks', 'Date'], refs: {'StudentId': 'Person', 'TeacherId': 'Person'}, cascade: [['BibleStudyMap', 'BibleStudyId']]),
  _Spec(entity: 'BibleStudyMap', table: 'BibleStudyMap', idCol: 'BibleStudyMapId', cols: ['BlockType', 'BlockIdentifier', 'DurationTicks', 'Date', 'IsCompleted', 'Notes'], refs: {'BibleStudyId': 'BibleStudy', 'LocationId': 'Location', 'AccompanyingPerson': 'Person'}, optional: {'AccompanyingPerson'}),
  _Spec(entity: 'MinistryTimeEntry', table: 'MinistryTimeEntry', idCol: 'MinistryTimeEntryId', cols: ['Date', 'DurationTicks', 'CreditTicks', 'Notes'], refs: {'PersonId': 'Person'}, cascade: [['MinistryTimeEntryPerson', 'MinistryTimeEntryId'], ['MinistryTimeEntryBibleStudent', 'MinistryTimeEntryId']]),
  _Spec(entity: 'MinistryTimeEntryPerson', table: 'MinistryTimeEntryPerson', refs: {'MinistryTimeEntryId': 'MinistryTimeEntry', 'PersonId': 'Person'}, keyCols: ['MinistryTimeEntryId', 'PersonId']),
  _Spec(entity: 'MinistryTimeEntryBibleStudent', table: 'MinistryTimeEntryBibleStudent', refs: {'MinistryTimeEntryId': 'MinistryTimeEntry', 'PersonId': 'Person'}, keyCols: ['MinistryTimeEntryId', 'PersonId']),
  // Une table par fonctionnalité ; les parents sont listés avant leurs enfants
  for (final table in everaryTables)
    _Spec(entity: table.name, table: table.name, idCol: 'ItemId', cols: table.syncedColumns, tsCol: 'LastModified'),
];

/// Entités toujours appliquées (nécessaires à la résolution des références).
const Set<String> _supportEntities = {'Location', 'Tag'};

/// Catégories proposées dans l'import partiel.
final List<DeltaCategory> deltaCategories = [
  DeltaCategory('highlights', 'Surlignages', ['UserMark', 'BlockRange']),
  DeltaCategory('notes', 'Notes', ['Note', 'NoteTag']),
  DeltaCategory('tags', 'Tags et favoris', ['LocationTag']),
  DeltaCategory('bookmarks', 'Signets', ['Bookmark']),
  DeltaCategory('inputs', 'Champs de saisie', ['InputField']),
  DeltaCategory('people', 'Personnes, visites, études', ['Congregation', 'Person', 'PersonStatus', 'PersonRole', 'NewVisit', 'NewVisitMap', 'BibleStudy', 'BibleStudyMap']),
  DeltaCategory('ministry', 'Temps de ministère', ['MinistryTimeEntry', 'MinistryTimeEntryPerson', 'MinistryTimeEntryBibleStudent']),
  DeltaCategory('everary', 'Territoires, courrier, étude et agenda', [for (final table in everaryTables) table.name]),
];

// -----------------------------------------------------------------------------
//  Structures
// -----------------------------------------------------------------------------

class _Row {
  final String key;
  final int? id;
  final Map<String, Object?> data;
  final Map<String, int?> refIds;
  final String hash;
  final String? ts;
  _Row(this.key, this.id, this.data, this.refIds, this.hash, this.ts);
}

class _Local {
  final Map<String, Map<String, _Row>> rows = {};
  final Map<String, Map<String, int>> keyToId = {};
  final Map<int, Set<int>> tagPos = {}; // TagId -> positions déjà prises (évite une requête par ligne)
}

/// Une écriture préparée (ajout ou modification), exécutée en groupe.
class _Op {
  final _Spec s;
  final String key;
  final Map<String, Object?> data;
  final String? ts;
  final _Row? existing;
  final Map<String, Object?> values = {};
  final Map<String, int?> refIds = {};
  _Op(this.s, this.key, this.data, this.ts, this.existing);
}

/// Rend la main à l'interface dès qu'on a travaillé plus de ~8 ms d'affilée :
/// le dialogue de progression reste animé même pendant un gros calcul sur le thread principal.
class _Pacer {
  final Stopwatch _sw = Stopwatch()..start();
  Future<void> tick() async {
    if (_sw.elapsedMilliseconds >= 8) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
      _sw.reset();
    }
  }
}

final _Pacer _pacer = _Pacer();

/// Lecture du fichier + décompression + JSON dans un isolate : le thread principal ne touche plus aux octets.
Map<String, dynamic> _parsePackageFile(String path) => _parsePackage(File(path).readAsBytesSync());

/// Encodage JSON + zip + écriture du delta dans un isolate (un delta complet = toute la base).
void _writeDeltaZip(List<Object> args) {
  final path = args[0] as String;
  final manifest = args[1] as Map<String, dynamic>;
  final entities = args[2] as Map<String, dynamic>;

  final manifestBytes = utf8.encode(jsonEncode(manifest));
  final deltaBytes = utf8.encode(jsonEncode({'entities': entities}));
  final archive = Archive()
    ..addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes))
    ..addFile(ArchiveFile('delta.json', deltaBytes.length, deltaBytes));
  File(path).writeAsBytesSync(ZipEncoder().encode(archive), flush: true);
}

/// Lecture de l'état (instantané de hashes) dans un isolate.
_State? _decodeState(String text) {
  final json = jsonDecode(text) as Map<String, dynamic>;
  return _State(
    json['deviceId'] as String,
    json['seq'] as int,
    (json['applied'] as Map<String, dynamic>).map((k, v) => MapEntry(k, List<int>.from(v as List))),
    (json['snapshot'] as Map<String, dynamic>).map((k, v) => MapEntry(k, Map<String, String>.from(v as Map))),
  );
}

String _encodeState(Map<String, Object?> payload) => jsonEncode(payload);

/// Décompression + JSON dans un isolate : l'interface ne se fige plus sur un gros delta.
Map<String, dynamic> _parsePackage(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final manifestFile = archive.files.where((f) => f.name == 'manifest.json').firstOrNull;
  final deltaFile = archive.files.where((f) => f.name == 'delta.json').firstOrNull;
  if (manifestFile == null || deltaFile == null) {
    throw const FormatException('Fichier delta invalide');
  }
  final manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>)) as Map<String, dynamic>;
  if (manifest['format'] != 'everary-delta') {
    throw const FormatException('Ce fichier n\'est pas un delta Everary');
  }
  final delta = jsonDecode(utf8.decode(deltaFile.content as List<int>)) as Map<String, dynamic>;
  return {'manifest': manifest, 'delta': delta};
}

class _State {
  String deviceId;
  int seq;
  Map<String, List<int>> applied; // deviceId -> numéros de deltas déjà appliqués
  Map<String, Map<String, String>> snapshot; // entité -> clé -> hash
  _State(this.deviceId, this.seq, this.applied, this.snapshot);
}

class _MissingRef implements Exception {
  final String what;
  _MissingRef(this.what);
  @override
  String toString() => 'Référence introuvable : $what';
}

class DeltaPackage {
  final String deviceId;
  final String deviceName;
  final int seq;
  final DateTime createdAt;
  final bool isFull;
  final Map<String, dynamic> entities; // entité -> {u: [...], d: [...]}

  DeltaPackage({
    required this.deviceId,
    required this.deviceName,
    required this.seq,
    required this.createdAt,
    required this.isFull,
    required this.entities,
  });

  int get totalChanges {
    var n = 0;
    for (final e in entities.values) {
      n += ((e['u'] as List?)?.length ?? 0) + ((e['d'] as List?)?.length ?? 0);
    }
    return n;
  }

  /// Nombre de modifications par catégorie (pour l'écran d'import partiel).
  Map<String, int> countsByCategory() {
    final out = <String, int>{};
    for (final c in deltaCategories) {
      var n = 0;
      for (final ent in c.entities) {
        final e = entities[ent];
        if (e == null) continue;
        n += ((e['u'] as List?)?.length ?? 0) + ((e['d'] as List?)?.length ?? 0);
      }
      out[c.id] = n;
    }
    return out;
  }
}

class PendingDelta {
  final File file;
  final String fileName;
  final int seq;
  final int upserts;
  final int deletes;
  final bool isFull;
  final Map<String, Map<String, String>> _newSnapshot;
  final _State _state;

  PendingDelta._(this.file, this.fileName, this.seq, this.upserts, this.deletes, this.isFull, this._newSnapshot, this._state);

  /// À appeler une fois le delta réellement envoyé / partagé.
  Future<void> commit() async {
    _state.seq = seq;
    _state.snapshot = _newSnapshot;
    await UserdataDeltaService._saveState(_state);
  }
}

class DeltaApplyResult {
  int added = 0;
  int updated = 0;
  int deleted = 0;
  int conflicts = 0;
  int keptLocal = 0;
  int failed = 0;
  final List<String> problems = [];
  int packages = 0;
}

class DeltaFileName {
  final String deviceId;
  final int seq;
  const DeltaFileName(this.deviceId, this.seq);

  static String build(String deviceId, int seq) => 'everary_delta_${deviceId}_${seq.toString().padLeft(6, '0')}.jwdelta';

  static final RegExp _re = RegExp(r'^everary_delta_([0-9a-fA-F-]+)_(\d+)\.jwdelta$');

  static DeltaFileName? tryParse(String name) {
    final m = _re.firstMatch(name);
    if (m == null) return null;
    return DeltaFileName(m.group(1)!, int.parse(m.group(2)!));
  }
}

// -----------------------------------------------------------------------------
//  Service
// -----------------------------------------------------------------------------

class UserdataDeltaService {
  static final UserdataDeltaService _instance = UserdataDeltaService._();
  factory UserdataDeltaService() => _instance;
  UserdataDeltaService._();

  static const String _meGuid = '00000000-0000-4000-8000-000000000001';

  static const String _uuidSql =
      "lower(hex(randomblob(4)) || '-' || hex(randomblob(2)) || '-4' || substr(hex(randomblob(2)),2) || '-' || substr('89ab', abs(random()) % 4 + 1, 1) || substr(hex(randomblob(2)),2) || '-' || hex(randomblob(6)))";

  static const List<String> _guidTables = [
    'Person', 'PersonStatus', 'PersonRole', 'NewVisit', 'NewVisitMap',
    'BibleStudy', 'BibleStudyMap', 'MinistryTimeEntry',
  ];

  static _State? _cache;

  // ---------------------------------------------------------------------------
  //  GUID : ajout de la colonne si absente + remplissage (sans migration)
  // ---------------------------------------------------------------------------

  Future<void> ensureGuids([Database? database]) async {
    final db = database ?? UserdataDatabase().database;

    // Une seule lecture du schéma pour toutes les tables
    final master = await db.rawQuery("SELECT type, name FROM sqlite_master WHERE type IN ('table', 'trigger')");
    final tables = <String>{for (final r in master) if (r['type'] == 'table') r['name'] as String};
    final triggers = <String>{for (final r in master) if (r['type'] == 'trigger') r['name'] as String};

    // Quelles tables ont VRAIMENT besoin d'une écriture ? (cas courant : aucune -> zéro commit, zéro fsync)
    final fixes = <String, bool>{}; // table -> la colonne Guid existe déjà ?
    for (final table in _guidTables) {
      if (!tables.contains(table)) continue;

      final info = await db.rawQuery('PRAGMA table_info("$table")');
      final hasGuid = info.any((c) => c['name'] == 'Guid');

      var needs = !hasGuid || !triggers.contains('TR_Everary_Guid_$table');
      if (!needs) {
        final missing = await db.rawQuery('SELECT 1 FROM "$table" WHERE "Guid" IS NULL OR "Guid" = \'\' LIMIT 1');
        needs = missing.isNotEmpty;
      }
      if (needs) fixes[table] = hasGuid;
    }

    if (fixes.isNotEmpty) {
      // Toutes les écritures dans UNE transaction (avant : un commit par instruction)
      await db.transaction((txn) async {
        for (final e in fixes.entries) {
          final table = e.key;
          if (!e.value) {
            await txn.execute('ALTER TABLE "$table" ADD COLUMN "Guid" TEXT');
          }
          await txn.execute('UPDATE "$table" SET "Guid" = $_uuidSql WHERE "Guid" IS NULL OR "Guid" = \'\'');

          // Ancien nom du trigger (avant le renommage du projet)
          await txn.execute('DROP TRIGGER IF EXISTS "TR_JwLife_Guid_$table"');

          // Les futures lignes (même créées par du code qui ne connaît pas la colonne) reçoivent un GUID
          await txn.execute('''
            CREATE TRIGGER IF NOT EXISTS "TR_Everary_Guid_$table" AFTER INSERT ON "$table"
            WHEN NEW."Guid" IS NULL OR NEW."Guid" = ''
            BEGIN UPDATE "$table" SET "Guid" = $_uuidSql WHERE rowid = NEW.rowid; END;
          ''');
        }
      });
    }

    // « Moi » : GUID fixe, identique sur tous les appareils (évite les doublons de Person)
    if (tables.contains('Person')) {
      await db.rawUpdate(
        'UPDATE Person SET Guid = ? WHERE Me = 1 AND PersonId = (SELECT MIN(PersonId) FROM Person WHERE Me = 1) AND (Guid IS NULL OR Guid != ?)',
        [_meGuid, _meGuid],
      );
    }
  }

  // ---------------------------------------------------------------------------
  //  État persistant (hors de userData.db : il ne doit pas partir dans les sauvegardes)
  // ---------------------------------------------------------------------------

  static Future<File> _stateFile() async {
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'everary_delta_state.json'));
  }

  static Future<_State> _loadState() async {
    if (_cache != null) return _cache!;
    final file = await _stateFile();
    if (await file.exists()) {
      try {
        final text = await file.readAsString();
        _cache = await runInBackground(() => _decodeState(text)); // gros JSON : hors thread UI
        return _cache!;
      } catch (e) {
        AppLogger.logger.w('État des deltas illisible, réinitialisation', error: e);
      }
    }
    _cache = _State(const Uuid().v4(), 0, {}, {});
    await _saveState(_cache!);
    return _cache!;
  }

  static Future<void> _saveState(_State s) async {
    final file = await _stateFile();
    final payload = <String, Object?>{
      'deviceId': s.deviceId,
      'seq': s.seq,
      'applied': s.applied,
      'snapshot': s.snapshot,
    };
    final json = await runInBackground(() => _encodeState(payload)); // encodage hors thread UI
    await file.writeAsString(json, flush: true);
    _cache = s;
  }

  Future<String> getDeviceId() async => (await _loadState()).deviceId;

  /// À appeler juste après une restauration complète (fichier ou Drive) ou un envoi
  /// complet de la sauvegarde : tout ce qui existe maintenant est considéré comme déjà
  /// synchronisé, donc le prochain delta ne contiendra que les changements suivants
  /// (au lieu de renvoyer toute la base).
  Future<void> markCurrentAsSynced() async {
    await _waitPendingSync();
    await _markCurrentAsSyncedNow();
  }

  Future<void>? _pendingSync;

  /// Même chose que [markCurrentAsSynced], mais SANS faire attendre l'appelant : après une restauration
  /// complète, le dialogue se ferme tout de suite pendant que l'instantané se recalcule en arrière-plan.
  /// Toute opération delta (création / application) attend automatiquement la fin de ce calcul.
  /// Au pire (appli fermée entre-temps), le prochain delta sera un delta complet : jamais de perte.
  void scheduleMarkCurrentAsSynced() {
    _pendingSync = _markCurrentAsSyncedNow().catchError((Object e, StackTrace st) {
      AppLogger.logger.w('Instantané des deltas (arrière-plan) échoué', error: e);
    }).whenComplete(() => _pendingSync = null);
  }

  Future<void> _waitPendingSync() async {
    final pending = _pendingSync;
    if (pending != null) await pending;
  }

  Future<void> _markCurrentAsSyncedNow() async {
    final db = UserdataDatabase().database;
    await ensureGuids(db);
    final st = await _loadState();
    final cur = await _readAll(db);
    st.snapshot = {
      for (final s in _specs) s.entity: {for (final e in cur.rows[s.entity]!.entries) e.key: e.value.hash},
    };
    await _saveState(st);
  }

  /// À appeler si on veut repartir de zéro (le prochain delta sera complet).
  Future<void> resetState() async {
    await _waitPendingSync();
    final s = await _loadState();
    s.snapshot = {};
    s.seq = 0;
    s.applied = {};
    await _saveState(s);
  }

  /// Parmi des fichiers Drive, ceux qui manquent à CET appareil (triés par appareil puis numéro).
  Future<List<T>> filterMissing<T>(List<T> files, String Function(T) nameOf) async {
    final s = await _loadState();
    final missing = <MapEntry<DeltaFileName, T>>[];
    for (final f in files) {
      final parsed = DeltaFileName.tryParse(nameOf(f));
      if (parsed == null) continue;
      if (parsed.deviceId == s.deviceId) continue;
      if ((s.applied[parsed.deviceId] ?? const []).contains(parsed.seq)) continue;
      missing.add(MapEntry(parsed, f));
    }
    missing.sort((a, b) {
      final c = a.key.deviceId.compareTo(b.key.deviceId);
      return c != 0 ? c : a.key.seq.compareTo(b.key.seq);
    });
    return missing.map((e) => e.value).toList();
  }

  // ---------------------------------------------------------------------------
  //  Lecture de la base -> lignes avec clés stables + hash
  // ---------------------------------------------------------------------------

  static String _hash(Map<String, Object?> data) => md5.convert(utf8.encode(jsonEncode(data))).toString();

  Future<_Local> _readAll(DatabaseExecutor db, {Set<String>? only}) async {
    final local = _Local();
    final tables = (await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'")).map((r) => r['name'] as String).toSet();

    final idToKey = <String, Map<int, String>>{};
    final usedLocations = <int>{};
    List<Map<String, Object?>> locRaw = [];

    for (final s in _specs) {
      local.rows[s.entity] = {};
      local.keyToId[s.entity] = {};
      idToKey[s.entity] = {};
      if (only != null && !only.contains(s.entity)) continue; // inutile pour ce delta : on ne lit pas
      if (!tables.contains(s.table)) continue;

      final raw = await db.rawQuery('SELECT * FROM "${s.table}"${s.where != null ? ' WHERE ${s.where}' : ''}');

      if (s.entity == 'Location') {
        locRaw = raw;
        for (final r in raw) {
          await _pacer.tick();
          final id = r['LocationId'] as int;
          final key = jsonEncode(_locCols.map((c) => r[c]).toList());
          idToKey['Location']![id] = key;
          local.keyToId['Location']![key] = id;
        }
        continue;
      }

      for (final r in raw) {
        await _pacer.tick();
        final row = _buildRow(s, r, idToKey, usedLocations);
        if (row == null) continue;
        local.rows[s.entity]![row.key] = row;
        if (row.id != null) {
          idToKey[s.entity]![row.id!] = row.key;
          local.keyToId[s.entity]![row.key] = row.id!;
        }
      }
    }

    // Seules les Location réellement utilisées participent au delta
    final locSpec = _specs.first;
    for (final r in locRaw) {
      await _pacer.tick();
      final id = r['LocationId'] as int;
      if (!usedLocations.contains(id)) continue;
      final data = <String, Object?>{for (final c in locSpec.cols) c: r[c]};
      local.rows['Location']![idToKey['Location']![id]!] = _Row(idToKey['Location']![id]!, id, data, const {}, _hash(data), null);
    }

    return local;
  }

  _Row? _buildRow(_Spec s, Map<String, Object?> r, Map<String, Map<int, String>> idToKey, Set<int> usedLocations) {
    final data = <String, Object?>{};
    final refIds = <String, int?>{};
    final refKeys = <String, String?>{};

    for (final e in s.refs.entries) {
      final id = r[e.key] as int?;
      refIds[e.key] = id;
      String? k;
      if (id != null) {
        k = idToKey[e.value]?[id];
        if (k == null && !s.optional.contains(e.key)) return null; // référence orpheline
        if (e.value == 'Location' && k != null) usedLocations.add(id);
      }
      refKeys[e.key] = k;
    }

    for (final c in s.cols) {
      data[c] = r[c];
    }
    for (final e in s.refs.keys) {
      data[e] = refKeys[e];
    }

    String key;
    if (s.hasGuid) {
      final g = r[s.guidCol] as String?;
      if (g == null || g.isEmpty) return null;
      key = g;
    } else {
      key = jsonEncode(s.keyCols.map((c) => s.refs.containsKey(c) ? refKeys[c] : r[c]).toList());
    }

    final id = s.idCol == null ? null : r[s.idCol!] as int?;
    final ts = s.tsCol == null ? null : r[s.tsCol!] as String?;
    return _Row(key, id, data, refIds, _hash(data), ts);
  }

  // ---------------------------------------------------------------------------
  //  CRÉATION d'un delta
  // ---------------------------------------------------------------------------

  /// Calcule ce qui a changé depuis le dernier échange. `null` = rien à envoyer.
  Future<PendingDelta?> createPendingDelta() async {
    await _waitPendingSync();
    final db = UserdataDatabase().database;
    await ensureGuids(db);

    final st = await _loadState();
    final cur = await _readAll(db);

    final entities = <String, Map<String, dynamic>>{};
    var up = 0, del = 0;

    for (final s in _specs) {
      final rows = cur.rows[s.entity]!;
      final snap = st.snapshot[s.entity] ?? const <String, String>{};

      final upserts = <Map<String, dynamic>>[];
      for (final e in rows.entries) {
        await _pacer.tick();
        if (snap[e.key] != e.value.hash) {
          upserts.add({'k': e.key, 'd': e.value.data, if (e.value.ts != null) 't': e.value.ts});
        }
      }
      final deletes = s.noDelete ? <String>[] : snap.keys.where((k) => !rows.containsKey(k)).toList();

      if (upserts.isEmpty && deletes.isEmpty) continue;
      entities[s.entity] = {'u': upserts, 'd': deletes};
      up += upserts.length;
      del += deletes.length;
    }

    if (up == 0 && del == 0) return null;

    final isFull = st.snapshot.isEmpty;
    final seq = st.seq + 1;
    final deviceName = await UserdataDatabase().getDeviceName();

    final manifest = {
      'format': 'everary-delta',
      'version': 1,
      'deviceId': st.deviceId,
      'deviceName': deviceName,
      'seq': seq,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'full': isFull,
      'upserts': up,
      'deletes': del,
    };

    final tmp = await getTemporaryDirectory();
    final fileName = DeltaFileName.build(st.deviceId, seq);
    final file = File(p.join(tmp.path, fileName));
    // JSON + zip + écriture dans un isolate (un delta complet peut représenter toute la base)
    await runInBackground(() => _writeDeltaZip([file.path, manifest, entities]));

    final newSnapshot = <String, Map<String, String>>{};
    for (final s in _specs) {
      newSnapshot[s.entity] = {for (final e in cur.rows[s.entity]!.entries) e.key: e.value.hash};
    }
    // Les Location devenues inutilisées restent connues (jamais supprimées)
    final oldLoc = st.snapshot['Location'];
    if (oldLoc != null) {
      for (final e in oldLoc.entries) {
        newSnapshot['Location']!.putIfAbsent(e.key, () => e.value);
      }
    }

    return PendingDelta._(file, fileName, seq, up, del, isFull, newSnapshot, st);
  }

  // ---------------------------------------------------------------------------
  //  LECTURE d'un fichier delta
  // ---------------------------------------------------------------------------

  Future<DeltaPackage> readPackage(File file) async {
    final path = file.path;
    final parsed = await runInBackground(() => _parsePackageFile(path));
    final manifest = parsed['manifest'] as Map<String, dynamic>;
    final delta = parsed['delta'] as Map<String, dynamic>;

    return DeltaPackage(
      deviceId: manifest['deviceId'] as String,
      deviceName: (manifest['deviceName'] as String?) ?? '',
      seq: manifest['seq'] as int,
      createdAt: DateTime.parse(manifest['createdAt'] as String),
      isFull: manifest['full'] == true,
      entities: _upgradeLegacyEntities(Map<String, dynamic>.from(delta['entities'] as Map)),
    );
  }

  /// Delta créé par un appareil encore sur la table unique : ses changements sont répartis
  /// dans les nouvelles tables.
  Map<String, dynamic> _upgradeLegacyEntities(Map<String, dynamic> entities) {
    final legacy = entities.remove(EverarySchema.legacyTable) as Map?;
    if (legacy == null) return entities;

    Map<String, dynamic> entityOf(String name) =>
        entities.putIfAbsent(name, () => <String, dynamic>{'u': <dynamic>[], 'd': <dynamic>[]}) as Map<String, dynamic>;

    for (final raw in (legacy['u'] as List?) ?? const []) {
      final change = raw as Map;
      final converted = EverarySchema.fromLegacy({...Map<String, Object?>.from(change['d'] as Map), 'Guid': change['k']});
      if (converted == null) continue;
      (entityOf(converted.table.name)['u'] as List).add({'k': change['k'], 'd': converted.values..remove('Guid'), 't': ?change['t']});
    }
    // Une suppression ne dit pas de quel type il s'agissait : les tables qui ne l'ont pas l'ignorent
    final deleted = (legacy['d'] as List?) ?? const [];
    if (deleted.isNotEmpty) {
      for (final table in everaryTables) {
        (entityOf(table.name)['d'] as List).addAll(deleted);
      }
    }
    return entities;
  }

  /// Ce delta vient-il de cet appareil ?
  Future<bool> isOwn(DeltaPackage pkg) async => pkg.deviceId == (await _loadState()).deviceId;

  // ---------------------------------------------------------------------------
  //  APPLICATION de deltas (à passer dans l'ordre : appareil puis numéro)
  // ---------------------------------------------------------------------------

  Set<String> _allowedEntities(Set<String>? categoryIds) {
    if (categoryIds == null) return {for (final s in _specs) s.entity};
    final out = <String>{..._supportEntities};
    for (final c in deltaCategories) {
      if (categoryIds.contains(c.id)) out.addAll(c.entities);
    }
    return out;
  }

  Future<DeltaApplyResult> applyPackages(
    List<DeltaPackage> packages, {
    DeltaConflictPolicy policy = DeltaConflictPolicy.newest,
    Set<String>? categoryIds, // null = tout
  }) async {
    await _waitPendingSync();
    final db = UserdataDatabase().database;
    await ensureGuids(db);

    final st = await _loadState();
    final allowed = _allowedEntities(categoryIds);

    // On ne lit que les tables réellement présentes dans les deltas (+ leurs dépendances)
    final present = <String>{};
    for (final pkg in packages) {
      for (final e in pkg.entities.entries) {
        final b = e.value as Map;
        if (((b['u'] as List?)?.isNotEmpty ?? false) || ((b['d'] as List?)?.isNotEmpty ?? false)) present.add(e.key);
      }
    }
    final local = await _readAll(db, only: _withDependencies(present.intersection(allowed)));
    _buildTagPositions(local);
    final result = DeltaApplyResult();
    final touched = <String, Set<String>>{};

    await db.transaction((txn) async {
      for (final pkg in packages) {
        await _applyOne(txn, pkg, st, local, allowed, policy, result, touched);
        result.packages++;
      }
    });

    // Les lignes qu'on vient d'appliquer ne doivent pas repartir dans MON prochain delta
    final after = touched.isEmpty ? _Local() : await _readAll(db, only: _withDependencies(touched.keys.toSet()));
    for (final e in touched.entries) {
      final snap = st.snapshot.putIfAbsent(e.key, () => {});
      for (final key in e.value) {
        final row = after.rows[e.key]?[key];
        if (row == null) {
          snap.remove(key);
        } else {
          snap[key] = row.hash;
        }
      }
    }

    // Marque les deltas appliqués (seulement si tout a été importé)
    if (categoryIds == null) {
      for (final pkg in packages) {
        if (pkg.deviceId == st.deviceId) continue;
        final list = st.applied.putIfAbsent(pkg.deviceId, () => []);
        if (!list.contains(pkg.seq)) list.add(pkg.seq);
      }
    }
    await _saveState(st);

    return result;
  }

  bool _incomingWins(DeltaConflictPolicy policy, String? localTs, String? incomingTs) {
    switch (policy) {
      case DeltaConflictPolicy.theirs:
        return true;
      case DeltaConflictPolicy.mine:
        return false;
      case DeltaConflictPolicy.newest:
        final l = localTs == null ? null : DateTime.tryParse(localTs);
        final i = incomingTs == null ? null : DateTime.tryParse(incomingTs);
        if (l == null || i == null) return true;
        return !i.isBefore(l);
    }
  }

  /// Entités à lire pour traiter [ents] : leurs références (FK), Location/Tag, et les deux TagMap ensemble.
  Set<String> _withDependencies(Set<String> ents) {
    final out = <String>{...ents, ..._supportEntities};
    if (out.contains('NoteTag') || out.contains('LocationTag')) out.addAll(const ['NoteTag', 'LocationTag']);
    var changed = true;
    while (changed) {
      changed = false;
      for (final s in _specs) {
        if (!out.contains(s.entity)) continue;
        for (final t in s.refs.values) {
          if (out.add(t)) changed = true;
        }
      }
    }
    return out;
  }

  void _buildTagPositions(_Local local) {
    for (final ent in const ['NoteTag', 'LocationTag']) {
      for (final r in (local.rows[ent] ?? const <String, _Row>{}).values) {
        final tagId = r.refIds['TagId'];
        final pos = (r.data['Position'] as num?)?.toInt();
        if (tagId != null && pos != null) local.tagPos.putIfAbsent(tagId, () => <int>{}).add(pos);
      }
    }
  }

  Future<void> _applyOne(
    Transaction txn,
    DeltaPackage pkg,
    _State st,
    _Local local,
    Set<String> allowed,
    DeltaConflictPolicy policy,
    DeltaApplyResult res,
    Map<String, Set<String>> touched,
  ) async {
    // 1) Ajouts / modifications, dans l'ordre des dépendances.
    //    Décisions en mémoire, puis UNE écriture groupée (batch) par entité :
    //    c'est ce qui rend l'import rapide (un seul aller-retour vers SQLite).
    for (final s in _specs) {
      if (!allowed.contains(s.entity)) continue;
      final ups = (pkg.entities[s.entity]?['u'] as List?) ?? const [];
      if (ups.isEmpty) continue;

      final todo = <_Op>[];
      for (final raw in ups) {
        await _pacer.tick();
        final key = raw['k'] as String;
        final data = Map<String, Object?>.from(raw['d'] as Map);
        final ts = raw['t'] as String?;
        final ex = local.rows[s.entity]![key];

        if (ex != null) {
          if (ex.hash == _hash(data)) {
            touched.putIfAbsent(s.entity, () => {}).add(key);
            continue;
          }
          if (st.snapshot[s.entity]?[key] != ex.hash) {
            res.conflicts++;
            if (!_incomingWins(policy, ex.ts, ts)) {
              res.keptLocal++;
              continue;
            }
          }
        }
        todo.add(_Op(s, key, data, ts, ex));
      }
      if (todo.isEmpty) continue;

      await _ensureSupportRows(txn, s, todo, local);

      final ops = <_Op>[];
      for (final op in todo) {
        await _pacer.tick();
        try {
          _prepare(op, local);
          ops.add(op);
        } on _MissingRef catch (e) {
          res.failed++;
          if (res.problems.length < 20) res.problems.add('${s.entity} : ${e.what}');
        }
      }
      await _flushWrites(txn, s, ops, local, res, touched);
    }

    // 2) Suppressions, dans l'ordre inverse (groupées elles aussi)
    for (final s in _specs.reversed) {
      if (s.noDelete || !allowed.contains(s.entity)) continue;
      final dels = (pkg.entities[s.entity]?['d'] as List?) ?? const [];
      if (dels.isEmpty) continue;

      final batch = txn.batch();
      final pending = <(String, int)>[]; // clé, index de l'instruction principale dans le batch
      var index = 0;

      for (final raw in dels) {
        await _pacer.tick();
        final k = raw as String;
        final ex = local.rows[s.entity]![k];
        touched.putIfAbsent(s.entity, () => {}).add(k);
        if (ex == null) continue;

        if (st.snapshot[s.entity]?[k] != ex.hash) {
          res.conflicts++;
          // Une suppression distante gagne sauf si ma version est plus récente (ou si je garde la mienne)
          final wins = policy == DeltaConflictPolicy.theirs ||
              (policy == DeltaConflictPolicy.newest && (ex.ts == null || (DateTime.tryParse(ex.ts!)?.isBefore(pkg.createdAt) ?? true)));
          if (!wins) {
            res.keptLocal++;
            touched[s.entity]!.remove(k);
            continue;
          }
        }

        if (ex.id != null) {
          for (final c in s.cascade) {
            batch.delete(c[0], where: '"${c[1]}" = ?', whereArgs: [ex.id]);
            index++;
          }
        }
        final w = _whereFor(s, ex.id, ex.refIds, ex.data);
        batch.delete(s.table, where: w.$1, whereArgs: w.$2);
        pending.add((k, index));
        index++;
      }
      if (pending.isEmpty) continue;

      final results = await batch.commit(continueOnError: true);
      for (final item in pending) {
        if (results[item.$2] is int) {
          local.rows[s.entity]!.remove(item.$1);
          local.keyToId[s.entity]!.remove(item.$1);
          res.deleted++;
        } else {
          res.failed++;
          if (res.problems.length < 20) res.problems.add('${s.entity} (suppression) : ${results[item.$2]}');
        }
      }
    }
  }

  /// Crée d'un coup les Location / Tag référencés par ces lignes et qui n'existent pas encore.
  Future<void> _ensureSupportRows(Transaction txn, _Spec s, List<_Op> todo, _Local local) async {
    final need = <String, Set<String>>{'Location': {}, 'Tag': {}};
    for (final op in todo) {
      for (final e in s.refs.entries) {
        final bucket = need[e.value];
        if (bucket == null) continue;
        final k = op.data[e.key] as String?;
        if (k != null && !local.keyToId[e.value]!.containsKey(k)) bucket.add(k);
      }
    }

    for (final ent in need.entries) {
      if (ent.value.isEmpty) continue;
      final keys = ent.value.toList();
      final batch = txn.batch();
      for (final k in keys) {
        final parts = jsonDecode(k) as List;
        if (ent.key == 'Location') {
          batch.insert('Location', {for (var i = 0; i < _locCols.length; i++) _locCols[i]: parts[i]});
        } else {
          batch.insert('Tag', {'Type': parts[0], 'Name': parts[1]});
        }
      }
      final results = await batch.commit(continueOnError: true);
      for (var i = 0; i < keys.length; i++) {
        if (results[i] is int) local.keyToId[ent.key]![keys[i]] = results[i] as int;
      }
    }
  }

  /// Calcule les valeurs SQL d'une ligne (références résolues, position de tag) sans toucher à la base.
  void _prepare(_Op op, _Local local) {
    final s = op.s;
    for (final c in s.cols) {
      op.values[c] = op.data[c];
    }
    for (final e in s.refs.entries) {
      final k = op.data[e.key] as String?;
      int? id;
      if (k != null) {
        id = local.keyToId[e.value]![k];
        if (id == null && !s.optional.contains(e.key)) throw _MissingRef('${e.value} $k');
      }
      op.refIds[e.key] = id;
      op.values[e.key] = id;
    }

    // TagMap : (TagId, Position) est UNIQUE -> on décale si la place est prise (calculé en mémoire)
    if (s.entity == 'NoteTag' || s.entity == 'LocationTag') {
      final tagId = op.values['TagId'] as int?;
      if (tagId != null) {
        var pos = (op.values['Position'] as num?)?.toInt() ?? 0;
        final used = local.tagPos.putIfAbsent(tagId, () => <int>{});
        final own = (op.existing?.data['Position'] as num?)?.toInt();
        if (used.contains(pos) && pos != own) {
          var max = -1;
          for (final u in used) {
            if (u > max) max = u;
          }
          pos = max + 1;
        }
        if (own != null) used.remove(own);
        used.add(pos);
        op.values['Position'] = pos;
      }
    }

    if (op.existing == null && s.hasGuid) op.values[s.guidCol] = op.key;
  }

  Future<void> _flushWrites(
    Transaction txn,
    _Spec s,
    List<_Op> ops,
    _Local local,
    DeltaApplyResult res,
    Map<String, Set<String>> touched,
  ) async {
    if (ops.isEmpty) return;

    void remember(_Op op, int? newId) {
      final id = op.existing?.id ?? (s.idCol != null ? newId : null);
      final stored = Map<String, Object?>.from(op.data);
      if (op.values.containsKey('Position') && (s.entity == 'NoteTag' || s.entity == 'LocationTag')) {
        stored['Position'] = op.values['Position'];
      }
      local.rows[s.entity]![op.key] = _Row(op.key, id, stored, op.refIds, _hash(stored), op.ts);
      if (id != null) local.keyToId[s.entity]![op.key] = id;
      touched.putIfAbsent(s.entity, () => {}).add(op.key);
      if (op.existing == null) {
        res.added++;
      } else {
        res.updated++;
      }
    }

    final batch = txn.batch();
    final pending = <_Op>[];
    for (final op in ops) {
      if (op.existing != null) {
        if (op.values.isEmpty) {
          remember(op, null); // rien à écrire
          continue;
        }
        final w = _whereFor(s, op.existing!.id, op.existing!.refIds, op.existing!.data);
        batch.update(s.table, op.values, where: w.$1, whereArgs: w.$2);
      } else {
        batch.insert(s.table, op.values);
      }
      pending.add(op);
    }
    if (pending.isEmpty) return;

    final results = await batch.commit(continueOnError: true);
    for (var i = 0; i < pending.length; i++) {
      final r = results[i];
      if (r is int) {
        remember(pending[i], r);
      } else {
        res.failed++;
        if (res.problems.length < 20) res.problems.add('${s.entity} : $r');
        AppLogger.logger.w('Delta : échec sur ${s.entity}', error: r);
      }
    }
  }

  (String, List<Object?>) _whereFor(_Spec s, int? id, Map<String, int?> refIds, Map<String, Object?> data) {
    if (s.idCol != null) return ('"${s.idCol}" = ?', [id]);
    final parts = <String>[];
    final args = <Object?>[];
    for (final c in s.keyCols) {
      parts.add('"$c" = ?');
      args.add(s.refs.containsKey(c) ? refIds[c] : data[c]);
    }
    return (parts.join(' AND '), args);
  }
}