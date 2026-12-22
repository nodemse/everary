import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Ramène à la dernière lecture (chapitre, article ou texte du jour).
class ResumeReadingCard extends StatefulWidget {
  const ResumeReadingCard({super.key});

  @override
  State<ResumeReadingCard> createState() => _ResumeReadingCardState();
}

class _ResumeReadingCardState extends State<ResumeReadingCard> {
  Map<String, dynamic>? _last;

  @override
  void initState() {
    super.initState();
    HistoryDatabase.changes.addListener(_load);
    // Le catalogue doit être ouvert : on laisse le démarrage se terminer
    Future.delayed(const Duration(seconds: 2), _load);
  }

  @override
  void dispose() {
    HistoryDatabase.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    try {
      final history = await HistoryDatabase().loadAllHistory(null);
      final last = history.where((e) => const {'chapter', 'document'}.contains(e['Type'])).firstOrNull;
      if (mounted) setState(() => _last = last);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final last = _last;
    if (last == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: EveraryCard(
        onTap: () => HistoryDatabase.openHistoryItem(context, last),
        child: Row(
          children: [
            Icon(last['Type'] == 'chapter' ? JwIcons.bible : JwIcons.document, color: Theme.of(context).primaryColor, size: 30),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i18n().resume_title, style: TextStyle(fontSize: 12, color: subduedColor(context))),
                  Text(
                    '${last['DisplayTitle'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Icon(JwIcons.chevron_right, color: subduedColor(context)),
          ],
        ),
      ),
    );
  }
}
