import 'dart:io';

import 'package:sqflite/sqflite.dart';

import 'package:everary/core/logging/app_logger.dart';

/// Vérifie si tous les fichiers spécifiés existent.
bool allFilesExist(List<File> files) {
  for (final file in files) {
    if (!file.existsSync()) return false;
  }
  return true;
}

/// Attache les bases de données supplémentaires au catalogue principal.
Future<void> attachDatabases(Database db, Map<String, String> databases) async {
  for (final entry in databases.entries) {
    try {
      await db.execute("ATTACH DATABASE '${entry.value}' AS ${entry.key}");
    } 
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de l\'attachement de la base de données', error: e, stackTrace: stackTrace);
    }
  }
}

Future<void> attachTransaction(Transaction txn, Map<String, String> databases) async {
  for (final entry in databases.entries) {
    try {
      await txn.execute("ATTACH DATABASE '${entry.value}' AS ${entry.key}");
    } 
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de l\'attachement de la transaction', error: e, stackTrace: stackTrace);
    }
  }
}

/// Détache les bases de données supplémentaires, ignore les erreurs.
Future<void> detachDatabases(Database db, List<String> aliases) async {
  for (final alias in aliases) {
    try {
      await db.execute("DETACH DATABASE $alias");
    } 
    catch (e, stackTrace) {
      AppLogger.logger.e('Erreur lors de la détachement de la base de données', error: e, stackTrace: stackTrace);
    }
  }
}

/// Même version pour une transaction
Future<void> detachTransaction(Transaction txn, List<String> aliases) async {
  for (final alias in aliases) {
    try {
      await txn.execute("DETACH DATABASE $alias");
    } 
    catch (e) {
      AppLogger.logger.e('Erreur lors de la détachement de la transaction', error: e);
    }
  }
}

/// Vérifie si une base de données avec l'alias spécifié est actuellement ATTACHED
Future<bool> isDatabaseAttached(Database db, String alias) async {
  final List<Map<String, dynamic>> databases = await db.rawQuery('PRAGMA database_list');
  return databases.any((element) => element['name'] == alias);
}

// Optimisation: utilise une méthode rapide 'LIMIT 1'
Future<bool> checkIfTableExists(Database db, String tableName) async {
  final result = await db.rawQuery("SELECT 1 FROM sqlite_master WHERE type='table' AND name=? LIMIT 1", [tableName]);
  return result.isNotEmpty;
}

// Fonction inchangée, elle est déjà rapide (PRAGMA est une commande interne)
Future<List<String>> getColumnsForTable(Database db, String tableName) async {
  final result = await db.rawQuery("PRAGMA table_info($tableName)");
  return result.map((row) => row['name'] as String).toList();
}

Future<bool> checkIfColumnsExists(Database db, String tableName, List<String> columns) async {
  final result = await db.rawQuery("PRAGMA table_info($tableName)");
  final existingColumns = result.map((row) => row['name'] as String).toList();
  return columns.every((column) => existingColumns.contains(column));
}

// Créez une fonction utilitaire pour générer la requête SQL avec remplacements
String buildAccentInsensitiveQuery(String column) {
  return '''
    REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(LOWER($column), 'é', 'e'), 'è', 'e'), 'ê', 'e'), 'à', 'a'), 'î', 'i'), 'ô', 'o')
  ''';
}

Future<void> addColumnSafe(Database db, String table, String column, String type) async {
  try {
    await db.execute('ALTER TABLE $table ADD COLUMN $column $type');
  }
  catch (e, stackTrace) {
    AppLogger.logger.e('Erreur lors de l\'ajout de la colonne', error: e, stackTrace: stackTrace);
  }
}

Future<bool> isDatabaseExist(String filePath) async {
  return await databaseFactory.databaseExists(filePath);
}
