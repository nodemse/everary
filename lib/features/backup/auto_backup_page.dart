import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import 'package:everary/app/services/cloud/google_drive_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/features/backup/auto_backup.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

class AutoBackupPage extends StatefulWidget {
  const AutoBackupPage({super.key});

  @override
  State<AutoBackupPage> createState() => _AutoBackupPageState();
}

class _AutoBackupPageState extends State<AutoBackupPage> {
  List<File> _files = [];
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final files = await AutoBackup.list();
    if (mounted) setState(() => _files = files);
  }

  Future<void> _backupNow() async {
    setState(() => _working = true);
    final ok = await AutoBackup.run();
    showBottomMessage(ok ? i18n().bk_done : i18n().bk_failed);
    if (mounted) setState(() => _working = false);
    await _reload();
  }

  Future<void> _restore(File file) async {
    final ok = await showAppDialog<bool>(
      context: context,
      titleText: i18n().bk_restore,
      contentText: i18n().bk_restore_confirm,
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
        AppDialogButton(label: i18n().bk_restore.toUpperCase(), result: true),
      ],
    );
    if (ok != true) return;
    setState(() => _working = true);
    final restored = await UserdataDatabase().importBackup(file);
    showBottomMessage(restored ? i18n().bk_restored : i18n().bk_failed);
    if (mounted) setState(() => _working = false);
  }

  Future<void> _setDestination(bool drive) async {
    if (drive && !await GoogleDriveService.isSignedIn()) await GoogleDriveService.switchAccount();
    await AppSharedPreferences().sharedPreferences.setBool(AutoBackup.driveKey, drive && await GoogleDriveService.isSignedIn());
    if (mounted) setState(() {});
  }

  Future<void> _restoreFromDrive() async {
    setState(() => _working = true);
    File? file;
    try {
      file = await GoogleDriveService.downloadBackup();
    } catch (_) {}
    if (mounted) setState(() => _working = false);
    if (file == null) {
      showBottomMessage(i18n().bk_failed);
    } else if (mounted) {
      await _restore(file);
    }
  }

  Future<void> _export(File file) async {
    if (isDesktop()) {
      await FilePicker.saveFile(fileName: p.basename(file.path), bytes: await file.readAsBytes());
    } else {
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    }
  }

  String _size(int bytes) =>
      bytes < 1024 * 1024 ? '${(bytes / 1024).ceil()} Ko' : '${(bytes / 1024 / 1024).toStringAsFixed(1)} Mo';

  @override
  Widget build(BuildContext context) {
    final prefs = AppSharedPreferences().sharedPreferences;
    final locale = Localizations.localeOf(context).toString();
    return EveraryPage(
      title: i18n().bk_title,
      subTitle: i18n().bk_subtitle,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          EverarySectionTitle(i18n().bk_frequency),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Wrap(
              spacing: AppSpacing.s8,
              children: [
                for (final (days, label) in [(0, i18n().bk_never), (1, i18n().bk_daily), (7, i18n().bk_weekly)])
                  ChoiceChip(
                    label: Text(label),
                    selected: AutoBackup.days == days,
                    onSelected: (_) async {
                      await prefs.setInt(AutoBackup.daysKey, days);
                      setState(() {});
                    },
                  ),
              ],
            ),
          ),
          EverarySectionTitle(i18n().bk_destination),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Wrap(
              spacing: AppSpacing.s8,
              children: [
                for (final (drive, label) in [(false, i18n().bk_on_device), (true, 'Google Drive')])
                  ChoiceChip(label: Text(label), selected: AutoBackup.drive == drive, onSelected: (_) => _setDestination(drive)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: _working
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(icon: const Icon(JwIcons.arrow_down), label: Text(i18n().bk_now), onPressed: _backupNow),
          ),
          EveraryCard(child: Text(AutoBackup.drive ? i18n().bk_drive_info : i18n().bk_local)),
          if (AutoBackup.drive)
            EveraryTile(title: i18n().bk_restore_drive, icon: JwIcons.arrow_circular_left_clock, onTap: _restoreFromDrive)
          else ...[
            EverarySectionTitle(i18n().bk_history),
            if (_files.isEmpty) Padding(padding: const EdgeInsets.all(AppSpacing.s16), child: Text(i18n().bk_empty)),
          for (final file in _files)
            EveraryTile(
              title: DateFormat.yMMMEd(locale).add_Hm().format(file.lastModifiedSync()),
              subtitle: _size(file.lengthSync()),
              icon: JwIcons.arrow_circular_left_clock,
              dense: true,
              trailing: EveraryMenu(
                entries: {
                  i18n().bk_restore: () => _restore(file),
                  i18n().bk_export: () => _export(file),
                  i18n().action_delete: () async {
                    await file.delete();
                    await _reload();
                  },
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
