import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/everary/pdf_export.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/everary_form.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

Future<void> _editEvent(BuildContext context, [EveraryItem? item]) async {
  final values = await showEveraryForm(
    context,
    title: i18n().an_new_event,
    fields: [
      FormFieldSpec('title', i18n().an_event_name, initial: item?.text('title'), required: true),
      FormFieldSpec('theme', i18n().an_theme, initial: item?.text('theme')),
      FormFieldSpec('date', i18n().ag_date, kind: FieldKind.date, initial: item?.date ?? DateFormat('yyyy-MM-dd').format(DateTime.now())),
    ],
  );
  if (values == null) return;
  final event = item ?? EveraryItem(type: EveraryTypes.assemblyNote);
  event.date = '${values.remove('date')}';
  event.data.addAll(values);
  await EveraryStore.instance.save(event);
}

class AssemblyNotesPage extends StatelessWidget {
  const AssemblyNotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().an_title,
      subTitle: i18n().an_subtitle,
      onAdd: () => _editEvent(context),
      body: EveraryListBuilder<List<EveraryItem>>(
        load: () async => (await EveraryStore.instance.list(EveraryTypes.assemblyNote)).where((i) => i.parentGuid == null).toList(),
        builder: (context, events) => events.isEmpty
            ? Center(child: Text(i18n().an_empty, style: TextStyle(color: subduedColor(context))))
            : ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  for (final event in events.reversed)
                    EveraryTile(
                      title: event.text('title'),
                      subtitle: [event.text('theme'), event.date ?? ''].where((s) => s.isNotEmpty).join(' · '),
                      icon: JwIcons.arena,
                      onTap: () => showPage(AssemblyPage(guid: event.guid)),
                    ),
                ],
              ),
      ),
    );
  }
}

class AssemblyPage extends StatelessWidget {
  const AssemblyPage({super.key, required this.guid});
  final String guid;

  Future<({EveraryItem? event, List<EveraryItem> talks})> _load() async => (
    event: await EveraryStore.instance.get(guid),
    talks: await EveraryStore.instance.list(EveraryTypes.assemblyNote, parent: guid),
  );

  Future<void> _export() async {
    final data = await _load();
    final event = data.event;
    if (event == null) return;
    final body = [
      event.text('theme'),
      for (final talk in data.talks)
        [
          '${talk.text('title')}${talk.text('speaker').isEmpty ? '' : ' (${talk.text('speaker')})'}',
          talk.text('verses'),
          talk.text('notes'),
          if (talk.text('takeaway').isNotEmpty) '${i18n().an_takeaway} : ${talk.text('takeaway')}',
        ].where((s) => s.isNotEmpty).join('\n'),
    ].where((s) => s.isNotEmpty).join('\n\n');
    await Printing.sharePdf(bytes: await buildTextPdf(body: body, title: event.text('title')), filename: 'assemblee.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().an_title,
      onAdd: () async {
        final position = await EveraryStore.instance.count(EveraryTypes.assemblyNote, parent: guid);
        showPage(TalkNotesPage(talk: EveraryItem(type: EveraryTypes.assemblyNote, parentGuid: guid, position: position)));
      },
      actions: [IconTextButton(text: i18n().col_export, icon: const Icon(JwIcons.share), onPressed: (_) => _export())],
      body: EveraryListBuilder<({EveraryItem? event, List<EveraryItem> talks})>(
        load: _load,
        builder: (context, data) {
          final event = data.event;
          if (event == null) return const SizedBox.shrink();
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              EverarySectionTitle(
                event.text('title'),
                trailing: EveraryMenu(
                  entries: {
                    i18n().action_edit: () => _editEvent(context, event),
                    i18n().action_delete: () async {
                      if (!await confirmDeletion(context, event.text('title'))) return;
                      if (context.mounted) Navigator.of(context).maybePop();
                      await EveraryStore.instance.delete(guid);
                    },
                  },
                ),
              ),
              for (final talk in data.talks)
                EveraryTile(
                  title: talk.text('title'),
                  subtitle: talk.text('notes').split('\n').first,
                  icon: JwIcons.microphone,
                  dense: true,
                  onTap: () => showPage(TalkNotesPage(talk: talk)),
                  trailing: EveraryMenu(entries: {i18n().action_delete: () => EveraryStore.instance.delete(talk.guid)}),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Prise de notes d'un discours, enregistrée en quittant la page.
class TalkNotesPage extends StatefulWidget {
  const TalkNotesPage({super.key, required this.talk});
  final EveraryItem talk;

  @override
  State<TalkNotesPage> createState() => _TalkNotesPageState();
}

class _TalkNotesPageState extends State<TalkNotesPage> {
  late final Map<String, TextEditingController> _fields = {
    for (final key in ['title', 'speaker', 'verses', 'notes', 'takeaway']) key: TextEditingController(text: widget.talk.text(key)),
  };

  @override
  void dispose() {
    final values = {for (final e in _fields.entries) e.key: e.value.text.trim()};
    if (values.values.any((v) => v.isNotEmpty)) {
      widget.talk.data.addAll(values);
      EveraryStore.instance.save(widget.talk);
    }
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(String key, String label, {int minLines = 1, int? maxLines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
    child: TextField(
      controller: _fields[key],
      minLines: minLines,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      onChanged: key == 'verses' ? (_) => setState(() {}) : null,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final refs = [for (final text in _fields['verses']!.text.split(';')) ?BibleRef.parse(text)];
    return EveraryPage(
      title: i18n().an_new_talk,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          _field('title', i18n().an_talk_title),
          _field('speaker', i18n().an_speaker),
          _field('verses', i18n().an_verses),
          if (refs.isNotEmpty)
            Wrap(
              spacing: AppSpacing.s8,
              children: [for (final ref in refs) ActionChip(label: Text(ref.label), onPressed: ref.open)],
            ),
          const SizedBox(height: AppSpacing.s8),
          _field('notes', i18n().an_notes, minLines: 10, maxLines: null),
          _field('takeaway', i18n().an_takeaway, minLines: 3, maxLines: null),
        ],
      ),
    );
  }
}
