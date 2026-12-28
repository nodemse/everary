import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_date_picker.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/app_time_picker.dart';

enum FieldKind { text, multiline, number, date, time, choice, toggle, pick }

class FormFieldSpec {
  const FormFieldSpec(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.choices = const {},
    this.required = false,
    this.initial,
    this.onPick,
  });

  final String key;
  final String label;
  final FieldKind kind;

  /// Pour [FieldKind.choice] : valeur -> libellé.
  final Map<String, String> choices;
  final bool required;

  /// String (date : yyyy-MM-dd, heure : HH:mm), num ou bool.
  final Object? initial;

  /// Pour [FieldKind.pick] : ouvre le sélecteur et renvoie la nouvelle valeur (null = inchangée).
  final Future<String?> Function(BuildContext context, String current)? onPick;
}

/// Formulaire en dialogue. Renvoie les valeurs par clé, ou null si annulé.
Future<Map<String, dynamic>?> showEveraryForm(
  BuildContext context, {
  required String title,
  required List<FormFieldSpec> fields,
  String? submitLabel,
  String? note,
}) async {
  final values = <String, dynamic>{
    for (final f in fields) f.key: f.initial ?? (f.kind == FieldKind.toggle ? false : ''),
  };
  final controllers = <String, TextEditingController>{
    for (final f in fields)
      if (f.kind == FieldKind.text || f.kind == FieldKind.multiline || f.kind == FieldKind.number)
        f.key: TextEditingController(text: values[f.key]?.toString() ?? ''),
  };
  final formKey = GlobalKey<FormState>();

  final saved = await showAppDialog<bool>(
    context: context,
    titleText: title,
    useHorizontalPadding: true,
    content: StatefulBuilder(
      builder: (context, setState) => SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final field in fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                  child: _buildField(context, field, values, controllers, setState),
                ),
              if (note != null) Text(note, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    ),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
      AppDialogButton(
        label: submitLabel ?? i18n().everary_save_uppercase,
        closeDialog: false,
        onPressed: (ctx) {
          if (formKey.currentState?.validate() ?? false) Navigator.pop(ctx, true);
        },
      ),
    ],
  );

  if (saved != true) return null;
  for (final entry in controllers.entries) {
    final text = entry.value.text.trim();
    final field = fields.firstWhere((f) => f.key == entry.key);
    values[entry.key] = field.kind == FieldKind.number ? num.tryParse(text.replaceAll(',', '.')) : text;
  }
  return values;
}

Widget _buildField(
  BuildContext context,
  FormFieldSpec field,
  Map<String, dynamic> values,
  Map<String, TextEditingController> controllers,
  StateSetter setState,
) {
  switch (field.kind) {
    case FieldKind.text:
    case FieldKind.multiline:
    case FieldKind.number:
      final multiline = field.kind == FieldKind.multiline;
      return TextFormField(
        controller: controllers[field.key],
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? 10 : 1,
        keyboardType: field.kind == FieldKind.number
            ? const TextInputType.numberWithOptions(decimal: true)
            : (multiline ? TextInputType.multiline : TextInputType.text),
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: field.label, alignLabelWithHint: multiline),
        validator: field.required ? (v) => (v ?? '').trim().isEmpty ? i18n().everary_field_required : null : null,
      );
    case FieldKind.choice:
      return DropdownButtonFormField<String>(
        initialValue: field.choices.containsKey(values[field.key]) ? values[field.key] as String : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label),
        items: [
          for (final choice in field.choices.entries)
            DropdownMenuItem(value: choice.key, child: Text(choice.value, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (v) => values[field.key] = v ?? '',
        validator: field.required ? (v) => (v ?? '').isEmpty ? i18n().everary_field_required : null : null,
      );
    case FieldKind.toggle:
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(field.label),
        value: values[field.key] == true,
        onChanged: (v) => setState(() => values[field.key] = v),
      );
    case FieldKind.pick:
      final current = values[field.key]?.toString() ?? '';
      return InkWell(
        onTap: () async {
          final picked = await field.onPick!(context, current);
          if (picked != null) setState(() => values[field.key] = picked);
        },
        child: InputDecorator(
          decoration: InputDecoration(labelText: field.label, suffixIcon: const Icon(JwIcons.chevron_right)),
          child: Text(current.isEmpty ? '—' : current),
        ),
      );
    case FieldKind.date:
    case FieldKind.time:
      final isDate = field.kind == FieldKind.date;
      final raw = values[field.key]?.toString() ?? '';
      var shown = raw;
      if (isDate && raw.isNotEmpty) {
        final date = DateTime.tryParse(raw);
        if (date != null) shown = DateFormat.yMMMEd(Localizations.localeOf(context).toString()).format(date);
      }
      return FormField<String>(
        validator: (_) => field.required && (values[field.key]?.toString() ?? '').isEmpty ? i18n().everary_field_required : null,
        builder: (state) => InkWell(
          onTap: () async {
            if (isDate) {
              final picked = await showAppDatePicker(
                context: context,
                initialDate: DateTime.tryParse(raw) ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) setState(() => values[field.key] = DateFormat('yyyy-MM-dd').format(picked));
            } else {
              final parts = raw.split(':');
              final picked = await showAppTimePicker(
                context: context,
                initialTime: parts.length == 2
                    ? TimeOfDay(hour: int.tryParse(parts[0]) ?? 9, minute: int.tryParse(parts[1]) ?? 0)
                    : const TimeOfDay(hour: 9, minute: 0),
              );
              if (picked != null) {
                setState(() => values[field.key] =
                    '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
              }
            }
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: field.label,
              errorText: state.errorText,
              suffixIcon: raw.isEmpty
                  ? Icon(isDate ? JwIcons.calendar : JwIcons.clock)
                  : IconButton(icon: const Icon(JwIcons.x), onPressed: () => setState(() => values[field.key] = '')),
            ),
            child: Text(shown.isEmpty ? '—' : shown),
          ),
        ),
      );
  }
}
