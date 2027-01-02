import 'dart:async';

import 'package:everary/core/storage/database_paths.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

// =============================================================================
// Noms de langues localisés (mepsunit.db : LanguageName + LocalizedLanguageName)
// =============================================================================

class LanguageNameService {
  LanguageNameService._();

  /// sourceLanguageId -> { targetLanguageId -> nom }
  static final Map<int, Map<int, String>> _cache = {};
  static int _stamp = -1;

  /// Symbole MEPS de la langue de l'application (null si inconnu).
  static String? get appLanguageSymbol {
    final locale = EverarySettings().locale;
    for (final e in EverarySettings().appLocalesMeps) {
      if (e.key == locale) return e.value;
    }
    return null;
  }

  /// Id MEPS de la langue de l'application (0 = anglais par défaut).
  static int get appLanguageId {
    final symbol = appLanguageSymbol;
    if (symbol == null) return 0;
    return MepsLanguages.fromSymbol(symbol)?.languageId ?? 0;
  }

  /// Noms de toutes les langues écrits dans la langue de l'application.
  static Future<Map<int, String>> appNames() => namesIn(appLanguageId);

  /// Charge (une seule fois) tous les noms de langues écrits dans [sourceLanguageId].
  /// Ex : sourceLanguageId = 3 (fr) -> { 0: "anglais", 1: "espagnol", ... }
  static Future<Map<int, String>> namesIn(int sourceLanguageId) async {
    // Le cache est invalidé si mepsunit.db a été mis à jour
    final stamp = getMepsUnitDatabaseStamp();
    if (stamp != _stamp) {
      _cache.clear();
      _stamp = stamp;
    }

    final cached = _cache[sourceLanguageId];
    if (cached != null) return cached;

    final db = await openDatabase(getMepsUnitDatabasePath(), readOnly: true, singleInstance: false);
    try {
      final rows = await db.rawQuery('''
        SELECT l.TargetLanguageId AS TargetLanguageId, n.Name AS Name
        FROM LocalizedLanguageName l
        INNER JOIN LanguageName n ON n.LanguageNameId = l.LanguageNameId
        WHERE l.SourceLanguageId = ?
      ''', [sourceLanguageId]);

      final names = <int, String>{
        for (final r in rows)
          if (r['TargetLanguageId'] != null && (r['Name'] as String?)?.isNotEmpty == true)
            r['TargetLanguageId'] as int: r['Name'] as String,
      };

      return _cache[sourceLanguageId] = names;
    } finally {
      await db.close();
    }
  }
}

// =============================================================================
// Recherche : nom traduit, anglais, vernaculaire + symbole / code IETF / ISO
// =============================================================================

class LanguageSearchEntry {
  LanguageSearchEntry({
    Iterable<String?> texts = const [],
    Iterable<String?> codes = const [],
  })  : _text = texts
            .whereType<String>()
            .map(normalize)
            .where((s) => s.isNotEmpty)
            .toSet()
            .join('\n'),
        _codes = codes
            .whereType<String>()
            .map(normalize)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();

  factory LanguageSearchEntry.forLanguage(
    MepsLanguage language,
    String localizedName, {
    Iterable<String?> extraCodes = const [],
  }) {
    return LanguageSearchEntry(
      texts: [localizedName, language.englishName, language.vernacularName],
      codes: [...language.searchCodes, ...extraCodes],
    );
  }

  /// Noms normalisés (recherche « contient »).
  final String _text;

  /// Codes normalisés (symbole, IETF, ISO) : recherche « commence par ».
  final List<String> _codes;

  /// [term] doit déjà être normalisé (voir [LanguageSearchMixin.searchTerm]).
  bool matches(String term) =>
      term.isEmpty || _text.contains(term) || _codes.any((c) => c.startsWith(term));
}

/// Copie de [data] sans les champs internes (« _search », « _sort », …) avant de la renvoyer à l'appelant.
Map<String, dynamic> publicLanguageMap(Map<String, dynamic> data) => {
      for (final e in data.entries)
        if (!e.key.startsWith('_')) e.key: e.value,
    };

// =============================================================================
// Langues recommandées (les plus utilisées + la langue sélectionnée)
// =============================================================================

/// [history] : lignes `{MepsLanguageId, Occurrences}`. La langue sélectionnée prend
/// la place de la moins utilisée si l'historique est déjà plein.
Set<int> recommendedLanguageIds(List history, int? selectedLanguageId, {int max = 5}) {
  final used = [for (final h in history) Map<String, dynamic>.from(h as Map)];

  if (selectedLanguageId != null && !used.any((h) => h['MepsLanguageId'] == selectedLanguageId)) {
    if (used.length >= max) {
      used
        ..sort((a, b) => (a['Occurrences'] as int).compareTo(b['Occurrences'] as int))
        ..removeAt(0);
    }
    used.add({'MepsLanguageId': selectedLanguageId, 'Occurrences': 0});
  }

  return {for (final h in used) h['MepsLanguageId'] as int};
}

