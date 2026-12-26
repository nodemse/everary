import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/feedback/dialogs/feedback_dialogs.dart';
import 'package:everary/features/feedback/models/feedback_info.dart';
import 'package:everary/features/feedback/pages/feedback_detail_page.dart';
import 'package:everary/features/feedback/utils/feedback_helpers.dart';
import 'package:everary/features/feedback/widgets/feedback_badges.dart';
import 'package:everary/features/feedback/widgets/polls_section.dart';
import 'package:everary/app/services/cloud/feedback_notifier.dart';
import 'package:collection/collection.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class FeedBackPage extends StatefulWidget {
  const FeedBackPage({super.key});

  @override
  State<FeedBackPage> createState() => _FeedBackPageState();
}

class _FeedBackPageState extends State<FeedBackPage> {
  final FeedbackService _service = FeedbackService();
  late final Stream<List<Map<String, dynamic>>> _stream;
  String _searchText = '';
  String _typeFilter = 'all'; // all | bug | suggestion | improvement | other
  String _statusFilter = 'open'; // par défaut : tout ce qui n'est pas résolu (open | all | pending | planned | ...)
  bool _onlyMine = false;
  String _sort = 'recent'; // recent | popular | comments | updated

  static const Set<String> _closed = {'resolved', 'rejected', 'duplicate'};
  static const String _sortKey = 'everary_feedback_sort';
  static const String _seenKey = 'everary_feedback_last_visit';

  /// Dernière visite de la page : les retours plus récents sont marqués « Nouveau ».
  DateTime? _lastVisit;

  bool _isAdmin = false;
  String _myName = '';

  String get _myId => EverarySettings().userId ?? '';

  @override
  void initState() {
    super.initState();
    _stream = _service.feedbackStream;
    final prefs = AppSharedPreferences().sharedPreferences;
    _sort = prefs.getString(_sortKey) ?? _sort;
    _lastVisit = DateTime.tryParse(prefs.getString(_seenKey) ?? '');
    prefs.setString(_seenKey, DateTime.now().toUtc().toIso8601String());
    _loadMe();
    FeedbackNotifier.instance.start();
  }

  Future<void> _loadMe() async {
    final me = await _service.fetchMe(_myId);
    if (!mounted || me == null) return;
    setState(() {
      _isAdmin = me['IsAdmin'] == true;
      _myName = '${me['FirstName'] ?? ''} ${me['LastName'] ?? ''}'.trim();
    });
  }

