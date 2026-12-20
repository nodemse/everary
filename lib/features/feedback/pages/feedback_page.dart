import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/feedback/dialogs/feedback_dialogs.dart';
import 'package:everary/features/feedback/models/feedback_info.dart';
import 'package:everary/features/feedback/pages/feedback_detail_page.dart';
import 'package:everary/features/feedback/utils/feedback_helpers.dart';
import 'package:everary/features/feedback/widgets/feedback_badges.dart';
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
  final TextEditingController _searchController = TextEditingController();

  String _searchText = '';
  String _typeFilter = 'all'; // all | bug | suggestion | improvement | other
  String _statusFilter = 'pending'; // par défaut : seulement les retours pas encore traités (all | pending | planned | ...)
  bool _onlyMine = false;
  String _sort = 'popular'; // popular | recent | comments | updated

  bool _isAdmin = false;
  String _myName = '';

  String get _myId => EverarySettings().userId ?? '';

  @override
  void initState() {
    super.initState();
    _stream = _service.feedbackStream;
    _loadMe();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      if (_statusFilter != 'all' && (item['Status'] ?? 'pending') != _statusFilter) return false;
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
      appBar: MainAppBar(
        title: i18n().feedback_title,
        actions: [
          // Admin : tout le forum en Markdown dans le presse-papiers, à donner à l'IA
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
        // --- 1. RECHERCHE + TRI ---
        SliverToBoxAdapter(child: _buildSearchBar(bg)),

        // --- 2. BANDEAU ADMIN / STATS ---
        SliverToBoxAdapter(child: _buildHeaderInfo(all, isDark, bg)),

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
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: itemSpace,
                mainAxisSpacing: itemSpace,
                mainAxisExtent: 370,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildCard(context, items[index], isDark),
                childCount: items.length,
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // RECHERCHE
  // ---------------------------------------------------------------------------

  Widget _buildSearchBar(Color bg) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;
    
    return Container(
      color: bg,
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              keyboardType: TextInputType.text,
              controller: _searchController,
              onChanged: (val) => setState(() => _searchText = val),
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
              cursorColor: Theme.of(context).primaryColor,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: i18n().feedback_sort,
            icon: const Icon(JwIcons.arrows_up_down, color: Colors.grey),
            initialValue: _sort,
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (context) => [
              AppPopupMenuItem(value: 'popular', child: Text(i18n().feedback_sort_popular)),
              AppPopupMenuItem(value: 'recent', child: Text(i18n().feedback_sort_recent)),
              AppPopupMenuItem(value: 'updated', child: Text(i18n().feedback_sort_updated)),
              AppPopupMenuItem(value: 'comments', child: Text(i18n().feedback_sort_comments)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BANDEAU ADMIN + STATS
  // ---------------------------------------------------------------------------

  Widget _buildHeaderInfo(List<Map<String, dynamic>> all, bool isDark, Color bg) {
    int count(bool Function(Map<String, dynamic>) test) => all.where(test).length;

    final inProgress = count((e) => e['Status'] == 'in-progress' || e['Status'] == 'testing');
    final resolved = count((e) => e['Status'] == 'resolved');
    final mine = count((e) => e['UserId'] == _myId);
    final cardColor = feedbackCardColor(context);

    Widget tile(String value, String label, Color color) {
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          color: cardColor,
          child: Column(
            children: [
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: AppSpacing.s2),
              Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ),
      );
    }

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
              tile('${all.length}', i18n().feedback_stat_feedbacks, Colors.grey),
              tile('$inProgress', i18n().feedback_stat_in_progress, Colors.blue),
              tile('$resolved', i18n().feedback_stat_resolved, Colors.green),
              tile('$mine', i18n().feedback_stat_mine, Colors.amber),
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
            borderRadius: BorderRadius.circular(AppRadius.r4),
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
    final String? firstImageUrl = attachments.isNotEmpty ? attachments.first['Url'] as String? : null;
    final bool hasOfficial = (item['AdminResponse'] ?? '').toString().trim().isNotEmpty;
    final String priority = item['Priority'] ?? 'normal';
    final iconColor = feedbackIconColor(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      elevation: isPinned ? 6 : 2,
      color: feedbackCardColor(context),
      shape: RoundedRectangleBorder(
        side: isPinned ? const BorderSide(color: Colors.amber, width: 2) : BorderSide.none,
        borderRadius: BorderRadius.circular(0),
      ),
      child: InkWell(
        onTap: () => showPage(FeedbackDetailPage(feedbackId: item['Id'], isAdmin: _isAdmin)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- HEADER : type & actions ---
            Container(
              height: 38,
              padding: const EdgeInsets.only(left: AppSpacing.s12, right: AppSpacing.s4),
              color: type.color.withValues(alpha: 0.5),
              child: Row(
                children: [
                  Icon(type.icon, size: 14, color: iconColor),
                  const SizedBox(width: AppSpacing.s8),
                  Text(
                    type.label,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: iconColor),
                  ),
                  if (isPinned) ...[
                    const SizedBox(width: AppSpacing.s8),
                    const Icon(Icons.push_pin, size: 14, color: Colors.amber),
                  ],
                  if (isLocked) ...[
                    const SizedBox(width: AppSpacing.s6),
                    Icon(JwIcons.lock, size: 13, color: iconColor),
                  ],
                  const Spacer(),
                  if (_isAdmin)
                    _buildAdminMenu(context, item, isPinned, isLocked, iconColor)
                  else if (isMine) ...[
                    _headerIcon(
                      JwIcons.pencil,
                      iconColor,
                      () => FeedbackActions.edit(context, _service, item, _myId, false),
                    ),
                    _headerIcon(
                      JwIcons.trash,
                      iconColor,
                      () => FeedbackActions.delete(context, _service, item, _myId, false),
                    ),
                  ],
                ],
              ),
            ),

            // --- IMAGE (la première) ---
            if (firstImageUrl != null)
              Stack(
                children: [
                  Image.network(
                    firstImageUrl,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) => const SizedBox(height: 120),
                  ),
                  if (attachments.length > 1)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.s4),
                        decoration: BoxDecoration(
                          color: AppColors.grey121212,
                          borderRadius: BorderRadius.circular(AppRadius.r4),
                        ),
                        child: Text(
                          '+${attachments.length - 1}',
                          style: const TextStyle(color: AppColors.white, fontSize: 10),
                        ),
                      ),
                    ),
                ],
              ),

            // --- CORPS ---
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['Title'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      maxLines: firstImageUrl != null ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.s6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StatusBadge(status: item['Status']),
                        if (priority == 'high' || priority == 'critical' || priority == 'low')
                          PriorityBadge(priority: priority),
                        if (hasOfficial)
                          FeedbackBadge(label: i18n().feedback_answered_uppercase, color: Colors.green, icon: JwIcons.check_circle__fill),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s6),
                    Text(
                      item['Description'] ?? '',
                      maxLines: firstImageUrl != null ? 2 : 6,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(JwIcons.person_circle, size: 12, color: Colors.grey),
                              const SizedBox(width: AppSpacing.s4),
                              Flexible(
                                child: Text(
                                  displayName(item),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                                ),
                              ),
                              if (item['AuthorIsAdmin'] == true) ...[
                                const SizedBox(width: AppSpacing.s4),
                                const AdminBadge(fontSize: 7),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(osIcon(item['OS']), size: 12, color: Colors.grey),
                            const SizedBox(width: AppSpacing.s4),
                            Text(
                              '${item['OS'] ?? ''} ${item['AppVersion'] ?? ''}'.trim(),
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 1),

            // --- FOOTER : votes, commentaires, date ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10, vertical: AppSpacing.s10),
              child: Row(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _service.toggleLike(item['Id'], _myId, likedBy),
                    child: Row(
                      children: [
                        Icon(isLiked ? JwIcons.star__fill : JwIcons.star, size: 20, color: iconColor),
                        const SizedBox(width: AppSpacing.s4),
                        Text('${asInt(item['Votes'])}'),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s16),
                  Row(
                    children: [
                      Icon(JwIcons.speech_balloon, size: 18, color: iconColor),
                      const SizedBox(width: AppSpacing.s4),
                      Text('${asInt(item['CommentCount'])}'),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    formatRelativeDate(item['CreatedAt']),
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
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