// =============================================================================
// État commun : champ de recherche + debounce + chargement initial
// =============================================================================

mixin LanguageSearchMixin<T extends StatefulWidget> on State<T> {
  final TextEditingController searchController = TextEditingController();
  Timer? _debounce;
  bool isLoading = true;

  /// Texte saisi, normalisé (sans accents, en minuscules).
  String get searchTerm => normalize(searchController.text.trim());

  /// Recalcule la liste affichée à partir de [searchTerm].
  void applySearchFilter();

  @override
  void initState() {
    super.initState();
    searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchController.removeListener(_onSearchChanged);
    searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (mounted) applySearchFilter();
    });
  }

  /// Lance [task] puis retire l'indicateur de chargement, même en cas d'erreur.
  Future<void> runInitialLoad(Future<void> Function() task) async {
    try {
      await task();
    } catch (e) {
      debugPrint('Erreur lors du chargement des langues: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }
}

// =============================================================================
// UI commune
// =============================================================================

class LanguageDialogColors {
  const LanguageDialogColors._({
    required this.divider,
    required this.subtitle,
    required this.selectedBackground,
  });

  final Color divider;
  final Color subtitle;
  final Color selectedBackground;

  factory LanguageDialogColors.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LanguageDialogColors._(
      divider: isDark ? AppColors.black : AppColors.greyF1F1F1,
      subtitle: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
      selectedBackground: isDark ? AppColors.grey5B5B5B : AppColors.greyF1F1F1,
    );
  }
}

/// Squelette de tous les dialogues de langues : champ de recherche, liste, séparateurs, chargement.
class LanguageDialogScaffold extends StatelessWidget {
  const LanguageDialogScaffold({
    super.key,
    required this.isLoading,
    required this.searchController,
    required this.resultCount,
    required this.itemCount,
    required this.itemBuilder,
    this.shrinkWrap = false,
  });

  final bool isLoading;
  final TextEditingController searchController;

  /// Nombre de langues affiché dans le texte d'aide du champ de recherche.
  final int resultCount;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// À réserver aux listes courtes (langues de l'application).
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 150),
        child: getLoadingWidget(theme.primaryColor),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DialogSearchField(
          controller: searchController,
          hintText: i18n().search_prompt_languages(resultCount),
          useHorizontalPadding: false,
        ),
        const SizedBox(height: AppSpacing.s8),
        Flexible(
          child: ListView.builder(
            shrinkWrap: shrinkWrap,
            padding: EdgeInsets.zero,
            itemCount: itemCount,
            addAutomaticKeepAlives: false,
            itemBuilder: itemBuilder,
          ),
        ),
      ],
    );
  }
}

/// Une ligne de langue : barre de sélection (ou [leading]), titre, sous-titre, légende
/// et [overlays] (boutons / progression positionnés par-dessus la ligne).
class LanguageTile extends StatelessWidget {
  const LanguageTile({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.caption,
    this.leading,
    this.overlays = const [],
  });

  final String title;
  final String? subtitle;
  final String? caption;
  final bool isSelected;
  final VoidCallback onTap;

  /// Remplace la barre de sélection (ex. case à cocher).
  final Widget? leading;
  final List<Widget> overlays;

  @override
  Widget build(BuildContext context) {
    final colors = LanguageDialogColors.of(context);

    final Color accent = jwAccentFill(context);

    // Material propre à chaque ligne : le fond sélectionné reste sous l'effet d'encre
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: isSelected ? accent.withValues(alpha: 0.11) : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            // Barre de sélection de 4 px sur toute la hauteur de la ligne
            decoration: isSelected
                ? BoxDecoration(border: BorderDirectional(start: BorderSide(color: accent, width: 4)))
                : null,
            padding: const EdgeInsetsDirectional.only(start: 15, end: 5, top: 6, bottom: 6),
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (leading != null) ...[leading!, const SizedBox(width: AppSpacing.s8)],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(fontSize: 16, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.subtitle,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (caption != null)
                            Text(
                              caption!,
                              style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: colors.subtitle),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s40), // place pour les boutons
                  ],
                ),
                ...overlays,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LanguageSectionHeader extends StatelessWidget {
  const LanguageSectionHeader(this.text, {super.key, required this.top, this.bottom = 8});

  final String text;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Trait au-dessus de chaque section, comme JW Library
        Divider(height: 1, thickness: 1, color: isDark ? const Color(0xFF3F3F3F) : const Color(0xFFD8D8D8)),
        Padding(
          padding: EdgeInsetsDirectional.only(bottom: bottom, top: top + 12),
          child: Text(
            text,
            style: TextStyle(fontSize: 16, color: isDark ? Colors.white : const Color(0xFF121212), fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class LanguageSubHeader extends StatelessWidget {
  const LanguageSubHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 4, top: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          color: Theme.of(context).secondaryHeaderColor.withValues(alpha: 0.7),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