  // ---------------------------------------------------------------------------
  // FILTRES & TRI
  // ---------------------------------------------------------------------------

  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> all) {
    final q = _searchText.trim().toLowerCase();

    final result = all.where((item) {
      if (q.isNotEmpty) {
        final haystack =
            '${item['Title'] ?? ''} ${item['Description'] ?? ''} ${item['UserName'] ?? ''}'.toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      if (_typeFilter != 'all' && item['Type'] != _typeFilter) return false;
      final status = item['Status'] ?? 'pending';
      if (_statusFilter == 'open') {
        if (_closed.contains(status)) return false;
      } else if (_statusFilter != 'all' && status != _statusFilter) {
        return false;
      }
      if (_onlyMine && item['UserId'] != _myId) return false;
      return true;
    }).toList();

    result.sort((a, b) {
      // Les retours épinglés restent toujours en haut
      final pa = a['IsPinned'] == true ? 1 : 0;
      final pb = b['IsPinned'] == true ? 1 : 0;
      if (pa != pb) return pb.compareTo(pa);

      int byDate(String key) => asDate(b[key]).compareTo(asDate(a[key]));

      switch (_sort) {
        case 'recent':
          return byDate('CreatedAt');
        case 'updated':
          return byDate('ModifiedAt');
        case 'comments':
          final c = asInt(b['CommentCount']).compareTo(asInt(a['CommentCount']));
          return c != 0 ? c : byDate('CreatedAt');
        case 'popular':
        default:
          final v = asInt(b['Votes']).compareTo(asInt(a['Votes']));
          return v != 0 ? v : byDate('CreatedAt');
      }
    });

    return result;
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: AppSearchBar(
        title: i18n().feedback_title,
        onSearchTextChanged: (text) => setState(() => _searchText = text),
        onSubmit: (text) => setState(() => _searchText = text),
        onReset: () => setState(() => _searchText = ''),
        additionalActions: [
          IconTextButton(
            icon: const Icon(JwIcons.arrows_up_down),
            text: i18n().feedback_sort,
            onPressed: _showSortMenu,
          ),
          if (_isAdmin)
            IconTextButton(
              icon: const Icon(JwIcons.chart_graph),
              text: 'Nouveau sondage',
              onPressed: (anchorContext) => showPollFormDialog(context, service: _service, userId: _myId),
            ),
          // Admin : ce qui reste à faire, en Markdown dans le presse-papiers, à donner à l'IA
          if (_isAdmin)
            IconTextButton(
              icon: const Icon(JwIcons.document_stack),
              text: 'Exporter pour l\'IA',
              onPressed: (anchorContext) async {
                try {
                  final md = await _service.exportAllAsMarkdown();
                  await Clipboard.setData(ClipboardData(text: md));
                  showBottomMessage('Export copié (${md.length} caractères)');
                } catch (e) {
                  showBottomMessage('Export impossible : $e');
                }
              },
            ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s24),
                child: Text('${i18n().error_generic} : ${snapshot.error}', textAlign: TextAlign.center),
              ),
            );
          }
          if (!snapshot.hasData) {
            return getLoadingWidget(Theme.of(context).primaryColor);
          }

          final all = snapshot.data!;
          final items = _applyFilters(all);
          return _buildScroll(context, all, items);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showFeedbackFormDialog(
          context,
          service: _service,
          userId: _myId,
          isAdmin: _isAdmin,
        ),
        child: const Icon(JwIcons.plus),
      ),
    );
  }

  Widget _buildScroll(BuildContext context, List<Map<String, dynamic>> all, List<Map<String, dynamic>> items) {
    final isDark = isDarkMode(context);
    final double screenWidth = MediaQuery.of(context).size.width;
    final double itemSpace = AppDimensions.itemSpacing();
    final int columns = screenWidth >= 1200 ? 3 : (screenWidth >= 600 ? 2 : 1);
    final bg = feedbackBackgroundColor(context);

    return CustomScrollView(
      slivers: [
        // --- 2. BANDEAU ADMIN / STATS ---
        SliverToBoxAdapter(child: _buildHeaderInfo(all, isDark, bg)),

        // --- SONDAGES ---
        SliverToBoxAdapter(child: PollsSection(service: _service, userId: _myId, isAdmin: _isAdmin)),

        // --- 3. FILTRES (restent collés en haut pendant le scroll) ---
        SliverPersistentHeader(
          pinned: true,
          delegate: _FiltersHeaderDelegate(
            height: 92,
            color: bg,
            child: _buildFilters(all),
          ),
        ),

        // --- 4. LISTE ---
        if (items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s24),
                child: Text(
                  all.isEmpty ? i18n().feedback_empty : i18n().feedback_empty_matching,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            ),
          )
        else
          // Cartes à la hauteur de leur contenu, rangées en colonnes sur les grands écrans
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, row) => Padding(
                  padding: EdgeInsets.only(bottom: itemSpace + 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int c = 0; c < columns; c++) ...[
                        if (c > 0) SizedBox(width: itemSpace + 6),
                        Expanded(
                          child: row * columns + c < items.length
                              ? _buildCard(context, items[row * columns + c], isDark)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
                childCount: (items.length + columns - 1) ~/ columns,
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TRI
  // ---------------------------------------------------------------------------

  Future<void> _showSortMenu(BuildContext anchorContext) async {
    final button = anchorContext.findRenderObject() as RenderBox;
    final overlay = Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final value = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
        ),
        Offset.zero & overlay.size,
      ),
      initialValue: _sort,
      items: [
        AppPopupMenuItem(value: 'recent', child: menuRow(JwIcons.clock, Text(i18n().feedback_sort_recent))),
        AppPopupMenuItem(value: 'updated', child: menuRow(JwIcons.arrows_circular, Text(i18n().feedback_sort_updated))),
        AppPopupMenuItem(value: 'popular', child: menuRow(JwIcons.star, Text(i18n().feedback_sort_popular))),
        AppPopupMenuItem(value: 'comments', child: menuRow(JwIcons.speech_balloon_three_dots, Text(i18n().feedback_sort_comments))),
      ],
    );
    if (value == null || !mounted) return;
    setState(() => _sort = value);
    await AppSharedPreferences().sharedPreferences.setString(_sortKey, value);
  }

  bool _isNew(Map<String, dynamic> item) =>
      _lastVisit != null && item['UserId'] != _myId && asDate(item['CreatedAt']).isAfter(_lastVisit!);

  // ---------------------------------------------------------------------------
  // BANDEAU ADMIN + STATS
  // ---------------------------------------------------------------------------

  Widget _buildHeaderInfo(List<Map<String, dynamic>> all, bool isDark, Color bg) {
    int count(bool Function(Map<String, dynamic>) test) => all.where(test).length;

    final inProgress = count((e) => e['Status'] == 'in-progress' || e['Status'] == 'testing');
    final resolved = count((e) => e['Status'] == 'resolved');
    final mine = count((e) => e['UserId'] == _myId);
    final cardColor = feedbackCardColor(context);

    Widget tile(String value, String label, Color color, VoidCallback onTap) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Material(
            color: cardColor,
            borderRadius: BorderRadius.circular(10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
                child: Column(
                  children: [
                    Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                    const SizedBox(height: AppSpacing.s2),
                    Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    void show({String status = 'all', bool mine = false}) => setState(() {
      _statusFilter = status;
      _onlyMine = mine;
      _typeFilter = 'all';
    });

    return Container(
      color: bg,
      padding: const EdgeInsets.fromLTRB(9, 10, 9, 8),
      child: Column(
        children: [
          if (_isAdmin)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(3, 0, 3, 8),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                border: Border.all(color: Colors.amber, width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.admin_panel_settings, size: 18, color: Colors.amber),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      _myName.isEmpty
                          ? i18n().feedback_admin_banner
                          : i18n().feedback_admin_banner_named(_myName),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              tile('${all.length}', i18n().feedback_stat_feedbacks, Colors.grey, show),
              tile('$inProgress', i18n().feedback_stat_in_progress, Colors.blue, () => show(status: 'in-progress')),
              tile('$resolved', i18n().feedback_stat_resolved, Colors.green, () => show(status: 'resolved')),
              tile('$mine', i18n().feedback_stat_mine, Colors.amber, () => show(mine: true)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // FILTRES (chips horizontaux)
  // ---------------------------------------------------------------------------

  Widget _buildFilters(List<Map<String, dynamic>> all) {
    int countType(String t) => t == 'all' ? all.length : all.where((e) => e['Type'] == t).length;
    int countStatus(String s) =>
        s == 'all' ? all.length : all.where((e) => (e['Status'] ?? 'pending') == s).length;

    return Column(
      children: [
        // Ligne 1 : TYPE
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            children: [
              _chip(
                label: '${i18n().feedback_filter_all} (${countType('all')})',
                selected: _typeFilter == 'all',
                onTap: () => setState(() => _typeFilter = 'all'),
              ),
              for (final t in kFeedbackTypes)
                _chip(
                  icon: t.icon,
                  color: t.color,
                  label: '${t.pluralLabel} (${countType(t.value)})',
                  selected: _typeFilter == t.value,
                  onTap: () => setState(() => _typeFilter = t.value),
                ),
            ],
          ),
        ),
        // Ligne 2 : MES RETOURS + STATUT
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            children: [
              _chip(
                icon: JwIcons.brother,
                color: Colors.amber,
                label: i18n().feedback_filter_mine,
                selected: _onlyMine,
                onTap: () => setState(() => _onlyMine = !_onlyMine),
              ),
              _chip(
                label: 'Non résolus (${all.where((e) => !_closed.contains(e['Status'] ?? 'pending')).length})',
                selected: _statusFilter == 'open',
                onTap: () => setState(() => _statusFilter = 'open'),
              ),
              _chip(
                label: i18n().feedback_filter_all_statuses,
                selected: _statusFilter == 'all',
                onTap: () => setState(() => _statusFilter = 'all'),
              ),
              for (final s in kFeedbackStatuses)
                _chip(
                  icon: s.icon,
                  color: s.color,
                  label: '${s.label} (${countStatus(s.value)})',
                  selected: _statusFilter == s.value,
                  onTap: () => setState(() => _statusFilter = s.value),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    Color? color,
  }) {
    final base = color ?? Theme.of(context).primaryColor;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s6),
      child: Center(
        child: ChoiceChip(
          avatar: icon == null ? null : Icon(icon, size: 16, color: base),
          label: Text(label, style: const TextStyle(fontSize: 12)),
          selected: selected,
          showCheckmark: false,
          selectedColor: base.withValues(alpha: 0.2),
          backgroundColor: Colors.transparent,
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: selected ? base : Colors.grey.withValues(alpha: 0.4)),
          ),
          onSelected: (_) => onTap(),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CARTE
  // ---------------------------------------------------------------------------

  Widget _buildCard(BuildContext context, Map<String, dynamic> item, bool isDark) {
    final type = typeInfo(item['Type']);
    final isPinned = item['IsPinned'] == true;
    final isLocked = item['IsLocked'] == true;
    final isMine = item['UserId'] == _myId;
    final List<dynamic> likedBy = List<dynamic>.from(item['LikedBy'] ?? const []);
    final bool isLiked = likedBy.contains(_myId);
    final List<dynamic> attachments = (item['Attachments'] as List?) ?? const [];
    final String? firstImageUrl = attachments.where((a) => a['FileType'] != 'video').map((a) => a['Url'] as String?).firstOrNull;
    final bool hasOfficial = (item['AdminResponse'] ?? '').toString().trim().isNotEmpty;
    final String priority = item['Priority'] ?? 'normal';
    final iconColor = feedbackIconColor(context);

    final bool isDarkCard = isDarkMode(context);
    Widget pill({required IconData icon, required String text, required Color color, VoidCallback? onTap}) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: AppSpacing.s6),
              Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      elevation: isDarkCard ? 0 : 1,
      color: feedbackCardColor(context),
      shape: RoundedRectangleBorder(
        side: isPinned ? const BorderSide(color: Colors.amber, width: 2) : BorderSide(color: Colors.grey.withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: () => showPage(FeedbackDetailPage(feedbackId: item['Id'], isAdmin: _isAdmin)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- AUTEUR, DATE, ACTIONS ---
              Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: type.color.withValues(alpha: 0.18),
                    child: Icon(type.icon, size: 17, color: type.color),
                  ),
                  const SizedBox(width: AppSpacing.s10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                displayName(item),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                            ),
                            if (item['AuthorIsAdmin'] == true) ...[
                              const SizedBox(width: AppSpacing.s4),
                              const AdminBadge(fontSize: 7),
                            ],
                          ],
                        ),
                        Text(
                          '${type.label} · ${formatRelativeDate(item['CreatedAt'])}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  if (isPinned) const Icon(Icons.push_pin, size: 16, color: Colors.amber),
                  if (isLocked) const Icon(JwIcons.lock, size: 14, color: Colors.grey),
                  if (_isAdmin)
                    _buildAdminMenu(context, item, isPinned, isLocked, iconColor)
                  else if (isMine) ...[
                    _headerIcon(JwIcons.pencil, iconColor, () => FeedbackActions.edit(context, _service, item, _myId, false)),
                    _headerIcon(JwIcons.trash, iconColor, () => FeedbackActions.delete(context, _service, item, _myId, false)),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.s10),

              // --- TITRE, ÉTAT, TEXTE ---
              Text(item['Title'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.s6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (_isNew(item))
                    FeedbackBadge(label: i18n().feedback_new_badge, color: Theme.of(context).primaryColor, icon: JwIcons.star__fill),
                  StatusBadge(status: item['Status']),
                  if (priority == 'high' || priority == 'critical' || priority == 'low') PriorityBadge(priority: priority),
                  if (hasOfficial)
                    FeedbackBadge(label: i18n().feedback_answered_uppercase, color: Colors.green, icon: JwIcons.check_circle__fill),
                ],
              ),
              if ((item['Description'] ?? '').toString().trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s8),
                Text(
                  item['Description'],
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, height: 1.35, color: Colors.grey),
                ),
              ],

              // --- IMAGE (la première) ---
              if (firstImageUrl != null) ...[
                const SizedBox(height: AppSpacing.s10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    firstImageUrl,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => const SizedBox.shrink(),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s10),

              // --- VOTES, COMMENTAIRES, VERSION ---
              Row(
                children: [
                  pill(
                    icon: isLiked ? JwIcons.star__fill : JwIcons.star,
                    text: '${asInt(item['Votes'])}',
                    color: isLiked ? Colors.amber : Colors.grey,
                    onTap: () => _service.toggleLike(item['Id'], _myId, likedBy),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  pill(icon: JwIcons.speech_balloon, text: '${asInt(item['CommentCount'])}', color: Colors.grey),
                  const Spacer(),
                  Icon(osIcon(item['OS']), size: 12, color: Colors.grey),
                  const SizedBox(width: AppSpacing.s4),
                  Flexible(
                    child: Text(
                      '${item['OS'] ?? ''} ${item['AppVersion'] ?? ''}'.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerIcon(IconData icon, Color color, VoidCallback onTap) {
    return IconButton(
      icon: Icon(icon, size: 18, color: color),
      onPressed: onTap,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildAdminMenu(
    BuildContext context,
    Map<String, dynamic> item,
    bool isPinned,
    bool isLocked,
    Color iconColor,
  ) {
    AppPopupMenuItem<String> entry(String value, IconData icon, String label, {Color? color}) {
      return AppPopupMenuItem<String>(
        value: value,
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: AppSpacing.s10),
            Text(label, style: TextStyle(color: color)),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      icon: Icon(JwIcons.three_dots_horizontal, size: 20, color: jwIconColor(context, iconColor)),
      padding: EdgeInsets.zero,
      tooltip: i18n().feedback_admin_actions,
      onSelected: (action) => _onAdminAction(context, item, action, isPinned, isLocked),
      itemBuilder: (context) => [
        entry('status', JwIcons.checklist, i18n().feedback_change_status),
        entry('priority', JwIcons.list_numbered, i18n().feedback_change_priority),
        entry('response', JwIcons.check_circle__fill, i18n().feedback_official_response),
        entry('pin', isPinned ? Icons.push_pin_outlined : Icons.push_pin, isPinned ? i18n().feedback_unpin : i18n().feedback_pin),
        entry('lock', isLocked ? JwIcons.lock_unlocked : JwIcons.lock, isLocked ? i18n().feedback_unlock_comments : i18n().feedback_lock_comments),
        const PopupMenuDivider(),
        entry('edit', JwIcons.pencil, i18n().action_edit),
        entry('delete', JwIcons.trash, i18n().action_delete, color: Colors.redAccent),
      ],
    );
  }

  void _onAdminAction(
    BuildContext context,
    Map<String, dynamic> item,
    String action,
    bool isPinned,
    bool isLocked,
  ) {
    switch (action) {
      case 'status':
        FeedbackActions.changeStatus(context, _service, item, _myId);
        break;
      case 'priority':
        FeedbackActions.changePriority(context, _service, item, _myId);
        break;
      case 'response':
        FeedbackActions.editResponse(context, _service, item, _myId);
        break;
      case 'pin':
        FeedbackActions.setPinned(context, _service, item, !isPinned);
        break;
      case 'lock':
        FeedbackActions.setLocked(context, _service, item, !isLocked);
        break;
      case 'edit':
        FeedbackActions.edit(context, _service, item, _myId, true);
        break;
      case 'delete':
        FeedbackActions.delete(context, _service, item, _myId, true);
        break;
    }
  }
}

// =============================================================================
// EN-TÊTE COLLANT POUR LES FILTRES
// =============================================================================

class _FiltersHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Color color;
  final Widget child;

  _FiltersHeaderDelegate({required this.height, required this.color, required this.child});

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Material(
      color: color,
      elevation: overlapsContent ? 2 : 0,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _FiltersHeaderDelegate oldDelegate) => true;
}