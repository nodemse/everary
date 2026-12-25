import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_tables.dart';
import 'package:everary/data/everary/secure_vault.dart';

/// Accès aux tables Everary de userData.db (sauvegardées et synchronisées avec le reste).
/// Une table par type d'élément : voir [everaryTables].
class EveraryStore extends ChangeNotifier {
  static final EveraryStore instance = EveraryStore._();
  EveraryStore._();

  Future<Database> get _db async {
    await UserdataDatabase().ensureInitialized();
    return UserdataDatabase().database;
  }

  /// Table qui contient cet identifiant, avec sa ligne.
  Future<({EveraryTable table, Map<String, Object?> row})?> _find(DatabaseExecutor db, String guid) async {
    for (final table in everaryTables) {
      final rows = await db.query(table.name, where: 'Guid = ?', whereArgs: [guid], limit: 1);
      if (rows.isNotEmpty) return (table: table, row: rows.first);
    }
    return null;
  }

  /// Éléments d'un type, triés par position puis date.
  Future<List<EveraryItem>> list(String type, {String? parent, String? fromDate, String? toDate}) async {
    final table = everaryTableOf(type);
    final where = <String>[];
    final args = <Object?>[];
    if (parent != null) {
      where.add('"${table.parentColumn}" = ?');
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
    final rows = await (await _db).query(
      table.name,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args,
      orderBy: 'Position, Date, ItemId',
    );
    return rows.map(table.fromRow).toList();
  }

  Future<EveraryItem?> get(String guid) async {
    final found = await _find(await _db, guid);
    return found?.table.fromRow(found.row);
  }

  /// Crée ou met à jour. Un élément verrouillé n'est jamais réécrit (son contenu serait perdu).
  Future<EveraryItem> save(EveraryItem item, {bool notify = true}) async {
    if (item.locked) return item;
    if (item.guid.isEmpty) item.guid = const Uuid().v4();
    item.lastModified = DateTime.now().toUtc().toIso8601String();
    final table = everaryTableOf(item.type);
    final sealed = EveraryTypes.sensitive.contains(item.type) && SecureVault.activeKeyId != null
        ? SecureVault.encryptText(jsonEncode(item.data))
        : null;
    final values = table.toRow(item, sealed: sealed);
    final db = await _db;
    final updated = await db.update(table.name, values, where: 'Guid = ?', whereArgs: [item.guid]);
    if (updated == 0) await db.insert(table.name, values);
    if (notify) notifyListeners();
    return item;
  }

  /// Supprime l'élément ; ses enfants partent avec lui (déclencheurs SQL).
  Future<void> delete(String guid) async {
    final db = await _db;
    final found = await _find(db, guid);
    if (found != null) await db.delete(found.table.name, where: 'Guid = ?', whereArgs: [guid]);
    notifyListeners();
  }

  Future<int> count(String type, {String? parent}) async {
    final table = everaryTableOf(type);
    final rows = await (await _db).rawQuery(
      'SELECT COUNT(*) AS c FROM "${table.name}"${parent == null ? '' : ' WHERE "${table.parentColumn}" = ?'}',
      [?parent],
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Réécrit toutes les données sensibles avec l'état actuel du chiffrement (activation / désactivation).
  Future<void> rewriteSensitive() async {
    for (final type in EveraryTypes.sensitive) {
      for (final item in await list(type)) {
        await save(item, notify: false);
      }
    }
    notifyListeners();
  }

  /// À appeler après un import / une synchronisation qui a écrit directement dans la base.
  void refresh() => notifyListeners();
}
