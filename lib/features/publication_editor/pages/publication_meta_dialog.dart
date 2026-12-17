import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:material_ui/material_ui.dart';


const _types = <String, ({String type, String category})>{
  'Livre': (type: 'Book', category: 'bk'),
  'Brochure': (type: 'Brochure', category: 'br'),
  'Tract / dépliant': (type: 'Tract', category: 'tr'),
  'Autre': (type: 'Book', category: 'bk'),
};

/// Propriétés de la publication. Renvoie une copie modifiée, ou null si annulé.
/// ⚠️ Symbole, année et langue servent à CHIFFRER le contenu : on ne peut plus les changer après la création
/// (sinon les documents déjà enregistrés ne se relisent plus) -> verrouillés quand [isNew] est faux.
Future<PublicationMeta?> showPublicationMetaDialog(BuildContext context, PublicationMeta meta, {required bool isNew}) {
  final title = TextEditingController(text: meta.title);
  final shortTitle = TextEditingController(text: meta.shortTitle);
  final symbol = TextEditingController(text: meta.symbol);
  final year = TextEditingController(text: '${meta.year}');
  final lang = TextEditingController(text: meta.languageSymbol);
  final langIndex = TextEditingController(text: '${meta.mepsLanguageIndex}');
  String type = _types.entries.firstWhere((e) => e.value.type == meta.publicationType && e.value.category == meta.categorySymbol, orElse: () => _types.entries.first).key;
  String? error;

  return showDialog<PublicationMeta>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: Text(isNew ? 'Nouvelle publication' : 'Propriétés'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'Titre complet')),
            TextField(controller: shortTitle, decoration: const InputDecoration(labelText: 'Titre court')),
            TextField(controller: symbol, enabled: isNew, decoration: const InputDecoration(labelText: 'Symbole (ex. mpub)', helperText: 'Lettres, chiffres, tirets. Non modifiable ensuite.')),
            Row(children: [
              Expanded(child: TextField(controller: year, enabled: isNew, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Année'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: lang, enabled: isNew, decoration: const InputDecoration(labelText: 'Langue (F, E…)'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: langIndex, enabled: isNew, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Index MEPS'))),
            ]),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: [for (final k in _types.keys) DropdownMenuItem(value: k, child: Text(k))],
              onChanged: (v) => setState(() => type = v ?? type),
            ),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.red))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
          TextButton(
            onPressed: () {
              final y = int.tryParse(year.text.trim());
              final li = int.tryParse(langIndex.text.trim());
              if (title.text.trim().isEmpty) return setState(() => error = 'Le titre est obligatoire.');
              if (!RegExp(r'^[A-Za-z0-9\-]+$').hasMatch(symbol.text.trim())) return setState(() => error = 'Symbole invalide.');
              if (y == null || y < 1900 || y > 2200) return setState(() => error = 'Année invalide.');
              if (li == null || lang.text.trim().isEmpty) return setState(() => error = 'Langue invalide.');
              final t = _types[type]!;
              Navigator.pop(
                c,
                PublicationMeta(
                  title: title.text.trim(),
                  shortTitle: shortTitle.text.trim().isEmpty ? title.text.trim() : shortTitle.text.trim(),
                  symbol: symbol.text.trim(),
                  year: y,
                  mepsLanguageIndex: li,
                  languageSymbol: lang.text.trim(),
                  issueTagNumber: meta.issueTagNumber,
                  publicationType: t.type,
                  categorySymbol: t.category,
                  bibleVersion: meta.bibleVersion,
                  mepsBuildNumber: meta.mepsBuildNumber,
                ),
              );
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    ),
  );
}
