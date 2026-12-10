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

class LettersAndQrPage extends StatefulWidget {
  const LettersAndQrPage({super.key});

  @override
  LettersAndQrPageState createState() => LettersAndQrPageState();
}

class LettersAndQrPageState extends State<LettersAndQrPage> {
  final _repository = PredicationRepository();
  List<Map<String, dynamic>> _letters = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLetters();
  }

  Future<void> _loadLetters() async {
    setState(() => _loading = true);
    //final letters = await _repository.getLetters();
    List<Map<String, dynamic>> letters = [];
    if (!mounted) return;
    setState(() {
      _letters = letters;
      _loading = false;
    });
  }

  Future<void> _confirmDelete(Map<String, dynamic> study) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: i18n().predication_delete_letter_qr_title,
      contentText: i18n().predication_delete_letter_qr_content(
        study['FirstName']?.toString() ?? '',
        study['LastName']?.toString() ?? '',
      ),
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: true,
        ),
        AppDialogButton(
          label: i18n().action_delete_uppercase,
          closeDialog: false,
          onPressed: (ctx) => Navigator.pop(ctx, true),
        ),
      ],
    );

    if (confirmed == true) {
      await _repository.deleteBibleStudy(study['BibleStudyId'] as int);
      await _loadLetters();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: i18n().predication_letters_and_qr,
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
                : _letters.isEmpty
                ? emptyStateWidget(
                    i18n().predication_no_letters_created,
                    JwIcons.envelope,
                  )
                : AppRefreshIndicator(
                    onRefresh: _loadLetters,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
                      itemCount: _letters.length,
                      separatorBuilder: (context, index) =>
                          const Divider(indent: 72, height: 1),
                      itemBuilder: (context, index) =>
                          _buildLetterTile(context, _letters[index]),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildLetterTile(BuildContext context, Map<String, dynamic> letter) {
    final title = letter['Title'] as String?;
    final letterTheme = letter['Theme'] as String?;
    final date = letter['Date'] as String?;
    final lastLocationTitle = letter['LastLocationTitle'] as String?;

    String subtitle = '';
    if (date != null && date.isNotEmpty) {
      final letterDate = DateTime.tryParse(date);
      if (letterDate != null) {
        subtitle = DateFormat.yMMMMd(Localizations.localeOf(context).toString())
            .format(letterDate);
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
            style: TextStyle(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          title ?? "",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (lastLocationTitle != null && lastLocationTitle.isNotEmpty)
              Text(
                lastLocationTitle,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 12,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            Text(subtitle, style: theme.textTheme.bodySmall),
          ],
        ),
        isThreeLine: lastLocationTitle != null && lastLocationTitle.isNotEmpty,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'delete') _confirmDelete(letter);
          },
          itemBuilder: (context) => [
            AppPopupMenuItem(
              value: 'delete',
              child: Text(i18n().action_delete_uppercase),
            ),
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
