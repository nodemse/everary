import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/predication/pages/territory_detail_page.dart';
import 'package:everary/features/predication/pages/territory_map_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

String formatItemDate(BuildContext context, String? iso) {
  final date = iso == null ? null : DateTime.tryParse(iso);
  return date == null ? '' : DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date);
}

/// Dialogue de création / modification d'un territoire.
Future<EveraryItem?> editTerritory(BuildContext context, [EveraryItem? existing]) async {
  final values = await showEveraryForm(
    context,
    title: existing == null ? i18n().terr_new : i18n().terr_edit,
    fields: [
      FormFieldSpec('number', i18n().terr_number, required: true, initial: existing?.text('number')),
      FormFieldSpec('name', i18n().terr_name, initial: existing?.text('name')),
      FormFieldSpec('notes', i18n().terr_notes, kind: FieldKind.multiline, initial: existing?.text('notes')),
    ],
  );
  if (values == null) return null;
  final item = existing ?? EveraryItem(type: EveraryTypes.territory);
  item.data.addAll(values);
  // Tri naturel : 2 avant 10
  item.position = int.tryParse(RegExp(r'\d+').firstMatch(item.text('number'))?.group(0) ?? '') ?? 0;
  return EveraryStore.instance.save(item);
}

/// Un territoire est « en cours » tant qu'il n'est pas marqué terminé.
bool isTerritoryDone(EveraryItem territory) => territory.flag('finished');

Future<void> setTerritoryDone(EveraryItem territory, bool done) async {
  territory.data['finished'] = done;
  territory.date = DateTime.now().toIso8601String();
  await EveraryStore.instance.save(territory);
}

/// Ouvre l'itinéraire dans Google Maps, vers une position ou une adresse.
Future<void> openDirections(String destination) => launchUrl(
  Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': destination}),
  mode: LaunchMode.externalApplication,
);

/// Destination d'un territoire : le centre de la zone, sinon la première adresse, sinon son nom.
String territoryDestination(EveraryItem territory, List<EveraryItem> addresses) {
  final zone = territory.list<dynamic>('polygon');
  if (zone.isNotEmpty) {
    double mean(int axis) => zone.fold<double>(0, (sum, point) => sum + (point[axis] as num).toDouble()) / zone.length;
    return '${mean(0)},${mean(1)}';
  }
  final placed = addresses.where((a) => a.decimal('lat') != null).firstOrNull;
  if (placed != null) return '${placed.decimal('lat')},${placed.decimal('lng')}';
  return addresses.firstOrNull?.text('street') ?? territory.text('name');
}

class TerritoryPage extends StatelessWidget {
  const TerritoryPage({super.key, this.finished = false});

  /// false : les territoires en cours ; true : ceux qui sont terminés.
  final bool finished;

  Future<(List<EveraryItem>, Map<String, List<EveraryItem>>)> _load() async {
    final territories = await EveraryStore.instance.list(EveraryTypes.territory);
    final addresses = await EveraryStore.instance.list(EveraryTypes.address);
    final byParent = <String, List<EveraryItem>>{};
    for (final address in addresses) {
      byParent.putIfAbsent(address.parentGuid ?? '', () => []).add(address);
    }
    return (territories.where((t) => isTerritoryDone(t) == finished).toList(), byParent);
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: finished ? i18n().terr_finished_list : i18n().predication_territories,
      actions: [
        if (!finished) ...[
          IconTextButton(
            text: i18n().map_title,
            icon: const Icon(JwIcons.globe_lands),
            onPressed: (_) => showPage(const TerritoryMapPage(layers: {MapLayer.territories})),
          ),
          IconTextButton(
            text: i18n().terr_finished_list,
            icon: const Icon(JwIcons.check),
            onPressed: (_) => showPage(const TerritoryPage(finished: true)),
          ),
        ],
      ],
      onAdd: finished ? null : () async {
        final created = await editTerritory(context);
        if (created != null) showPage(TerritoryDetailPage(guid: created.guid));
      },
      body: EveraryListBuilder(
        load: _load,
        builder: (context, data) {
          final (territories, addresses) = data;
          if (territories.isEmpty) {
            return emptyStateWidget(finished ? i18n().terr_none_finished : i18n().predication_no_territory_created, JwIcons.home);
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
            itemCount: territories.length,
            itemBuilder: (context, index) {
              final territory = territories[index];
              final list = addresses[territory.guid] ?? const <EveraryItem>[];
              final visited = list.where((a) => a.status != 0).length;
              final number = territory.text('number');
              final done = isTerritoryDone(territory);
              final state = done ? i18n().terr_finished : i18n().terr_ongoing;
              final count = list.isEmpty ? i18n().terr_no_address : i18n().terr_progress('$visited', '${list.length}');
              return EveraryTile(
                leading: Container(
                  width: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : kPredicationCardHeight,
                  height: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : kPredicationCardHeight,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: (done ? addressStatusColors[2] : Theme.of(context).primaryColor).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppRadius.r10),
                  ),
                  child: FittedBox(child: Text(number, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
                ),
                title: territory.text('name').isEmpty ? number : territory.text('name'),
                subtitle: '$state\n$count',
                onTap: () => showPage(TerritoryDetailPage(guid: territory.guid)),
              );
            },
          );
        },
      ),
    );
  }
}
