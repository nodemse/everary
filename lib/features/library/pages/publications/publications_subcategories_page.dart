import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/features/library/pages/publications/convention_items_page.dart';
import 'package:everary/features/library/pages/publications/publications_items_page.dart';
import 'package:everary/features/library/widgets/responsive_categories_wrap_layout.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/i18n/localization.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Élément léger, entièrement pré-calculé (le libellé est déjà formaté).
class _SubItem {
  final int number;
  final String label;
  final List<Publication> publications;
  final List<String> medias;

  const _SubItem({
    required this.number,
    required this.label,
    this.publications = const [],
    this.medias = const [],
  });
}

class PublicationSubcategoriesPage extends StatefulWidget {
  final PublicationCategory category;

  const PublicationSubcategoriesPage({super.key, required this.category});

  @override
  State<PublicationSubcategoriesPage> createState() => _PublicationSubcategoriesPageState();
}

class _PublicationSubcategoriesPageState extends State<PublicationSubcategoriesPage> {
  List<_SubItem> _items = const [];
  String _title = '';
  bool _isLoading = true;
  MepsLanguage _language = EverarySettings().libraryLanguage.value;

  // Anti-course : seule la dernière requête de chargement est appliquée
  int _loadId = 0;

  // Cache des tuiles : reconstruites uniquement si les données ou le thème changent
  List<Widget>? _tiles;
  bool? _tilesDark;

  bool get _isConvention => widget.category.type == 'Convention';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({Map<String, dynamic>? mepsLanguageJson}) async {
    final int loadId = ++_loadId;
    final MepsLanguage language = mepsLanguageJson != null
        ? MepsLanguages.fromJson(mepsLanguageJson) ?? EverarySettings().libraryLanguage.value
        : EverarySettings().libraryLanguage.value;
    final Locale locale = language.getSafeLocale();

    // Titre + données (+ localisation pour les assemblées) en parallèle
    final Future<String> titleFuture = widget.category.getNameAsync(locale);
    final Future<List<_SubItem>> itemsFuture = _isConvention ? _buildDays(language, locale) : _buildYears(language, locale);

    final String title = await titleFuture;
    final List<_SubItem> items = await itemsFuture;
    if (!mounted || loadId != _loadId) return;

    setState(() {
      _isLoading = false;
      _language = language;
      _title = title;
      _items = items;
      _tiles = null; // invalide le cache
    });
  }

  Future<List<_SubItem>> _buildYears(MepsLanguage language, Locale locale) async {
    final years = await CatalogDatabase().getItemsYearInCategory(widget.category.id, mepsLanguageId: language.languageId);

    return years.map((y) {
      final int year = y['Year'];
      return _SubItem(number: year, label: formatYear(year, localeCode: locale));
    }).toList(growable: false);
  }

  Future<List<_SubItem>> _buildDays(MepsLanguage language, Locale locale) async {
    // Les 3 sources sont indépendantes : on les charge en parallèle
    // Futures lancées ensemble (donc en parallèle), puis attendues avec leur type exact
    final Future<List<Publication>> pubsFuture = CatalogDatabase().fetchPubsFromConventionsDays(language);
    final Future<List<MediaCategory>> categoriesFuture = MediatorDatabase().loadConventionDaysCategories(language.symbol);
    final Future<AppLocalizations> locFuture = i18nLocale(locale);

    final List<Publication> pubs = await pubsFuture;
    final List<MediaCategory> categories = await categoriesFuture;
    final AppLocalizations loc = await locFuture;

    final List<_SubItem> days = [];
    for (int i = 1; i <= 3; i++) {
      final String key = 'ConvDay$i';
      final MediaCategory? category = categories.firstWhereOrNull((e) => e.key == key);
      final dayPubs = pubs.where((p) => p.conventionReleaseDayNumber == i).toList(growable: false);

      if (dayPubs.isNotEmpty || category != null) {
        days.add(_SubItem(
          number: i,
          label: loc.label_convention_day(formatNumber(i, localeCode: locale.languageCode)),
          publications: dayPubs,
          medias: category?.mediaIds ?? const <String>[],
        ));
      }
    }
    return days;
  }

  void _openItem(_SubItem item) {
    if (_isConvention) {
      showPage(ConventionItemsView(
        category: widget.category,
        mepsLanguage: _language,
        indexDay: item.number,
        publications: item.publications,
        medias: item.medias,
        title: item.label,
      ));
    } else {
      showPage(PublicationsItemsPage(
        category: widget.category,
        mepsLanguage: _language,
        year: item.number,
      ));
    }
  }

  List<Widget> _getTiles(bool isDark) {
    if (_tiles != null && _tilesDark == isDark) return _tiles!;

    final Color background = isDark ? AppColors.grey292929 : AppColors.white;
    final Color textColor = isDark ? AppColors.white : Colors.grey[800]!;
    final IconData icon = widget.category.icon;

    _tilesDark = isDark;
    _tiles = _items
        .map((item) => _CategoryTile(
              key: ValueKey('${item.number}_${_language.symbol}'),
              icon: icon,
              label: item.label,
              background: background,
              textColor: textColor,
              onTap: () => _openItem(item),
            ))
        .toList(growable: false);
    return _tiles!;
  }

  void _onLanguagePressed(BuildContext context) {
    showLanguageDialog(
      context,
      firstSelectedLanguage: _language.symbol,
      type: _isConvention ? 'library' : 'publication',
    ).then((language) {
      if (language != null) _load(mepsLanguageJson: language);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return AppPage(
      appBar: MainAppBar(
        title: _title,
        subTitleWidget: Text(
          _language.vernacularName ?? _language.englishName ?? '',
          style: context.appStyles.appBarSubTitle,
        ),
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.language),
            onPressed: _onLanguagePressed,
          ),
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: i18n().action_history,
            onPressed: (anchorContext) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: _isLoading
          ? getLoadingWidget(Theme.of(context).primaryColor)
          : ResponsiveCategoriesWrapLayout(
              textDirection: _language.isRtl ? TextDirection.rtl : TextDirection.ltr,
              children: _getTiles(isDark),
            ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color textColor;
  final VoidCallback onTap;

  const _CategoryTile({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Nouveau design : même carte arrondie que la page des catégories de publications
    final bool jw = EverarySettings().isNewDesign;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: jw ? (isDark ? AppColors.grey282828 : AppColors.white) : background,
      shape: jw
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              side: BorderSide(color: isDark ? AppColors.grey4F4F4F : AppColors.greyC0C0C0, width: 0.5),
            )
          : null,
      clipBehavior: jw ? Clip.antiAlias : Clip.none,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20),
          child: Row(
            children: [
              Icon(icon, size: 38.0, color: jw ? Theme.of(context).primaryColor : textColor),
              SizedBox(width: jw ? 18.0 : 25.0),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: textColor, fontWeight: jw ? FontWeight.w500 : null),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
