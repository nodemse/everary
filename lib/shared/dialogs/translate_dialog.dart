import 'package:material_ui/material_ui.dart';

import 'package:everary/core/api/translate_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class TranslationContent extends StatefulWidget {
  final String text;
  final String? initialTargetLang;

  const TranslationContent({super.key, required this.text, this.initialTargetLang});

  @override
  State<TranslationContent> createState() => _TranslationContentState();
}

class _TranslationContentState extends State<TranslationContent> {
  late String _sourceLang;
  late String _targetLang;
  late Future<Map<String, dynamic>> _translationFuture;

  // Liste simplifiée pour l'exemple (à compléter selon tes besoins)
  final Map<String, String> _languages = {
    'auto': 'Détection automatique',
    'fr': 'Français',
    'en': 'Anglais',
    'es': 'Espagnol',
    'de': 'Allemand',
    'it': 'Italien',
    'pt': 'Portugais',
  };

  @override
  void initState() {
    super.initState();
    _sourceLang = 'auto';
    _targetLang = widget.initialTargetLang ?? 'fr';
    _runTranslation();
  }

  void _runTranslation() {
    setState(() {
      _translationFuture = fetchTranslation(widget.text, sourceLang: _sourceLang, targetLang: _targetLang);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // --- Sélecteurs de Langues ---
        Row(
          children: [
            Expanded(
              child: AppDropdownMenu<String>(
                initialSelection: _sourceLang,
                expandedInsets: EdgeInsets.zero,
                enableSearch: false,
                selectOnly: true,
                onSelected: (val) {
                  if (val != null) {
                    setState(() => _sourceLang = val);
                    _runTranslation();
                  }
                },
                dropdownMenuEntries: _languages.entries
                    .map((e) => DropdownMenuEntry<String>(value: e.key, label: e.value))
                    .toList(),
              )
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: AppSpacing.s8), child: Icon(Icons.arrow_forward, size: 16)),
            Expanded(
              child: AppDropdownMenu<String>(
                initialSelection: _targetLang,
                expandedInsets: EdgeInsets.zero,
                enableSearch: false,
                selectOnly: true,
                onSelected: (val) {
                  if (val != null) {
                    setState(() => _targetLang = val);
                    _runTranslation();
                  }
                },
                // On retire 'auto' pour la langue de destination
                dropdownMenuEntries: _languages.entries
                    .where((e) => e.key != 'auto')
                    .map((e) => DropdownMenuEntry<String>(value: e.key, label: e.value))
                    .toList(),
              )
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s20),
        
        // --- Résultat de la Traduction ---
        FutureBuilder<Map<String, dynamic>>(
          future: _translationFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return getLoadingWidget(Theme.of(context).primaryColor);
            }
            if (snapshot.hasError) return const Text("Erreur de traduction");

            final data = snapshot.data!;
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.s12),
              //decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(AppRadius.r8)),
              child: SelectableText(data['translated_text'] ?? ''),
            );
          },
        ),
      ],
    );
  }
}
