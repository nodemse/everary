import 'package:everary/data/services/calendar_export.dart';
import 'package:everary/shared/dialogs/app_time_picker.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:everary/features/predication/pages/territory_map_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart' show openDirections;
import 'package:everary/shared/actions/page_navigation.dart';

import 'package:everary/app/services/congregation/congregation_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/features/search/models/suggestion.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/congregation_details_dialog.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class CongregationsPage extends StatefulWidget {
  const CongregationsPage({super.key});

  @override
  _CongregationsPageState createState() => _CongregationsPageState();
}

class _CongregationsPageState extends State<CongregationsPage> {
  final ValueNotifier<List<SuggestionItem>> suggestionsNotifier = ValueNotifier([]);

  List<Congregation> _congregations = [];
  bool _isLoading = true;

  // Variables pour gérer la concurrence et le debounce
  int _searchSessionId = 0;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _fetchCongregationsFromDatabase();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    suggestionsNotifier.dispose();
    super.dispose();
  }

  /// Charge les congrégations enregistrées localement
  Future<void> _fetchCongregationsFromDatabase() async {
    setState(() => _isLoading = true);
    try {
      final fetchedCongregations = await UserdataDatabase().getCongregations();
      if (!mounted) return;
      setState(() => _congregations = fetchedCongregations);
    } catch (e, stackTrace) {
      debugPrint('Erreur lors du chargement des congrégations : $e');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Recherche des suggestions avec gestion des frappes rapides et annulation propre
  Future<void> _onSearchTextChanged(String query) async {
    // 1. Toujours annuler le timer précédent
    _searchDebounce?.cancel();

    // 2. Incrémenter la session immédiatement à chaque changement de texte
    final currentSession = ++_searchSessionId;

    // 3. Si le champ est vide, vider les suggestions et arrêter
    if (query.trim().isEmpty) {
      suggestionsNotifier.value = [];
      return;
    }

    // 4. Lancer la recherche après 250ms de pause dans la frappe
    _searchDebounce = Timer(const Duration(milliseconds: 250), () async {
      final suggestions = await CongregationService.fetchSuggestions(query);

      // Si la session a changé entre-temps ou si le widget est démonté, on ignore
      if (!mounted || currentSession != _searchSessionId) return;

      suggestionsNotifier.value = suggestions;
    });
  }

  /// Sélection d'une suggestion -> récupération des détails -> dialog
  Future<void> _handleSuggestionSelection(String guid) async {
    setState(() => _isLoading = true);
    final details = await CongregationService.fetchDetails(guid);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (details == null) {
      showBottomMessage('Impossible de récupérer les détails de cette congrégation.');
      return;
    }

    final added = await showCongregationDetailsDialog(
      context,
      details: details,
      isAlreadyFavorite: _congregations.any((c) => c.guid == guid),
    );

    if (added != null && mounted) {
      setState(() {
        _congregations.add(added);
        suggestionsNotifier.value = [];
      });
    }
  }

  /// Met à jour une congrégation existante (bouton actualiser)
  Future<void> _updateCongregation(Congregation congregation) async {
    final updated = await CongregationService.updateCongregation(congregation);
    if (updated == null || !mounted) return;

    setState(() {
      final index = _congregations.indexWhere((c) => c.guid == congregation.guid);
      if (index != -1) _congregations[index] = updated;
    });
  }

  Future<void> _updateAllCongregations() async {
    setState(() => _isLoading = true);
    try {
      final updated = await CongregationService.updateAllCongregations(_congregations);
      if (!mounted) return;
      setState(() => _congregations = updated);
      showBottomMessage(i18n().congregations_all_updated);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteCongregation(Congregation congregation) async {
    final deleted = await CongregationService.deleteFromDatabase(congregation);
    if (deleted && mounted) {
      setState(() => _congregations.removeWhere((c) => c.guid == congregation.guid));
    }
  }

  Future<Congregation?> showEditCongregationDialog(
      BuildContext context, Congregation congregation) async {
    final nameController = TextEditingController(text: congregation.name);
    final addressController = TextEditingController(text: congregation.address);

    // Horaires modifiables (copie locale, appliquée seulement à la validation).
    int? midWeekday = congregation.midweekWeekday;
    String? midTime = congregation.midweekTime;
    int? endWeekday = congregation.weekendWeekday;
    String? endTime = congregation.weekendTime;
    final isFr = getSafeLocale().startsWith('fr');

    Future<String?> pickTime(BuildContext ctx, String? current) async {
      final parts = (current ?? '').split(':');
      final initial = TimeOfDay(
        hour: int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 19,
        minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
      );
      final picked = await showAppTimePicker(context: ctx, initialTime: initial);
      if (picked == null) return null;
      return '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    }

    Widget meetingRow(StateSetter setSt, BuildContext ctx, String label,
        int? weekday, String? time, void Function(int?, String?) onChanged) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<int>(
                    initialValue: weekday,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: [
                      for (int d = 1; d <= 7; d++)
                        DropdownMenuItem(value: d, child: Text(CongregationService.localizedWeekday(d))),
                    ],
                    onChanged: (v) => setSt(() => onChanged(v, time)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: () async {
                      final t = await pickTime(ctx, time);
                      if (t != null) setSt(() => onChanged(weekday, t));
                    },
                    child: Text(CongregationService.formatTime(time)),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final result = await showAppDialog<Congregation>(
      context: context,
      useHorizontalPadding: true,
      titleText: i18n().congregations_edit_title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          TextField(
            controller: nameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: i18n().congregations_name,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: addressController,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: i18n().profile_address,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
          ),
          StatefulBuilder(
            builder: (ctx, setSt) => Column(
              children: [
                meetingRow(setSt, ctx, isFr ? 'Réunion de semaine' : 'Midweek meeting', midWeekday, midTime,
                    (d, t) { midWeekday = d; midTime = t; }),
                meetingRow(setSt, ctx, isFr ? 'Réunion du week-end' : 'Weekend meeting', endWeekday, endTime,
                    (d, t) { endWeekday = d; endTime = t; }),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase),
        AppDialogButton(
          label: i18n().action_done_uppercase,
          closeDialog: false,
          onPressed: (buildContext) async {
            final newName = nameController.text.trim();
            final newAddress = addressController.text.trim();

            if (newName.isEmpty) return false;

            congregation.name = newName;
            congregation.address = newAddress;
            congregation.midweekWeekday = midWeekday;
            congregation.midweekTime = midTime;
            congregation.weekendWeekday = endWeekday;
            congregation.weekendTime = endTime;

            final saved = await CongregationService.saveLocalChanges(congregation);
            if (!saved) return false;

            if (buildContext.mounted) Navigator.of(buildContext).pop(congregation);
            return true;
          },
        ),
      ],
    );

    nameController.dispose();
    addressController.dispose();

    // Rafraîchit la liste pour refléter les modifications
    if (result != null && mounted) setState(() {});
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();
    final Congregation? defaultCongregation = _congregations.firstOrNull;

    // Tri alphabétique
    _congregations.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return AppPage(
      appBar: AppSearchBar(
        title: i18n().action_congregations,
        subTitle: _congregations.isNotEmpty ? defaultCongregation?.name : null,
        autofocus: true,
        onSearchTextChanged: _onSearchTextChanged,
        onSuggestionTap: (item) => _handleSuggestionSelection(item.item!.query),
        suggestionsNotifier: suggestionsNotifier,
        additionalActions: [
          // Carte des assemblées enregistrées
          IconTextButton(
            text: i18n().map_title,
            icon: const Icon(JwIcons.globe_lands),
            onPressed: (anchorContext) => showPage(const TerritoryMapPage(layers: {MapLayer.halls})),
          ),
          IconTextButton(
            text: '',
            icon: const Icon(JwIcons.cloud_arrow_down),
            onPressed: (anchorContext) => _updateAllCongregations(),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: contentpadding),
            child: Column(
              children: [
                if (_isLoading) const LinearProgressIndicator(),
                Expanded(
                  child: _congregations.isEmpty && !_isLoading
                      ? emptyStateWidget(i18n().congregations_none, JwIcons.kingdom_hall)
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s10),
                          itemCount: _congregations.length,
                          itemBuilder: (context, index) =>
                              _buildCongregationTile(context, _congregations[index]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCongregationTile(BuildContext context, Congregation congregation) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final midweekTimeStr = CongregationService.formatTime(congregation.midweekTime);
    final weekendTimeStr = CongregationService.formatTime(congregation.weekendTime);
    final greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey5B5B5B;
    final containerColor = context.appStyles.containerColor;

    return GestureDetector(
      onTap: () => showEditCongregationDialog(context, congregation),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.s2),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s16),
        decoration: BoxDecoration(
          color: containerColor,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s4),
              child: Icon(JwIcons.kingdom_hall, size: 32, color: greyColor),
            ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    congregation.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.white : AppColors.black,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s6),
                  if (congregation.midweekWeekday != null)
                    Text(
                      i18n().congregations_midweek(CongregationService.localizedWeekday(congregation.midweekWeekday!), midweekTimeStr),
                      style: TextStyle(fontSize: 14, color: greyColor),
                    ),
                  if (congregation.weekendWeekday != null)
                    Text(
                      i18n().congregations_weekend(CongregationService.localizedWeekday(congregation.weekendWeekday!), weekendTimeStr),
                      style: TextStyle(fontSize: 14, color: greyColor),
                    ),
                  const SizedBox(height: AppSpacing.s8),
                  Text(
                    congregation.address ?? '',
                    style: TextStyle(
                        fontSize: 12, color: greyColor),
                  ),
                ],
              ),
            ),
            _buildPopupMenu(context, congregation, isDark),
          ],
        ),
      ),
    );
  }

  /// Nom, jours de réunion, adresse et itinéraire : de quoi inviter quelqu'un.
  String _shareText(Congregation c) => [
    c.name,
    if (c.midweekWeekday != null)
      i18n().congregations_midweek(CongregationService.localizedWeekday(c.midweekWeekday!), CongregationService.formatTime(c.midweekTime)),
    if (c.weekendWeekday != null)
      i18n().congregations_weekend(CongregationService.localizedWeekday(c.weekendWeekday!), CongregationService.formatTime(c.weekendTime)),
    if ((c.address ?? '').trim().isNotEmpty) c.address!.trim(),
    if (c.latitude != null && c.longitude != null) '${ApiService.getGoogleMapsUrl(c.latitude!, c.longitude!)}',
  ].join('\n');

  /// Les deux réunions, répétées chaque semaine.
  List<CalendarEntry> _meetingEntries(Congregation c) => [
    for (final (kind, date, title) in [
      ('midweek', c.getMidweekMeeting(DateTime.now()), i18n().navigation_workship_life_and_ministry),
      ('weekend', c.getWeekendMeeting(DateTime.now()), i18n().navigation_workship_watchtower_study),
    ])
      if (date != null)
        (
          uid: '${c.guid}-$kind',
          title: '$title · ${c.name}',
          start: date,
          duration: const Duration(hours: 1, minutes: 45),
          location: (c.address ?? '').trim(),
          weekly: true,
        ),
  ];

  Widget _buildPopupMenu(BuildContext context, Congregation congregation, bool isDark) {
    PopupMenuEntry<String> item(String value, IconData icon, String label) =>
        appPopupMenuItem<String>(value: value, icon: icon, title: label);

    return PopupMenuButton<String>(
      useRootNavigator: true,
      icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, AppColors.greyC0C0C0)),
      onSelected: (value) async {
        switch (value) {
          case 'go':
            if (congregation.latitude != null && congregation.longitude != null) {
              final uri = ApiService.getGoogleMapsUrl(
                  congregation.latitude!, congregation.longitude!);
              launchUrl(uri);
            } else if ((congregation.address ?? '').trim().isNotEmpty) {
              openDirections(congregation.address!.trim());
            }
            break;
          case 'share':
            await SharePlus.instance.share(ShareParams(text: _shareText(congregation)));
            break;
          case 'calendar':
            await exportToCalendar(_meetingEntries(congregation));
            break;
          case 'update':
            await _updateCongregation(congregation);
            break;
          case 'delete':
            await _deleteCongregation(congregation);
            break;
        }
      },
      itemBuilder: (_) => [
        item('go', JwIcons.compass, i18n().congregations_go_there),
        item('calendar', JwIcons.calendar, i18n().cal_add_meetings),
        item('share', JwIcons.share, i18n().action_share),
        item('update', JwIcons.arrows_circular, i18n().action_update),
        item('delete', JwIcons.trash, i18n().action_delete),
      ],
    );
  }
}