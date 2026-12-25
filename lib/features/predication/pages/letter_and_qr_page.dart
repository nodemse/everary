import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/predication/pages/letter_editor_page.dart';
import 'package:everary/features/predication/pages/territory_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/dialogs/qr_code_dialog.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

List<String> letterStatusLabels() => [
  i18n().let_status_draft,
  i18n().let_status_sent,
  i18n().let_status_replied,
  i18n().let_status_follow,
];

/// Modèles fournis avec l'app.
List<({String name, String body})> builtInLetterTemplates() => [
  (name: i18n().let_tpl_visit_name, body: i18n().let_tpl_visit_body),
  (name: i18n().let_tpl_comfort_name, body: i18n().let_tpl_comfort_body),
  (name: i18n().let_tpl_invite_name, body: i18n().let_tpl_invite_body),
];

class LettersAndQrPage extends StatefulWidget {
  const LettersAndQrPage({super.key});

  @override
  State<LettersAndQrPage> createState() => _LettersAndQrPageState();
}

class _LettersAndQrPageState extends State<LettersAndQrPage> {
  int? _filter;

  Future<void> _newLetter() async {
    final custom = await EveraryStore.instance.list(EveraryTypes.letterTemplate);
    if (!mounted) return;
    final templates = [
      (name: i18n().let_blank, body: ''),
      ...builtInLetterTemplates(),
      for (final item in custom) (name: item.text('name'), body: item.text('body')),
    ];
    final body = await showAppDialog<String>(
      context: context,
      titleText: i18n().let_template_choose,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final template in templates)
              Builder(
                builder: (dialogContext) =>
                    ListTile(title: Text(template.name), onTap: () => Navigator.pop(dialogContext, template.body)),
              ),
          ],
        ),
      ),
      buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
    );
    if (body == null) return;
    showPage(LetterEditorPage(initialBody: body));
  }

  Future<void> _quickQr() async {
    final values = await showEveraryForm(
      context,
      title: i18n().let_qr_quick,
      fields: [FormFieldSpec('link', i18n().let_link, required: true, initial: 'https://www.jw.org/')],
    );
    if (values == null || !mounted) return;
    showQrCodeDialog(context, 'JW.ORG', values['link'] as String);
  }

  @override
  Widget build(BuildContext context) {
    final labels = letterStatusLabels();
    return EveraryPage(
      title: i18n().predication_letters_and_qr,
      actions: [
        IconTextButton(text: i18n().let_qr_quick, icon: const Icon(JwIcons.qr_code), onPressed: (_) => _quickQr()),
        IconTextButton(
          text: i18n().let_templates,
          icon: const Icon(JwIcons.document_stack),
          onPressed: (_) => showPage(const LetterTemplatesPage()),
        ),
      ],
      onAdd: _newLetter,
      body: EveraryListBuilder(
        load: () => EveraryStore.instance.list(EveraryTypes.letter),
        builder: (context, letters) {
          if (letters.isEmpty) return emptyStateWidget(i18n().predication_no_letters_created, JwIcons.envelope);
          final shown = letters.reversed.where((l) => _filter == null || l.status == _filter).toList();
          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
                child: Row(
                  children: [
                    for (final filter in <int?>[null, 0, 1, 2, 3])
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.s8),
                        child: ChoiceChip(
                          label: Text(filter == null ? i18n().let_all : labels[filter]),
                          selected: _filter == filter,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: shown.length,
                  itemBuilder: (context, index) => _tile(context, shown[index], labels),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, EveraryItem letter, List<String> labels) {
    void setStatus(int status) {
      letter.status = status;
      if (status == 1) letter.date = DateTime.now().toIso8601String();
      EveraryStore.instance.save(letter);
    }

    final recipient = letter.text('recipient');
    return EveraryTile(
      icon: letter.status == 2 ? JwIcons.document_check : JwIcons.envelope,
      title: recipient.isNotEmpty ? recipient : (letter.text('subject').isNotEmpty ? letter.text('subject') : i18n().let_new),
      subtitle: [
        letter.text('subject'),
        '${labels[letter.status.clamp(0, 3)]} · ${formatItemDate(context, letter.date)}',
      ].where((s) => s.isNotEmpty).join('\n'),
      trailing: EveraryMenu(
        entries: {
          if (letter.status != 1) i18n().let_mark_sent: () => setStatus(1),
          if (letter.status != 2) i18n().let_mark_replied: () => setStatus(2),
          if (letter.status != 3) i18n().let_mark_follow: () => setStatus(3),
          if (letter.status != 0) i18n().let_mark_draft: () => setStatus(0),
          i18n().action_delete: () async {
            if (await confirmDeletion(context, recipient)) await EveraryStore.instance.delete(letter.guid);
          },
        },
      ),
      onTap: () => showPage(LetterEditorPage(guid: letter.guid)),
    );
  }
}

class LetterTemplatesPage extends StatelessWidget {
  const LetterTemplatesPage({super.key});

  Future<void> _edit(BuildContext context, {EveraryItem? item, String name = '', String body = ''}) async {
    final values = await showEveraryForm(
      context,
      title: item == null ? i18n().let_template_new : i18n().let_templates,
      fields: [
        FormFieldSpec('name', i18n().let_template_name, required: true, initial: item?.text('name') ?? name),
        FormFieldSpec('body', i18n().let_template_body, kind: FieldKind.multiline, required: true, initial: item?.text('body') ?? body),
      ],
    );
    if (values == null) return;
    final target = item ?? EveraryItem(type: EveraryTypes.letterTemplate);
    target.data.addAll(values);
    await EveraryStore.instance.save(target);
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().let_templates,
      onAdd: () => _edit(context),
      body: EveraryListBuilder(
        load: () => EveraryStore.instance.list(EveraryTypes.letterTemplate),
        builder: (context, custom) => ListView(
          padding: const EdgeInsets.only(top: AppSpacing.s8, bottom: 90),
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Text(i18n().let_template_help, style: TextStyle(color: subduedColor(context))),
            ),
            for (final item in custom)
              EveraryTile(
                dense: true,
                icon: JwIcons.document_text,
                title: item.text('name'),
                onTap: () => _edit(context, item: item),
                trailing: EveraryMenu(
                  entries: {
                    i18n().action_delete: () async {
                      if (await confirmDeletion(context, item.text('name'))) await EveraryStore.instance.delete(item.guid);
                    },
                  },
                ),
              ),
            for (final template in builtInLetterTemplates())
              EveraryTile(
                dense: true,
                icon: JwIcons.document,
                title: template.name,
                subtitle: template.body.split('\n').first,
                onTap: () => _edit(context, name: template.name, body: template.body),
              ),
          ],
        ),
      ),
    );
  }
}
