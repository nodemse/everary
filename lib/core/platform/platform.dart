/// Le système sur lequel tourne l'application. Sur le web, `dart:io` n'en donne aucun :
/// on importe `Platform` d'ici plutôt que de `dart:io`.
library;

export 'platform_web.dart' if (dart.library.ffi) 'platform_io.dart';
