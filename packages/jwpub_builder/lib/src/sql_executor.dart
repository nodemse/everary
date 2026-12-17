/// Abstraction minimale d'une base SQLite : l'app Flutter l'implémente avec sqflite, les tests avec `sqlite3`.
abstract class SqlExecutor {
  Future<void> execute(String sql, [List<Object?> args = const []]);

  /// Exécute [sql] avec [args] et renvoie le dernier rowid inséré.
  Future<int> insert(String sql, [List<Object?> args = const []]);

  /// Début/fin d'une transaction (accélère énormément les insertions).
  Future<void> begin();
  Future<void> commit();

  Future<void> close();
}

/// Ouvre (en la créant) la base au chemin donné.
typedef SqlOpener = Future<SqlExecutor> Function(String path);
