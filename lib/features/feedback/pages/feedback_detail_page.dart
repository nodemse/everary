import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/shared/widgets/image_menu_region.dart';
import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/document/models/multimedia.dart';
import 'package:everary/features/feedback/dialogs/feedback_dialogs.dart';
import 'package:everary/features/feedback/models/feedback_info.dart';
import 'package:everary/features/feedback/utils/feedback_helpers.dart';
import 'package:everary/features/feedback/widgets/feedback_badges.dart';
import 'package:everary/features/image/pages/full_screen_image_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/dialogs/messages.dart';

class FeedbackDetailPage extends StatefulWidget {
  final String feedbackId;
  final bool isAdmin;

  const FeedbackDetailPage({super.key, required this.feedbackId, required this.isAdmin});

  @override
  State<FeedbackDetailPage> createState() => _FeedbackDetailPageState();
}

class _FeedbackDetailPageState extends State<FeedbackDetailPage> {
  final FeedbackService _service = FeedbackService();

  late final Stream<Map<String, dynamic>?> _feedbackStream;
  late final Stream<List<Map<String, dynamic>>> _commentsStream;
  late final Stream<List<Map<String, dynamic>>> _historyStream;

  final TextEditingController _commentController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  late bool _isAdmin;
  String _myName = '';

  String? _replyToId;
  String? _replyToName;
  bool _asOfficial = false;
  bool _isSending = false;
  String _commentSort = 'old'; // old | new | top

  String get _myId => EverarySettings().userId ?? '';

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.isAdmin;
    _feedbackStream = _service.feedbackByIdStream(widget.feedbackId);
    _commentsStream = _service.getCommentsStream(widget.feedbackId);
    _historyStream = _service.getHistoryStream(widget.feedbackId);
    _loadMe();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _focusNode.dispose();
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
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(title: i18n().feedback_detail_title),
      body: StreamBuilder<Map<String, dynamic>?>(
        stream: _feedbackStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${i18n().error_generic} : ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
            return getLoadingWidget(Theme.of(context).primaryColor);
          }

