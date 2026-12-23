import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/pages/territory_map_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart';
import 'package:everary/features/predication/pages/visits_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

Map<String, String> addressStatusLabels() => {
  '0': i18n().terr_status_todo,
  '1': i18n().terr_status_absent,
  '2': i18n().terr_status_done,
  '3': i18n().terr_status_revisit,
  '4': i18n().terr_status_no,
};

const List<Color> addressStatusColors = [
  Color(0xFF757575),
  Color(0xFFE08A1E),
  Color(0xFF2E7D32),
  Color(0xFF4A6DA7),
  Color(0xFFC62828),
];

Future<EveraryItem?> editAddress(BuildContext context, String territoryGuid, {EveraryItem? existing, double? lat, double? lng}) async {
  final values = await showEveraryForm(
    context,
    title: existing == null ? i18n().terr_address_new : i18n().terr_address_edit,
    fields: [
      FormFieldSpec('street', i18n().terr_street, required: true, initial: existing?.text('street')),
      FormFieldSpec('name', i18n().terr_householder, initial: existing?.text('name')),
      FormFieldSpec('status', i18n().terr_status, kind: FieldKind.choice, choices: addressStatusLabels(), initial: '${existing?.status ?? 0}'),
      FormFieldSpec('notes', i18n().terr_notes, kind: FieldKind.multiline, initial: existing?.text('notes')),
    ],
  );
  if (values == null) return null;
  final item = existing ?? EveraryItem(type: EveraryTypes.address, parentGuid: territoryGuid);
  item.status = int.tryParse(values.remove('status') as String? ?? '') ?? item.status;
  item.data.addAll(values);
  if (lat != null && lng != null) {
    item.data['lat'] = lat;
    item.data['lng'] = lng;
  }
  item.date = DateTime.now().toIso8601String();
  return EveraryStore.instance.save(item);
}

/// Actions proposées pour une adresse (utilisées par la fiche et par la carte).
Map<String, VoidCallback> addressActions(BuildContext context, EveraryItem address) {
  final labels = addressStatusLabels();
  return {
    for (var i = 0; i < 5; i++)
      if (i != address.status)
        labels['$i']!: () {
          address.status = i;
          address.date = DateTime.now().toIso8601String();
          EveraryStore.instance.save(address);
        },
    i18n().action_edit: () => editAddress(context, address.parentGuid!, existing: address),
    i18n().terr_place_on_map: () => showPage(TerritoryMapPage(territoryGuid: address.parentGuid, placeAddressGuid: address.guid)),
    i18n().terr_go: () {
      final lat = address.decimal('lat');
      openDirections(lat != null ? '$lat,${address.decimal('lng')}' : address.text('street'));
    },
    i18n().terr_to_visit: () async {
      final name = address.text('name').trim();
      final parts = name.isEmpty ? <String>[address.text('street')] : name.split(' ');
      await PredicationRepository().createVisitForNewPerson(
        firstName: parts.first,
        lastName: parts.skip(1).join(' '),
        address: address.text('street'),
      );
      address.status = 3;
      await EveraryStore.instance.save(address);
      showBottomMessage(i18n().terr_visit_created);
      showPage(const VisitsPage());
    },
    i18n().action_delete: () async {
      if (await confirmDeletion(context, address.text('street'))) await EveraryStore.instance.delete(address.guid);
    },
  };
}

class TerritoryDetailPage extends StatelessWidget {
  const TerritoryDetailPage({super.key, required this.guid});
  final String guid;

  Future<(EveraryItem?, List<EveraryItem>)> _load() async => (
    await EveraryStore.instance.get(guid),
    await EveraryStore.instance.list(EveraryTypes.address, parent: guid),
  );

