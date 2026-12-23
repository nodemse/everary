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
  static const _fields = ['recipient', 'address', 'subject', 'verse', 'link', 'body'];
  final Map<String, TextEditingController> _text = {for (final f in _fields) f: TextEditingController()};
  EveraryItem? _letter;
  String _verseText = '';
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
    } else {
      for (final field in _fields) {
        _text[field]!.text = existing.text(field);
      }
      _verseText = existing.text('verseText');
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
    super.dispose();
  }

  Future<void> _save() async {
    final letter = _letter;
    if (letter == null) return;
    for (final field in _fields) {
      letter.data[field] = _text[field]!.text.trim();
    }
    letter.data['verseText'] = _verseText;
    letter.data['format'] = _format;
    _dirty = false;
    await EveraryStore.instance.save(letter);
  }

  /// Texte final : variables remplacées (noms français et anglais acceptés).
  String _render() {
    final date = DateFormat.yMMMMd(Localizations.localeOf(context).toString()).format(DateTime.now());
    final values = <String, String>{
      'nom': _text['recipient']!.text, 'name': _text['recipient']!.text,
      'adresse': _text['address']!.text, 'address': _text['address']!.text,
      'date': date,
      'verset': _text['verse']!.text, 'verse': _text['verse']!.text,
      'texte': _verseText, 'text': _verseText,
      'lien': _text['link']!.text, 'link': _text['link']!.text,
      'monnom': _myName, 'myname': _myName,
    };
    var body = _text['body']!.text;
    // Sans destinataire : « Bonjour [nom], » devient « Bonjour, »
    if (_text['recipient']!.text.trim().isEmpty) body = body.replaceAll(RegExp(r' ?\[(nom|name)\]', caseSensitive: false), '');
    if (_text['address']!.text.trim().isEmpty) body = body.replaceAll(RegExp(r' ?\[(adresse|address)\]', caseSensitive: false), '');
    return body.replaceAllMapped(RegExp(r'\[(\w+)\]'), (m) {
      final value = values[m.group(1)!.toLowerCase()];
      return value == null || value.isEmpty ? m.group(0)! : value;
    });
  }

  Future<void> _insertVerse() async {
    final reference = BibleRef.parse(_text['verse']!.text);
    final text = reference == null ? '' : await reference.text();
    if (!mounted) return;
    if (text.isEmpty) {
      showBottomMessage(i18n().let_verse_not_found);
      return;
    }
    setState(() {
      _verseText = '« $text »';
      _dirty = true;
      final body = _text['body']!;
      if (!body.text.contains('[texte]') && !body.text.contains('[text]')) {
        body.text = '${body.text}\n\n$_verseText (${reference!.label})';
      }
    });
  }

  Future<({Uint8List bytes, String name})> _pdf() async {
    await _save();
    final bytes = await buildTextPdf(
      header: [_text['recipient']!.text, _text['address']!.text].where((s) => s.trim().isNotEmpty).join('\n'),
      title: _text['subject']!.text,
      body: _render(),
      qrData: _text['link']!.text.trim(),
      qrLabel: i18n().let_scan_link,
      format: _format,
    );
    final recipient = _text['recipient']!.text.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').trim();
    return (bytes: bytes, name: recipient.isEmpty ? 'lettre.pdf' : '$recipient.pdf');
  }

  Widget _input(String key, String label, {int lines = 1, Widget? suffix}) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s12),
    child: TextField(
      controller: _text[key],
      minLines: lines,
      maxLines: lines == 1 ? 1 : null,
      textCapitalization: key == 'link' ? TextCapitalization.none : TextCapitalization.sentences,
      onChanged: (_) => setState(() => _dirty = true),
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), alignLabelWithHint: true, suffixIcon: suffix),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final link = _text['link']!.text.trim();
    return EveraryPage(
      title: _text['recipient']!.text.isNotEmpty
          ? _text['recipient']!.text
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
        IconTextButton(
          text: i18n().let_share_pdf,
          icon: const Icon(JwIcons.share),
          onPressed: (_) async {
            final pdf = await _pdf();
            await Printing.sharePdf(bytes: pdf.bytes, filename: pdf.name);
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
                _input('recipient', '${i18n().let_recipient} (${i18n().let_optional})'),
                _input('address', i18n().let_address, lines: 2),
                _input('subject', i18n().let_subject),
                _input('verse', i18n().let_verse,
                    suffix: IconButton(tooltip: i18n().let_verse_insert, icon: const Icon(JwIcons.bible_quote), onPressed: _insertVerse)),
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
