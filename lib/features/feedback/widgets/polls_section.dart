import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/popup_menu_item_row.dart';
import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/feedback/utils/feedback_helpers.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Sondages en tête du forum : tout le monde vote, un administrateur les crée, les clôture, les supprime.
class PollsSection extends StatefulWidget {
  final FeedbackService service;
  final String userId;
  final bool isAdmin;

  const PollsSection({super.key, required this.service, required this.userId, required this.isAdmin});

  @override
  State<PollsSection> createState() => _PollsSectionState();
}

class _PollsSectionState extends State<PollsSection> {
  late final Stream<Rows> _stream = widget.service.pollsStream;

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      showBottomMessage('Action impossible : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Rows>(
      stream: _stream,
      builder: (context, snapshot) {
        final polls = (snapshot.data ?? const <Map<String, dynamic>>[])
            .where((p) => widget.isAdmin || p['IsClosed'] != true)
            .toList();
        if (polls.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final p in polls) _pollCard(context, p)],
          ),
        );
      },
    );
  }

  Widget _pollCard(BuildContext context, Map<String, dynamic> poll) {
    final Color primary = Theme.of(context).primaryColor;
    final List<String> options = List<String>.from(poll['Options'] as List);
    final Rows votes = List<Map<String, dynamic>>.from(poll['Votes'] as List);
    final bool multiple = poll['Multiple'] == true;
    final bool closed = poll['IsClosed'] == true;
    final Set<int> mine = {for (final v in votes) if (v['UserId'] == widget.userId) v['Option'] as int};
    final int voters = {for (final v in votes) v['UserId']}.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: feedbackCardColor(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(JwIcons.chart_graph, size: 16, color: primary),
              const SizedBox(width: AppSpacing.s8),
              Text(closed ? 'SONDAGE TERMINÉ' : 'SONDAGE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primary)),
              const Spacer(),
              if (widget.isAdmin)
                PopupMenuButton<String>(
                  icon: const Icon(JwIcons.three_dots_horizontal, size: 18, color: Colors.grey),
                  padding: EdgeInsets.zero,
                  useRootNavigator: true,
                  onSelected: (action) => _run(() => action == 'delete'
                      ? widget.service.deletePoll(poll['Id'] as String)
                      : widget.service.setPollClosed(poll['Id'] as String, !closed)),
                  itemBuilder: (context) => [
                    AppPopupMenuItem(value: 'close', child: menuRow(JwIcons.lock, Text(closed ? 'Rouvrir' : 'Clôturer'))),
                    AppPopupMenuItem(value: 'delete', child: menuRow(JwIcons.trash, Text('Supprimer', style: TextStyle(color: Colors.redAccent)))),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s6),
          Text('${poll['Question']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.s8),
          for (int i = 0; i < options.length; i++)
            _option(context, options[i], i,
                count: votes.where((v) => v['Option'] == i).length,
                voters: voters,
                selected: mine.contains(i),
                showResults: closed || widget.isAdmin || mine.isNotEmpty,
                onTap: closed
                    ? null
                    : () => _run(() => widget.service.vote(
                          pollId: poll['Id'] as String,
                          userId: widget.userId,
                          option: i,
                          multiple: multiple,
                          selected: mine.contains(i),
                        ))),
          Text(
            '$voters participant${voters > 1 ? 's' : ''}${multiple ? ' · plusieurs choix possibles' : ''}',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _option(
    BuildContext context,
    String label,
    int index, {
    required int count,
    required int voters,
    required bool selected,
    required bool showResults,
    required VoidCallback? onTap,
  }) {
    final Color primary = Theme.of(context).primaryColor;
    final double ratio = voters == 0 ? 0 : count / voters;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              if (showResults)
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: ratio,
                    child: ColoredBox(color: primary.withValues(alpha: 0.18)),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: selected ? primary : Colors.grey.withValues(alpha: 0.4), width: selected ? 2 : 1),
                ),
                child: Row(
                  children: [
                    if (selected) ...[
                      Icon(JwIcons.check_circle__fill, size: 16, color: primary),
                      const SizedBox(width: 8),
                    ],
                    Expanded(child: Text(label)),
                    if (showResults) Text('${(ratio * 100).round()} %', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Formulaire de création d'un sondage (administrateur).
Future<void> showPollFormDialog(BuildContext context, {required FeedbackService service, required String userId}) async {
  final question = TextEditingController();
  final options = <TextEditingController>[TextEditingController(), TextEditingController()];
  bool multiple = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Nouveau sondage'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: question, autofocus: true, decoration: const InputDecoration(labelText: 'Question')),
                for (int i = 0; i < options.length; i++)
                  TextField(controller: options[i], decoration: InputDecoration(labelText: 'Choix ${i + 1}')),
                if (options.length < 10)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      icon: const Icon(JwIcons.plus, size: 16),
                      label: const Text('Ajouter un choix'),
                      onPressed: () => setDialogState(() => options.add(TextEditingController())),
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Plusieurs choix possibles'),
                  value: multiple,
                  onChanged: (v) => setDialogState(() => multiple = v),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Annuler')),
          TextButton(
            onPressed: () async {
              final choices = [for (final c in options) c.text.trim()].where((c) => c.isNotEmpty).toList();
              if (question.text.trim().isEmpty || choices.length < 2) {
                showBottomMessage('Il faut une question et au moins deux choix');
                return;
              }
              try {
                await service.createPoll(userId: userId, question: question.text, options: choices, multiple: multiple);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              } catch (e) {
                showBottomMessage('Création impossible : $e');
              }
            },
            child: const Text('Publier'),
          ),
        ],
      ),
    ),
  );
}
