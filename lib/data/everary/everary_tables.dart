import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/secure_vault.dart';

/// Tables Everary de userData.db : UNE table par fonctionnalité.
///
/// Pour savoir « qui a quoi », il suffit de lire [everaryTables] : nom de la table, lien vers le parent
/// et colonnes. L'application continue de manipuler des [EveraryItem] ; la conversion se fait ici.
///
/// Colonnes communes à toutes les tables :
///  - `Guid` : identifiant stable (synchronisation) ;
///  - `Date`, `Status`, `Position` : tris et requêtes ;
///  - `Extra` : champs sans colonne dédiée (JSON), pour ne jamais rien perdre ;
///  - `Sealed` : contenu chiffré quand le verrouillage est actif (les colonnes sont alors vides) ;
///  - `LastModified`.

enum ColumnKind { text, integer, real, boolean, json }

class EveraryColumn {
  const EveraryColumn(this.key, this.name, [this.kind = ColumnKind.text]);

  /// Clé dans [EveraryItem.data].
  final String key;

  /// Nom de la colonne SQL.
  final String name;
  final ColumnKind kind;

  String get sqlType => switch (kind) {
    ColumnKind.integer || ColumnKind.boolean => 'INTEGER',
    ColumnKind.real => 'REAL',
    _ => 'TEXT',
  };

  /// Valeur SQL, ou null si la valeur ne correspond pas au type de la colonne.
  Object? encode(Object? value) => switch (kind) {
    ColumnKind.text => value is String ? value : null,
    ColumnKind.integer => value is int ? value : null,
    ColumnKind.real => value is num ? value.toDouble() : null,
    ColumnKind.boolean => value is bool ? (value ? 1 : 0) : null,
    ColumnKind.json => value is List || value is Map ? jsonEncode(value) : null,
  };

  Object? decode(Object value) => switch (kind) {
    ColumnKind.boolean => value == 1,
    ColumnKind.json => jsonDecode(value as String),
    _ => value,
  };
}

class EveraryTable {
  const EveraryTable(this.type, this.name, this.columns, {this.parentColumn, this.parentTable});

  /// Type d'élément ([EveraryTypes]).
  final String type;
  final String name;
  final List<EveraryColumn> columns;

  /// Colonne qui désigne le parent (ex. `TerritoryGuid`) et table de ce parent.
  final String? parentColumn;
  final String? parentTable;

  /// Toutes les colonnes copiées par la synchronisation (hors `ItemId` et `Guid`).
  List<String> get syncedColumns => [
    ?parentColumn,
    'Date',
    'Status',
    'Position',
    for (final column in columns) column.name,
    'Extra',
    'Sealed',
    'LastModified',
  ];

  String get createSql =>
      '''
      CREATE TABLE IF NOT EXISTS "$name" (
        "ItemId" INTEGER PRIMARY KEY AUTOINCREMENT,
        "Guid" TEXT NOT NULL UNIQUE,
        ${parentColumn == null ? '' : '"$parentColumn" TEXT,'}
        "Date" TEXT,
        "Status" INTEGER NOT NULL DEFAULT 0,
        "Position" INTEGER NOT NULL DEFAULT 0,
        ${columns.map((c) => '"${c.name}" ${c.sqlType},').join('\n        ')}
        "Extra" TEXT,
        "Sealed" TEXT,
        "LastModified" TEXT NOT NULL
      );
    ''';

  /// Ligne complète (toutes les colonnes, sauf `ItemId`). [sealed] : contenu chiffré à la place des colonnes.
  Map<String, Object?> toRow(EveraryItem item, {String? sealed}) {
    final data = sealed == null ? Map<String, dynamic>.from(item.data) : <String, dynamic>{};
    final values = <String, Object?>{
      'Guid': item.guid,
      ?parentColumn: item.parentGuid,
      'Date': item.date,
      'Status': item.status,
      'Position': item.position,
    };
    for (final column in columns) {
      final encoded = column.encode(data[column.key]);
      values[column.name] = encoded;
      // Une valeur d'un type inattendu reste dans `data`, donc dans `Extra`
      if (encoded != null || data[column.key] == null) data.remove(column.key);
    }
    values['Extra'] = data.isEmpty ? null : jsonEncode(data);
    values['Sealed'] = sealed;
    values['LastModified'] = item.lastModified;
    return values;
  }

