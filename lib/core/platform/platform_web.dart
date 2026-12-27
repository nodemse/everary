/// Dans un navigateur, l'application n'est sur aucun des systèmes natifs.
abstract final class Platform {
  static const bool isAndroid = false;
  static const bool isIOS = false;
  static const bool isLinux = false;
  static const bool isMacOS = false;
  static const bool isWindows = false;
  static const bool isFuchsia = false;
  static const Map<String, String> environment = {};
  static const String pathSeparator = '/';
  static const String resolvedExecutable = '';
}
