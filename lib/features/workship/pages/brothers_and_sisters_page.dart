import 'package:everary/app/services/congregation/contact_service.dart';
import 'package:everary/core/utils/maps_utils.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/features/predication/pages/territory_map_page.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/models/userdata/person_role.dart';
import 'package:everary/data/models/userdata/person_status.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/pages/person_detail_page.dart';
import 'package:everary/features/workship/dialogs/person_form_dialog.dart';
import 'package:everary/features/workship/pages/contact_multi_picker_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/congregation_picker_dialog.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';
import 'package:everary/shared/widgets/app_safe_area.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

enum _PersonSort { name, congregation, status, role }

/// Valeur spéciale du filtre statut : tous les pionniers (auxiliaire, permanent, spécial).
const int _allPioneers = 100;

class BrothersAndSistersPage extends StatefulWidget {
  const BrothersAndSistersPage({super.key});

  @override
  State<BrothersAndSistersPage> createState() => _BrothersAndSistersPageState();
}

class _BrothersAndSistersPageState extends State<BrothersAndSistersPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _persons = [];
  List<Map<String, dynamic>> _congregations = [];
  bool _loading = true;
  String _search = '';

  // Tri / filtres (-1 = pas de filtre)
  _PersonSort _sort = _PersonSort.name;
  int _filterCongregation = -1;
  int _filterStatus = -1;
  int _filterRole = -1;

  // Gestion du mode sélection
  bool _isSelectionMode = false;
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadCongregations();
    _load();
  }

  Future<void> _loadCongregations() async {
    final list = await _repository.getCongregationsRaw();
    if (!mounted) return;
    setState(() => _congregations = list);
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final query = _search.trim().toLowerCase();
    final persons = [
      for (final p in await _repository.getPersonsDirectory())
        if (query.isEmpty ||
            '${p['FirstName']} ${p['LastName']} ${p['Address'] ?? ''} ${p['PhoneNumber'] ?? ''}'.toLowerCase().contains(query))
          p,
    ];
    if (!mounted) return;
    setState(() {
      _persons = persons;
      _loading = false;
      // Nettoie les sélections qui n'existent plus après le rechargement
      _selectedIds.removeWhere((id) => !_persons.any((p) => p['PersonId'] == id));
      if (_selectedIds.isEmpty) _isSelectionMode = false;
    });
  }

  Future<void> _refreshFromContacts() async {
    final count = await ContactService.refreshDirectory(_repository);
    if (!mounted) return;
    await _load();
    showBottomMessage(i18n().contacts_refresh_done('$count'));
  }

  // --- Tri / filtres ---

  List<int> _roleTypes(Map<String, dynamic> row) {
    final raw = row['ActiveRoleTypes'] as String?;
    if (raw == null || raw.isEmpty) return const [];
    return raw.split(',').map(int.tryParse).whereType<int>().toList();
  }

  static const Map<int, int> _statusRank = {5: 6, 4: 5, 3: 4, 2: 3, 1: 2, 0: 1};

  String _fullName(Map<String, dynamic> p) =>
      '${p['LastName'] ?? ''} ${p['FirstName'] ?? ''}'.trim().toLowerCase();

  List<Map<String, dynamic>> get _visiblePersons {
    final list = _persons.where((p) {
      if (_filterCongregation != -1 && p['CongregationId'] != _filterCongregation) return false;
      final status = p['CurrentStatusType'] as int?;
      if (_filterStatus == _allPioneers) {
        if (status != 3 && status != 4 && status != 5) return false;
      } else if (_filterStatus != -1 && status != _filterStatus) {
        return false;
      }
      if (_filterRole != -1 && !_roleTypes(p).contains(_filterRole)) return false;
      return true;
    }).toList();

    int byName(Map<String, dynamic> a, Map<String, dynamic> b) => _fullName(a).compareTo(_fullName(b));

    switch (_sort) {
      case _PersonSort.name:
        list.sort(byName);
      case _PersonSort.congregation:
        list.sort((a, b) {
          final ca = ((a['CongregationName'] as String?) ?? '').toLowerCase();
          final cb = ((b['CongregationName'] as String?) ?? '').toLowerCase();
          if (ca.isEmpty != cb.isEmpty) return ca.isEmpty ? 1 : -1; // sans assemblée en dernier
          final c = ca.compareTo(cb);
          return c != 0 ? c : byName(a, b);
        });
      case _PersonSort.status:
        list.sort((a, b) {
          final ra = _statusRank[a['CurrentStatusType']] ?? 0;
          final rb = _statusRank[b['CurrentStatusType']] ?? 0;
          return ra != rb ? rb.compareTo(ra) : byName(a, b);
        });
      case _PersonSort.role:
        list.sort((a, b) {
          final ra = _roleTypes(a).length;
          final rb = _roleTypes(b).length;
          return ra != rb ? rb.compareTo(ra) : byName(a, b);
        });
    }
    return list;
  }

  String? _groupHeader(Map<String, dynamic> row) {
    switch (_sort) {
      case _PersonSort.name:
        return null;
      case _PersonSort.congregation:
        final name = row['CongregationName'] as String?;
        return (name == null || name.isEmpty) ? i18n().people_no_congregation : name;
      case _PersonSort.status:
        final status = row['CurrentStatusType'] as int?;
        return status == null ? i18n().people_no_status : (PersonStatus.statusLabels[status] ?? i18n().people_status);
      case _PersonSort.role:
        return _roleTypes(row).isEmpty ? i18n().people_no_role : i18n().people_with_role;
    }
  }

  bool get _hasFilters => _filterCongregation != -1 || _filterStatus != -1 || _filterRole != -1;

  void _resetFilters() {
    setState(() {
      _filterCongregation = -1;
      _filterStatus = -1;
      _filterRole = -1;
    });
  }

  void _showSortFilterSheet() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void update(VoidCallback fn) {
            setState(fn);
            setSheetState(() {});
          }

          Widget label(String text) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s12, bottom: AppSpacing.s4),
                child: Text(
                  text,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12),
                ),
              );

          return AppSafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(i18n().people_sort_and_filter, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      ),
                      if (_hasFilters)
                        TextButton(onPressed: () => update(_resetFilters), child: Text(i18n().action_reset_uppercase)),
                    ],
                  ),
                  label(i18n().action_sort_by.toUpperCase()),
                  AppDropdownMenu<int>(
                    initialSelection: _sort.index,
                    expandedInsets: EdgeInsets.zero,
                    enableSearch: false,
                    selectOnly: true,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: 0, label: i18n().people_sort_name),
                      DropdownMenuEntry(value: 1, label: i18n().people_congregation),
                      DropdownMenuEntry(value: 2, label: i18n().people_sort_status_pioneers_first),
                      DropdownMenuEntry(value: 3, label: i18n().people_sort_role_elders_first),
                    ],
                    onSelected: (v) => update(() => _sort = _PersonSort.values[v ?? 0]),
                  ),
                  label(i18n().people_congregation.toUpperCase()),
                  AppDropdownMenu<int>(
                    initialSelection: _filterCongregation,
                    expandedInsets: EdgeInsets.zero,
                    enableSearch: false,
                    selectOnly: true,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: -1, label: i18n().people_all_congregations),
                      ..._congregations.map((c) => DropdownMenuEntry(
                            value: c['CongregationId'] as int,
                            label: (c['Name'] as String?) ?? '',
                          )),
                    ],
                    onSelected: (v) => update(() => _filterCongregation = v ?? -1),
                  ),
                  label(i18n().people_status.toUpperCase()),
                  AppDropdownMenu<int>(
                    initialSelection: _filterStatus,
                    expandedInsets: EdgeInsets.zero,
                    enableSearch: false,
                    selectOnly: true,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: -1, label: i18n().people_all_statuses),
                      DropdownMenuEntry(value: _allPioneers, label: i18n().people_all_pioneers),
                      ...PersonStatus.statusLabels.entries.map((e) => DropdownMenuEntry(value: e.key, label: e.value)),
                    ],
                    onSelected: (v) => update(() => _filterStatus = v ?? -1),
                  ),
                  label(i18n().people_role.toUpperCase()),
                  AppDropdownMenu<int>(
                    initialSelection: _filterRole,
                    expandedInsets: EdgeInsets.zero,
                    enableSearch: false,
                    selectOnly: true,
                    dropdownMenuEntries: [
                      DropdownMenuEntry(value: -1, label: i18n().people_all_roles),
                      ...PersonRole.roleLabels.entries.map((e) => DropdownMenuEntry(value: e.key, label: e.value)),
                    ],
                    onSelected: (v) => update(() => _filterRole = v ?? -1),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActiveFilters() {
    final chips = <Widget>[];
    if (_filterCongregation != -1) {
      final match = _congregations.where((c) => c['CongregationId'] == _filterCongregation);
      chips.add(_filterChip(match.isEmpty ? i18n().people_congregation : (match.first['Name'] as String? ?? ''), () => setState(() => _filterCongregation = -1)));
    }
    if (_filterStatus != -1) {
      chips.add(_filterChip(
        _filterStatus == _allPioneers ? i18n().people_pioneers : (PersonStatus.statusLabels[_filterStatus] ?? i18n().people_status),
        () => setState(() => _filterStatus = -1),
      ));
    }
    if (_filterRole != -1) {
      chips.add(_filterChip(PersonRole.roleLabels[_filterRole] ?? i18n().people_role, () => setState(() => _filterRole = -1)));
    }
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(spacing: 6, runSpacing: 0, children: chips),
      ),
    );
  }

  Widget _filterChip(String text, VoidCallback onDelete) {
    return InputChip(
      visualDensity: VisualDensity.compact,
      label: Text(text, style: const TextStyle(fontSize: 12)),
      deleteIcon: const Icon(JwIcons.x, size: 14),
      onDeleted: onDelete,
    );
  }

  // --- Actions de sélection ---

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedIds.add(id);
        _isSelectionMode = true;
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selectedIds.addAll(_visiblePersons.map((p) => p['PersonId'] as int));
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
  }

  // --- Suppression unique (Swipe) ---

  Future<bool> _confirmAndDeleteSingle(int personId, String name) async {
    final confirm = await showAppDialog<bool>(
      context: context,
      titleText: i18n().people_delete_contact,
      contentText: i18n().people_delete_contact_confirm(name),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
        AppDialogButton(label: i18n().action_delete_uppercase, closeDialog: false, onPressed: (ctx) => Navigator.pop(ctx, true)),
      ],
    );

    if (confirm == true) {
      await _repository.deletePerson(personId);
      showBottomMessage(i18n().people_contact_deleted);
      _load();
      return true;
    }
    return false;
  }

  // --- Suppression multiple ---

  Future<void> _deleteSelected() async {
    final count = _selectedIds.length;
    if (count == 0) return;

    final confirm = await showAppDialog<bool>(
      context: context,
      titleText: i18n().people_delete_multiple,
      contentText: i18n().people_delete_multiple_confirm(count),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
        AppDialogButton(label: i18n().action_delete_uppercase, closeDialog: false, onPressed: (ctx) => Navigator.pop(ctx, true)),
      ],
    );

    if (confirm == true) {
      await _repository.deletePersons(_selectedIds.toList());
      showBottomMessage(i18n().people_contacts_deleted(count));
      _clearSelection();
      _load();
    }
  }

  // --- Ingestion de données ---

  Future<void> _addManually() async {
    final result = await showPersonFormDialog(context);
    if (result == null) return;
    final personId = await _repository.insertPerson(result.person);
    if (result.deviceContactId != null) {
      await _repository.linkPersonToDeviceContact(personId, result.deviceContactId!);
    }
    // Proclamateur baptisé par défaut, sans date de début (date de baptême inconnue)
    await _repository.ensureDefaultStatus(personId);
    await _load();
  }

  Future<void> _importFromContacts() async {
    final selected = await showPage(ContactMultiPickerPage());
    if (selected == null || selected.isEmpty) return;
    if (!mounted) return;

    // Une seule assemblée pour tous les contacts sélectionnés
    final congregationId = await showCongregationPickerDialog(
      context,
      title: i18n().people_congregation_of_contacts(selected.length),
    );
    if (congregationId == null) return; // Annulé

    final payload = selected.map<Map<String, dynamic>>((contact) {
      final parts = contact.displayName.split(' ');
      return {
        'deviceContactId': contact.id,
        'firstName': parts.isNotEmpty ? parts.first : contact.displayName,
        'lastName': parts.length > 1 ? parts.sublist(1).join(' ') : '',
        'phoneNumber': contact.phones.isNotEmpty ? contact.phones.first.number : null,
        'email': contact.emails.isNotEmpty ? contact.emails.first.address : null,
        'address': contact.addresses.isNotEmpty ? contact.addresses.first.formatted : null,
      };
    }).toList();

    final importedIds = await _repository.importPersonsFromDeviceContacts(
      payload,
      congregationId: congregationId == -1 ? null : congregationId,
    );
    await _load();
    final imported = importedIds.length;
    if (mounted) showBottomMessage(i18n().people_contacts_imported(imported));

    // ouvrir la page de détails de la personne importée
    if (imported == 1 && mounted) {
      showPage(PersonDetailPage(personId: importedIds.first)).then((_) => _load());
    }
  }

  void _showAddOptions() {
    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      builder: (context) => AppSafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(JwIcons.person_plus),
              title: Text(i18n().people_new_manual_contact),
              onTap: () {
                Navigator.pop(context);
                _addManually();
              },
            ),
            if (supportsDeviceContacts())
              ListTile(
                leading: const Icon(JwIcons.contact_card),
                title: Text(i18n().people_import_from_contacts),
                onTap: () {
                  Navigator.pop(context);
                  _importFromContacts();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = _visiblePersons;
    final allSelected = visible.isNotEmpty && visible.every((p) => _selectedIds.contains(p['PersonId']));
    final bool isDark = theme.brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    // Liste à plat : en-têtes de groupe (String) + lignes (Map)
    final entries = <Object>[];
    String? lastHeader;
    for (final row in visible) {
      final header = _groupHeader(row);
      if (header != null && header != lastHeader) {
        entries.add(header);
        lastHeader = header;
      }
      entries.add(row);
    }

    return AppPage(
      appBar: _isSelectionMode
          ? MainAppBar(
              title: i18n().people_selected_count(_selectedIds.length),
              actions: [
                IconTextButton(
                  icon: Icon(allSelected ? JwIcons.x_circle : JwIcons.checklist),
                  onPressed: (context) => allSelected ? _clearSelection() : _selectAll(),
                ),
                IconTextButton(
                  icon: const Icon(JwIcons.trash, color: Colors.red),
                  onPressed: (context) => _deleteSelected(),
                ),
              ],
            )
          : MainAppBar(
              title: i18n().action_brothers_and_sisters,
              actions: [
                IconTextButton(
                  text: i18n().map_title,
                  icon: const Icon(JwIcons.globe_lands),
                  onPressed: (context) => showPage(const TerritoryMapPage(layers: {MapLayer.people})),
                ),
                if (supportsDeviceContacts())
                  IconTextButton(
                    text: i18n().contacts_refresh,
                    icon: const Icon(JwIcons.arrows_circular),
                    onPressed: (context) => _refreshFromContacts(),
                  ),
                IconTextButton(
                  icon: Icon(_hasFilters ? JwIcons.funnel__fill : JwIcons.funnel),
                  onPressed: (context) => _showSortFilterSheet(),
                ),
              ],
            ),
      floatingActionButton: _isSelectionMode
          ? FloatingActionButton.extended(
              onPressed: _deleteSelected,
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
              icon: const Icon(JwIcons.trash),
              label: Text('${i18n().action_delete} (${_selectedIds.length})'),
            )
          : FloatingActionButton(
              onPressed: () {
                if (supportsDeviceContacts()) {
                  _showAddOptions();
                } else {
                  _addManually();
                }
              },
              child: const Icon(JwIcons.plus),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: AppRefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: (visible.isEmpty ? 1 : entries.length) + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        child: TextField(
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: i18n().search_bar_search,
                    hintStyle: TextStyle(color: greyColor),
                    prefixIcon: Icon(JwIcons.magnifying_glass, color: greyColor),
                    contentPadding: const EdgeInsets.all(AppSpacing.s10),
                    visualDensity: VisualDensity.compact,
                    border: UnderlineInputBorder(
                      borderSide: BorderSide(color: greyColor),
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: greyColor),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: greyColor),
                    ),
                  ),
                  cursorColor: theme.primaryColor,
                  onChanged: (value) {
                    _search = value;
                    _load();
                  },
                ),
                      ),
                      _buildActiveFilters(),
                      if (_loading) const LinearProgressIndicator(),
                    ],
                  );
                }
                if (visible.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(AppSpacing.s24),
                    child: Text(
                      _hasFilters ? i18n().people_no_contact_matches_filters : i18n().people_empty_list,
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                final entry = entries[index - 1];
                if (entry is String) return _buildHeader(entry, greyColor);
                return _buildPersonTile(entry as Map<String, dynamic>, theme);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String text, Color greyColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.1, color: greyColor),
      ),
    );
  }

  Widget _buildPersonTile(Map<String, dynamic> row, ThemeData theme) {
    final personId = row['PersonId'] as int;
    final firstName = (row['FirstName'] as String?) ?? '';
    final lastName = (row['LastName'] as String?) ?? '';
    final fullName = '$firstName $lastName'.trim();
    final congregationName = row['CongregationName'] as String?;
    final phone = row['PhoneNumber'] as String?;
    final address = ((row['Address'] as String?) ?? '').replaceAll(RegExp(r'\s*[\n\r]+\s*'), ', ').trim();
    final hasContact = row['DeviceContactId'] != null;
    final isSelected = _selectedIds.contains(personId);
    final statusType = row['CurrentStatusType'] as int?;
    final roles = _roleTypes(row).map((r) => PersonRole.roleLabels[r]).whereType<String>().toList();

    final subtitleParts = <String>[
      if (congregationName != null && congregationName.isNotEmpty) congregationName,
      if (statusType != null && PersonStatus.statusLabels[statusType] != null) PersonStatus.statusLabels[statusType]!,
      ...roles,
      if (phone != null && phone.isNotEmpty) phone,
    ];

    return Dismissible(
      key: ValueKey(personId),
      direction: _isSelectionMode ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.s20),
        child: const Icon(JwIcons.trash, color: AppColors.white),
      ),
      confirmDismiss: (_) => _confirmAndDeleteSingle(personId, fullName),
      child: ListTile(
        selected: isSelected,
        selectedTileColor: theme.primaryColor.withValues(alpha: 0.2),
        leading: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _isSelectionMode
              ? Checkbox(
                  value: isSelected,
                  onChanged: (_) => _toggleSelection(personId),
                )
              : CircleAvatar(
                  backgroundColor: theme.primaryColor.withValues(alpha: 0.1),
                  child: Text(
                    firstName.isNotEmpty ? firstName[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: theme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
        ),
        title: Text(
          fullName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (subtitleParts.isNotEmpty) Text(subtitleParts.join(' • ')),
            if (address.isNotEmpty) Text(address, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: _isSelectionMode
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasContact) const Icon(JwIcons.text_box, size: 18, color: Colors.grey),
                  if (phone != null && phone.isNotEmpty)
                    IconButton(
                      tooltip: i18n().action_call,
                      icon: Icon(Icons.phone_outlined, color: theme.primaryColor),
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                    ),
                  if (address.isNotEmpty)
                    IconButton(
                      tooltip: i18n().terr_go,
                      icon: Icon(JwIcons.compass, color: theme.primaryColor),
                      onPressed: () => openDirections(address),
                    ),
                ],
              ),
        onLongPress: () => _toggleSelection(personId),
        onTap: () {
          if (_isSelectionMode) {
            _toggleSelection(personId);
          } else {
            showPage(PersonDetailPage(personId: personId)).then((_) => _load());
          }
        },
      ),
    );
  }
}