          final item = snapshot.data;
          if (item == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.search_off, size: 48, color: Colors.grey),
                  const SizedBox(height: AppSpacing.s12),
                  Text(i18n().feedback_not_found, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: AppSpacing.s12),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(i18n().action_back),
                  ),
                ],
              ),
            );
          }

          return _buildBody(context, item);
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, Map<String, dynamic> item) {
    final isDark = isDarkMode(context);
    final hasOfficial = (item['AdminResponse'] ?? '').toString().trim().isNotEmpty;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.s16),
            children: [
              _buildHeader(context, item, isDark),
              if (_isAdmin) _buildAdminPanel(context, item, isDark),
              if (hasOfficial) _buildOfficialResponse(item, isDark),
              _buildAttachments(item),
              _buildTechnicalInfo(item, isDark),
              _buildHistory(item, isDark),
              _buildComments(context, item, isDark),
            ],
          ),
        ),
        _buildComposer(context, item, isDark),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // BLOCS
  // ---------------------------------------------------------------------------

  Widget _section(
    bool isDark, {
    required Widget child,
    Color? borderColor,
    EdgeInsets padding = const EdgeInsets.all(AppSpacing.s16),
  }) {
    // Le fond est porté par un Material (et non par un DecoratedBox) pour que
    // les ListTile / SwitchListTile / ExpansionTile affichent leurs ink splashes.
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: borderColor == null
          ? null
          : BoxDecoration(border: Border.all(color: borderColor, width: 1.5)),
      child: Material(
        color: feedbackCardColor(context),
        child: Padding(padding: padding, child: child),
      ),
    );
  }

  Widget _sectionTitle(String text, IconData icon, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color ?? Colors.grey),
          const SizedBox(width: AppSpacing.s8),
          Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // --- EN-TÊTE ---------------------------------------------------------------

  Widget _buildHeader(BuildContext context, Map<String, dynamic> item, bool isDark) {
    final type = typeInfo(item['Type']);
    final iconColor = feedbackIconColor(context);
    final isPinned = item['IsPinned'] == true;
    final isLocked = item['IsLocked'] == true;
    final isMine = item['UserId'] == _myId;
    final likedBy = List<dynamic>.from(item['LikedBy'] ?? const []);
    final isLiked = likedBy.contains(_myId);
    final priority = item['Priority'] ?? 'normal';
    final edited = item['ModifiedAt'] != null && item['ModifiedAt'] != item['CreatedAt'];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: isPinned ? BoxDecoration(border: Border.all(color: Colors.amber, width: 2)) : null,
      child: Material(
        color: feedbackCardColor(context),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bandeau du type
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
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
                  const SizedBox(width: AppSpacing.s4),
                  Text(i18n().feedback_pinned_uppercase, style: TextStyle(fontSize: 10, color: iconColor)),
                ],
                if (isLocked) ...[
                  const SizedBox(width: AppSpacing.s8),
                  Icon(JwIcons.lock, size: 13, color: iconColor),
                ],
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  item['Title'] ?? '',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: AppSpacing.s10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge(
                      status: item['Status'],
                      fontSize: 11,
                      onTap: _isAdmin
                          ? () => FeedbackActions.changeStatus(context, _service, item, _myId)
                          : null,
                    ),
                    if (priority != 'normal') PriorityBadge(priority: priority, fontSize: 11),
                  ],
                ),
                const SizedBox(height: 14),

                // Auteur
                Row(
                  children: [
                    FeedbackAvatar(
                      name: displayName(item),
                      radius: 16,
                      isAdmin: item['AuthorIsAdmin'] == true,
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
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                              ),
                              if (item['AuthorIsAdmin'] == true) ...[
                                const SizedBox(width: AppSpacing.s6),
                                const AdminBadge(),
                              ],
                            ],
                          ),
                          Text(
                            '${formatRelativeDate(item['CreatedAt'])}${edited ? i18n().feedback_edited_suffix(formatRelativeDate(item['ModifiedAt']).toString()) : ''}',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                if ((item['Description'] ?? '').toString().trim().isNotEmpty)
                  SelectableText(
                    item['Description'],
                    style: const TextStyle(fontSize: 14, height: 1.4),
                  )
                else
                  Text(i18n().feedback_no_description, style: const TextStyle(color: Colors.grey)),

                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.s6),

                // Actions
                Row(
                  children: [
                    InkWell(
                      onTap: () => _service.toggleLike(item['Id'], _myId, likedBy),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: AppSpacing.s8),
                        child: Row(
                          children: [
                            Icon(isLiked ? JwIcons.star__fill : JwIcons.star, size: 22, color: iconColor),
                            const SizedBox(width: AppSpacing.s6),
                            Text('${asInt(item['Votes'])}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s16),
                    Icon(JwIcons.speech_balloon, size: 20, color: iconColor),
                    const SizedBox(width: AppSpacing.s6),
                    Text('${asInt(item['CommentCount'])}'),
                    const Spacer(),
                    IconButton(
                      tooltip: i18n().action_copy,
                      icon: Icon(JwIcons.square_stack, size: 18, color: iconColor),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(
                          text: '${item['Title'] ?? ''}\n\n${item['Description'] ?? ''}',
                        ));
                        if (context.mounted) showBottomMessage(i18n().feedback_copied);
                      },
                    ),
                    if (isMine && !_isAdmin) ...[
                      IconButton(
                        tooltip: i18n().action_edit,
                        icon: Icon(JwIcons.pencil, size: 18, color: iconColor),
                        onPressed: () => FeedbackActions.edit(context, _service, item, _myId, false),
                      ),
                      IconButton(
                        tooltip: i18n().action_delete,
                        icon: Icon(JwIcons.trash, size: 18, color: iconColor),
                        onPressed: () => FeedbackActions.delete(context, _service, item, _myId, false),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  // --- PANNEAU ADMIN -----------------------------------------------------------

  Widget _buildAdminPanel(BuildContext context, Map<String, dynamic> item, bool isDark) {
    final currentStatus = item['Status'] ?? 'pending';
    final currentPriority = item['Priority'] ?? 'normal';
    final isPinned = item['IsPinned'] == true;
    final isLocked = item['IsLocked'] == true;

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s12, bottom: AppSpacing.s6),
          child: Text(text, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        );

    final adminButtonStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      minimumSize: const Size(0, 48),
    );

    return _section(
      isDark,
      borderColor: Colors.amber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(i18n().feedback_admin_panel, Icons.admin_panel_settings, color: Colors.amber),

          label(i18n().feedback_status),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kFeedbackStatuses.map((s) {
              return ChoiceChip(
                avatar: Icon(s.icon, size: 16, color: s.color),
                label: Text(s.label, style: const TextStyle(fontSize: 12)),
                selected: currentStatus == s.value,
                showCheckmark: false,
                selectedColor: s.color.withValues(alpha: 0.25),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                onSelected: (_) => FeedbackActions.setStatus(context, _service, item, s.value, _myId),
              );
            }).toList(),
          ),

          label(i18n().feedback_priority),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: kFeedbackPriorities.map((p) {
              return ChoiceChip(
                avatar: Icon(p.icon, size: 16, color: p.color),
                label: Text(p.label, style: const TextStyle(fontSize: 12)),
                selected: currentPriority == p.value,
                showCheckmark: false,
                selectedColor: p.color.withValues(alpha: 0.25),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
                onSelected: (_) => FeedbackActions.setPriority(context, _service, item, p.value, _myId),
              );
            }).toList(),
          ),

          const SizedBox(height: AppSpacing.s8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(i18n().feedback_pin_to_top),
            value: isPinned,
            onChanged: (v) => FeedbackActions.setPinned(context, _service, item, v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(i18n().feedback_lock_comments),
            value: isLocked,
            onChanged: (v) => FeedbackActions.setLocked(context, _service, item, v),
          ),

          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                style: adminButtonStyle,
                icon: const Icon(JwIcons.check_circle__fill, size: 18),
                label: Text(i18n().feedback_official_response),
                onPressed: () => FeedbackActions.editResponse(context, _service, item, _myId),
              ),
              OutlinedButton.icon(
                style: adminButtonStyle,
                icon: const Icon(JwIcons.pencil, size: 18),
                label: Text(i18n().action_edit),
                onPressed: () => FeedbackActions.edit(context, _service, item, _myId, true),
              ),
              OutlinedButton.icon(
                style: adminButtonStyle.copyWith(foregroundColor: const WidgetStatePropertyAll(Colors.redAccent)),
                icon: const Icon(JwIcons.trash, size: 18),
                label: Text(i18n().action_delete),
                onPressed: () => FeedbackActions.delete(context, _service, item, _myId, true),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- RÉPONSE OFFICIELLE ------------------------------------------------------

  Widget _buildOfficialResponse(Map<String, dynamic> item, bool isDark) {
    return _section(
      isDark,
      borderColor: Colors.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(i18n().feedback_team_response, JwIcons.check_circle, color: Colors.green),
          SelectableText(
            item['AdminResponse'] ?? '',
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
        ],
      ),
    );
  }

  // --- PIÈCES JOINTES ----------------------------------------------------------

  Widget _buildAttachments(Map<String, dynamic> item) {
    final attachments = (item['Attachments'] as List?) ?? const [];
    if (attachments.isEmpty) return const SizedBox.shrink();

    final urls = attachments.where((a) => a['FileType'] != 'video').map((a) => a['Url'] as String).toList();
    final videoUrls = attachments.where((a) => a['FileType'] == 'video').map((a) => a['Url'] as String).toList();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: SizedBox(
        height: 150,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          itemCount: urls.length + videoUrls.length,
          separatorBuilder: (context, index) => const SizedBox(width: AppSpacing.s8),
          itemBuilder: (context, index) {
            if (index >= urls.length) {
              final videoUrl = videoUrls[index - urls.length];
              // Vidéo jointe : ouverte dans le lecteur du système
              return GestureDetector(
                onTap: () => launchUrl(Uri.parse(videoUrl), mode: LaunchMode.externalApplication),
                child: Container(
                  width: 220,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(AppRadius.r4),
                  ),
                  child: const Icon(Icons.play_circle_outline, color: Colors.white, size: 56),
                ),
              );
            }
            return GestureDetector(
              onTap: () {
                final multimedias = urls.map((url) => Multimedia(filePath: url)).toList();
                final m = multimedias.first;

                showPage(
                  FullScreenImagePage(
                    publication: null,
                    multimedias: multimedias,
                    multimedia: m,
                  ),
                );
              },
              child: ImageMenuRegion(
                source: urls[index],
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.r4),
                  child: Image.network(
                    urls[index],
                    height: 150,
                    width: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => Container(
                      width: 220,
                      color: Colors.grey.withValues(alpha: 0.2),
                      child: const Icon(JwIcons.image, color: Colors.grey),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // --- INFOS TECHNIQUES ----------------------------------------------------------

  Widget _buildTechnicalInfo(Map<String, dynamic> item, bool isDark) {
    Widget row(IconData icon, String label, String? value) {
      if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: Colors.grey),
            const SizedBox(width: AppSpacing.s8),
            SizedBox(width: 90, child: Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12))),
            Expanded(child: SelectableText(value, style: const TextStyle(fontSize: 12))),
          ],
        ),
      );
    }

    return _section(
      isDark,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: const Icon(JwIcons.information_circle, size: 18, color: Colors.grey),
          title: Text(i18n().feedback_technical_info, style: const TextStyle(fontWeight: FontWeight.bold)),
          children: [
            row(osIcon(item['OS']), i18n().feedback_system, item['OS']),
            row(Icons.devices, i18n().feedback_device, item['DeviceInfo']),
            row(Icons.numbers, i18n().settings_application_version, item['AppVersion']),
            row(JwIcons.calendar, i18n().feedback_created_on, formatFullDate(item['CreatedAt'])),
            row(JwIcons.arrows_circular, i18n().feedback_updated_on, formatFullDate(item['ModifiedAt'])),
          ],
        ),
      ),
    );
  }

  // --- HISTORIQUE ------------------------------------------------------------------

  Widget _buildHistory(Map<String, dynamic> item, bool isDark) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _historyStream,
      builder: (context, snapshot) {
        final rows = snapshot.data ?? const <Map<String, dynamic>>[];

        Widget line(IconData icon, Color color, String text, dynamic date) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s5),
            child: Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: AppSpacing.s10),
                Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
                Text(formatRelativeDate(date), style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          );
        }

        return _section(
          isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(i18n().feedback_history, JwIcons.arrow_circular_left_clock),
              line(JwIcons.plus, Colors.grey, i18n().feedback_created_by(displayName(item).toString()), item['CreatedAt']),
              for (final h in rows)
                line(
                  statusInfo(h['NewStatus']).icon,
                  statusInfo(h['NewStatus']).color,
                  h['UserId'] != null
                      ? i18n().feedback_status_changed_by(statusInfo(h['NewStatus']).label, displayName(h).toString())
                      : i18n().feedback_status_changed(statusInfo(h['NewStatus']).label),
                  h['CreatedAt'],
                ),
            ],
          ),
        );
      },
    );
  }

  // --- COMMENTAIRES -------------------------------------------------------------------

  List<Map<String, dynamic>> _organizeComments(List<Map<String, dynamic>> all) {
    final roots = all.where((c) => c['ParentCommentId'] == null).toList();
    final replies = <String, List<Map<String, dynamic>>>{};
    for (final c in all) {
      final parent = c['ParentCommentId'];
      if (parent != null) replies.putIfAbsent(parent as String, () => []).add(c);
    }

    roots.sort((a, b) {
      switch (_commentSort) {
        case 'new':
          return asDate(b['CreatedAt']).compareTo(asDate(a['CreatedAt']));
        case 'top':
          final la = (a['LikedBy'] as List?)?.length ?? 0;
          final lb = (b['LikedBy'] as List?)?.length ?? 0;
          final c = lb.compareTo(la);
          return c != 0 ? c : asDate(a['CreatedAt']).compareTo(asDate(b['CreatedAt']));
        case 'old':
        default:
          return asDate(a['CreatedAt']).compareTo(asDate(b['CreatedAt']));
      }
    });

    final out = <Map<String, dynamic>>[];
    for (final root in roots) {
      out.add(root);
      final children = replies[root['Id']] ?? <Map<String, dynamic>>[];
      children.sort((a, b) => asDate(a['CreatedAt']).compareTo(asDate(b['CreatedAt'])));
      out.addAll(children);
    }
    return out;
  }

  Widget _buildComments(BuildContext context, Map<String, dynamic> item, bool isDark) {
    final locked = item['IsLocked'] == true;

    return _section(
      isDark,
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _commentsStream,
        builder: (context, snapshot) {
          final comments = _organizeComments(snapshot.data ?? const <Map<String, dynamic>>[]);
          final total = snapshot.data?.length ?? 0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 0, 4),
                child: Row(
                  children: [
                    const Icon(JwIcons.speech_balloon, size: 18, color: Colors.grey),
                    const SizedBox(width: AppSpacing.s8),
                    Text(i18n().feedback_comments_count(total.toString()), style: const TextStyle(fontWeight: FontWeight.bold)),
                    if (locked) ...[
                      const SizedBox(width: AppSpacing.s8),
                      const Icon(JwIcons.lock, size: 14, color: Colors.grey),
                    ],
                    const Spacer(),
                    PopupMenuButton<String>(
                      tooltip: i18n().feedback_sort_comments_tooltip,
                      icon: const Icon(JwIcons.arrows_up_down, size: 20, color: Colors.grey),
                      initialValue: _commentSort,
                      onSelected: (v) => setState(() => _commentSort = v),
                      itemBuilder: (context) => [
                        AppPopupMenuItem(value: 'old', child: menuRow(JwIcons.arrow_circular_left_clock, Text(i18n().feedback_comments_oldest))),
                        AppPopupMenuItem(value: 'new', child: menuRow(JwIcons.clock, Text(i18n().feedback_comments_newest))),
                        AppPopupMenuItem(value: 'top', child: menuRow(JwIcons.star, Text(i18n().feedback_comments_top))),
                      ],
                    ),
                  ],
                ),
              ),
              if (!snapshot.hasData)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.s16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (comments.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  child: Center(
                    child: Text(i18n().feedback_no_comments,
                        style: const TextStyle(color: Colors.grey)),
                  ),
                )
              else
                for (final c in comments) _buildCommentTile(context, c, item, isDark),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCommentTile(
    BuildContext context,
    Map<String, dynamic> c,
    Map<String, dynamic> item,
    bool isDark,
  ) {
    final isReply = c['ParentCommentId'] != null;
    final likes = List<dynamic>.from(c['LikedBy'] ?? const []);
    final isLiked = likes.contains(_myId);
    final isMine = c['UserId'] == _myId;
    final authorIsAdmin = c['AuthorIsAdmin'] == true;
    final isOfficial = c['IsOfficial'] == true;
    final locked = item['IsLocked'] == true;
    final canReply = !locked || _isAdmin;

    Widget action(String text, VoidCallback onTap, {Color color = Colors.grey}) {
      return GestureDetector(
        onTap: onTap,
        child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
      );
    }

    return Container(
      margin: EdgeInsets.only(left: isReply ? 40 : 0, top: AppSpacing.s6),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: isOfficial
          ? BoxDecoration(
              color: Colors.green.withValues(alpha: 0.07),
              border: const Border(left: BorderSide(color: Colors.green, width: 3)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FeedbackAvatar(name: displayName(c), radius: isReply ? 13 : 17, isAdmin: authorIsAdmin),
          const SizedBox(width: AppSpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(displayName(c), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    if (authorIsAdmin) const AdminBadge(),
                    if (isOfficial)
                      FeedbackBadge(label: i18n().feedback_official_uppercase, color: Colors.green, icon: JwIcons.check_circle, fontSize: 8),
                    Text(
                      formatRelativeDate(c['CreatedAt']),
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                    if (c['IsEdited'] == true)
                      Text(i18n().feedback_edited, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4),
                SelectableText(c['Content'] ?? '', style: const TextStyle(fontSize: 13, height: 1.35)),
                const SizedBox(height: AppSpacing.s8),
                Wrap(
                  spacing: 16,
                  children: [
                    if (canReply) action(i18n().feedback_reply, () => _startReply(c)),
                    if (isMine)
                      action(i18n().action_edit, () {
                        showFeedbackTextDialog(
                          context,
                          title: i18n().feedback_edit_comment,
                          label: i18n().feedback_comment,
                          initial: (c['Content'] ?? '').toString(),
                          onSave: (value) => _service.editComment(
                            commentId: c['Id'],
                            userId: _myId,
                            content: value,
                          ),
                        );
                      }),
                    if (isMine || _isAdmin)
                      action(i18n().action_delete, () {
                        showFeedbackConfirmDialog(
                          context,
                          title: i18n().feedback_delete_confirm_title,
                          message: isReply
                              ? i18n().feedback_delete_reply_confirm
                              : i18n().feedback_delete_comment_confirm,
                          confirmLabel: i18n().action_delete_uppercase,
                          onConfirm: () async {
                            try {
                              await _service.deleteComment(c['Id'], _myId, isAdmin: _isAdmin);
                            } catch (e) {
                              if (mounted) showBottomMessage('Erreur : $e');
                            }
                          },
                        );
                      }, color: Colors.redAccent),
                  ],
                ),
              ],
            ),
          ),
          Column(
            children: [
              GestureDetector(
                onTap: () => _service.toggleCommentLike(c['Id'], _myId, likes),
                child: Icon(
                  isLiked ? JwIcons.star__fill : Icons.star,
                  color: isLiked ? Colors.red : Colors.grey,
                  size: 18,
                ),
              ),
              Text('${likes.length}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }

  void _startReply(Map<String, dynamic> c) {
    final name = displayName(c);
    setState(() {
      // On ne garde qu'un niveau de réponses : répondre à une réponse => même fil
      _replyToId = (c['ParentCommentId'] ?? c['Id']) as String;
      _replyToName = name;
    });
    if (c['ParentCommentId'] != null) {
      _commentController.text = '@$name ';
      _commentController.selection = TextSelection.collapsed(offset: _commentController.text.length);
    }
    _focusNode.requestFocus();
  }

  // --- ZONE DE SAISIE ---------------------------------------------------------------------

  Widget _buildComposer(BuildContext context, Map<String, dynamic> item, bool isDark) {
    final locked = item['IsLocked'] == true;

    if (locked && !_isAdmin) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(JwIcons.lock, size: 16, color: Colors.grey),
              const SizedBox(width: AppSpacing.s8),
              Text(i18n().feedback_comments_locked, style: const TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return ValueListenableBuilder(
      valueListenable: GlobalKeyService.everaryAppKey.currentState!.globalFixedKeyboardHeight,
      builder: (context, keyboardBottom, child) {
        return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 8, 8 + keyboardBottom),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
      ),
      child: SafeArea(
        top: false,
        // Quand le clavier est ouvert, le padding du clavier suffit
        bottom: keyboardBottom == 0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_replyToId != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s6),
                child: Row(
                  children: [
                    Text(i18n().feedback_reply_to(_replyToName.toString()), style: const TextStyle(fontSize: 12, color: Colors.blue)),
                    const SizedBox(width: AppSpacing.s8),
                    GestureDetector(
                      onTap: () => setState(() {
                        _replyToId = null;
                        _replyToName = null;
                      }),
                      child: const Icon(JwIcons.x, size: 14, color: Colors.blue),
                    ),
                  ],
                ),
              ),
            if (_isAdmin)
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: () => setState(() => _asOfficial = !_asOfficial),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _asOfficial ? Icons.check_box : Icons.check_box_outline_blank,
                          size: 18,
                          color: Colors.green,
                        ),
                        const SizedBox(width: AppSpacing.s6),
                        Text(i18n().feedback_post_as_official, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s6),
                  child: FeedbackAvatar(name: _myName.isEmpty ? '?' : _myName, radius: 16, isAdmin: _isAdmin),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    focusNode: _focusNode,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: i18n().feedback_comment_hint,
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _isSending ? null : () => _send(item),
                  icon: Icon(
                    Icons.send,
                    color: _isSending ? Colors.grey : Theme.of(context).primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
        );
      },
    );
  }

  Future<void> _send(Map<String, dynamic> item) async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      await _service.addComment(
        feedbackId: item['Id'],
        userId: _myId,
        content: text,
        parentCommentId: _replyToId,
        isOfficial: _isAdmin && _asOfficial,
      );
      _commentController.clear();
      if (mounted) {
        setState(() {
          _replyToId = null;
          _replyToName = null;
          _asOfficial = false;
        });
      }
    } catch (e) {
      if (mounted) showBottomMessage('Erreur : $e');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }
}