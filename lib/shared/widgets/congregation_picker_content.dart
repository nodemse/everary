import 'dart:async';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/congregation/congregation_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/search/models/suggestion.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/congregation_details_dialog.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Conteneur simple (non Listenable) partagé entre le contenu du dialog
/// et le bouton "OK" : évite tout dispose manuel.
class CongregationPickerSelection {
  int? id;
  CongregationPickerSelection(this.id);
}

/// Contenu d'un dialog de sélection d'assemblée : filtre local + résultats
/// en ligne (via [CongregationService]) avec ajout aux assemblées enregistrées.
class CongregationPickerContent extends StatefulWidget {
  final List<Map<String, dynamic>> initialCongregations;
  final Future<List<Map<String, dynamic>>> Function() reload;
  final CongregationPickerSelection selection;

  const CongregationPickerContent({
    super.key,
    required this.initialCongregations,
    required this.reload,
    required this.selection,
  });

  @override
  State<CongregationPickerContent> createState() => _CongregationPickerContentState();
}

class _CongregationPickerContentState extends State<CongregationPickerContent> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  late List<Map<String, dynamic>> _congregations;
  String _query = '';
  List<SuggestionItem> _online = [];
  bool _isSearching = false;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    _congregations = widget.initialCongregations;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final q = value.trim();
    _debounce?.cancel();

    setState(() {
      _query = value;
      if (q.length < 2) {
        _online = [];
        _isSearching = false;
      } else {
        _isSearching = true;
      }
    });

    if (q.length < 2) return;

    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final results = await CongregationService.fetchSuggestions(q);
      // Ignore les réponses obsolètes ou reçues après fermeture
      if (!mounted || _query.trim() != q) return;
      setState(() {
        _online = results;
        _isSearching = false;
      });
    });
  }

  Future<void> _onOnlineTap(SuggestionItem suggestion) async {
    // Ferme le clavier avant d'ouvrir le dialog imbriqué
    FocusScope.of(context).unfocus();
    setState(() => _isAdding = true);

    try {
      final details = await CongregationService.fetchDetails(suggestion.query);
      if (!mounted) return;

      if (details == null) {
        showBottomMessage('Impossible de récupérer les détails de cette assemblée.');
        return;
      }

      final added = await showCongregationDetailsDialog(context, details: details);
      if (added == null || !mounted) return;

      final updated = await widget.reload();
      if (!mounted) return;

      final match = updated.firstWhereOrNull(
          (c) => c['Guid'] == added.guid || (c['Name'] as String?) == added.name);

      _searchController.clear();
      setState(() {
        _congregations = updated;
        if (match != null) widget.selection.id = match['CongregationId'] as int?;
        _query = '';
        _online = [];
      });
    } catch (e) {
      debugPrint('Erreur lors de l\'ajout de l\'assemblée : $e');
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    final q = _query.trim().toLowerCase();

    final filtered = _congregations.where((c) {
      final name = ((c['Name'] as String?) ?? '').toLowerCase();
      return name.contains(q);
    }).toList();

    // Exclut des résultats en ligne les assemblées déjà enregistrées
    final localGuids = _congregations.map((c) => c['Guid']).whereType<String>().toSet();
    final online = _online.where((s) => !localGuids.contains(s.query)).toList();

    final showEmpty = filtered.isEmpty && online.isEmpty && !_isSearching;
    final selectedId = widget.selection.id;

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final Color hintColor = isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kDialogContentPadding),
      child: SizedBox(
        width: double.maxFinite,
        height: 380,
        child: Column(
          children: [
            Row(
              children: [
                const Icon(JwIcons.magnifying_glass, color: AppColors.greyC0C0C0),
                const SizedBox(width: AppSpacing.s16),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.text,
                    decoration: InputDecoration(
                      hintText: i18n().action_search,
                      hintStyle: TextStyle(color: hintColor, fontSize: 16),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                    onChanged: _onQueryChanged,
                  ),
                ),
              ],
            ),
           
            const SizedBox(height: AppSpacing.s10),
            // Hauteur fixe : la structure du Column ne change jamais
            SizedBox(
              height: 2,
              child: (_isSearching || _isAdding) ? const LinearProgressIndicator() : null,
            ),
            const SizedBox(height: AppSpacing.s6),
            Expanded(
              child: showEmpty
                  ? Center(
                      child: Text(i18n().congregation_not_found,
                          style: const TextStyle(color: Colors.grey)),
                    )
                  : ListView(
                      children: [
                        ...filtered.map((c) {
                          final id = c['CongregationId'] as int;
                          final isSelected = id == selectedId;
                          return ListTile(
                            key: ValueKey('local_$id'),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              (c['Name'] as String?) ?? '',
                              style: TextStyle(
                                color: isSelected ? primary : null,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            trailing:
                                isSelected ? Icon(Icons.check_circle, color: primary) : null,
                            onTap: () => setState(
                                () => widget.selection.id = isSelected ? null : id),
                          );
                        }),
                        if (online.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.s12, bottom: AppSpacing.s4),
                            child: Text(
                              'Résultats en ligne',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                          ),
                          ...online.map((s) => ListTile(
                                key: ValueKey('online_${s.query}'),
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                enabled: !_isAdding,
                                leading: const Icon(JwIcons.kingdom_hall, size: 20),
                                title: Text(s.title),
                                trailing: Icon(Icons.add_circle_outline, color: primary),
                                onTap: () => _onOnlineTap(s),
                              )),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
