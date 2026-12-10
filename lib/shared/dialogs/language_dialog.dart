import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/repositories/media_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialog_common.dart';

/// Type pour la langue du texte de l'année du second écran : deux options
/// (« Même langue que la rubrique Réunions » / « Inactif ») sont ajoutées en
/// tête de liste. Elles sont gérées ici : le dialogue renvoie alors
/// `{'Symbol': ..., 'isSpecial': true}` et le mode est déjà enregistré.
const String kLanguageDialogTypeYearText = 'yeartext';

/// Type pour le choix de la langue de l'application : la liste vient des langues
/// de l'application (sans recommandées, sans sections) et le résultat contient
/// aussi `'Locale'` et `'Name'`.
const String kLanguageDialogTypeApp = 'app';

/// Contenu du dialogue (affiché via showLanguageDialog / showMultiLanguageDialog /
/// showLanguagesAppDialog dans language_dialogs.dart).
class LanguageDialogContent extends StatefulWidget {
  final Map<String, dynamic> languagesListJson;
  final String? selectedLanguageSymbol;
  final Media? media;
  final String type;

  /// Mode MULTI-SÉLECTION : cases à cocher, le dialogue reste ouvert. Ce notifier contient les
  /// langues cochées (dictionnaires de langue, comme le renvoie le mode normal) ; l'appelant le lit à la
  /// fermeture. Quand il est renseigné, [selectedLanguageSymbol] est ignoré.
  final ValueNotifier<List<Map<String, dynamic>>>? multiSelection;

  const LanguageDialogContent({
    super.key,
    this.languagesListJson = const {},
    this.selectedLanguageSymbol,
    this.media,
    this.type = 'library',
    this.multiSelection,
  });

  @override
  State<LanguageDialogContent> createState() => _LanguageDialogContentState();
}

