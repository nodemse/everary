import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/data/everary/pdf_export.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

class LetterEditorPage extends StatefulWidget {
  const LetterEditorPage({super.key, this.guid, this.initialBody = '', this.initialRecipient = '', this.initialAddress = ''});

  final String? guid;
  final String initialBody;
  final String initialRecipient;
  final String initialAddress;

  @override
  State<LetterEditorPage> createState() => _LetterEditorPageState();
}

class _LetterEditorPageState extends State<LetterEditorPage> {
  static const _fields = ['recipient', 'address', 'subject', 'link', 'body'];
  final Map<String, TextEditingController> _text = {for (final f in _fields) f: TextEditingController()};
  EveraryItem? _letter;
  /// Un champ par verset cité, et le texte inséré pour chacun (vide tant qu'il n'est pas inséré).
  final List<({TextEditingController ref, String text})> _verses = [];
  bool _showRecipient = false;
  String _myName = '';
  bool _dirty = false;
  String _format = 'A4';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final existing = widget.guid == null ? null : await EveraryStore.instance.get(widget.guid!);
    final me = await PredicationRepository().getOrCreateMePerson();
    if (!mounted) return;
    _myName = '${me.firstName} ${me.lastName}'.trim();
    _letter = existing ?? EveraryItem(type: EveraryTypes.letter, date: DateTime.now().toIso8601String());
    if (existing == null) {
      _text['body']!.text = widget.initialBody;
      _text['recipient']!.text = widget.initialRecipient;
      _text['address']!.text = widget.initialAddress;
      _text['link']!.text = 'https://www.jw.org/';
      _showRecipient = widget.initialRecipient.isNotEmpty || widget.initialAddress.isNotEmpty;
      _addVerse();
    } else {
      for (final field in _fields) {
        _text[field]!.text = existing.text(field);
      }
      _showRecipient = existing.data['showRecipient'] as bool? ??
          (existing.text('recipient').isNotEmpty || existing.text('address').isNotEmpty);
      final stored = existing.data['verses'];
      if (stored is List) {
        for (final verse in stored.whereType<Map>()) {
          _addVerse('${verse['ref'] ?? ''}', '${verse['text'] ?? ''}');
        }
      }
      // Lettres écrites avant les versets multiples
      if (_verses.isEmpty) _addVerse(existing.text('verse'), existing.text('verseText'));
      if (pdfFormats.containsKey(existing.text('format'))) _format = existing.text('format');
    }
    setState(() {});
  }

  @override
  void dispose() {
    // Enregistrement automatique en quittant la page
    if (_dirty) _save();
    for (final controller in _text.values) {
      controller.dispose();
    }
    for (final verse in _verses) {
      verse.ref.dispose();
    }
    super.dispose();
  }

  void _addVerse([String ref = '', String text = '']) => _verses.add((ref: TextEditingController(text: ref), text: text));

  /// Versets renseignés : référence saisie et texte inséré.
  List<({String ref, String text})> get _quoted => [
        for (final verse in _verses)
          if (verse.ref.text.trim().isNotEmpty) (ref: verse.ref.text.trim(), text: verse.text),
      ];

  String get _recipient => _showRecipient ? _text['recipient']!.text.trim() : '';
  String get _address => _showRecipient ? _text['address']!.text.trim() : '';

  Future<void> _save() async {
    final letter = _letter;
    if (letter == null) return;
    for (final field in _fields) {
      letter.data[field] = _text[field]!.text.trim();
    }
    final quoted = _quoted;
    letter.data['verses'] = [for (final verse in quoted) {'ref': verse.ref, 'text': verse.text}];
    letter.data['verse'] = quoted.map((v) => v.ref).join(', ');
    letter.data['verseText'] = quoted.map((v) => v.text).where((t) => t.isNotEmpty).join('\n\n');
    letter.data['showRecipient'] = _showRecipient;
    letter.data['format'] = _format;
    _dirty = false;
    await EveraryStore.instance.save(letter);
  }

  /// Texte final : variables remplacées (noms français et anglais acceptés).
  String _render() {
    final date = DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(DateTime.now());
    var body = _text['body']!.text;
    final quoted = _quoted;
    final texts = quoted.where((v) => v.text.isNotEmpty).toList();
    // Plusieurs versets : chaque texte porte sa référence, « [texte] ([verset]) » ne la répète pas
    if (texts.length > 1) {
      body = body.replaceAllMapped(RegExp(r'(\[(?:texte|text)\]) ?\(\[(?:verset|verse)\]\)', caseSensitive: false), (m) => m[1]!);
    }
    final verseRefs = quoted.map((v) => v.ref).join(', ');
    final verseText = texts.length > 1 ? texts.map((v) => '${v.text} (${v.ref})').join('\n\n') : texts.map((v) => v.text).join();
    final values = <String, String>{
      'nom': _recipient, 'name': _recipient,
      'adresse': _address, 'address': _address,
      'date': date,
      'verset': verseRefs, 'verse': verseRefs,
      'texte': verseText, 'text': verseText,
      'lien': _text['link']!.text, 'link': _text['link']!.text,
      'monnom': _myName, 'myname': _myName,
    };
    // Sans destinataire : « Bonjour [nom], » devient « Bonjour, »
    if (_recipient.isEmpty) body = body.replaceAll(RegExp(r' ?\[(nom|name)\]', caseSensitive: false), '');
    if (_address.isEmpty) body = body.replaceAll(RegExp(r' ?\[(adresse|address)\]', caseSensitive: false), '');
    return body.replaceAllMapped(RegExp(r'\[(\w+)\]'), (m) {
      final value = values[m.group(1)!.toLowerCase()];
      return value == null || value.isEmpty ? m.group(0)! : value;
    });
  }

  Future<void> _insertVerse(int index) async {
    final reference = BibleRef.parse(_verses[index].ref.text);
    final text = reference == null ? '' : await reference.text();
    if (!mounted || index >= _verses.length) return;
    if (text.isEmpty) {
      showBottomMessage(i18n().let_verse_not_found);
      return;
    }
    setState(() {
      final quote = '« $text »';
      _verses[index] = (ref: _verses[index].ref, text: quote);
      _dirty = true;
      final body = _text['body']!;
      final line = '$quote (${reference!.label})';
      if (!body.text.contains('[texte]') && !body.text.contains('[text]') && !body.text.contains(line)) {
        body.text = '${body.text}\n\n$line';
      }
    });
  }

  Widget _verseInput(int index) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
    child: TextField(
      key: ObjectKey(_verses[index].ref),
      controller: _verses[index].ref,
      // Une référence modifiée perd le texte inséré pour l'ancienne
      onChanged: (_) => setState(() {
        _verses[index] = (ref: _verses[index].ref, text: '');
        _dirty = true;
      }),
      onSubmitted: (_) => _insertVerse(index),
      decoration: InputDecoration(
        labelText: i18n().let_verse,
        border: const OutlineInputBorder(),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(tooltip: i18n().let_verse_insert, icon: const Icon(JwIcons.bible_quote), onPressed: () => _insertVerse(index)),
            if (_verses.length > 1)
              IconButton(
                tooltip: i18n().action_delete,
                icon: const Icon(JwIcons.x, size: 18),
                onPressed: () => setState(() {
                  final removed = _verses.removeAt(index);
                  _dirty = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) => removed.ref.dispose());
                }),
              ),
          ],
        ),
      ),
    ),
  );

  Future<({Uint8List bytes, String name})> _pdf() async {
    await _save();
    final bytes = await buildTextPdf(
      header: [_recipient, _address].where((s) => s.isNotEmpty).join('\n'),
      title: _text['subject']!.text,
      body: _render(),
      qrData: _text['link']!.text.trim(),
      qrLabel: i18n().let_scan_link,
      format: _format,
    );
    final recipient = _recipient.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').trim();
    return (bytes: bytes, name: recipient.isEmpty ? 'lettre.pdf' : '$recipient.pdf');
  }

  Widget _input(String key, String label, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
    child: TextField(
      controller: _text[key],
      minLines: lines,
      maxLines: lines == 1 ? 1 : null,
      textCapitalization: key == 'link' ? TextCapitalization.none : TextCapitalization.sentences,
      onChanged: (_) => setState(() => _dirty = true),
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), alignLabelWithHint: true),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final link = _text['link']!.text.trim();
    return EveraryPage(
      title: _recipient.isNotEmpty
          ? _recipient
          : (_text['subject']!.text.isNotEmpty ? _text['subject']!.text : i18n().let_new),
      actions: [
        IconTextButton(
          text: i18n().everary_save,
          icon: const Icon(JwIcons.floppy_disk),
          onPressed: (actionContext) async {
            await _save();
            if (mounted) Navigator.of(context).maybePop();
          },
        ),
        IconTextButton(
          text: i18n().let_print,
          icon: const Icon(JwIcons.printer),
          onPressed: (_) async {
            final pdf = await _pdf();
            await Printing.layoutPdf(onLayout: (_) async => pdf.bytes, name: pdf.name, format: pdfFormats[_format]!);
          },
        ),
      ],
      body: _letter == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, 90),
              children: [
                Wrap(
                  spacing: AppSpacing.s8,
                  children: [
                    for (final format in pdfFormats.keys)
                      ChoiceChip(
                        label: Text(format),
                        selected: _format == format,
                        onSelected: (_) => setState(() {
                          _format = format;
                          _dirty = true;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(i18n().let_show_recipient),
                  value: _showRecipient,
                  onChanged: (value) => setState(() {
                    _showRecipient = value;
                    _dirty = true;
                  }),
                ),
                if (_showRecipient) ...[
                  _input('recipient', i18n().let_recipient),
                  _input('address', i18n().let_address, lines: 2),
                ],
                _input('subject', i18n().let_subject),
                for (var i = 0; i < _verses.length; i++) _verseInput(i),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(JwIcons.plus, size: 18),
                    label: Text(i18n().let_add_verse),
                    onPressed: () => setState(_addVerse),
                  ),
                ),
                const SizedBox(height: AppSpacing.s8),
                _input('link', i18n().let_link),
                _input('body', i18n().let_body, lines: 12),
                Text(i18n().let_template_help, style: TextStyle(color: subduedColor(context), fontSize: 12)),
                if (link.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s20),
                  Center(
                    child: ColoredBox(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: QrImageView(data: link, size: 150),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