  EveraryItem fromRow(Map<String, Object?> row) {
    var data = <String, dynamic>{};
    var locked = false;
    final sealed = row['Sealed'] as String?;
    if (sealed != null) {
      final clear = SecureVault.decryptText(sealed);
      locked = clear == null;
      if (clear != null) data = _decodeMap(clear);
    } else {
      final extra = row['Extra'] as String?;
      if (extra != null) data = _decodeMap(extra);
      for (final column in columns) {
        final value = row[column.name];
        if (value != null) data[column.key] = column.decode(value);
      }
    }
    return EveraryItem(
      guid: row['Guid'] as String,
      type: type,
      parentGuid: parentColumn == null ? null : row[parentColumn] as String?,
      date: row['Date'] as String?,
      status: (row['Status'] as int?) ?? 0,
      position: (row['Position'] as int?) ?? 0,
      data: data,
      lastModified: row['LastModified'] as String?,
      locked: locked,
    );
  }

  static Map<String, dynamic> _decodeMap(String json) {
    try {
      return Map<String, dynamic>.from(jsonDecode(json) as Map);
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}

const List<EveraryTable> everaryTables = [
  // ── Prédication ──────────────────────────────────────────────
  EveraryTable(EveraryTypes.territory, 'Territory', [
    EveraryColumn('number', 'Number'),
    EveraryColumn('name', 'Name'),
    EveraryColumn('notes', 'Notes'),
    EveraryColumn('finished', 'IsFinished', ColumnKind.boolean),
    EveraryColumn('polygon', 'Polygon', ColumnKind.json),
  ]),
  EveraryTable(EveraryTypes.address, 'Address', [
    EveraryColumn('street', 'Street'),
    EveraryColumn('name', 'Householder'),
    EveraryColumn('notes', 'Notes'),
    EveraryColumn('lat', 'Latitude', ColumnKind.real),
    EveraryColumn('lng', 'Longitude', ColumnKind.real),
  ], parentColumn: 'TerritoryGuid', parentTable: 'Territory'),
  EveraryTable(EveraryTypes.letter, 'Letter', [
    EveraryColumn('recipient', 'Recipient'),
    EveraryColumn('address', 'Address'),
    EveraryColumn('subject', 'Subject'),
    EveraryColumn('verse', 'Verse'),
    EveraryColumn('verseText', 'VerseText'),
    EveraryColumn('link', 'Link'),
    EveraryColumn('body', 'Body'),
    EveraryColumn('format', 'Format'),
  ]),
  EveraryTable(EveraryTypes.letterTemplate, 'LetterTemplate', [
    EveraryColumn('name', 'Name'),
    EveraryColumn('body', 'Body'),
  ]),
  EveraryTable(EveraryTypes.presentation, 'Presentation', [
    EveraryColumn('person', 'Person'),
    EveraryColumn('topic', 'Topic'),
    EveraryColumn('question', 'Question'),
    EveraryColumn('ref', 'VerseKey'),
    EveraryColumn('text', 'VerseText'),
    EveraryColumn('publication', 'Publication'),
    EveraryColumn('link', 'Link'),
    EveraryColumn('notes', 'Notes'),
  ]),
  EveraryTable(EveraryTypes.agendaEvent, 'AgendaEvent', [
    EveraryColumn('kind', 'Kind'),
    EveraryColumn('title', 'Title'),
    EveraryColumn('time', 'Time'),
    EveraryColumn('with', 'Companions'),
    EveraryColumn('place', 'Place'),
    EveraryColumn('notes', 'Notes'),
    EveraryColumn('reminder', 'HasReminder', ColumnKind.boolean),
  ]),

  // ── Réunions ─────────────────────────────────────────────────
  EveraryTable(EveraryTypes.assignment, 'Assignment', [
    EveraryColumn('kind', 'Kind'),
    EveraryColumn('title', 'Title'),
    EveraryColumn('time', 'Time'),
    EveraryColumn('duration', 'Duration', ColumnKind.integer),
    EveraryColumn('with', 'Assistant'),
    EveraryColumn('lesson', 'Lesson'),
    EveraryColumn('notes', 'Notes'),
    EveraryColumn('reminder', 'HasReminder', ColumnKind.boolean),
    EveraryColumn('offset', 'ProgramOffset', ColumnKind.integer),
  ]),
  EveraryTable(EveraryTypes.publicTalk, 'PublicTalk', [
    EveraryColumn('documentId', 'MepsDocumentId', ColumnKind.integer),
    EveraryColumn('title', 'Title'),
  ]),
  EveraryTable(EveraryTypes.meetingPrep, 'MeetingPrep', [
    EveraryColumn('done', 'DoneItems', ColumnKind.json),
  ]),

  // ── Étude ────────────────────────────────────────────────────
  EveraryTable(EveraryTypes.collection, 'Collection', [
    EveraryColumn('name', 'Name'),
    EveraryColumn('description', 'Description'),
    EveraryColumn('plan', 'IsPlan', ColumnKind.boolean),
  ]),
  EveraryTable(EveraryTypes.collectionEntry, 'CollectionEntry', [
    EveraryColumn('kind', 'Kind'),
    EveraryColumn('title', 'Title'),
    EveraryColumn('text', 'Text'),
    EveraryColumn('ref', 'VerseKey'),
    EveraryColumn('url', 'Url'),
    EveraryColumn('path', 'FilePath'),
    EveraryColumn('guid', 'NoteGuid'),
    EveraryColumn('tagId', 'TagId', ColumnKind.integer),
    EveraryColumn('tagType', 'TagType', ColumnKind.integer),
    EveraryColumn('done', 'IsDone', ColumnKind.boolean),
    EveraryColumn('planned', 'PlannedDate'),
  ], parentColumn: 'CollectionGuid', parentTable: 'Collection'),
  EveraryTable(EveraryTypes.readingPlan, 'ReadingPlan', [
    EveraryColumn('name', 'Name'),
    EveraryColumn('books', 'Books', ColumnKind.json),
    EveraryColumn('days', 'Days', ColumnKind.integer),
    EveraryColumn('done', 'DoneDays', ColumnKind.json),
  ]),
  EveraryTable(EveraryTypes.personalReading, 'PersonalReading', [
    EveraryColumn('book', 'Book', ColumnKind.integer),
    EveraryColumn('chapter', 'Chapter', ColumnKind.integer),
    EveraryColumn('verse', 'Verse', ColumnKind.integer),
  ]),
  EveraryTable(EveraryTypes.memoryCard, 'MemoryCard', [
    EveraryColumn('ref', 'VerseKey'),
    EveraryColumn('text', 'Text'),
    EveraryColumn('box', 'Box', ColumnKind.integer),
  ]),
  EveraryTable(EveraryTypes.studyDay, 'StudyDay', [
    EveraryColumn('seconds', 'Seconds', ColumnKind.integer),
  ]),

  // ── Réglages ─────────────────────────────────────────────────
  EveraryTable(EveraryTypes.theme, 'Theme', [
    EveraryColumn('name', 'Name'),
    EveraryColumn('newDesign', 'IsNewDesign', ColumnKind.boolean),
    EveraryColumn('light', 'LightColors', ColumnKind.json),
    EveraryColumn('dark', 'DarkColors', ColumnKind.json),
  ]),
  EveraryTable(EveraryTypes.keyring, 'Keyring', [
    EveraryColumn('salt', 'Salt'),
    EveraryColumn('rounds', 'Rounds', ColumnKind.integer),
    EveraryColumn('wrapped', 'WrappedKey'),
  ]),
];

EveraryTable everaryTableOf(String type) => everaryTables.firstWhere((table) => table.type == type);

/// Création des tables et reprise des anciennes données.
abstract final class EverarySchema {
  /// Table unique des versions 2.5.0 à 2.6.1.
  static const String legacyTable = 'EveraryItem';

  /// Crée les tables manquantes puis déplace le contenu de l'ancienne table unique, s'il y en a une.
  /// Sans effet quand tout est à jour : appelé à chaque ouverture de la base.
  static Future<void> ensure(Database db) async {
    await db.transaction((txn) async {
      await _dropNamePrefix(txn);
      for (final table in everaryTables) {
        await txn.execute(table.createSql);
        final parent = table.parentColumn;
        if (parent == null) continue;
        await txn.execute('CREATE INDEX IF NOT EXISTS "IX_${table.name}_$parent" ON "${table.name}" ("$parent")');
        // Supprimer un parent supprime ses enfants, quel que soit le code qui supprime
        await txn.execute('''
          CREATE TRIGGER IF NOT EXISTS "TR_${table.name}_Cascade" AFTER DELETE ON "${table.parentTable}"
          BEGIN DELETE FROM "${table.name}" WHERE "$parent" = OLD."Guid"; END;
        ''');
      }
      await _migrateLegacy(txn);
    });
  }

  /// Bases passées par la version de test dont les tables s'appelaient `EveraryXxx` : renommées
  /// avec leurs données.
  static Future<void> _dropNamePrefix(Transaction txn) async {
    for (final table in everaryTables) {
      final old = 'Everary${table.name}';
      final found = await txn.query('sqlite_master', columns: ['name'], where: "type = 'table' AND name IN (?, ?)", whereArgs: [old, table.name]);
      if (found.length != 1 || found.first['name'] != old) continue;
      await txn.execute('DROP TRIGGER IF EXISTS "TR_${old}_Cascade"');
      await txn.execute('DROP INDEX IF EXISTS "IX_${old}_${table.parentColumn}"');
      await txn.execute('ALTER TABLE "$old" RENAME TO "${table.name}"');
    }
  }

  /// Convertit une ligne de l'ancienne table. null : type inconnu ou contenu illisible.
  static ({EveraryTable table, Map<String, Object?> values})? fromLegacy(Map<String, Object?> row) {
    final table = everaryTables.where((t) => t.type == row['Type']).firstOrNull;
    final raw = row['Data'] as String?;
    if (table == null || raw == null) return null;

    final sealed = SecureVault.isEncrypted(raw) ? raw : null;
    var data = <String, dynamic>{};
    if (sealed == null) {
      try {
        data = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      } catch (_) {
        return null;
      }
    }
    final item = EveraryItem(
      guid: row['Guid'] as String?,
      type: table.type,
      parentGuid: row['ParentGuid'] as String?,
      date: row['Date'] as String?,
      status: (row['Status'] as int?) ?? 0,
      position: (row['Position'] as int?) ?? 0,
      data: data,
      lastModified: row['LastModified'] as String? ?? '',
    );
    return (table: table, values: table.toRow(item, sealed: sealed));
  }

  static Future<void> _migrateLegacy(Transaction txn) async {
    final exists = await txn.query('sqlite_master', where: "type = 'table' AND name = ?", whereArgs: [legacyTable]);
    if (exists.isEmpty) return;

    for (final row in await txn.query(legacyTable, orderBy: 'ItemId')) {
      final converted = fromLegacy(row);
      // Ligne non reconnue : elle reste dans l'ancienne table, rien n'est perdu
      if (converted == null) continue;
      final (:table, :values) = converted;

      final current = await txn.query(table.name, columns: ['LastModified'], where: 'Guid = ?', whereArgs: [values['Guid']]);
      if (current.isEmpty) {
        await txn.insert(table.name, values);
      } else if ('${values['LastModified']}'.compareTo('${current.first['LastModified']}') > 0) {
        await txn.update(table.name, values, where: 'Guid = ?', whereArgs: [values['Guid']]);
      }
      await txn.delete(legacyTable, where: 'ItemId = ?', whereArgs: [row['ItemId']]);
    }

    final left = await txn.query(legacyTable, limit: 1);
    if (left.isEmpty) await txn.execute('DROP TABLE "$legacyTable"');
  }
}