class _LanguageDialogContentState extends State<LanguageDialogContent>
    with LanguageSearchMixin<LanguageDialogContent> {
  bool get _isYearText => widget.type == kLanguageDialogTypeYearText;
  bool get _isApp => widget.type == kLanguageDialogTypeApp;
  bool get _isMulti => widget.multiSelection != null;

  String? selectedLanguage;

  /// Toutes les langues, déjà triées alphabétiquement (une seule fois).
  List<Map<String, dynamic>> _allLanguagesList = [];

  /// Liste affichée : [sélectionnée] + [recommandées] + [autres].
  /// Les [_recommendedCount] premiers éléments sont les recommandés.
  List<Map<String, dynamic>> _displayList = [];
  int _recommendedCount = 0;
  Set<int> _recommendedIds = {};

  /// Symbol -> Media (évite de parcourir tous les médias à chaque rebuild).
  final Map<String, Media> _mediaBySymbol = {};

  @override
  void initState() {
    super.initState();

    selectedLanguage = _isApp
        ? LanguageNameService.appLanguageSymbol
        : widget.selectedLanguageSymbol ?? EverarySettings().libraryLanguage.value.symbol;

    if (_isYearText && SecondaryDisplayService.yearTextMode != YearTextMode.language) {
      selectedLanguage = '';
    }

    runInitialLoad(_loadLanguages);
  }

  // ---------------------------------------------------------------------------
  // Chargement
  // ---------------------------------------------------------------------------

  /// Entrée de liste : dictionnaire de langue + index de recherche (champ interne « _search »).
  Map<String, dynamic> _entry(
    MepsLanguage l,
    Map<int, String> names, {
    Map<String, dynamic> extra = const {},
    String? extraCode,
  }) {
    final name = l.localizedName(names);
    return {
      ...l.toMap(name: name),
      ...extra,
      '_search': LanguageSearchEntry.forLanguage(l, name, extraCodes: [extraCode]),
    };
  }

  /// Entrée d'une langue de l'application (type « app »).
  Map<String, dynamic> _appEntry(Locale locale, String symbol, Map<int, String> names) {
    final language = MepsLanguages.fromSymbol(symbol);

    // Locale sans langue MEPS connue
    if (language == null) {
      return {
        'Symbol': symbol,
        'LocalizedName': locale.toString(),
        'Name': locale.toString(),
        'VernacularName': '',
        'PrimaryIetfCode': locale.languageCode,
        'Locale': locale,
        '_search': LanguageSearchEntry(texts: [locale.toString()], codes: [symbol, locale.languageCode]),
      };
    }

    final entry = _entry(language, names, extra: {'Locale': locale}, extraCode: locale.languageCode);
    entry['Name'] = entry['LocalizedName'];
    if ((entry['PrimaryIetfCode'] as String).isEmpty) entry['PrimaryIetfCode'] = locale.languageCode;
    return entry;
  }

  Future<Set<int>> _fetchCatalogLanguageIds({bool workshipOnly = false}) async {
    final sql = workshipOnly
        ? '''
          SELECT DISTINCT MepsLanguageId 
          FROM Publication
          WHERE KeySymbol = 'w'
            OR KeySymbol = 'mwb'
            OR KeySymbol LIKE '%CO-pgm%'
            OR KeySymbol LIKE '%CA-brpgm%'
            OR KeySymbol LIKE '%CA-copgm%'
        '''
        : 'SELECT DISTINCT MepsLanguageId FROM Publication';

    final rows = await CatalogDatabase().database.rawQuery(sql);
    return rows.map((l) => l['MepsLanguageId'] as int).toSet();
  }

  Future<List<String>> _fetchOnlineSymbols() async {
    try {
      // Lit d'abord <dataDirectory>/languages.json, le réseau seulement si besoin
      return await JwApi.getAllLanguageSymbols();
    } catch (e) {
      debugPrint('Erreur lors de la récupération des langues: $e');
      return const [];
    }
  }

  Future<List> _fetchHistory() async =>
      _isApp ? const [] : await HistoryDatabase().getMostUsedLanguages();

  Future<void> _loadLanguages() async {
    final type = widget.type;
    final isWorkship = type == 'workship';
    final useCatalog = !_isApp && type != 'media' && type != 'medias' && type != 'article';
    final useOnline = !_isApp && type != 'publication' && type != 'media' && !isWorkship;

    // Les quatre sources sont indépendantes : on les lance en parallèle
    final (names, catalogIds, onlineSymbols, history) = await (
      LanguageNameService.appNames(),
      (useCatalog || isWorkship) ? _fetchCatalogLanguageIds(workshipOnly: isWorkship) : Future.value(<int>{}),
      useOnline ? _fetchOnlineSymbols() : Future.value(const <String>[]),
      _fetchHistory(),
    ).wait;

    List<Map<String, dynamic>> entries;

    if (_isApp) {
      entries = [
        for (final e in EverarySettings().appLocalesMeps) _appEntry(e.key, e.value, names),
      ];
    } else {
      final all = [
        for (final l in MepsLanguages.all)
          if ((l.vernacularName?.isNotEmpty ?? false) || (l.englishName?.isNotEmpty ?? false))
            _entry(l, names),
      ];

      if (type == 'media') {
        entries = all;
      } else {
        entries = [];
        final added = <String>{};

        if (useCatalog || isWorkship) {
          for (final e in all) {
            if (catalogIds.contains(e['LanguageId'])) {
              entries.add(e);
              added.add(e['Symbol'].toString());
            }
          }
        }

        if (useOnline && onlineSymbols.isNotEmpty) {
          final bySymbol = {for (final e in all) e['Symbol'].toString(): e};
          for (final symbol in onlineSymbols) {
            final e = bySymbol[symbol];
            if (e != null && added.add(symbol)) entries.add(e);
          }
        }
      }
    }

    // Filtrage final si languagesListJson est défini
    if (widget.languagesListJson.isNotEmpty) {
      entries = [
        for (final e in entries)
          if (widget.languagesListJson.containsKey(e['Symbol']))
            {...e, 'Title': widget.languagesListJson[e['Symbol']]?['title'] ?? e['LocalizedName']},
      ];
    }

    // Tri alphabétique sur le nom traduit : clé calculée une seule fois par langue
    final keyed = [
      for (final e in entries) MapEntry(normalize(e['LocalizedName']?.toString() ?? ''), e),
    ]..sort((a, b) => a.key.compareTo(b.key));
    entries = [for (final k in keyed) k.value];

    if (!mounted) return;

    int? selectedId;
    for (final e in entries) {
      if (e['Symbol'] == selectedLanguage) {
        selectedId = e['LanguageId'] as int?;
        break;
      }
    }

    _allLanguagesList = entries;
    _recommendedIds = _isApp ? {} : recommendedLanguageIds(history, selectedId);
    _indexMedias();
    applySearchFilter();
  }

  // ---------------------------------------------------------------------------
  // Sélection / recherche
  // ---------------------------------------------------------------------------

  bool _isSelectedSymbol(String symbol) {
    final multi = widget.multiSelection;
    if (multi != null) return multi.value.any((l) => l['Symbol'] == symbol);
    return symbol == selectedLanguage;
  }

  /// Coche / décoche une langue (multi-sélection). Il en reste toujours au moins une.
  void _toggleLanguage(Map<String, dynamic> languageData) {
    final multi = widget.multiSelection!;
    final symbol = languageData['Symbol'];
    final current = List<Map<String, dynamic>>.from(multi.value);

    final index = current.indexWhere((l) => l['Symbol'] == symbol);
    if (index >= 0) {
      if (current.length == 1) return; // au moins une langue
      current.removeAt(index);
    } else {
      current.add(publicLanguageMap(languageData));
    }

    multi.value = current;
    // La liste n'est PAS retriée pendant que l'utilisateur coche : les langues ne sautent pas sous le doigt.
    setState(() {});
  }

  /// Filtre sans re-trier : la liste est déjà alphabétique, on la sépare simplement
  /// en [sélectionnée(s)] / [recommandées] / [autres]. Recherche : nom traduit, nom anglais,
  /// nom vernaculaire (contient) et symbole / code IETF / code ISO (commence par).
  @override
  void applySearchFilter() {
    final term = searchTerm;

    final selected = <Map<String, dynamic>>[];
    final recommended = <Map<String, dynamic>>[];
    final others = <Map<String, dynamic>>[];

    for (final lang in _allLanguagesList) {
      if (!(lang['_search'] as LanguageSearchEntry).matches(term)) continue;

      if (_isSelectedSymbol(lang['Symbol'].toString())) {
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

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final list = _displayList;

    // Options propres au texte de l'année : visibles uniquement sans recherche.
    final int specialCount = _isYearText && searchController.text.trim().isEmpty ? 2 : 0;

    return LanguageDialogScaffold(
      isLoading: isLoading,
      searchController: searchController,
      resultCount: list.length,
      itemCount: specialCount + list.length,
      shrinkWrap: _isApp,
      itemBuilder: (context, position) {
        if (position < specialCount) {
          return _yearTextOptionTile(position == 0 ? YearTextMode.meetings : YearTextMode.none);
        }
        return _languageItem(context, position - specialCount);
      },
    );
  }

  Widget _languageItem(BuildContext context, int index) {
    final languageData = _displayList[index];
    final symbol = languageData['Symbol'] as String;
    final vernacularName = languageData['VernacularName']?.toString() ?? '';
    final title = languageData['Title']?.toString() ?? '';

    // Les recommandées sont toujours en tête : un simple test d'index suffit
    final isRec = index < _recommendedCount;
    final isSelected = _isSelectedSymbol(symbol);

    // Pas de sections pour la liste des langues de l'application
    final showRecommendedHeader = !_isApp && index == 0 && isRec;
    final showOtherLanguagesHeader = !_isApp && index == _recommendedCount;

    final Media? media = _resolveMedia(symbol, title);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showRecommendedHeader) LanguageSectionHeader(i18n().label_languages_recommended, top: 5),
        if (showOtherLanguagesHeader) LanguageSectionHeader(i18n().label_languages_more, top: 10),
        LanguageTile(
          title: languageData['LocalizedName']?.toString() ?? '',
          subtitle: title.isNotEmpty ? title : vernacularName,
          isSelected: isSelected,
          leading: _isMulti
              ? SizedBox(
                  width: 28,
                  height: 28,
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => _toggleLanguage(languageData),
                  ),
                )
              : null,
          onTap: () {
            if (_isMulti) {
              _toggleLanguage(languageData);
              return;
            }
            Navigator.of(context).pop({...publicLanguageMap(languageData), 'isRecommended': isRec});
          },
          overlays: media != null ? _mediaTrailing(media) : const [],
        ),
      ],
    );
  }

  /// « Même langue que la rubrique Réunions » / « Inactif ».
  Widget _yearTextOptionTile(YearTextMode mode) {
    final bool isMeetings = mode == YearTextMode.meetings;

    return LanguageTile(
      title: isMeetings ? i18n().label_yeartext_meetings_tab : i18n().label_off,
      subtitle: isMeetings
          ? i18n().label_yeartext_currently(SecondaryDisplayService.meetingsLanguageName)
          : i18n().label_yeartext_off,
      isSelected: SecondaryDisplayService.yearTextMode == mode,
      onTap: () {
        SecondaryDisplayService.setYearTextMode(mode);
        Navigator.of(context).pop({'Symbol': mode.name, 'isSpecial': true});
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Médias
  // ---------------------------------------------------------------------------

  /// Un seul parcours de tous les médias (avant : un parcours par ligne et par rebuild).
  void _indexMedias() {
    final base = widget.media;
    if (base == null) return;

    for (final m in MediaRepository().getAllMedias()) {
      if (m.naturalKey == base.naturalKey) {
        _mediaBySymbol.putIfAbsent(m.mepsLanguageSymbol.toString(), () => m);
      }
    }
  }

  /// Retrouve (ou crée une seule fois) le média correspondant à la langue [lank].
  Media? _resolveMedia(String lank, String title) {
    final base = widget.media;
    if (base == null) return null;

    final existing = _mediaBySymbol[lank];
    if (existing != null) return existing;
    final mepsLanguage = MepsLanguages.fromSymbol(lank);
    if (mepsLanguage == null) return null;

    final primaryCategoryKey = base.primaryCategoryKey.replaceAll('${base.mepsLanguageSymbol}-', '$lank-');

    final Media media = base is Video
        ? Video(
            naturalKey: base.naturalKey,
            mepsLanguage: mepsLanguage,
            keySymbol: base.keySymbol,
            documentId: base.documentId,
            issueTagNumber: base.issueTagNumber,
            title: title,
            primaryCategoryKey: primaryCategoryKey,
            track: base.track,
            bookNumber: base.bookNumber,
          )
        : Audio(
            naturalKey: base.naturalKey,
            mepsLanguage: mepsLanguage,
            keySymbol: base.keySymbol,
            documentId: base.documentId,
            issueTagNumber: base.issueTagNumber,
            track: base.track,
            primaryCategoryKey: primaryCategoryKey,
            title: title,
            bookNumber: base.bookNumber,
          );

    MediaRepository().addMedia(media);
    _mediaBySymbol[lank] = media;
    return media;
  }

  /// Icônes de droite (téléchargement / annulation / favori) + barre de progression.
  List<Widget> _mediaTrailing(Media media) {
    return [
      ValueListenableBuilder<bool>(
        valueListenable: media.isDownloadingNotifier,
        builder: (context, isDownloading, _) {
          if (isDownloading) {
            return PositionedDirectional(
              top: 5,
              end: 5,
              height: 40,
              child: IconButton(
                padding: EdgeInsets.zero,
                onPressed: () => media.cancelDownload(context),
                icon: const Icon(JwIcons.x, color: AppColors.greyC0C0C0),
              ),
            );
          }

          return ValueListenableBuilder<bool>(
            valueListenable: media.isDownloadedNotifier,
            builder: (context, isDownloaded, _) {
              if (!isDownloaded || media.hasUpdate()) {
                return PositionedDirectional(
                  end: 5,
                  top: 0,
                  bottom: 0,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      if (media.hasUpdate()) {
                        //media.update(context);
                      } else {
                        final renderBox = context.findRenderObject() as RenderBox;
                        final tapPosition =
                            renderBox.localToGlobal(Offset.zero) + renderBox.size.center(Offset.zero);
                        media.download(context, tapPosition: tapPosition);
                      }
                    },
                    icon: Icon(
                      media.hasUpdate() ? JwIcons.arrows_circular : JwIcons.cloud_arrow_down,
                      size: media.hasUpdate() ? 20 : 24,
                      color: AppColors.greyC0C0C0,
                    ),
                  ),
                );
              }

              return ValueListenableBuilder<bool>(
                valueListenable: media.isFavoriteNotifier,
                builder: (context, isFavorite, _) {
                  if (!isFavorite) return const SizedBox.shrink();
                  return const PositionedDirectional(
                    end: 7,
                    top: 0,
                    bottom: 0,
                    child: Icon(JwIcons.star, color: AppColors.greyC0C0C0),
                  );
                },
              );
            },
          );
        },
      ),
      _buildProgressBar(media),
    ];
  }

  Widget _buildProgressBar(Media media) {
    return ValueListenableBuilder<bool>(
      valueListenable: media.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        if (!isDownloading) return const SizedBox.shrink();
        return PositionedDirectional(
          bottom: 0,
          end: 0,
          start: 10,
          height: 2,
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: media.progressNotifier,
              builder: (context, progress, _) {
                return LinearProgressIndicator(
                  value: progress == -1 ? null : progress,
                  valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                  backgroundColor: AppColors.greyC0C0C0,
                  minHeight: 2,
                );
              },
            ),
          ),
        );
      },
    );
  }
}