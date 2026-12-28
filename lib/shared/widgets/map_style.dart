import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// Fonds de carte proposés. Tous sont accessibles sans clé.
enum MapStyle {
  standard('https://tile.openstreetmap.org/{z}/{x}/{y}.png', 19, '© OpenStreetMap', 'https://www.openstreetmap.org/copyright'),
  relief('https://a.tile.opentopomap.org/{z}/{x}/{y}.png', 17, '© OpenStreetMap, SRTM · © OpenTopoMap (CC-BY-SA)', 'https://opentopomap.org/about'),
  detailed('https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png', 19, '© OpenStreetMap · HOT / OSM France', 'https://www.openstreetmap.org/copyright'),
  cycle('https://a.tile-cyclosm.openstreetmap.fr/cyclosm/{z}/{x}/{y}.png', 19, 'CyclOSM · © OpenStreetMap', 'https://www.cyclosm.org'),
  satellite(
    'https://data.geopf.fr/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&LAYER=ORTHOIMAGERY.ORTHOPHOTOS'
        '&STYLE=normal&FORMAT=image/jpeg&TILEMATRIXSET=PM&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}',
    19,
    '© IGN',
    'https://www.ign.fr',
  );

  const MapStyle(this.url, this.maxZoom, this.attribution, this.about);

  final String url;
  final double maxZoom;
  final String attribution;
  final String about;

  String get label => switch (this) {
    MapStyle.standard => i18n().map_style_standard,
    MapStyle.relief => i18n().map_style_relief,
    MapStyle.detailed => i18n().map_style_detailed,
    MapStyle.cycle => i18n().map_style_cycle,
    MapStyle.satellite => i18n().map_style_satellite,
  };
}

/// Carte sombre : suit le thème de l'application, ou toujours, ou jamais.
enum MapDarkMode {
  auto,
  on,
  off;

  String get label => switch (this) {
    MapDarkMode.auto => i18n().map_dark_auto,
    MapDarkMode.on => i18n().map_dark_on,
    MapDarkMode.off => i18n().map_dark_off,
  };
}

/// Préférences de carte, communes à toutes les cartes de l'application.
class MapPreferences extends ChangeNotifier {
  MapPreferences._();
  static final MapPreferences instance = MapPreferences._();

  static const String _styleKey = 'everary_map_style';
  static const String _darkKey = 'everary_map_dark';

  MapStyle get style {
    final name = AppSharedPreferences().sharedPreferences.getString(_styleKey);
    return MapStyle.values.where((s) => s.name == name).firstOrNull ?? MapStyle.standard;
  }

  MapDarkMode get darkMode {
    final name = AppSharedPreferences().sharedPreferences.getString(_darkKey);
    return MapDarkMode.values.where((m) => m.name == name).firstOrNull ?? MapDarkMode.auto;
  }

  Future<void> setStyle(MapStyle value) async {
    await AppSharedPreferences().sharedPreferences.setString(_styleKey, value.name);
    notifyListeners();
  }

  Future<void> setDarkMode(MapDarkMode value) async {
    await AppSharedPreferences().sharedPreferences.setString(_darkKey, value.name);
    notifyListeners();
  }
}

/// Fond de carte selon les préférences : à placer en premier dans les enfants de `FlutterMap`.
class MapBaseLayer extends StatelessWidget {
  const MapBaseLayer({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: MapPreferences.instance,
    builder: (context, _) {
      final style = MapPreferences.instance.style;
      final dark = switch (MapPreferences.instance.darkMode) {
        MapDarkMode.auto => Theme.of(context).brightness == Brightness.dark,
        MapDarkMode.on => true,
        MapDarkMode.off => false,
      };
      return TileLayer(
        key: ValueKey(style),
        urlTemplate: style.url,
        userAgentPackageName: 'app.nodemse.everary',
        maxNativeZoom: style.maxZoom.toInt(),
        maxZoom: 19,
        // Une photo aérienne inversée ne ressemblerait plus à rien
        tileBuilder: dark && style != MapStyle.satellite ? darkModeTileBuilder : null,
      );
    },
  );
}

/// Mention obligatoire de la source du fond de carte.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key, this.tappable = true});

  final bool tappable;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: MapPreferences.instance,
    builder: (context, _) {
      final style = MapPreferences.instance.style;
      return Align(
        alignment: Alignment.bottomLeft,
        child: GestureDetector(
          onTap: tappable ? () => launchUrl(Uri.parse(style.about)) : null,
          child: ColoredBox(
            color: const Color(0xB3FFFFFF),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(style.attribution, style: const TextStyle(fontSize: 11, color: Colors.black)),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showMapStyleDialog(BuildContext context) =>
    _choose(context, i18n().map_style_title, MapStyle.values, MapPreferences.instance.style, (s) => s.label, MapPreferences.instance.setStyle);

Future<void> showMapDarkDialog(BuildContext context) =>
    _choose(context, i18n().map_dark_title, MapDarkMode.values, MapPreferences.instance.darkMode, (m) => m.label, MapPreferences.instance.setDarkMode);

Future<void> _choose<T>(
  BuildContext context,
  String title,
  List<T> values,
  T current,
  String Function(T) label,
  Future<void> Function(T) onChosen,
) => showAppDialog<void>(
  context: context,
  titleText: title,
  content: RadioGroup<T>(
    groupValue: current,
    onChanged: (value) {
      if (value == null) return;
      onChosen(value);
      Navigator.of(context, rootNavigator: true).pop();
    },
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final value in values)
            Material(
              color: Colors.transparent,
              child: RadioListTile<T>(title: Text(label(value)), value: value),
            ),
        ],
      ),
    ),
  ),
  buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
);
