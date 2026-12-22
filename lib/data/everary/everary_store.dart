import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/secure_vault.dart';

/// Accès à la table `EveraryItem` de userData.db (sauvegardée et synchronisée avec le reste).
///
/// La table est créée à l'ouverture de la base, sans changement de version de schéma : les tables
/// existantes et la compatibilité avec les autres applications restent intactes.
class EveraryStore extends ChangeNotifier {
  static final EveraryStore instance = EveraryStore._();
  EveraryStore._();

  static const String table = 'EveraryItem';

  static Future<void> ensureTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS "$table" (
        "ItemId" INTEGER PRIMARY KEY AUTOINCREMENT,
        "Guid" TEXT NOT NULL UNIQUE,
        "Type" TEXT NOT NULL,
        "ParentGuid" TEXT,
        "Date" TEXT,
        "Status" INTEGER NOT NULL DEFAULT 0,
        "Position" INTEGER NOT NULL DEFAULT 0,
        "Data" TEXT NOT NULL,
        "LastModified" TEXT NOT NULL
      );
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS "IX_EveraryItem_Type" ON "$table" ("Type", "ParentGuid")');
  }

  Future<Database> get _db async {
    await UserdataDatabase().ensureInitialized();
    return UserdataDatabase().database;
  }

  EveraryItem _fromRow(Map<String, Object?> row) {
    final raw = row['Data'] as String;
    final clear = SecureVault.decryptText(raw);
    Map<String, dynamic> data = {};
    if (clear != null) {
      try {
        data = Map<String, dynamic>.from(jsonDecode(clear) as Map);
      } catch (_) {}
    }
    return EveraryItem(
      guid: row['Guid'] as String,
      type: row['Type'] as String,
      parentGuid: row['ParentGuid'] as String?,
      date: row['Date'] as String?,
      status: (row['Status'] as int?) ?? 0,
      position: (row['Position'] as int?) ?? 0,
      data: data,
      lastModified: row['LastModified'] as String?,
      locked: clear == null,
    );
  }

  /// Éléments d'un type, triés par position puis date.
  Future<List<EveraryItem>> list(String type, {String? parent, String? fromDate, String? toDate}) async {
    final where = <String>['Type = ?'];
    final args = <Object?>[type];
    if (parent != null) {
      where.add('ParentGuid = ?');
      args.add(parent);
    }
    if (fromDate != null) {
      where.add('Date >= ?');
      args.add(fromDate);
    }
    if (toDate != null) {
      where.add('Date <= ?');
      args.add(toDate);
    }
    final rows = await (await _db).query(table, where: where.join(' AND '), whereArgs: args, orderBy: 'Position, Date, ItemId');
    return rows.map(_fromRow).toList();
  }

  Future<EveraryItem?> get(String guid) async {
    final rows = await (await _db).query(table, where: 'Guid = ?', whereArgs: [guid], limit: 1);
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  /// Crée ou met à jour. Un élément verrouillé n'est jamais réécrit (son contenu serait perdu).
  Future<EveraryItem> save(EveraryItem item, {bool notify = true}) async {
    if (item.locked) return item;
    if (item.guid.isEmpty) item.guid = const Uuid().v4();
    item.lastModified = DateTime.now().toUtc().toIso8601String();
    var data = jsonEncode(item.data);
    if (EveraryTypes.sensitive.contains(item.type) && SecureVault.activeKeyId != null) {
      data = SecureVault.encryptText(data);
    }
    final values = <String, Object?>{
      'Guid': item.guid,
      'Type': item.type,
      'ParentGuid': item.parentGuid,
      'Date': item.date,
      'Status': item.status,
      'Position': item.position,
      'Data': data,
      'LastModified': item.lastModified,
    };
    final db = await _db;
    final updated = await db.update(table, values, where: 'Guid = ?', whereArgs: [item.guid]);
    if (updated == 0) await db.insert(table, values);
    if (notify) notifyListeners();
    return item;
  }

  /// Supprime l'élément et tous ses descendants.
  Future<void> delete(String guid) async {
    final db = await _db;
    await db.transaction((txn) async {
      final pending = <String>[guid];
      while (pending.isNotEmpty) {
        final current = pending.removeLast();
        final children = await txn.query(table, columns: ['Guid'], where: 'ParentGuid = ?', whereArgs: [current]);
        pending.addAll(children.map((row) => row['Guid'] as String));
        await txn.delete(table, where: 'Guid = ?', whereArgs: [current]);
      }
    });
    notifyListeners();
  }

  Future<int> count(String type, {String? parent}) async {
    final rows = await (await _db).rawQuery(
      'SELECT COUNT(*) AS c FROM "$table" WHERE Type = ?${parent == null ? '' : ' AND ParentGuid = ?'}',
      [type, ?parent],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Réécrit toutes les données sensibles avec l'état actuel du chiffrement (activation / désactivation).
  Future<void> rewriteSensitive() async {
    final db = await _db;
    for (final type in EveraryTypes.sensitive) {
      for (final item in await list(type)) {
        if (item.locked) continue;
        var data = jsonEncode(item.data);
        if (SecureVault.activeKeyId != null) data = SecureVault.encryptText(data);
        await db.update(table, {'Data': data, 'LastModified': DateTime.now().toUtc().toIso8601String()},
            where: 'Guid = ?', whereArgs: [item.guid]);
      }
    }
    notifyListeners();
  }

  /// À appeler après un import / une synchronisation qui a écrit directement dans la base.
  void refresh() => notifyListeners();
}
