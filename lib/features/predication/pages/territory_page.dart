import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/app_refresh_indicator.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class TerritoryPage extends StatefulWidget {
  const TerritoryPage({super.key});

  @override
  TerritoryPageState createState() => TerritoryPageState();
}

class TerritoryPageState extends State<TerritoryPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _territories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTerritories();
  }

  Future<void> _loadTerritories() async {
    setState(() => _loading = true);
    //final letters = await _repository.getTerritories();
    List<Map<String, dynamic>> territories = [];
    if (!mounted) return;
    setState(() {
      _territories = territories;
      _loading = false;
    });
  }

  Future<void> _confirmDelete(Map<String, dynamic> study) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().territory_delete_confirm_title,
      contentText: i18n().territory_delete_confirm_message,
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true),
        AppDialogButton(label: i18n().action_delete_uppercase, closeDialog: false, onPressed: (ctx) => Navigator.pop(ctx, true)),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteBibleStudy(study['BibleStudyId'] as int);
      await _loadTerritories();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: i18n().predication_territories,
        actions: const [],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: null,
        child: const Icon(JwIcons.plus),
      ),
      body: SafeArea(
        left: false,
        right: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
            child: _loading
                ? getLoadingWidget(Theme.of(context).primaryColor)
                : _territories.isEmpty
                    ? emptyStateWidget(i18n().predication_no_territory_created, JwIcons.home)
                    : AppRefreshIndicator(
                        onRefresh: _loadTerritories,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
                          itemCount: _territories.length,
                          separatorBuilder: (context, index) => const Divider(indent: 72, height: 1),
                          itemBuilder: (context, index) => _buildTerritoryTile(context, _territories[index]),
                        ),
                      ),
          ),
        ),
      ),
    );
  }

  Widget _buildTerritoryTile(BuildContext context, Map<String, dynamic> letter) {
    final title = letter['Title'] as String?;
    final date = letter['Date'] as String?;
    final lastLocationTitle = letter['LastLocationTitle'] as String?;

    String subtitle = '';
    if (date != null && date.isNotEmpty) {
      final letterDate = DateTime.tryParse(date);
      if (letterDate != null) {
        subtitle = DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(letterDate);
      }
    }

    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.s6, horizontal: AppSpacing.s16),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppSpacing.s12),
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
          foregroundColor: theme.colorScheme.primary,
          child: Text(
            title ?? '',
            style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(title ?? "", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (lastLocationTitle != null && lastLocationTitle.isNotEmpty)
              Text(lastLocationTitle, style: TextStyle(color: theme.colorScheme.primary, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(subtitle, style: theme.textTheme.bodySmall),
          ],
        ),
        isThreeLine: lastLocationTitle != null && lastLocationTitle.isNotEmpty,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'delete') _confirmDelete(letter);
          },
          itemBuilder: (context) => [
            AppPopupMenuItem(value: 'delete', child: Text(i18n().action_delete)),
          ],
        ),
        onTap: () {
          /*
          showPage(LetterDetailPage(
            letterId: letter['LetterId'] as int,
            title: title,
          ));
          */
        },
      ),
    );
  }
}
