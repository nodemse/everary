import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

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

class TerritoryPage extends StatelessWidget {
  const TerritoryPage({super.key});

  Future<(List<EveraryItem>, Map<String, List<EveraryItem>>)> _load() async {
    final territories = await EveraryStore.instance.list(EveraryTypes.territory);
    final addresses = await EveraryStore.instance.list(EveraryTypes.address);
    final byParent = <String, List<EveraryItem>>{};
    for (final address in addresses) {
      byParent.putIfAbsent(address.parentGuid ?? '', () => []).add(address);
    }
    return (territories, byParent);
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().predication_territories,
      actions: [
        IconTextButton(
          text: i18n().terr_all_map,
          icon: const Icon(JwIcons.globe_lands),
          onPressed: (_) => showPage(const TerritoryMapPage()),
        ),
      ],
      onAdd: () async {
        final created = await editTerritory(context);
        if (created != null) showPage(TerritoryDetailPage(guid: created.guid));
      },
      body: EveraryListBuilder(
        load: _load,
        builder: (context, data) {
          final (territories, addresses) = data;
          if (territories.isEmpty) return emptyStateWidget(i18n().predication_no_territory_created, JwIcons.home);
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
            itemCount: territories.length,
            itemBuilder: (context, index) {
              final territory = territories[index];
              final list = addresses[territory.guid] ?? const <EveraryItem>[];
              final visited = list.where((a) => a.status != 0).length;
              final number = territory.text('number');
              final state = territory.status == 1
                  ? [territory.text('assignee'), i18n().terr_out(formatItemDate(context, territory.date))]
                      .where((s) => s.isNotEmpty)
                      .join(' · ')
                  : i18n().terr_available;
              final count = list.isEmpty ? i18n().terr_no_address : i18n().terr_progress('$visited', '${list.length}');
              final due = DateTime.tryParse(territory.text('dueDate'));
              final late = territory.status == 1 && due != null && due.isBefore(DateTime.now());
              return EveraryTile(
                leading: Container(
                  width: kPredicationCardHeight,
                  height: kPredicationCardHeight,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: (late ? Colors.orange : Theme.of(context).primaryColor).withValues(alpha: 0.15),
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
