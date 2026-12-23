import 'package:material_ui/material_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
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

/// Carte OpenStreetMap d'un territoire (ou de tous) : zones dessinées et adresses.
class TerritoryMapPage extends StatefulWidget {
  const TerritoryMapPage({super.key, this.territoryGuid, this.placeAddressGuid, this.draw = false});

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

  @override
  void initState() {
    super.initState();
    _placing = widget.placeAddressGuid;
    EveraryStore.instance.addListener(_load);
    _load();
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
    for (final t in _territories) ..._polygonOf(t),
    for (final a in _addresses) ?_positionOf(a),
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

  Widget _button(IconData icon, String tooltip, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s8),
    child: FloatingActionButton.small(heroTag: null, tooltip: tooltip, onPressed: onPressed, child: Icon(icon)),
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
      title: single == null ? i18n().terr_all_map : '${single.text('number')} ${single.text('name')}'.trim(),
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
                    interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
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
                          if (!(_drawing && territory.guid == widget.territoryGuid) && _polygonOf(territory).length > 2)
                            Polygon(
                              points: _polygonOf(territory),
                              color: (isTerritoryDone(territory) ? addressStatusColors[2] : color).withValues(alpha: 0.18),
                              borderColor: isTerritoryDone(territory) ? addressStatusColors[2] : color,
                              borderStrokeWidth: 3,
                              label: widget.territoryGuid == null ? territory.text('number') : null,
                              labelStyle: const TextStyle(fontFamily: 'NotoSans', color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                        if (_drawing && _points.length > 2)
                          Polygon(points: _points, color: color.withValues(alpha: 0.2), borderColor: color, borderStrokeWidth: 3),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        for (final address in _addresses)
                          if (_positionOf(address) != null)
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
                        _button(JwIcons.square_arrow_up_right, i18n().terr_go, () => openDirections(territoryDestination(single, _addresses))),
                      _button(JwIcons.magnifying_glass, i18n().terr_search_place, _search),
                      _button(JwIcons.compass, i18n().terr_my_location, _locate),
                      _button(JwIcons.plus, '+', () => _controller.move(_controller.camera.center, _controller.camera.zoom + 1)),
                      _button(JwIcons.minus, '-', () => _controller.move(_controller.camera.center, _controller.camera.zoom - 1)),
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
    final color = isTerritoryDone(territory) ? addressStatusColors[2] : Theme.of(context).primaryColor;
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
                  PolygonLayer(
                    polygons: [Polygon(points: zone, color: color.withValues(alpha: 0.18), borderColor: color, borderStrokeWidth: 3)],
                  ),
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
