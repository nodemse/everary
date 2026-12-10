import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialog_common.dart';

/// Affiche un dialogue de sélection de langue pour l'import PDF.
/// Retourne la langue sélectionnée, ou null si annulé.
Future<MepsLanguage?> showPdfLanguagePickerDialog(
  BuildContext context, {
  MepsLanguage? initialLanguage,
}) {
  return showAppDialog<MepsLanguage>(
    context: context,
    titleText: i18n().pdf_import_choose_language,
    maxWidth: kMaxDialogWidth,
    content: _PdfLanguagePickerContent(initialLanguage: initialLanguage),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase),
    ],
  );
}

class _PdfLanguagePickerContent extends StatefulWidget {
  final MepsLanguage? initialLanguage;

  const _PdfLanguagePickerContent({this.initialLanguage});

  @override
  State<_PdfLanguagePickerContent> createState() => _PdfLanguagePickerContentState();
}

class _PdfLanguagePickerContentState extends State<_PdfLanguagePickerContent>
    with LanguageSearchMixin<_PdfLanguagePickerContent> {
  String? selectedLanguageSymbol;

  /// Toutes les langues, triées alphabétiquement.
  List<Map<String, dynamic>> _allLanguagesList = [];

  /// Liste affichée : [recommandées] + [autres].
  List<Map<String, dynamic>> _displayList = [];
  int _recommendedCount = 0;
  Set<int> _recommendedIds = {};

  @override
  void initState() {
    super.initState();
    selectedLanguageSymbol =
        widget.initialLanguage?.symbol ?? EverarySettings().libraryLanguage.value.symbol;
    runInitialLoad(_loadLanguages);
  }

  Map<String, dynamic> _entry(MepsLanguage l, Map<int, String> names) {
    final name = l.localizedName(names);
    return {
      ...l.toMap(name: name),
      '_search': LanguageSearchEntry.forLanguage(l, name),
    };
  }

  Future<void> _loadLanguages() async {
    final names = await LanguageNameService.appNames();
    final history = await HistoryDatabase().getMostUsedLanguages();

    final entries = <Map<String, dynamic>>[];
    for (final l in MepsLanguages.all) {
      if ((l.vernacularName?.isNotEmpty ?? false) || (l.englishName?.isNotEmpty ?? false)) {
        entries.add(_entry(l, names));
      }
    }

    // Tri alphabétique sur le nom traduit
    final keyed = [
      for (final e in entries) MapEntry(normalize(e['LocalizedName']?.toString() ?? ''), e),
    ]..sort((a, b) => a.key.compareTo(b.key));

    if (!mounted) return;

    int? selectedId;
    for (final e in keyed) {
      if (e.value['Symbol'] == selectedLanguageSymbol) {
        selectedId = e.value['LanguageId'] as int?;
        break;
      }
    }

    _allLanguagesList = [for (final k in keyed) k.value];
    _recommendedIds = recommendedLanguageIds(history, selectedId);
    applySearchFilter();
  }

  @override
  void applySearchFilter() {
    final term = searchTerm;

    final selected = <Map<String, dynamic>>[];
    final recommended = <Map<String, dynamic>>[];
    final others = <Map<String, dynamic>>[];

    for (final lang in _allLanguagesList) {
      if (!(lang['_search'] as LanguageSearchEntry).matches(term)) continue;

      if (lang['Symbol'] == selectedLanguageSymbol) {
        selected.add(lang);
      } else if (_recommendedIds.contains(lang['LanguageId'])) {
        recommended.add(lang);
      } else {
        others.add(lang);
      }
    }

    if (!mounted) return;
    setState(() {
      _displayList = [...selected, ...recommended, ...others];
      _recommendedCount = selected.length + recommended.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = _displayList;

    return LanguageDialogScaffold(
      isLoading: isLoading,
      searchController: searchController,
      resultCount: list.length,
      itemCount: list.length,
      itemBuilder: (context, index) {
        final languageData = list[index];
        final symbol = languageData['Symbol'] as String;
        final vernacularName = languageData['VernacularName']?.toString() ?? '';

        final isRec = index < _recommendedCount;
        final isSelected = symbol == selectedLanguageSymbol;

        final showRecommendedHeader = index == 0 && isRec;
        final showOtherLanguagesHeader = index == _recommendedCount;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showRecommendedHeader)
              LanguageSectionHeader(i18n().label_languages_recommended, top: 5),
            if (showOtherLanguagesHeader)
              LanguageSectionHeader(i18n().label_languages_more, top: 10),
            LanguageTile(
              title: languageData['LocalizedName']?.toString() ?? '',
              subtitle: vernacularName,
              isSelected: isSelected,
              onTap: () {
                final mepsLanguage = MepsLanguages.fromSymbol(symbol);
                if (mepsLanguage != null) {
                  Navigator.of(context).pop(mepsLanguage);
                }
              },
            ),
          ],
        );
      },
    );
  }
}
