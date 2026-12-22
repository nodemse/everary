import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/predication/pages/letter_editor_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

Future<void> _edit(BuildContext context, [EveraryItem? item]) async {
  final values = await showEveraryForm(
    context,
    title: i18n().pr_new,
    fields: [
      FormFieldSpec('person', i18n().pr_person, initial: item?.text('person'), required: true),
      FormFieldSpec('topic', i18n().pr_topic, initial: item?.text('topic'), required: true),
      FormFieldSpec('question', i18n().pr_question, kind: FieldKind.multiline, initial: item?.text('question')),
      FormFieldSpec('verse', i18n().mem_reference, initial: item == null ? '' : BibleRef.fromKey(item.text('ref'))?.label),
      FormFieldSpec('publication', i18n().pr_publication, initial: item?.text('publication')),
      FormFieldSpec('link', i18n().pr_link, initial: item?.text('link')),
      FormFieldSpec('notes', i18n().ag_notes, kind: FieldKind.multiline, initial: item?.text('notes')),
    ],
  );
  if (values == null) return;
  final presentation = item ?? EveraryItem(type: EveraryTypes.presentation, date: DateTime.now().toIso8601String());
  final verse = '${values.remove('verse')}'.trim();
  final ref = verse.isEmpty ? null : BibleRef.parse(verse);
  if (verse.isNotEmpty && ref == null) showBottomMessage(i18n().mem_bad_reference);
  if (verse.isEmpty) {
    presentation.data.remove('ref');
    presentation.data.remove('text');
  } else if (ref != null) {
    presentation.data['ref'] = ref.key;
    presentation.data['text'] = await ref.text();
  }
  presentation.data.addAll(values);
  await EveraryStore.instance.save(presentation);
}

class PresentationsPage extends StatelessWidget {
  const PresentationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().pr_title,
      subTitle: i18n().pr_subtitle,
      onAdd: () => _edit(context),
      body: EveraryListBuilder<List<EveraryItem>>(
        load: () => EveraryStore.instance.list(EveraryTypes.presentation),
        builder: (context, items) => items.isEmpty
            ? Center(child: Text(i18n().pr_empty, style: TextStyle(color: subduedColor(context))))
            : ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  for (final item in items.reversed)
                    EveraryTile(
                      title: item.locked ? '•••' : item.text('person'),
                      subtitle: item.text('topic'),
                      icon: JwIcons.persons,
                      dense: true,
                      onTap: () => showPage(PresentationViewPage(guid: item.guid)),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Affichage « à montrer » : grands caractères et accès direct au verset et à la publication.
class PresentationViewPage extends StatelessWidget {
  const PresentationViewPage({super.key, required this.guid});
  final String guid;

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().pr_title,
      body: EveraryListBuilder<EveraryItem?>(
        load: () => EveraryStore.instance.get(guid),
        builder: (context, item) {
          if (item == null) return const SizedBox.shrink();
          final ref = BibleRef.fromKey(item.text('ref'));
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.s16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${item.text('person')} · ${item.text('topic')}', style: TextStyle(color: subduedColor(context))),
                  ),
                  EveraryMenu(
                    entries: {
                      i18n().action_edit: () => _edit(context, item),
                      i18n().action_delete: () async {
                        if (!await confirmDeletion(context, item.text('topic'))) return;
                        if (context.mounted) Navigator.of(context).maybePop();
                        await EveraryStore.instance.delete(guid);
                      },
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              if (item.text('question').isNotEmpty)
                Text(item.text('question'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, height: 1.3)),
              if (ref != null) ...[
                const SizedBox(height: AppSpacing.s20),
                Text(ref.label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
                const SizedBox(height: AppSpacing.s8),
                Text(item.text('text'), style: const TextStyle(fontSize: 22, height: 1.5)),
              ],
              if (item.text('publication').isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s20),
                Text(item.text('publication'), style: const TextStyle(fontSize: 18)),
              ],
              if (item.text('notes').isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s16),
                Text(item.text('notes'), style: TextStyle(color: subduedColor(context))),
              ],
              const SizedBox(height: AppSpacing.s20),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  if (ref != null)
                    FilledButton.icon(icon: const Icon(JwIcons.bible), label: Text(i18n().pr_open_verse), onPressed: ref.open),
                  if (item.text('link').isNotEmpty)
                    FilledButton.icon(
                      icon: const Icon(JwIcons.video),
                      label: Text(i18n().pr_open_link),
                      onPressed: () => DeeplinkService().processJwOrgUrl(item.text('link')),
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(JwIcons.envelope),
                    label: Text(i18n().pr_letter),
                    onPressed: () => showPage(
                      LetterEditorPage(
                        initialRecipient: item.text('person'),
                        initialBody: [
                          item.text('question'),
                          if (ref != null) '« ${item.text('text')} » (${ref.label})',
                          item.text('link'),
                        ].where((s) => s.isNotEmpty).join('\n\n'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
