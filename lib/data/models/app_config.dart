// lib/core/app_data/app_config.dart
//
// Modèle de l'API unique (app_config.json). Le parsing est tolérant :
// un champ absent ou mal typé retombe sur une valeur par défaut au lieu de
// faire planter le démarrage.
import 'package:everary/core/platform/platform.dart';

enum AppAccess { allowed, disabled, blacklisted }

/// resources.fonts
class FontsInfo {
  final int version;
  final DateTime? updatedAt;

  const FontsInfo({required this.version, required this.updatedAt});
}

class ResourcesInfo {
  /// null si l'API ne décrit pas (encore) de polices.
  final FontsInfo? fonts;

  const ResourcesInfo({required this.fonts});
}

/// app.downloads.<plateforme>
class DownloadInfo {
  final String name;
  final String url;

  const DownloadInfo({required this.name, required this.url});

  bool get isValid => name.isNotEmpty && url.isNotEmpty;
}

/// Les téléchargements d'UNE plateforme.
///
/// Deux formats acceptés dans l'API :
///  - simple  : { "name": "...", "url": "..." }                         (windows, linux, macos)
///  - variantes : { "arm64-v8a": {name,url}, "armeabi-v7a": {...}, "universal": {...} }  (android)
///
/// Les deux peuvent coexister : `name`/`url` à la racine servent alors de dernier recours.
class PlatformDownloads {
  final DownloadInfo? single;

  /// clé (en minuscules) -> téléchargement. Ex. arm64-v8a, armeabi-v7a, x86_64, universal.
  final Map<String, DownloadInfo> variants;

  const PlatformDownloads({this.single, this.variants = const {}});

  /// [preferences] : variantes par ordre de préférence (sur Android : `supportedAbis`
  /// de l'appareil, déjà triées de la plus adaptée à la moins adaptée).
  /// Ordre de résolution : préférences → `universal` → téléchargement simple.
  DownloadInfo? resolve([List<String> preferences = const []]) {
    for (final key in preferences) {
      final d = variants[key.toLowerCase()];
      if (d != null && d.isValid) return d;
    }
    final universal = variants['universal'];
    if (universal != null && universal.isValid) return universal;
    return (single != null && single!.isValid) ? single : null;
  }
}

class AppInfo {
  final bool enabled;
  final bool mandatory;

  /// Si vrai, le dialog de mise à jour n'est proposé qu'aux administrateurs (utile pour tester une version
  /// avant de la déployer à tout le monde). Défaut : faux (tout le monde).
  final bool adminOnlyUpdate;
  final List<String> blacklistedDevices;
  final String disabledMessage;

  final String lastVersion;
  final String minSupportedVersion;

  /// clé = android / windows / linux / macos
  final Map<String, PlatformDownloads> downloads;

  /// HTML
  final String changelog;

  const AppInfo({
    required this.enabled,
    required this.mandatory,
    this.adminOnlyUpdate = false,
    required this.blacklistedDevices,
    required this.disabledMessage,
    required this.lastVersion,
    required this.minSupportedVersion,
    required this.downloads,
    required this.changelog,
  });

  /// Clé de la plateforme courante dans [downloads] (null = non supportée, ex. iOS).
  static String? get currentPlatformKey {
    if (Platform.isAndroid) return 'android';
    if (Platform.isWindows) return 'windows';
    if (Platform.isLinux) return 'linux';
    if (Platform.isMacOS) return 'macos';
    return null;
  }

  /// Téléchargements de la plateforme courante (null si aucun).
  PlatformDownloads? get currentPlatformDownloads {
    final key = currentPlatformKey;
    return key == null ? null : downloads[key];
  }

  /// Raccourci SANS choix d'architecture (ne convient donc pas à Android avec des APK split :
  /// utiliser EveraryAutoUpdater qui lit les ABI de l'appareil).
  DownloadInfo? get currentDownload => currentPlatformDownloads?.resolve();
}

class BannerMessage {
  final bool enabled;
  final String title;
  final String content; // HTML

  const BannerMessage({required this.enabled, required this.title, required this.content});

  bool get isVisible => enabled && title.trim().isNotEmpty;
  bool get hasContent => content.trim().isNotEmpty;
}

class DialogMessage {
  final bool enabled;
  final String id; // un dialog n'est affiché qu'une fois par id
  final String title;
  final String content; // HTML