  Future<void> _pickPhoto(EveraryItem territory) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2400, imageQuality: 88);
    if (picked == null) return;
    // Dans le dossier userData : la photo suit les sauvegardes
    final name = 'everary_${const Uuid().v4()}${p.extension(picked.path)}';
    await File(picked.path).copy(p.join(PathService().userDataDirectory.path, name));
    territory.data['photo'] = name;
    await EveraryStore.instance.save(territory);
  }

  @override
  Widget build(BuildContext context) {
    return EveraryListBuilder(
      load: _load,
      builder: (context, data) {
        final (territory, addresses) = data;
        if (territory == null) {
          return EveraryPage(title: i18n().predication_territories, body: const SizedBox.shrink());
        }
        final done = addresses.where((a) => a.status != 0).length;
        final photo = territory.text('photo');
        final photoFile = photo.isEmpty ? null : File(p.join(PathService().userDataDirectory.path, photo));
        return EveraryPage(
          title: '${territory.text('number')} ${territory.text('name')}'.trim(),
          actions: [
            IconTextButton(
              text: i18n().terr_map,
              icon: const Icon(JwIcons.globe_lands),
              onPressed: (_) => showPage(TerritoryMapPage(territoryGuid: guid)),
            ),
            IconTextButton(text: i18n().terr_edit, icon: const Icon(JwIcons.pencil), onPressed: (_) => editTerritory(context, territory)),
            IconTextButton(
              text: i18n().terr_reset,
              icon: const Icon(JwIcons.arrows_circular),
              onPressed: (_) async {
                for (final address in addresses.where((a) => a.status != 4 && a.status != 0)) {
                  address.status = 0;
                  await EveraryStore.instance.save(address, notify: false);
                }
                EveraryStore.instance.refresh();
              },
            ),
            IconTextButton(
              text: i18n().action_delete,
              icon: const Icon(JwIcons.trash),
              onPressed: (_) async {
                if (!await confirmDeletion(context, territory.text('number'))) return;
                await EveraryStore.instance.delete(guid);
                if (context.mounted) Navigator.of(context).maybePop();
              },
            ),
          ],
          onAdd: () => editAddress(context, guid),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              EveraryCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(value: false, label: Text(i18n().terr_ongoing), icon: const Icon(JwIcons.clock)),
                        ButtonSegment(value: true, label: Text(i18n().terr_finished), icon: const Icon(JwIcons.check)),
                      ],
                      selected: {isTerritoryDone(territory)},
                      showSelectedIcon: false,
                      onSelectionChanged: (value) => setTerritoryDone(territory, value.first),
                    ),
                    if (addresses.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s12),
                      EveraryProgress(value: done / addresses.length, label: i18n().terr_progress('$done', '${addresses.length}')),
                    ],
                    if (territory.text('notes').isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s12),
                      Text(territory.text('notes')),
                    ],
                    const SizedBox(height: AppSpacing.s12),
                    Wrap(
                      spacing: AppSpacing.s8,
                      runSpacing: AppSpacing.s8,
                      children: [
                        FilledButton.icon(
                          icon: const Icon(JwIcons.square_arrow_up_right),
                          label: Text(i18n().terr_go),
                          onPressed: () => openDirections(territoryDestination(territory, addresses)),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(JwIcons.pencil),
                          label: Text(i18n().terr_draw),
                          onPressed: () => showPage(TerritoryMapPage(territoryGuid: guid, draw: true)),
                        ),
                        OutlinedButton(
                          onPressed: () => _pickPhoto(territory),
                          child: Text(photo.isEmpty ? i18n().terr_photo_add : i18n().terr_photo_change),
                        ),
                        if (photo.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              territory.data.remove('photo');
                              EveraryStore.instance.save(territory);
                            },
                            child: Text(i18n().terr_photo_remove),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              TerritoryPlan(territory: territory, addresses: addresses),
              if (photoFile != null && photoFile.existsSync())
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.r10),
                    child: GestureDetector(
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (context) => GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: InteractiveViewer(maxScale: 6, child: Image.file(photoFile)),
                        ),
                      ),
                      child: Image.file(photoFile, height: 220, fit: BoxFit.cover, width: double.infinity),
                    ),
                  ),
                ),
              EverarySectionTitle(i18n().terr_addresses),
              if (addresses.isEmpty) SizedBox(height: 220, child: emptyStateWidget(i18n().terr_no_address, JwIcons.home)),
              for (final address in addresses)
                EveraryTile(
                  dense: true,
                  icon: address.status == 4 ? JwIcons.x_circle__fill : JwIcons.home,
                  iconColor: addressStatusColors[address.status.clamp(0, 4)],
                  title: address.text('street'),
                  strikethrough: address.status == 4,
                  subtitle: [address.text('name'), addressStatusLabels()['${address.status}']!, address.text('notes')]
                      .where((s) => s.isNotEmpty)
                      .join(' · '),
                  trailing: EveraryMenu(entries: addressActions(context, address)),
                  onTap: () => editAddress(context, guid, existing: address),
                ),
            ],
          ),
        );
      },
    );
  }
}
