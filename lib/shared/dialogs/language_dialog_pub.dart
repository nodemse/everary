import 'package:material_ui/material_ui.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/pub_collections_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialog_common.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

/// Contenu du dialogue (affiché via showLanguagePubDialog dans language_dialogs.dart).
/// Se ferme avec `Navigator.pop(publication)` une fois la publication choisie/téléchargée.
class LanguagesPubDialogContent extends StatefulWidget {
  final Publication? publication;
  final int? mepsDocumentId;
  final int? bookNumber;
  final int? datedInt;

  /// Repli (article JW.ORG) : langues lues dans la liste « LIRE EN » de la page, utilisées
  /// quand le catalogue n'en trouve aucune. Le choix est transmis à [onArticleLanguageSelected].
  final List<WolOtherLanguage> articleLanguages;
  final void Function(WolOtherLanguage language)? onArticleLanguageSelected;

  const LanguagesPubDialogContent({
    super.key,
    required this.publication,
    this.mepsDocumentId,
    this.bookNumber,
    this.datedInt,
    this.articleLanguages = const [],
    this.onArticleLanguageSelected,
  });

  @override
  State<LanguagesPubDialogContent> createState() => _LanguagesPubDialogContentState();
}

class _LanguagesPubDialogContentState extends State<LanguagesPubDialogContent>
    with LanguageSearchMixin<LanguagesPubDialogContent> {
  String? selectedLanguage;
  String? selectedSymbol;
  int? selectedIssueTagNumber;

  /// Toutes les entrées, déjà triées (recommandées → téléchargées (bible) → nom → année).
  /// Chaque entrée porte des champs précalculés : _search, _sort, _year, _rec, _dl.
  List<Map<String, dynamic>> _allLanguagesList = [];
  List<Map<String, dynamic>> _filteredLanguagesList = [];
  Set<int> _recommendedLanguageMepsIds = {};

  /// Noms de langues dans la langue de l'application.
  Map<int, String> _names = {};

  /// Index "symbole|keySymbol|issue" -> Publication.
  /// Remplace un firstWhereOrNull sur toutes les publications, pour chaque ligne et chaque rebuild.
  final Map<String, Publication> _pubIndex = {};

  // Publication en cours de téléchargement
  Publication? _publication;

  bool get _isBibleMode => widget.publication == null;

  @override
  void initState() {
    super.initState();
    selectedLanguage = widget.publication?.mepsLanguage.symbol;
    selectedSymbol = widget.publication?.keySymbol;
    selectedIssueTagNumber = widget.publication?.issueTagNumber;

    if (selectedLanguage == null && selectedSymbol == null && selectedIssueTagNumber == null) {
      final bible = PublicationRepository().getLookUpBible();
      if (bible != null) {
        selectedLanguage = bible.mepsLanguage.symbol;
        selectedSymbol = bible.keySymbol;
        selectedIssueTagNumber = bible.issueTagNumber;
      }
    }

    runInitialLoad(_fetchLanguagesData);
  }

  // ---------------------------------------------------------------------------
  // Publications (index)
  // ---------------------------------------------------------------------------

  String _pubKey(String symbol, String keySymbol, int issue) => '$symbol|$keySymbol|$issue';

  void _rebuildPubIndex() {
    _pubIndex.clear();
    for (final p in PublicationRepository().getAllPublications()) {
      _pubIndex.putIfAbsent(
        _pubKey(p.mepsLanguage.symbol, p.keySymbol, p.issueTagNumber),
        () => p,
      );
    }
  }

  Publication? _findPub(Map<String, dynamic> language) => _pubIndex[_pubKey(
        language['LanguageSymbol'] as String,
        language['KeySymbol'] as String,
        (language['IssueTagNumber'] as int?) ?? 0,
      )];

  // ---------------------------------------------------------------------------
  // Données
  // ---------------------------------------------------------------------------

  /// Entrée de liste : données de la publication + champs de langue + valeurs
  /// précalculées une fois pour toutes pour filtrer / trier.
  Map<String, dynamic> _entry(MepsLanguage l, Map<String, dynamic> data) {
    final name = l.localizedName(_names);
    return {
      ...data,
      'MepsLanguageId': l.languageId,
      'LanguageSymbol': l.symbol,
      'LanguageName': name,
      'VernacularName': l.vernacular,
      '_search': LanguageSearchEntry.forLanguage(l, name),
      '_sort': normalize(name),
      '_year': int.tryParse(data['Year']?.toString() ?? '0') ?? 0,
    };
  }

  void _addOfflineIfMissing(
    List<Map<String, dynamic>> list,
    Publication pub, {
    bool withIssueTitle = false,
    bool perSymbol = false,
  }) {
    // Une ligne par langue, sauf pour la liste des Bibles : plusieurs Bibles d'une même langue
    // (ex. une publication importée, absente du catalogue, à côté de la Bible d'étude) ont chacune leur ligne.
    if (list.any((l) =>
        l['MepsLanguageId'] == pub.mepsLanguage.languageId &&
        (!perSymbol ||
            (l['KeySymbol'] == pub.keySymbol && ((l['IssueTagNumber'] as int?) ?? 0) == pub.issueTagNumber)))) {
      return;
    }

    list.add(_entry(pub.mepsLanguage, {
      'KeySymbol': pub.keySymbol,
      'Year': pub.year,
      'IssueTagNumber': pub.issueTagNumber,
      if (withIssueTitle) 'IssueTitle': pub.issueTitle.isEmpty ? null : pub.issueTitle,
      'ShortTitle': pub.shortTitle,
      'Title': pub.title,
    }));
  }

  Future<void> _fetchLanguagesData() async {
    final Database db = CatalogDatabase().database;

    // L'historique et les noms de langues sont indépendants de la requête principale
    final historyFuture = HistoryDatabase().getMostUsedLanguages();
    final namesFuture = LanguageNameService.appNames();

    // 1. Construction dynamique des clauses SQL
    final List<dynamic> queryArgs = [];
    String joins = '';
    String whereClauses = 'WHERE 1=1';

    if (widget.mepsDocumentId != null) {
      joins += ' INNER JOIN PublicationDocument ON Publication.Id = PublicationDocument.PublicationId';
      whereClauses += ' AND PublicationDocument.DocumentId = ?';
      queryArgs.add(widget.mepsDocumentId);
    } else if (widget.bookNumber != null) {
      joins += ' INNER JOIN AvailableBibleBook ON Publication.Id = AvailableBibleBook.PublicationId';
      whereClauses += ' AND AvailableBibleBook.Book = ?';
      queryArgs.add(widget.bookNumber);
    } else if (widget.datedInt != null) {
      final date = DateTime.parse(widget.datedInt.toString());
      final formattedDate =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      joins += ' INNER JOIN DatedText ON Publication.Id = DatedText.PublicationId';
      whereClauses += ' AND ? BETWEEN DatedText.Start AND DatedText.End';
      queryArgs.add(formattedDate);
    }

    if (widget.publication != null) {
      whereClauses += ' AND Publication.KeySymbol = ?';
      queryArgs.add(widget.publication!.keySymbol);

      if (widget.publication!.issueTagNumber != 0) {
        whereClauses += ' AND Publication.IssueTagNumber = ?';
        queryArgs.add(widget.publication!.issueTagNumber);
      }
    } else {
      whereClauses += ' AND Publication.PublicationTypeId = ?';
      queryArgs.add(1);
    }

    final String finalQuery = '''
      SELECT 
        Publication.*,
        PublicationAsset.ExpandedSize
      FROM Publication
      INNER JOIN PublicationAsset ON Publication.Id = PublicationAsset.PublicationId  
      $joins
      $whereClauses
      ORDER BY Publication.MepsLanguageId
    ''';

    final response = await db.rawQuery(finalQuery, queryArgs);
    _names = await namesFuture;

    final List<Map<String, dynamic>> languages = [];
    for (final row in response) {
      final mepsLanguage = MepsLanguages.fromId(row['MepsLanguageId'] as int?);
      if (mepsLanguage == null) continue;
      languages.add(_entry(mepsLanguage, Map<String, dynamic>.from(row)));
    }

    // 2. Ajout des publications téléchargées hors ligne
    if (widget.publication != null) {
      if (widget.mepsDocumentId != null) {
        final downloaded = await PubCollectionsDatabase().getDocumentsFromAvailable(widget.mepsDocumentId!);
        for (final pub in downloaded) {
          _addOfflineIfMissing(languages, pub, withIssueTitle: true);
        }
      } else if (widget.bookNumber != null) {
        final downloaded = await PubCollectionsDatabase().getBiblesBookFromAvailable(widget.bookNumber!);
        for (final bible in downloaded) {
          _addOfflineIfMissing(languages, bible);
        }
      } else if (widget.datedInt != null) {
        final downloaded =
            await PubCollectionsDatabase().getDatedTextsFromAvailable(widget.datedInt!, widget.datedInt!);
        for (final datedText in downloaded) {
          _addOfflineIfMissing(languages, datedText);
        }
      } else {
        for (final pub in PublicationRepository().getAllDownloadedPublications()) {
          if (widget.publication!.keySymbol == pub.keySymbol &&
              widget.publication!.issueTagNumber == pub.issueTagNumber) {
            _addOfflineIfMissing(languages, pub, withIssueTitle: true);
          }
        }
      }
    } else {
      for (final bible in PublicationRepository().getAllBibles()) {
        _addOfflineIfMissing(languages, bible, perSymbol: true);
      }
    }

    // Aucune langue dans le catalogue : on utilise celles proposées par l'article JW.ORG
    if (languages.isEmpty) {
      for (final article in widget.articleLanguages) {
        final mepsLanguage = MepsLanguages.fromSymbol(article.symbol);
        if (mepsLanguage == null) continue;
        languages.add(_entry(mepsLanguage, {'KeySymbol': '', '_article': article}));
      }
    }

    // 3. Recommandations
    int? selectedId;
    for (final l in languages) {
      if (l['LanguageSymbol'] == selectedLanguage) {
        selectedId = l['MepsLanguageId'] as int;
        break;
      }
    }
    final recommended = recommendedLanguageIds(await historyFuture, selectedId);

    if (!mounted) return;
    _recommendedLanguageMepsIds = recommended;
    _allLanguagesList = languages;
    _rebuildPubIndex();
    _sortAll();
    applySearchFilter();
  }

  // ---------------------------------------------------------------------------
  // Tri (une fois) / Filtre (à chaque frappe)
  // ---------------------------------------------------------------------------

  /// Vrai si la langue (id MEPS) est la langue sélectionnée sur la page d'accueil.
  bool _isLibraryLanguage(dynamic languageId) =>
      languageId == EverarySettings().libraryLanguage.value.languageId;

  /// Trie toute la liste. Appelé au chargement et quand l'état "téléchargé" change,
  /// plus à chaque frappe ni à chaque rebuild.
  void _sortAll() {
    for (final l in _allLanguagesList) {
      l['_lib'] = _isBibleMode && _isLibraryLanguage(l['MepsLanguageId']);
      // La langue de la page d'accueil est toujours recommandée (donc en haut)
      l['_rec'] = (l['_lib'] as bool) || _recommendedLanguageMepsIds.contains(l['MepsLanguageId']);
      l['_dl'] = _isBibleMode && (_findPub(l)?.isDownloadedNotifier.value ?? false);
    }

    _allLanguagesList.sort((a, b) {
      // Bible : langue de la page d'accueil tout en haut
      final aLib = a['_lib'] as bool;
      final bLib = b['_lib'] as bool;
      if (aLib != bLib) return aLib ? -1 : 1;

      final aRec = a['_rec'] as bool;
      final bRec = b['_rec'] as bool;
      if (aRec != bRec) return aRec ? -1 : 1;

      // Bible : dans les recommandées, téléchargées d'abord
      if (_isBibleMode && aRec) {
        final aDl = a['_dl'] as bool;
        final bDl = b['_dl'] as bool;
        if (aDl != bDl) return aDl ? -1 : 1;
      }

      final nameComparison = (a['_sort'] as String).compareTo(b['_sort'] as String);
      if (nameComparison != 0) return nameComparison;

      // Même langue : l'année la plus récente en haut
      return (b['_year'] as int).compareTo(a['_year'] as int);
    });
  }

  /// Recherche : nom traduit, nom anglais, nom vernaculaire (contient)
  /// et symbole / code IETF / code ISO (commence par).
  @override
  void applySearchFilter() {
    final term = searchTerm;

    final filtered = [
      for (final l in _allLanguagesList)
        if ((l['_search'] as LanguageSearchEntry).matches(term)) l,
    ];

    if (!mounted) return;
    setState(() => _filteredLanguagesList = filtered);
  }

  /// À appeler après un téléchargement / une suppression faits depuis le dialogue.
  void _refreshAfterDownloadChange() {
    if (!mounted) return;
    _rebuildPubIndex();
    _sortAll();
    applySearchFilter();
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final list = _filteredLanguagesList;

    return LanguageDialogScaffold(
      isLoading: isLoading,
      searchController: searchController,
      resultCount: list.length,
      itemCount: list.length,
      itemBuilder: (context, index) {
        final languageData = list[index];
        final isRec = languageData['_rec'] as bool;
        final isDownloaded = languageData['_dl'] as bool;
        final prev = index > 0 ? list[index - 1] : null;
        final prevRec = prev?['_rec'] as bool? ?? false;
        final prevDl = prev?['_dl'] as bool? ?? false;

        final showRecommendedHeader = isRec && (index == 0 || !prevRec);
        final showOtherLanguagesHeader = !isRec && (index == 0 || prevRec);

        // Bible : sous-sections dans les recommandées
        bool showDownloadedHeader = false;
        bool showAvailableHeader = false;
        if (_isBibleMode && isRec) {
          if (isDownloaded) {
            showDownloadedHeader = showRecommendedHeader || (index > 0 && !prevDl && prevRec);
          } else {
            showAvailableHeader = index == 0 ? true : (prevRec && prevDl);
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showRecommendedHeader && (!_isBibleMode || isDownloaded))
              LanguageSectionHeader(i18n().label_languages_recommended, top: 5, bottom: 5),
            if (showDownloadedHeader) const LanguageSubHeader('Téléchargés'),
            if (showAvailableHeader) const LanguageSubHeader('Autres bibles disponibles'),
            if (showOtherLanguagesHeader)
              LanguageSectionHeader(i18n().label_languages_more, top: 10, bottom: 8),
            _buildLanguageItem(context, languageData),
          ],
        );
      },
    );
  }

  Widget _buildLanguageItem(BuildContext context, Map<String, dynamic> languageData) {
    // Langue issue de la liste de l'article : simple ligne, ouverture de l'article dans cette langue
    final article = languageData['_article'] as WolOtherLanguage?;
    if (article != null) {
      return LanguageTile(
        title: languageData['LanguageName'] ?? '',
        isSelected: false,
        onTap: () {
          Navigator.of(context).pop();
          widget.onArticleLanguageSelected?.call(article);
        },
      );
    }

    final String languageSymbol = languageData['LanguageSymbol'];
    final String keySymbol = languageData['KeySymbol'];
    final int issueTagNumber = languageData['IssueTagNumber'] ?? 0;

    Publication? publication = _findPub(languageData);

    final bool isDownloading = _publication != null &&
        _publication?.mepsLanguage.symbol == languageSymbol &&
        _publication?.keySymbol == keySymbol &&
        _publication?.issueTagNumber == issueTagNumber;

    final bool isSelected = languageSymbol == selectedLanguage &&
        keySymbol == selectedSymbol &&
        issueTagNumber == selectedIssueTagNumber;

    // download == false : clic sur la ligne -> ouverture en ligne (rien n'est téléchargé)
    // download == true  : clic sur le nuage -> téléchargement
    Future<void> select({bool download = false}) async {
      setState(() {
        selectedLanguage = languageSymbol;
        selectedSymbol = keySymbol;
        selectedIssueTagNumber = issueTagNumber;
      });

      publication ??= await CatalogDatabase().searchPub(keySymbol, issueTagNumber, languageSymbol);
      if (!mounted) return;
      await _handlePublicationSelection(publication, download: download);
    }

    final bool notDownloaded = publication == null || publication?.isDownloadedNotifier.value == false;

    return LanguageTile(
      title: languageData['LanguageName'] ?? '',
      subtitle: (languageData['IssueTitle'] ?? languageData['ShortTitle'] ?? '').toString(),
      caption: widget.publication == null ? '${languageData['Year']} - ${languageData['KeySymbol']}' : null,
      isSelected: isSelected,
      onTap: () => select(),
      overlays: [
        // Menu "..." (publication déjà téléchargée)
        if (publication?.isDownloadedNotifier.value == true)
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: 0,
            child: PopupMenuButton(
              useRootNavigator: true,
              icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, AppColors.greyC0C0C0)),
              itemBuilder: (context) => [
                AppPopupMenuItem(
                  onTap: () async {
                    final pub = await CatalogDatabase().searchPub(keySymbol, issueTagNumber, languageSymbol);
                    if (pub == null || !context.mounted) return;
                    showPublicationShareDialog(context, pub);
                  },
                  child: Row(
                    children: [
                      const Icon(JwIcons.share),
                      const SizedBox(width: AppSpacing.s8),
                      Text(i18n().action_share),
                    ],
                  ),
                ),
                AppPopupMenuItem(
                  onTap: () async {
                    publication ??= await CatalogDatabase().searchPub(keySymbol, issueTagNumber, languageSymbol);
                    final pub = publication;
                    if (pub == null) return;

                    if (pub.isDownloadedNotifier.value) {
                      await pub.remove();
                    } else {
                      if (mounted) setState(() => _publication = pub);
                      if (!context.mounted) return;
                      await pub.download(context);
                    }

                    if (mounted) setState(() => _publication = null);
                    _refreshAfterDownloadChange();
                  },
                  child: Row(
                    children: [
                      Icon(
                        publication?.isDownloadedNotifier.value == true ? JwIcons.trash : JwIcons.cloud_arrow_down,
                      ),
                      const SizedBox(width: AppSpacing.s8),
                      Text(
                        publication?.isDownloadedNotifier.value == true
                            ? i18n().action_delete
                            : i18n().action_download,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Bouton télécharger / annuler
        if (notDownloaded)
          PositionedDirectional(
            end: 0,
            top: widget.publication == null
                ? 8
                : isDownloading
                    ? 5
                    : 0,
            bottom: isDownloading ? 0 : null,
            child: IconButton(
              icon: Icon(
                isDownloading ? JwIcons.x : JwIcons.cloud_arrow_down,
                color: AppColors.greyC0C0C0,
              ),
              onPressed: () async {
                if (isDownloading) {
                  if (_publication != null) {
                    _publication!.cancelDownload();
                    setState(() => _publication = null);
                  }
                } else {
                  await select(download: true);
                }
              },
            ),
          ),

        // Taille du fichier
        if (notDownloaded && languageData['ExpandedSize'] != null && !isDownloading)
          PositionedDirectional(
            end: 5,
            bottom: 0,
            child: Text(
              formatFileSize(languageData['ExpandedSize'] ?? 0),
              style: TextStyle(
                color: AppColors.greyC0C0C0,
                fontSize: widget.publication == null ? 14 : 12,
              ),
            ),
          ),

        // Barre de progression
        if (isDownloading)
          PositionedDirectional(
            start: 10,
            end: 35,
            bottom: widget.publication == null ? -1 : 0,
            child: _buildProgressBar(),
          ),
      ],
    );
  }

  Future<void> _handlePublicationSelection(
    Publication? publication, {
    bool download = false,
  }) async {
    if (publication == null) return;

    // Déjà téléchargée, ou simple clic sur la ligne (lecture en ligne) : on ferme avec la publication.
    // L'appelant l'ouvre depuis le téléchargement si elle l'est, sinon en ligne dans cette langue.
    if (publication.isDownloadedNotifier.value || !download) {
      Navigator.of(context).pop(publication);
      return;
    }

    setState(() => _publication = publication);

    try {
      // true si succès, false si annulé/échec
      final bool success = await publication.download(context);

      // On ferme SEULEMENT si le téléchargement a réussi
      if (success && mounted) {
        Navigator.of(context).pop(publication);
      }
    } catch (error) {
      if (mounted) {
        showBottomMessage('Erreur lors du téléchargement: $error');
      }
    } finally {
      if (mounted) setState(() => _publication = null);
    }
  }

  Widget _buildProgressBar() {
    final pub = _publication;
    if (pub == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s10),
      child: RepaintBoundary(
        child: ValueListenableBuilder<double>(
          valueListenable: pub.progressNotifier,
          builder: (context, progress, _) {
            return LinearProgressIndicator(
              value: progress == -1 ? null : progress,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
              minHeight: 2,
            );
          },
        ),
      ),
    );
  }
}