  const DialogMessage({required this.enabled, required this.id, required this.title, required this.content});

  /// Compatibilité avec l'ancien champ `html`.
  String get html => content;
}

class AppConfig {
  static const List<int> defaultToolboxOrder = [-1, 5, 8, -1, 9, -1, 15, 16, 17];
  static const List<int> defaultTractsOrder = [18, 19, 20, 21, 22, 23, 24, 25, 26];

  final AppInfo app;
  final ResourcesInfo resources;
  final BannerMessage banner;
  final DialogMessage dialog;

  /// année -> date du mémorial
  final Map<int, DateTime> memorials;

  /// -1 = séparateur dans la grille
  final List<int> toolboxOrder;
  final List<int> tractsOrder;

  const AppConfig({
    required this.app,
    required this.resources,
    required this.banner,
    required this.dialog,
    required this.memorials,
    required this.toolboxOrder,
    required this.tractsOrder,
  });

  /// Raccourci : `config.fonts` au lieu de `config.resources.fonts`.
  FontsInfo? get fonts => resources.fonts;

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final app = _map(json['app']);
    final resources = _map(json['resources']);
    final fonts = _map(resources['fonts']);
    final messages = _map(json['messages']);
    final banner = _map(messages['banner']);
    final dialog = _map(messages['dialog']);
    final toolbox = _map(json['teachingToolbox']);

    final memorials = <int, DateTime>{};
    _map(json['memorials']).forEach((key, value) {
      final year = int.tryParse(key);
      final date = value is String ? DateTime.tryParse(value) : null;
      if (year != null && date != null) memorials[year] = date;
    });

    final downloads = <String, PlatformDownloads>{};
    _map(app['downloads']).forEach((platform, value) {
      final d = _map(value);

      // Téléchargement simple à la racine (name + url)…
      final single = d['url'] is String ? DownloadInfo(name: _str(d['name']), url: _str(d['url'])) : null;

      // …et/ou variantes (une entrée objet par ABI / architecture).
      final variants = <String, DownloadInfo>{};
      d.forEach((key, v) {
        if (v is Map) {
          final vm = _map(v);
          variants[key.toLowerCase()] = DownloadInfo(name: _str(vm['name']), url: _str(vm['url']));
        }
      });

      downloads[platform.toLowerCase()] = PlatformDownloads(single: single, variants: variants);
    });

    final fontsVersion = _int(fonts['version'], 0);

    return AppConfig(
      app: AppInfo(
        enabled: _bool(app['enabled'], true),
        mandatory: _bool(app['mandatory'], false),
        adminOnlyUpdate: _bool(app['adminOnlyUpdate'], false),
        blacklistedDevices: (app['blacklistedDevices'] is List)
            ? (app['blacklistedDevices'] as List).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
            : const [],
        disabledMessage: _str(app['disabledMessage']),
        lastVersion: _str(app['lastVersion']),
        minSupportedVersion: _str(app['minSupportedVersion']),
        downloads: downloads,
        changelog: _str(app['changelog']),
      ),
      resources: ResourcesInfo(
        fonts: fontsVersion <= 0
            ? null
            : FontsInfo(version: fontsVersion, updatedAt: DateTime.tryParse(_str(fonts['updatedAt']))),
      ),
      banner: BannerMessage(
        enabled: _bool(banner['enabled'], false),
        title: _str(banner['title']),
        content: _str(banner['content']),
      ),
      dialog: DialogMessage(
        enabled: _bool(dialog['enabled'], false),
        id: _str(dialog['id']),
        title: _str(dialog['title']),
        content: _str(dialog['content']),
      ),
      memorials: memorials,
      toolboxOrder: _ints(toolbox['toolboxOrder'], defaultToolboxOrder),
      tractsOrder: _ints(toolbox['tractsOrder'], defaultTractsOrder),
    );
  }
}

Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

String _str(dynamic v, [String fallback = '']) => v is String ? v : fallback;

bool _bool(dynamic v, bool fallback) => v is bool ? v : fallback;

int _int(dynamic v, int fallback) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

List<int> _ints(dynamic v, List<int> fallback) {
  if (v is! List) return fallback;
  return v.whereType<num>().map((e) => e.toInt()).toList();
}