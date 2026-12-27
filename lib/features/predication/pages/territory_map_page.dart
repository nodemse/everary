import 'package:everary/data/services/geocoding_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/pages/territory_detail_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

const String _userAgentPackage = 'app.nodemse.everary';
const String _geocodeConsentKey = 'everary_geocode_consent';

/// Ce que montre la carte d'ensemble.
enum MapLayer { territories, people, halls }

typedef _Place = ({String name, String address, LatLng point});

/// Zone d'un territoire : liseré blanc puis trait vif, lisible sur toutes les teintes de la carte.
List<Polygon> territoryPolygons(List<LatLng> points, {required bool done, String? label}) {
  final color = done ? addressStatusColors[2] : const Color(0xFFD50000);
  return [
    Polygon(points: points, borderColor: Colors.white, borderStrokeWidth: 9),
    Polygon(
      points: points,
      color: color.withValues(alpha: 0.14),
      borderColor: color,
      borderStrokeWidth: 5,
      label: label,
      labelStyle: const TextStyle(fontFamily: 'NotoSans', color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
    ),
  ];
}

/// Carte OpenStreetMap d'un territoire (ou de tous) : zones dessinées et adresses.
class TerritoryMapPage extends StatefulWidget {
  const TerritoryMapPage({
    super.key,
    this.territoryGuid,
    this.placeAddressGuid,
    this.draw = false,
    this.layers = const {MapLayer.territories, MapLayer.people, MapLayer.halls},
  });

  /// Couches affichées à l'ouverture de la carte d'ensemble.
  final Set<MapLayer> layers;

  /// Ouvre directement en mode « tracer la zone ».
  final bool draw;

  final String? territoryGuid;

  /// Adresse à positionner au prochain toucher.
  final String? placeAddressGuid;

  @override
  State<TerritoryMapPage> createState() => _TerritoryMapPageState();
}

class _TerritoryMapPageState extends State<TerritoryMapPage> {
  final MapController _controller = MapController();
  List<EveraryItem> _territories = [];
  List<EveraryItem> _addresses = [];
  bool _loaded = false;
  bool _drawing = false;
  String? _placing;
  final List<LatLng> _points = [];
  LatLng? _me;
  late final Set<MapLayer> _layers = {...widget.layers};
  List<_Place> _people = [];
  List<_Place> _halls = [];
  bool _ready = false;
  /// L'utilisateur a bougé la carte : elle ne se recadre plus toute seule.
  bool _userMoved = false;
  bool _geocoding = false;
  /// Adresses des couches affichées qui n'ont pas (encore) de position.
  List<(String, String)> _unplaced = [];
  bool _geocodeAgain = false;
  double _rotation = 0;

  @override
  void initState() {
    super.initState();
    _placing = widget.placeAddressGuid;
    EveraryStore.instance.addListener(_load);
    _load();
    if (widget.territoryGuid == null) WidgetsBinding.instance.addPostFrameCallback((_) => _loadPlaces());
  }

  @override
  void dispose() {
    EveraryStore.instance.removeListener(_load);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final store = EveraryStore.instance;
    var territories = await store.list(EveraryTypes.territory);
    var addresses = await store.list(EveraryTypes.address);
    if (widget.territoryGuid != null) {
      territories = territories.where((t) => t.guid == widget.territoryGuid).toList();
      addresses = addresses.where((a) => a.parentGuid == widget.territoryGuid).toList();
    } else {
      // Carte d'ensemble : seulement les territoires en cours
      territories = territories.where((t) => !isTerritoryDone(t)).toList();
      final ongoing = {for (final t in territories) t.guid};
      addresses = addresses.where((a) => ongoing.contains(a.parentGuid)).toList();
    }
    if (!mounted) return;
    final startDrawing = widget.draw && !_loaded;
    setState(() {
      _territories = territories;
      _addresses = addresses;
      _loaded = true;
    });
    if (startDrawing && territories.isNotEmpty) _startDrawing();
  }

  /// Place les frères et sœurs et les salles d'après leur adresse. Les positions trouvées sont gardées
  /// (chiffrées) : chaque adresse n'est cherchée qu'une fois.
  Future<void> _loadPlaces() async {
    final people = [
      for (final p in await PredicationRepository().getPersonsDirectory())
        if ('${p['Address'] ?? ''}'.trim().isNotEmpty)
          (name: '${p['FirstName'] ?? ''} ${p['LastName'] ?? ''}'.trim(), address: '${p['Address']}'.trim(), at: null as LatLng?),
    ];
    final halls = [
      for (final c in await UserdataDatabase().getCongregations())
        if (c.latitude != null || (c.address ?? '').trim().isNotEmpty)
          (
            name: c.name,
            address: (c.address ?? '').trim(),
            at: c.latitude == null || c.longitude == null ? null as LatLng? : LatLng(c.latitude!, c.longitude!),
          ),
    ];

    final geocoder = GeocodingService.instance;

    void show() {
      if (!mounted) return;
      LatLng? position(({String name, String address, LatLng? at}) e) {
        if (e.at != null) return e.at;
        final found = geocoder.cached(e.address);
        return found == null ? null : LatLng(found.$1, found.$2);
      }

      List<_Place> placed(List<({String name, String address, LatLng? at})> list) => [
        for (final e in list)
          if (position(e) case final point?) (name: e.name, address: e.address, point: point),
      ];
      setState(() {
        _people = placed(people);
        _halls = placed(halls);
        _unplaced = [
          for (final e in [if (_shows(MapLayer.people)) ...people, if (_shows(MapLayer.halls)) ...halls])
            if (position(e) == null) (e.name, e.address),
        ];
      });
      if (!_userMoved) _fit();
    }

    show();
    // Seules les couches affichées sont localisées : une adresse masquée n'est envoyée nulle part
    final missing = {
      for (final e in [if (_shows(MapLayer.people)) ...people, if (_shows(MapLayer.halls)) ...halls])
        if (e.at == null && geocoder.shouldSearch(e.address)) e.address,
    };
    if (_geocoding) {
      // Une couche a été ajoutée pendant une recherche : on y reviendra à la fin
      _geocodeAgain = true;
      return;
    }
    if (missing.isEmpty || !mounted || !await _geocodeAllowed()) return;
    if (!mounted || !await hasInternetConnection(context: context)) return;
    _geocoding = true;
    for (final address in missing) {
      await geocoder.search(address);
      if (!mounted) return;
      show();
    }
    _geocoding = false;
    if (_geocodeAgain) {
      _geocodeAgain = false;
      await _loadPlaces();
    }
  }

  /// Placer les adresses les envoie à OpenStreetMap : on le demande une fois.
  Future<bool> _geocodeAllowed() async {
    final prefs = AppSharedPreferences().sharedPreferences;
    if (prefs.getBool(_geocodeConsentKey) == true) return true;
    final ok = await showAppDialog<bool>(
      context: context,
      titleText: i18n().map_geocode_title,
      useHorizontalPadding: true,
      content: Text(i18n().map_geocode_info),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().action_ok.toUpperCase(), result: true),
      ],
    );
    if (ok == true) await prefs.setBool(_geocodeConsentKey, true);
    return ok == true;
  }

  /// Recadre la carte d'ensemble sur ce qui est affiché.
  void _fit() {
    final points = _allPoints;
    if (!_ready || points.isEmpty) return;
    if (points.length == 1) {
      _controller.move(points.first, 16);
    } else {
      _controller.fitCamera(CameraFit.coordinates(coordinates: points, padding: const EdgeInsets.all(48), maxZoom: 17));
    }
  }

  bool _shows(MapLayer layer) => widget.territoryGuid != null || _layers.contains(layer);

  void _showPlace(_Place place) {
    showAppDialog<void>(
      context: context,
      titleText: place.name,
      useHorizontalPadding: true,
      content: Text('${place.address}\n${_distance(place.point)}'),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase),
        AppDialogButton(
          label: i18n().terr_go.toUpperCase(),
          onPressed: (_) => openDirections('${place.point.latitude},${place.point.longitude}'),
        ),
      ],
    );
  }

  Marker _placeMarker(_Place place, IconData icon, Color color) => Marker(
    point: place.point,
    width: 34,
    height: 34,
    child: GestureDetector(
      onTap: () => _showPlace(place),
      child: Container(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    ),
  );

  List<LatLng> _polygonOf(EveraryItem territory) => [
    for (final point in territory.list<dynamic>('polygon'))
      LatLng((point[0] as num).toDouble(), (point[1] as num).toDouble()),
  ];

  LatLng? _positionOf(EveraryItem address) {
    final lat = address.decimal('lat');
    final lng = address.decimal('lng');
    return lat == null || lng == null ? null : LatLng(lat, lng);
  }

  List<LatLng> get _allPoints => [
    if (_shows(MapLayer.territories)) ...[
      for (final t in _territories) ..._polygonOf(t),
      for (final a in _addresses) ?_positionOf(a),
    ],
    if (_shows(MapLayer.people)) for (final p in _people) p.point,
    if (_shows(MapLayer.halls)) for (final h in _halls) h.point,
  ];

  Future<void> _onTap(LatLng point) async {
    if (_drawing) {
      setState(() => _points.add(point));
    } else if (_placing != null) {
      final address = await EveraryStore.instance.get(_placing!);
      setState(() => _placing = null);
      if (address == null) return;
      address.data['lat'] = point.latitude;
      address.data['lng'] = point.longitude;
      await EveraryStore.instance.save(address);
    }
  }

  Future<void> _onLongPress(LatLng point) async {
    if (_drawing || widget.territoryGuid == null) return;
    await editAddress(context, widget.territoryGuid!, lat: point.latitude, lng: point.longitude);
  }

  void _startDrawing() {
    setState(() {
      _drawing = true;
      _points
        ..clear()
        ..addAll(_territories.isEmpty ? const [] : _polygonOf(_territories.first));
    });
  }

  Future<void> _saveDrawing() async {
    final territory = _territories.firstOrNull;
    if (territory == null) return;
    territory.data['polygon'] = [for (final p in _points) [p.latitude, p.longitude]];
    setState(() => _drawing = false);
    await EveraryStore.instance.save(territory);
  }

  Future<void> _locate() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('permission');
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final me = LatLng(position.latitude, position.longitude);
      setState(() => _me = me);
      _userMoved = true;
      _controller.move(me, 17);
    } catch (_) {
      showBottomMessage(i18n().terr_location_unavailable);
    }
  }

  Future<void> _search() async {
    final values = await showEveraryForm(
      context,
      title: i18n().terr_search_place,
      fields: [FormFieldSpec('query', i18n().terr_search_info, required: true)],
    );
    if (values == null || !mounted || !await hasInternetConnection(context: context)) return;
    try {
      final response = await Dio().get<List<dynamic>>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {'q': values['query'], 'format': 'json', 'limit': 1},
        options: Options(headers: {'User-Agent': 'Everary'}),
      );
      final first = response.data?.firstOrNull as Map?;
      if (first == null) {
        showBottomMessage(i18n().terr_not_found);
        return;
      }
      _userMoved = true;
      _controller.move(LatLng(double.parse('${first['lat']}'), double.parse('${first['lon']}')), 17);
    } catch (_) {
      showBottomMessage(i18n().terr_not_found);
    }
  }

  void _showAddress(EveraryItem address) {
    final actions = addressActions(context, address);
    showAppDialog<void>(
      context: context,
      titleText: address.text('street'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in actions.entries)
              Builder(
                builder: (dialogContext) => ListTile(
                  title: Text(entry.key),
                  onTap: () {
                    Navigator.pop(dialogContext);
                    entry.value();
                  },
                ),
              ),
          ],
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
    );
  }

  /// « à 350 m », depuis ma position si je l'ai demandée, sinon depuis le centre de la carte.
  String _distance(LatLng point) {
    final meters = const Distance().as(LengthUnit.Meter, _me ?? _controller.camera.center, point);
    return meters < 1000 ? '${meters.round()} m' : '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// Ce qui est affiché, du plus proche au plus lointain ; un tap centre la carte dessus.
  void _showNearby() {
    final places = <(String, String, LatLng, IconData)>[
      if (_shows(MapLayer.people)) for (final p in _people) (p.name, p.address, p.point, JwIcons.brother),
      if (_shows(MapLayer.halls)) for (final h in _halls) (h.name, h.address, h.point, JwIcons.kingdom_hall),
      if (_shows(MapLayer.territories))
        for (final a in _addresses)
          if (_positionOf(a) case final point?) (a.text('name'), a.text('street'), point, JwIcons.home),
    ];
    final origin = _me ?? _controller.camera.center;
    const distance = Distance();
    places.sort((a, b) => distance.distance(origin, a.$3).compareTo(distance.distance(origin, b.$3)));
    _showList(i18n().map_nearby, [
      for (final (name, address, point, icon) in places)
        (dialogContext) => ListTile(
          leading: Icon(icon),
          title: Text(name.isEmpty ? address : name),
          subtitle: Text(name.isEmpty ? _distance(point) : '${_distance(point)} · $address'),
          trailing: IconButton(
            tooltip: i18n().terr_go,
            icon: const Icon(JwIcons.compass),
            onPressed: () => openDirections('${point.latitude},${point.longitude}'),
          ),
          onTap: () {
            Navigator.pop(dialogContext);
            _userMoved = true;
            _controller.move(point, 17);
          },
        ),
    ]);
  }

  /// Les adresses qu'OpenStreetMap n'a pas trouvées, pour pouvoir les corriger ou réessayer.
  void _showUnplaced() {
    _showList(
      i18n().map_unplaced('${_unplaced.length}'),
      [
        for (final (name, address) in _unplaced)
          (dialogContext) => ListTile(
            title: Text(name),
            subtitle: Text(address),
            trailing: const Icon(JwIcons.compass),
            onTap: () => openDirections(address),
          ),
      ],
      retry: () {
        GeocodingService.instance.retry();
        _loadPlaces();
      },
    );
  }

  void _showList(String title, List<Widget Function(BuildContext)> rows, {VoidCallback? retry}) {
    showAppDialog<void>(
      context: context,
      titleText: title,
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.55),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final row in rows) Builder(builder: row)],
          ),
        ),
      ),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase),
        if (retry != null) AppDialogButton(label: i18n().action_retry.toUpperCase(), onPressed: (_) => retry()),
      ],
    );
  }

  void _zoom(int step) {
    _userMoved = true;
    _controller.move(_controller.camera.center, _controller.camera.zoom + step);
  }

  Widget _button(IconData icon, String tooltip, VoidCallback onPressed, {double turns = 0}) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s8),
    child: FloatingActionButton.small(
      heroTag: null,
      tooltip: tooltip,
      onPressed: onPressed,
      child: Transform.rotate(angle: turns * 2 * 3.141592653589793, child: Icon(icon)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).primaryColor;
    final points = _allPoints;
    final single = widget.territoryGuid != null ? _territories.firstOrNull : null;
    final hint = _drawing
        ? i18n().terr_draw_hint
        : _placing != null
            ? i18n().terr_tap_to_place
            : widget.territoryGuid != null
                ? i18n().terr_map_hint
                : null;

    return EveraryPage(
      title: single == null ? i18n().map_title : '${single.text('number')} ${single.text('name')}'.trim(),
      maxWidth: double.infinity,
      actions: [
        if (single != null && !_drawing)
          IconTextButton(text: i18n().terr_draw, icon: const Icon(JwIcons.pencil), onPressed: (_) => _startDrawing()),
        if (_drawing) ...[
          IconTextButton(text: i18n().terr_draw_save, icon: const Icon(JwIcons.check), onPressed: (_) => _saveDrawing()),
          IconTextButton(
            text: i18n().terr_draw_undo,
            icon: const Icon(JwIcons.arrow_curved_left),
            onPressed: (_) => setState(() {
              if (_points.isNotEmpty) _points.removeLast();
            }),
          ),
          IconTextButton(text: i18n().terr_draw_clear, icon: const Icon(JwIcons.trash), onPressed: (_) => setState(_points.clear)),
        ],
      ],
      body: !_loaded
          ? const SizedBox.shrink()
          : Stack(
              children: [
                FlutterMap(
                  mapController: _controller,
                  options: MapOptions(
                    initialCenter: points.isEmpty ? const LatLng(46.6, 2.4) : points.first,
                    initialZoom: points.isEmpty ? 5 : 16,
                    initialCameraFit: points.length > 1
                        ? CameraFit.coordinates(coordinates: points, padding: const EdgeInsets.all(40), maxZoom: 17)
                        : null,
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
                    onMapReady: () {
                      _ready = true;
                      if (single == null) _fit();
                    },
                    onPositionChanged: (camera, hasGesture) {
                      if (hasGesture) _userMoved = true;
                      if (camera.rotation != _rotation) setState(() => _rotation = camera.rotation);
                    },
                    onTap: (_, point) => _onTap(point),
                    onLongPress: (_, point) => _onLongPress(point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: _userAgentPackage,
                      maxZoom: 19,
                    ),
                    PolygonLayer(
                      polygons: [
                        for (final territory in _territories)
                          if (_shows(MapLayer.territories) &&
                              !(_drawing && territory.guid == widget.territoryGuid) &&
                              _polygonOf(territory).length > 2)
                            ...territoryPolygons(
                              _polygonOf(territory),
                              done: isTerritoryDone(territory),
                              label: widget.territoryGuid == null ? territory.text('number') : null,
                            ),
                        if (_drawing && _points.length > 2) ...territoryPolygons(_points, done: false),
                      ],
                    ),
                    MarkerLayer(
                      // Les repères restent droits quand la carte tourne
                      rotate: true,
                      markers: [
                        for (final address in _addresses)
                          if (_shows(MapLayer.territories) && _positionOf(address) != null)
                            Marker(
                              point: _positionOf(address)!,
                              width: 34,
                              height: 34,
                              child: GestureDetector(
                                onTap: () => widget.territoryGuid == null
                                    ? showPage(TerritoryDetailPage(guid: address.parentGuid!))
                                    : _showAddress(address),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: addressStatusColors[address.status.clamp(0, 4)],
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(JwIcons.home, size: 18, color: Colors.white),
                                ),
                              ),
                            ),
                        if (widget.territoryGuid == null && _shows(MapLayer.people))
                          for (final person in _people) _placeMarker(person, JwIcons.brother, const Color(0xFF6A1B9A)),
                        if (widget.territoryGuid == null && _shows(MapLayer.halls))
                          for (final hall in _halls) _placeMarker(hall, JwIcons.kingdom_hall, const Color(0xFF00695C)),
                        for (final point in _drawing ? _points : const <LatLng>[])
                          Marker(point: point, width: 12, height: 12, child: DecoratedBox(decoration: BoxDecoration(color: color, shape: BoxShape.circle))),
                        if (_me != null)
                          Marker(point: _me!, width: 22, height: 22, child: const Icon(JwIcons.circle__fill, color: Color(0xFF1E88E5), size: 20)),
                      ],
                    ),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: GestureDetector(
                        onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
                        child: const ColoredBox(
                          color: Color(0xB3FFFFFF),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Text('© OpenStreetMap', style: TextStyle(fontSize: 11, color: Colors.black)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.territoryGuid == null)
                  Positioned(
                    top: AppSpacing.s8,
                    left: AppSpacing.s16,
                    right: AppSpacing.s16,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.s8,
                      children: [
                        for (final (layer, label) in [
                          (MapLayer.territories, i18n().predication_territories),
                          (MapLayer.people, i18n().action_brothers_and_sisters),
                          (MapLayer.halls, i18n().map_halls),
                        ])
                          FilterChip(
                            label: Text(label),
                            backgroundColor: Theme.of(context).colorScheme.surface,
                            selected: _layers.contains(layer),
                            onSelected: (value) {
                              setState(() => value ? _layers.add(layer) : _layers.remove(layer));
                              _userMoved = false;
                              _fit();
                              _loadPlaces();
                            },
                          ),
                        if (_unplaced.isNotEmpty)
                          ActionChip(
                            avatar: const Icon(JwIcons.information_circle, size: 16),
                            label: Text(i18n().map_unplaced('${_unplaced.length}')),
                            backgroundColor: Theme.of(context).colorScheme.surface,
                            onPressed: _showUnplaced,
                          ),
                      ],
                    ),
                  ),
                if (hint != null)
                  Positioned(
                    top: AppSpacing.s8,
                    left: AppSpacing.s16,
                    right: AppSpacing.s16,
                    child: IgnorePointer(
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(AppRadius.r10)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Text(hint, style: const TextStyle(color: Colors.white, fontSize: 12), textAlign: TextAlign.center),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: AppSpacing.s12,
                  bottom: AppSpacing.s12,
                  child: Column(
                    children: [
                      if (single != null)
                        _drawing
                            ? _button(JwIcons.check, i18n().terr_draw_save, _saveDrawing)
                            : _button(JwIcons.pencil, i18n().terr_draw, _startDrawing),
                      if (single != null && !_drawing)
                        _button(JwIcons.compass, i18n().terr_go, () => openDirections(territoryDestination(single, _addresses))),
                      _button(JwIcons.magnifying_glass, i18n().terr_search_place, _search),
                      _button(Icons.format_list_bulleted, i18n().map_nearby, _showNearby),
                      // Comme sur les cartes du téléphone : la flèche n'apparaît que carte tournée
                      if (_rotation % 360 != 0)
                        _button(
                          JwIcons.arrow_up,
                          i18n().map_north,
                          () => _controller.rotate(0),
                          turns: _rotation / 360,
                        ),
                      _button(Icons.my_location, i18n().terr_my_location, _locate),
                      _button(JwIcons.plus, '+', () => _zoom(1)),
                      _button(JwIcons.minus, '-', () => _zoom(-1)),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

/// Plan du territoire : image fixe de la carte avec la zone tracée ; un tap ouvre la carte.
class TerritoryPlan extends StatelessWidget {
  const TerritoryPlan({super.key, required this.territory, required this.addresses});

  final EveraryItem territory;
  final List<EveraryItem> addresses;

  @override
  Widget build(BuildContext context) {
    final zone = [
      for (final point in territory.list<dynamic>('polygon'))
        LatLng((point[0] as num).toDouble(), (point[1] as num).toDouble()),
    ];
    if (zone.length < 3) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r10),
        child: SizedBox(
          height: 260,
          child: Stack(
            children: [
              FlutterMap(
                // La zone peut être redessinée : la carte se recadre alors
                key: ValueKey(Object.hashAll(zone)),
                options: MapOptions(
                  initialCameraFit: CameraFit.coordinates(coordinates: zone, padding: const EdgeInsets.all(24), maxZoom: 18),
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: _userAgentPackage,
                    maxZoom: 19,
                  ),
                  PolygonLayer(polygons: territoryPolygons(zone, done: isTerritoryDone(territory))),
                  MarkerLayer(
                    markers: [
                      for (final address in addresses)
                        if (address.decimal('lat') != null && address.decimal('lng') != null)
                          Marker(
                            point: LatLng(address.decimal('lat')!, address.decimal('lng')!),
                            width: 12,
                            height: 12,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: addressStatusColors[address.status.clamp(0, 4)],
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                    ],
                  ),
                  const Align(
                    alignment: Alignment.bottomLeft,
                    child: ColoredBox(
                      color: Color(0xB3FFFFFF),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        child: Text('© OpenStreetMap', style: TextStyle(fontSize: 11, color: Colors.black)),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showPage(TerritoryMapPage(territoryGuid: territory.guid)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
