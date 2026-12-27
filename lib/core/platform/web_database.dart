/// Installe la base SQLite du navigateur ; sans effet ailleurs (voir `main.dart`).
library;

export 'web_database_web.dart' if (dart.library.ffi) 'web_database_io.dart';
