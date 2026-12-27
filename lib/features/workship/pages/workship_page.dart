import 'package:everary/features/predication/pages/territory_page.dart';
import 'package:everary/app/services/congregation/congregation_service.dart';
import 'package:collection/collection.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/features/workship/pages/assignments_page.dart';
import 'package:everary/features/study/meeting_prep_card.dart';
import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:everary/shared/widgets/document_tile.dart';

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/congregation.dart';
import 'package:everary/data/repositories/person_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/document/controllers/documents_manager.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/features/workship/pages/attendants_page.dart';
import 'package:everary/features/workship/pages/brothers_and_sisters_page.dart';
import 'package:everary/features/workship/pages/congregations_page.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/features/widgets/services/home_widget_sync.dart';
import 'package:everary/features/jwhub/jwhub_page.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class WorkShipPage extends StatefulWidget {
  const WorkShipPage({super.key});

  @override
  WorkShipPageState createState() => WorkShipPageState();
}

class WorkShipPageState extends State<WorkShipPage> with TickerProviderStateMixin {
  final _congregationValue = ValueNotifier<Congregation?>(null);
  /// false tant que l'assemblée n'est pas lue (squelette) ; la valeur reste null sans assemblée.
  final _congregationLoaded = ValueNotifier<bool>(false);
  final _dateOfMeetingValue = ValueNotifier(DateTime.now());

  bool _isOtherPublicationsToggle = true;

  bool _isCircuitCoToggle = true;
  bool _isCircuitBrToggle = true;
  bool _isConventionToggle = true;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);
    debugForceSkeletons.addListener(_onDebugSkeletons);

    // Changer de congrégation change la prochaine réunion affichée par le widget
    _congregationValue.addListener(_syncMeetingWidget);
    // Connexion / déconnexion de JW Hub : l'assemblée affichée peut en dépendre
    JwHubService.instance.addListener(fetchFirstCongregation);

    fetchFirstCongregation();

    // On charche les réunions pour les afficher
    refreshMeetingsPubs(pubs: [
      if (AppDataService().midweekMeetingPub.value != null) AppDataService().midweekMeetingPub.value!,
      if (AppDataService().weekendMeetingPub.value != null) AppDataService().weekendMeetingPub.value!,
    ]).then((_) {
       // On charge les discours publics
      refreshPublicTalks();

      // On charge les assemblées
      CatalogDatabase().fetchAssemblyPublications(EverarySettings().workshipLanguage.value);
    }); 
  }

  void _onDebugSkeletons() {
    if (mounted) setState(() {});
  }

  void _syncMeetingWidget() => HomeWidgetSync().syncMeeting();

  @override
  void dispose() {
    _congregationValue.removeListener(_syncMeetingWidget);
    JwHubService.instance.removeListener(fetchFirstCongregation);
    debugForceSkeletons.removeListener(_onDebugSkeletons);
    _tabController.dispose();
    super.dispose();
  }

  /// Semaine affichée.
  DateTime get selectedDate => _dateOfMeetingValue.value;

  Future<void> goToTheMeetingsTab() async {
    setState(() {
       _tabController.animateTo(0);
       _dateOfMeetingValue.value = DateTime.now();
      _isOtherPublicationsToggle = true;
      _isCircuitCoToggle = true;
      _isCircuitBrToggle = true;
      _isConventionToggle = true;
    });

    fetchFirstCongregation();
    List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(EverarySettings().workshipLanguage.value, date: _dateOfMeetingValue.value);

    refreshMeetingsPubs(pubs: dayPubs);
  }

  Future<void> fetchFirstCongregation() async {
    final congregation = await CongregationService.getMine();
    if (!mounted) return;
    if (congregation.isEmpty) {
      // Compte JW Hub déconnecté : son assemblée ne reste pas affichée
      _congregationValue.value = null;
      _congregationLoaded.value = true;
      return;
    }
    // Par défaut : « mon assemblée » (choisie dans mon profil), sinon la première enregistrée
    Congregation? mine;
    try {
      final me = await PersonRepository().getOrCreateMePerson();
      if (me.congregationId != null) {
        // NB : getCongregationsRaw() ne renvoie pas la colonne Guid → on lit la table directement
        final rows = await UserdataDatabase().database.query(
          'Congregation',
          columns: ['CongregationId', 'Guid'],
          where: 'CongregationId = ?',
          whereArgs: [me.congregationId],
          limit: 1,
        );
        if (rows.isNotEmpty) {
          mine = congregation.where((c) => c.guid == rows.first['Guid']).firstOrNull;
        }
      }
    } catch (_) {}
    _congregationValue.value = mine ?? congregation.firstOrNull;
    _congregationLoaded.value = true;
  }

  // Afficher un menu qui me propose de choisir toutes les congrégations
  void showCongregationsMenu(Offset tapPosition) async {
    // 1. Récupérer la liste des congrégations
    final congregations = await CongregationService.getMine();
    if (congregations.isEmpty || !mounted) return;

    // 2. Afficher le menu flottant
    final selected = await showMenu<Congregation>(
      context: context,
      position: RelativeRect.fromLTRB(
        tapPosition.dx,
        tapPosition.dy,
        tapPosition.dx,
        tapPosition.dy,
      ),
      items: congregations.map((cong) {
        return AppPopupMenuItem<Congregation>(
          value: cong,
          child: Row(
            children: [
              Icon(
                JwIcons.kingdom_hall, 
                color: _congregationValue.value?.guid == cong.guid ? Theme.of(context).primaryColor : Colors.grey
              ),
              const SizedBox(width: AppSpacing.s10),
              Text(cong.name),
            ],
          ),
        );
      }).toList(),
    );

    // 3. Mettre à jour la congrégation sélectionnée
    if (selected != null) {
      _congregationValue.value = selected;
    }
  }

  void refreshSelectedDay(DateTime selectedDay) {
    _dateOfMeetingValue.value = selectedDay;
  }

  void clearCongregation() {
    _congregationValue.value = null;
  }

  int getWeekOfYear(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final daysPassed = date.difference(firstDayOfYear).inDays;
    return (daysPassed / 7).ceil();
  }

  /// Vrai si [date] tombe le jour du Mémorial (date fournie par l'API).
  bool _isMemorialDay(DateTime date) {
    final DateTime? memorial = AppConfigService().memorialDate(date.year);
    return memorial != null && memorial.year == date.year && memorial.month == date.month && memorial.day == date.day;
  }

  /// Date du Mémorial si elle tombe dans la semaine (lundi → dimanche) de [date], sinon null.
  DateTime? _memorialInWeek(DateTime date) {
    final DateTime monday = DateTime(date.year, date.month, date.day).subtract(Duration(days: date.weekday - 1));
    for (int i = 0; i < 7; i++) {
      final DateTime day = DateTime(monday.year, monday.month, monday.day + i);
      if (_isMemorialDay(day)) return day;
    }
    return null;
  }

  String formatWeekRange(DateTime date) {
    // Utilisation de la locale sécurisée (gère le fallback pour 'ay', etc.)
    final String locale = getSafeLocale();

    // Fonction pour normaliser une date en supprimant l'heure
    DateTime normalize(DateTime d) => DateTime(d.year, d.month, d.day);

    // Normalisation de la date reçue
    DateTime normalizedDate = normalize(date);

    // Déterminer la semaine associée à "date" (Lundi au Dimanche)
    DateTime firstDayOfWeek = normalize(
        normalizedDate.subtract(Duration(days: normalizedDate.weekday - 1)));
    DateTime lastDayOfWeek = normalize(
        firstDayOfWeek.add(const Duration(days: 6)));

    // Déterminer le début de la semaine actuelle pour la comparaison
    final now = DateTime.now();
    DateTime currentWeekStart = normalize(
        now.subtract(Duration(days: now.weekday - 1)));

    // Formatage jours et mois avec la locale sécurisée
    String day1 = DateFormat('d', locale).format(firstDayOfWeek);
    String day2 = DateFormat('d', locale).format(lastDayOfWeek);
    String month1 = DateFormat('MMMM', locale).format(firstDayOfWeek);
    String month2 = DateFormat('MMMM', locale).format(lastDayOfWeek);

    // Texte formaté via i18n
    String base = month1 == month2
        ? i18n().label_date_range_one_month(day1, day2, month1)
        : i18n().label_date_range_two_months(day1, day2, month1, month2);

    // Vérification : est-ce la semaine actuelle ?
    // Si le lundi de la date choisie est le même que le lundi d'aujourd'hui
    bool isThisWeek = firstDayOfWeek.isAtSameMomentAs(currentWeekStart);

    // Ajout du label "Cette semaine"
    if (isThisWeek) {
      return "$base • ${i18n().labels_this_week}";
    }

    return base;
  }

  void _showPublicTalksDialog() async {
  DocumentsManager documentsManager;

  if (AppDataService().publicTalkPub.value!.documentsManager != null) {
    documentsManager = AppDataService().publicTalkPub.value!.documentsManager!;
  } else {
    documentsManager = DocumentsManager(publication: AppDataService().publicTalkPub.value!);
    await documentsManager.initializeDatabaseAndData();
  }

  final TextEditingController searchController = TextEditingController();
  List<Document> filteredDocuments = List.from(documentsManager.documents);

  final Document? result = await showAppDialog<Document>(
    context: context,
    titleText: i18n().action_public_talk_choose,
    maxWidth: kMaxDialogWidth,
    content: StatefulBuilder(
      builder: (context, localSetState) {
        bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
        final Color dividerColor = isDarkMode ? AppColors.black : AppColors.greyF1F1F1;
        final Color hintColor = isDarkMode ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
        
        // Récupère la hauteur de l'écran pour occuper la grande majorité de la vue
        final double screenHeight = MediaQuery.of(context).size.height;

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: screenHeight * 0.75, // Le dialogue prend jusqu'à 75% de la hauteur de l'écran
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Barre de recherche
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10, vertical: AppSpacing.s8),
                child: Row(
                  children: [
                    const Icon(JwIcons.magnifying_glass, color: AppColors.greyC0C0C0),
                    const SizedBox(width: AppSpacing.s16),
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        autocorrect: false,
                        enableSuggestions: false,
                        keyboardType: TextInputType.text,
                        decoration: InputDecoration(
                          hintText: i18n().action_search,
                          hintStyle: TextStyle(color: hintColor, fontSize: 16),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                        onChanged: (value) {
                          localSetState(() {
                            filteredDocuments = documentsManager.documents.where((document) {
                              return document.title.toLowerCase().contains(value.toLowerCase());
                            }).toList();
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),

              Divider(color: dividerColor),

              // Liste des documents scrollable qui s'adapte à l'espace
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  separatorBuilder: (context, index) => Divider(color: dividerColor, height: 0),
                  itemCount: filteredDocuments.length,
                  itemBuilder: (context, index) {
                    final doc = filteredDocuments[index];
                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        title: Text(
                          doc.title,
                          style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppColors.linkBlueDark
                                : AppColors.linkBlueLight,
                            fontSize: 16.0,
                            height: 1.2,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context, doc);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
    ],
  );

  if (result != null) {
    AppDataService().selectedPublicTalk.value = result;
  }
}

  @override
  Widget build(BuildContext context) {
    final double contentpadding = AppDimensions.getContentPadding();
    final double menuItemHeight = AppDimensions.menuItemHeight();

    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. Définition du TabBar unique
    final TabBar tabBarWidget = TabBar(
      controller: _tabController,
      tabAlignment: TabAlignment.start,
      isScrollable: true,
      onTap: (index) {
        setState(() {}); // Force la reconstruction pour changer le contenu du CustomScrollView
      },
      tabs: [
        Tab(text: i18n().navigation_workship_meetings),
        Tab(text: i18n().navigation_workship_conventions),
      ],
      dividerHeight: 1,
      dividerColor: AppColors.grey5B5B5B,
    );

    return AppPage(
      appBar: MainAppBar(
        canPop: false,
        title: i18n().navigation_workship,
        subTitleWidget: ValueListenableBuilder(
          valueListenable: EverarySettings().workshipLanguage,
          builder: (context, value, child) {
            return Text(value.vernacularName ?? value.englishName ?? '',
                style: context.appStyles.appBarSubTitle);
          },
        ),
        actions: [
          IconTextButton(
            icon: const Icon(JwIcons.language),
            text: i18n().label_languages_more,
            onPressed: (anchorContext) {
              showLanguageDialog(context,
                  firstSelectedLanguage: EverarySettings().workshipLanguage.value.symbol,
                  type: 'workship').then((language) async {
                if (language != null && language['Symbol'] != EverarySettings().workshipLanguage.value.symbol) {
                  await AppSharedPreferences().setWorkshipLanguage(language);
                  AppDataService().changeWorkshipLanguageAndRefresh();
                }
              });
            },
          ),
          IconTextButton(
            icon: const Icon(JwIcons.calendar_week),
            text: i18n().label_select_a_week,
            onPressed: (anchorContext) async {
              DateTime? selectedDay = await showMonthCalendarDialog(context, _dateOfMeetingValue.value);
              if (selectedDay != null) {
                List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(
                    EverarySettings().workshipLanguage.value,
                    date: selectedDay);
                refreshSelectedDay(selectedDay);
                refreshMeetingsPubs(pubs: dayPubs, date: selectedDay);
              }
            },
          ),
          IconTextButton(
            text: i18n().action_history,
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            onPressed: (anchorContext) => HistoryDatabase().showHistoryDialog(context),
          ),
          IconTextButton(
            text: i18n().action_share,
            icon: const Icon(JwIcons.share),
            onPressed: (anchorContext) {
              final String uri = JwOrgUri.meetings(
                wtlocale: EverarySettings().workshipLanguage.value.symbol,
                date: convertDateTimeToIntDate(_dateOfMeetingValue.value).toString(),
              ).toString();
              showShareDialog(context, title: formatWeekRange(_dateOfMeetingValue.value), link: uri);
            },
          ),
          IconTextButton(
            text: i18n().as_title,
            icon: const Icon(JwIcons.microphone),
            inMenu: true,
            onPressed: (anchorContext) => showPage(const AssignmentsPage()),
          ),
          // Widget écran d'accueil : prochaine réunion (mobile uniquement)
          if (HomeWidgetService().canPin)
            IconTextButton(
              text: i18n().widget_add_to_home,
              icon: const Icon(JwIcons.article),
              onPressed: (anchorContext) async {
                final ok = await HomeWidgetSync().pin(HomeWidgetType.meeting);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(i18n().widget_pin_failed)));
                }
              },
            ),
          IconTextButton(
            text: i18n().action_congregations,
            icon: const Icon(JwIcons.kingdom_hall),
            onPressed: (anchorContext) => showPage(CongregationsPage()),
          ),
          IconTextButton(
            text: i18n().action_meeting_management,
            icon: const Icon(JwIcons.calendar),
            onPressed: (anchorContext) {},
          ),
          IconTextButton(
            text: i18n().action_brothers_and_sisters,
            icon: const Icon(JwIcons.brother_sister),
            onPressed: (anchorContext) => showPage(BrothersAndSistersPage()),
          ),
          IconTextButton(
            text: i18n().action_attendants,
            icon: const Icon(JwIcons.brother),
            onPressed: (anchorContext) {
              showPage(AttendantsPage());
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: JwHubService.instance,
        builder: (context, _) {
          final bool hasAssemblies = JwHubService.instance.events.any((e) => e.isAssembly);
          final int tab = hasAssemblies ? 0 : _tabController.index;
          return CustomScrollView(
        // 2. La clé change selon l'onglet pour mémoriser des positions de scroll différentes
        key: PageStorageKey('workship_tab_scroll_$tab'),
        slivers: [
          // 3. Le TabBar est injecté ici pour qu'il scrolle avec le contenu
          if (!hasAssemblies) SliverToBoxAdapter(
            child: Container(
              color: EveraryThemes.pageBackground(context, isDark ? AppColors.grey121212 : AppColors.white),
              child: tabBarWidget,
            ),
          ),
          
          // 4. Contenu variable selon l'onglet
          SliverPadding(
            padding: EdgeInsets.all(contentpadding),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: kMaxMenuItemWidth),
                  child: tab == 0
                      ? _buildMeetingsTab(context, isDark, menuItemHeight)
                      : _buildAssembliesTab(context, isDark),
                ),
              ),
            ),
          ),
        ],
      );
        },
      ),
    );
  }

  /// --- ONGLET 1 : RÉUNIONS ---
  /// Itinéraire vers la salle du Royaume (position connue, sinon adresse).
  Widget? _directionsButton(Congregation congregation) {
    final address = (congregation.address ?? '').trim();
    final destination = congregation.latitude != null && congregation.longitude != null
        ? '${congregation.latitude},${congregation.longitude}'
        : address;
    if (destination.isEmpty) return null;
    return IconButton(
      tooltip: i18n().congregations_go_there,
      icon: Icon(JwIcons.square_arrow_up_right, color: Theme.of(context).primaryColor),
      onPressed: () => openDirections(destination),
    );
  }

  Widget _buildMeetingsTab(BuildContext context, bool isDark, double menuItemHeight) {
    return ValueListenableBuilder<DateTime>(
      valueListenable: _dateOfMeetingValue,
      builder: (context, weekDate, _) => _buildMeetingsTabContent(context, isDark, menuItemHeight, weekDate),
    );
  }

  Widget _buildMeetingsTabContent(BuildContext context, bool isDark, double menuItemHeight, DateTime weekDate) {
    final DateTime? memorialDay = _memorialInWeek(weekDate);
    final bool hasMemorialMidweek = memorialDay != null && memorialDay.weekday <= DateTime.friday;
    final bool hasMemorialWeekend = memorialDay != null && memorialDay.weekday >= DateTime.saturday;

    return ListenableBuilder(
      listenable: Listenable.merge([PageLayout.worship.changes, JwHubService.instance]),
      builder: (context, _) {
      // Semaine d'assemblée (calendrier JW Hub) : le programme remplace les réunions
      final JwHubEvent? assembly = JwHubService.instance.assemblyInWeekOf(weekDate);

      return Column(
      children: [
        ...PageLayout.worship.arrange({
        'congregation': [ValueListenableBuilder(
          valueListenable: _dateOfMeetingValue,
          builder: (context, dateValue, child) {
            return ListenableBuilder(
              listenable: Listenable.merge([_congregationValue, _congregationLoaded]),
              builder: (context, child) {
                final congregation = _congregationValue.value;
                if (!_congregationLoaded.value) return const _CongregationSkeleton();
                if (congregation == null ||
                    congregation.nextMeeting(dateValue) == null ||
                    JwHubService.instance.assemblyInWeekOf(dateValue) != null) {
                  return const SizedBox.shrink();
                }
                final nextMeeting = congregation.nextMeeting(dateValue)!;
                final nextNextMeeting = congregation.nextNextMeeting(dateValue);
                final date1 = nextMeeting["date"] as DateTime;
                final type = nextMeeting["type"] as String;
                // Semaine du Mémorial : logo pain et vin toute la semaine à la place du logo de réunion
                final icon = _memorialInWeek(dateValue) != null
                    ? JwIcons.wine_bread
                    : (type == "midweek") ? JwIcons.sheep__fill : JwIcons.watchtower__fill;
                final locale = getSafeLocale();

                final dateStr1 = DateFormat("EEEE d MMMM", locale).format(date1);
                final formatData1 = i18n().label_date_next_meeting(
                    dateStr1,
                    DateFormat("HH", locale).format(date1),
                    DateFormat("mm", locale).format(date1));

                String? formatData2;
                if (nextNextMeeting != null) {
                  final date2 = nextNextMeeting["date"] as DateTime;
                  final dateStr2 = DateFormat("EEEE d MMMM", locale).format(date2);
                  formatData2 = i18n().label_date_next_meeting(
                      dateStr2,
                      DateFormat("HH", locale).format(date2),
                      DateFormat("mm", locale).format(date2));
                }

                Offset tapPosition = Offset.zero;

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s15),
                  child: Material(
                    color: Colors.transparent,
                    child: GestureDetector(
                      onTapDown: (details) => tapPosition = details.globalPosition,
                      child: InkWell(
                        onTap: () => showPage(CongregationsPage()),
                        onLongPress: () => showCongregationsMenu(tapPosition),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s5),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(width: AppSpacing.s20),
                              Icon(icon, color: Theme.of(context).primaryColor, size: 50),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(congregation.name,
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B)),
                                    Text(formatData1,
                                        style: TextStyle(
                                            fontSize: 16,
                                            color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B)),
                                    if (formatData2 != null)
                                      Text(formatData2,
                                          style: TextStyle(
                                              fontSize: 16,
                                              color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B)),
                                  ],
                                ),
                              ),
                              SizedBox(width: 50, child: _directionsButton(congregation)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        ],
        // Sélecteur de semaine
        'week': [Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () async {
                DateTime newDate = _dateOfMeetingValue.value.subtract(const Duration(days: 7));
                List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(
                    EverarySettings().workshipLanguage.value,
                    date: newDate);
                refreshSelectedDay(newDate);
                refreshMeetingsPubs(pubs: dayPubs, date: newDate);
              },
              icon: Icon(JwIcons.chevron_left),
            ),
            TextButton(
              onPressed: () async {
                DateTime? selectedDay = await showMonthCalendarDialog(context, _dateOfMeetingValue.value);
                if (selectedDay != null) {
                  List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(
                      EverarySettings().workshipLanguage.value,
                      date: selectedDay);
                  refreshSelectedDay(selectedDay);
                  refreshMeetingsPubs(pubs: dayPubs, date: selectedDay);
                }
              },
              child: ValueListenableBuilder(
                valueListenable: _dateOfMeetingValue,
                builder: (context, value, _) =>
                    Text(formatWeekRange(value), style: const TextStyle(fontSize: 14), maxLines: 1),
              ),
            ),
            IconButton(
              onPressed: () async {
                DateTime newDate = _dateOfMeetingValue.value.add(const Duration(days: 7));
                List<Publication> dayPubs = await CatalogDatabase().getPublicationsForTheDay(
                    EverarySettings().workshipLanguage.value,
                    date: newDate);
                refreshSelectedDay(newDate);
                refreshMeetingsPubs(pubs: dayPubs, date: newDate);
              },
              icon: Icon(JwIcons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        ],
        'prep': [
        if (assembly == null) ...[
          const MeetingPrepCard(),
          const SizedBox(height: AppSpacing.s15),
        ],
        ],
        'midweek': [
        if (memorialDay != null) ...[
          _buildMemorialBanner(context, isDark, memorialDay, menuItemHeight),
          const SizedBox(height: 25),
        ],
        // Semaine du Mémorial : pas de réunion le jour où il tombe
        // (jour de semaine → pas de réunion de semaine ; week-end → pas de réunion du weekend)
        if (assembly != null) ...[
          _buildAssemblyWeek(context, assembly),
          // Pas de réunion cette semaine-là : seulement La Tour de Garde et les cantiques, sans titre
          const SizedBox(height: AppSpacing.s10),
          _isWeekendMeetingContentIsDownload(context, _dateOfMeetingValue.value, menuItemHeight),
          _songbook(menuItemHeight),
          const SizedBox(height: 25),
        ] else if (!hasMemorialMidweek) ...[
          _buildMeetingCard(
            context: context,
            title: i18n().navigation_workship_life_and_ministry,
            icon: JwIcons.sheep,
            child: _isMidweekMeetingContentIsDownload(context, _dateOfMeetingValue.value, menuItemHeight),
          ),
          const SizedBox(height: 25),
        ],
        ],
        'weekend': [
        if (assembly == null && !hasMemorialWeekend) ...[
          _buildMeetingCard(
            context: context,
            title: i18n().navigation_workship_watchtower_study,
            icon: JwIcons.watchtower,
            child: _isWeekendMeetingContentIsDownload(context, _dateOfMeetingValue.value, menuItemHeight),
          ),
          const SizedBox(height: 25),
        ],
        ],
        'publications': [
        if (assembly == null) ...[
        Divider(height: 1, thickness: 1, color: isDark ? AppColors.grey5B5B5B : AppColors.greyC0C0C0),
        const SizedBox(height: 25),
        _buildExpandableCard(
          context: context,
          title: i18n().label_other_meeting_publications,
          icon: JwIcons.book_stack,
          child: _meetingsPublications(context),
          isExpanded: _isOtherPublicationsToggle,
          onToggle: () => setState(() => _isOtherPublicationsToggle = !_isOtherPublicationsToggle),
          isExpandable: true
        ),
        ],
        ],
        }),
        CustomizeLayoutButton(PageLayout.worship),
      ],
    );
    },
    );
  }

  /// Programme de l'assemblée de la semaine affichée.
  Widget _buildAssemblyWeek(BuildContext context, JwHubEvent assembly) {
    final Widget program = assembly.isConvention
        ? _isConventionContentIsDownload(context)
        : assembly.isCircuitAssemblyBr
            ? _isCircuitBrContentIsDownload(context)
            : _isCircuitCoContentIsDownload(context);

    return _buildMeetingCard(
      context: context,
      title: assembly.label,
      icon: JwIcons.arena,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildAssemblyTile(context, assembly),
          const SizedBox(height: AppSpacing.s15),
          program,
        ],
      ),
    );
  }

  Widget _buildAssemblyTile(BuildContext context, JwHubEvent assembly) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final Color subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final double size = AppDimensions.menuItemHeight();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: size,
          height: size,
          margin: const EdgeInsetsDirectional.only(end: 10),
          decoration: BoxDecoration(
            color: AppColors.coverPlaceholder,
            borderRadius: BorderRadius.circular(kRoundedBorderRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: const CoverPlaceholder(icon: JwIcons.arena),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(formatJwHubEventDates(assembly).toUpperCase(), style: TextStyle(fontSize: 12, color: subtitleColor, height: 1.1)),
              const SizedBox(height: AppSpacing.s2),
              if (assembly.title.isNotEmpty) Text(assembly.title, style: TextStyle(fontSize: 14.5, color: titleColor, height: 1.1)),
              if (assembly.location.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s2),
                Text(assembly.location, style: TextStyle(fontSize: 12, color: subtitleColor, height: 1.2)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Le recueil de cantiques (sjj), utile aussi les semaines d'assemblée.
  Widget _songbook(double height) => ValueListenableBuilder<List<Publication>>(
    valueListenable: AppDataService().otherMeetingsPublications,
    builder: (context, publications, _) {
      final songbook = publications.firstWhereOrNull((p) => p.keySymbol.startsWith('sjj'));
      if (songbook == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s10),
        child: RectanglePublicationItem(publication: songbook, height: height, isWorkShip: true),
      );
    },
  );

  /// Tuile « Mémorial » affichée toute la semaine où il tombe : même style que les tuiles de réunion
  /// (vignette carrée arrondie avec le logo pain et vin au centre, date en petit, titre en bleu).
  Widget _buildMemorialBanner(BuildContext context, bool isDark, DateTime memorialDay, double menuItemHeight) {
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final Color subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final String dateStr = DateFormat("EEEE d MMMM", getSafeLocale()).format(memorialDay);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: menuItemHeight,
          height: menuItemHeight,
          margin: const EdgeInsetsDirectional.only(end: 10),
          decoration: BoxDecoration(
            color: AppColors.coverPlaceholder,
            borderRadius: BorderRadius.circular(kRoundedBorderRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: const CoverPlaceholder(icon: JwIcons.wine_bread),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: 1.0, end: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dateStr.toUpperCase(),
                    style: TextStyle(fontSize: 12, color: subtitleColor, height: 1.1), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: AppSpacing.s2),
                Text(i18n().label_memorial, style: TextStyle(fontSize: 14.5, color: titleColor, height: 1.1), maxLines: 2),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// --- ONGLET 2 : ASSEMBLÉES ---
  Widget _buildAssembliesTab(BuildContext context, bool isDark) {
    final now = DateTime.now();
    
    // Mi-mai correspond au mois 5. On peut cibler à partir du 15 mai (ou juste le mois de mai selon ta précision).
    // Mi-octobre correspond au mois 10.
    // Ici, la condition est vraie si on est entre le 15 mai et le 15 octobre.
    final bool isConventionSeason = (now.month == 5 && now.day >= 15) || 
                                    (now.month > 5 && now.month < 10) || 
                                    (now.month == 10 && now.day <= 15);

    // 1. On définit nos 3 cartes
    final circuitBrCard = _buildExpandableCard(
      context: context,
      title: i18n().navigation_workship_assembly_br,
      icon: JwIcons.arena,
      child: _isCircuitBrContentIsDownload(context),
      isExpanded: _isCircuitBrToggle,
      onToggle: () => setState(() => _isCircuitBrToggle = !_isCircuitBrToggle),
      isExpandable: false
    );

    final circuitCoCard = _buildExpandableCard(
      context: context,
      title: i18n().navigation_workship_assembly_co,
      icon: JwIcons.arena,
      child: _isCircuitCoContentIsDownload(context),
      isExpanded: _isCircuitCoToggle,
      onToggle: () => setState(() => _isCircuitCoToggle = !_isCircuitCoToggle),
      isExpandable: false
    );

    final conventionCard = _buildExpandableCard(
      context: context,
      title: i18n().navigation_workship_convention,
      icon: JwIcons.arena,
      child: _isConventionContentIsDownload(context),
      isExpanded: _isConventionToggle,
      onToggle: () => setState(() => _isConventionToggle = !_isConventionToggle),
      isExpandable: false
    );

    // 2. On organise l'ordre des éléments selon la saison
    final List<Widget> orderedCards = isConventionSeason 
        ? [conventionCard, circuitBrCard, circuitCoCard]
        : [circuitBrCard, circuitCoCard, conventionCard];

    // 3. On construit la Column en insérant les SizedBox de séparation
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        orderedCards[0],
        const SizedBox(height: 25),
        orderedCards[1],
        const SizedBox(height: 25),
        orderedCards[2],
      ],
    );
  }

  Widget _buildMeetingCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Widget child
  }) {
    TextDirection textDirection = EverarySettings().workshipLanguage.value.isRtl ? TextDirection.rtl : TextDirection.ltr;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme
                      .of(context)
                      .brightness == Brightness.dark ? AppColors.white : Colors
                      .black,
                ),
              ),
            ),
          ],
        ),

        // Separator
        const SizedBox(height: kSpacingTitleWorkship),

        Directionality(textDirection: textDirection, child: child)
      ],
    );
  }

  Widget _buildExpandableCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget child,
    required bool isExpandable,
  }) {
    return Column(
      children: [
        GestureDetector(
          // On désactive le clic si ce n'est pas expandable
          onTap: isExpandable ? onToggle : null,
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.white
                        : AppColors.black,
                  ),
                ),
              ),
              // On n'affiche l'icône que si le composant est expandable
              if (isExpandable)
                AnimatedRotation(
                  turns: isExpanded ? 0.25 : 0.0,
                  duration: const Duration(milliseconds: 250),
                  child: Icon(
                    JwIcons.chevron_right,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.white
                        : AppColors.black,
                    size: 28,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: kSpacingTitleWorkship),
        // Si expandable, on utilise l'animation, sinon on affiche le child directement
        if (isExpandable)
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: isExpanded
                  ? SizedBox(width: double.infinity, child: child)
                  : const SizedBox(width: double.infinity, height: 0),
            ),
          )
        else
          SizedBox(width: double.infinity, child: child),
      ],
    );
  }

  Widget _isMidweekMeetingContentIsDownload(BuildContext context, DateTime weekRange, double menuItemHeight) {
    return ValueListenableBuilder<Publication?>(
      valueListenable: AppDataService().midweekMeetingPub,
      builder: (context, midweekPub, _) {

        // Mode debug : fige le skeleton (le titre de la carte reste réel)
        if (debugForceSkeletons.value) return _buildLoadingState(context, menuItemHeight);

        // --- 1) Aucune publication disponible ---
        if (midweekPub == null) {
          return _buildEmptyState(
            context,
            i18n().message_no_midweek_meeting_content,
            JwIcons.sheep,
          );
        }

        // --- 2) Écoute si la publication est téléchargée ---
        return ValueListenableBuilder<bool>(
          valueListenable: midweekPub.isDownloadedNotifier,
          builder: (context, isDownloaded, _) {

            // Publication non téléchargée → bouton télécharger
            if (!isDownloaded) {
              return _buildDownloadState(context, midweekPub);
            }

            // --- 3) Publication téléchargée → écouter le contenu généré ---
            return ValueListenableBuilder<Map<String, dynamic>?>(
              valueListenable: AppDataService().midweekMeeting,
              builder: (context, midweekMeetingData, _) {

                // Contenu généré et disponible → afficher le contenu
                if (midweekMeetingData != null) {
                  return _buildMidweekContentState(context, midweekPub, midweekMeetingData, menuItemHeight);
                }

                // Publication téléchargée mais contenu pas encore généré
                return _buildLoadingState(context, menuItemHeight);
              },
            );
          },
        );
      },
    );
  }

  Widget _isWeekendMeetingContentIsDownload(BuildContext context, DateTime weekRange, double menuItemHeight) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

    final TextStyle titleStyle = TextStyle(fontSize: 14.5, color: titleColor, height: 1.1);

    final TextStyle contextStyle = TextStyle(fontSize: 12, color: subtitleColor, height: 1.1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ValueListenableBuilder<Publication?>(
          valueListenable: AppDataService().publicTalkPub,
          builder: (context, publicTalkPub, _) {
            if (publicTalkPub == null) return const SizedBox.shrink();

            final isRTL = publicTalkPub.mepsLanguage.isRtl;

            return Directionality(
              textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
              child: ValueListenableBuilder<Document?>(
                valueListenable: AppDataService().selectedPublicTalk,
                builder: (context, selectedTalk, _) {
                  return Column(
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onLongPress: _showPublicTalksDialog,
                          onTap: () {
                            if (selectedTalk != null) {
                              showPageDocument(
                                  publicTalkPub, selectedTalk.mepsDocumentId);
                            } else {
                              _showPublicTalksDialog();
                            }
                          },
                          child: Stack(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: menuItemHeight,
                                    height: menuItemHeight,
                                    margin: EdgeInsetsDirectional.only(end: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.coverPlaceholder,
                                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                                      child: const CoverPlaceholder(icon: JwIcons.document_speaker),
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(top: 1.0, end: 30),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(publicTalkPub.getTitle().toUpperCase(), style: contextStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: AppSpacing.s2),
                                          Text(selectedTalk?.title ?? i18n().label_workship_public_talk_choosing, style: titleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              PositionedDirectional(
                                top: -5,
                                end: 0,
                                child: PopupMenuButton(
                                  padding: EdgeInsets.zero,
                                  useRootNavigator: true,
                                  icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, isDark ? AppColors.grey8E8E8E : AppColors.grey757575)),
                                  itemBuilder: (context) {
                                    final color = isDark ? AppColors.white : AppColors.black;
                                    return [
                                      AppPopupMenuItem(
                                        onTap: _showPublicTalksDialog,
                                        child: Row(
                                          children: [
                                            Icon(JwIcons.document_speaker, color: color),
                                            const SizedBox(width: AppSpacing.s8),
                                            Text(selectedTalk != null ? i18n().action_public_talk_replace : i18n().action_public_talk_choose),
                                          ],
                                        ),
                                      ),
                                      if (selectedTalk != null)
                                        AppPopupMenuItem(
                                          onTap: () {
                                            AppDataService().selectedPublicTalk.value = null;
                                          },
                                          child: Row(
                                            children: [
                                              Icon(JwIcons.trash, color: color),
                                              const SizedBox(width: AppSpacing.s8),
                                              Text(i18n().action_public_talk_remove),
                                            ],
                                          ),
                                        ),
                                    ];
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s10),
                    ],
                  );
                },
              ),
            );
          },
        ),

        // ----------------------------------------------------------
        // B) PUBLICATION DU WEEK-END
        // ----------------------------------------------------------
        ValueListenableBuilder<Publication?>(
          valueListenable: AppDataService().weekendMeetingPub,
          builder: (context, weekendPub, _) {
            // Mode debug : fige le skeleton (le titre de la carte reste réel)
            if (debugForceSkeletons.value) return _buildLoadingState(context, menuItemHeight);

            if (weekendPub == null) {
              return _buildEmptyState(
                context,
                i18n().message_no_weekend_meeting_content,
                JwIcons.watchtower,
              );
            }

            return ValueListenableBuilder<bool>(
              valueListenable: weekendPub.isDownloadedNotifier,
              builder: (context, isDownloaded, _) {
                if (!isDownloaded) {
                  return _buildDownloadState(context, weekendPub);
                }

                return ValueListenableBuilder<Map<String, dynamic>?>(
                  valueListenable: AppDataService().weekendMeeting,
                  builder: (context, weekendMeetingData, _) {
                    if (weekendMeetingData == null) {
                     return _buildLoadingState(context, menuItemHeight);
                    }

                    return _buildWeekendContent(context, weekendPub, weekendMeetingData, menuItemHeight);
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _meetingsPublications(BuildContext context) {
    return ValueListenableBuilder<Publication?>(
      valueListenable: AppDataService().midweekMeetingPub,
      builder: (context, midweekPub, _) {
        return ValueListenableBuilder<Publication?>(
          valueListenable: AppDataService().weekendMeetingPub,
          builder: (context, weekendPub, _) {
            return ValueListenableBuilder<Publication?>(
              valueListenable: AppDataService().publicTalkPub,
              builder: (context, publicTalkPub, _) {
                return ValueListenableBuilder<List<Publication>>(
                  valueListenable: AppDataService().otherMeetingsPublications,
                  builder: (context, otherPubs, _) {
                    final double menuItemHeight = AppDimensions.menuItemHeight();

                    // Mode debug : fige le skeleton (le titre de la carte reste réel)
                    if (debugForceSkeletons.value) return _buildSkeletonList(menuItemHeight, 4);

                    // --- Construire la liste complète des publications ---
                    final List<Publication> publications = [
                      ?midweekPub,
                      ?weekendPub,
                      ?publicTalkPub,
                      ...otherPubs
                    ];

                    // --- Construire les widgets ---
                    final List<Widget> children = [];

                    for (int i = 0; i < publications.length; i++) {
                      children.add(
                        RectanglePublicationItem(
                          publication: publications[i],
                          height: menuItemHeight,
                          isWorkShip: true,
                        ),
                      );

                      if (i < publications.length - 1) {
                        children.add(const SizedBox(height: AppSpacing.s10));
                      }
                    }

                    final bool isRtl = EverarySettings().workshipLanguage.value.isRtl;
                    final TextDirection textDirection = isRtl ? TextDirection.rtl : TextDirection.ltr;

                    return Directionality(
                      textDirection: textDirection,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: children,
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildLoadingState(BuildContext context, double menuItemHeight) {
    // Squelette statique : pas de spinner qui rame pendant les requêtes.
    return RepaintBoundary(child: MeetingItemSkeleton(height: menuItemHeight));
  }

  /// Plusieurs lignes de skeleton séparées de 10 (comme les vraies listes de publications / documents).
  Widget _buildSkeletonList(double menuItemHeight, int count) {
    return RepaintBoundary(
      child: Column(
        children: [
          for (int i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s10),
            MeetingItemSkeleton(height: menuItemHeight),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String message, IconData icon) {
    return Padding(
        padding: EdgeInsetsGeometry.all(16),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                message,
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        )
    );
  }

  Widget _buildDownloadState(BuildContext context, Publication publication) {
  const EdgeInsets padding = EdgeInsets.only(top: AppSpacing.s20, left: AppSpacing.s20, right: AppSpacing.s20, bottom: AppSpacing.s5);
  return ValueListenableBuilder<double>(
      valueListenable: publication.progressNotifier,
      builder: (context, value, _) {
        
        // --- ÉTAT 1 : PAS EN COURS DE TÉLÉCHARGEMENT (valeur à 0) ---
        // On affiche l'icône nuage + le titre cliquable (avec effet InkWell)
        if (value == 0) {
          return InkWell(
            onTap: () {
              publication.download(context);
            },
            child: Padding(
              padding: padding,
              child: Row(
                children: [
                  Icon(JwIcons.cloud_arrow_down, color: Theme.of(context).primaryColor, size: 25),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded( // Ajouté pour éviter les débordements de texte
                    child: Text(
                      publication.issueTitle.isNotEmpty ? publication.issueTitle : publication.title,
                      style: TextStyle(fontSize: 15, color: Theme.of(context).primaryColor),
                    ),
                  )
                ],
              ),
            ),
          );
        }

        // --- ÉTAT 2 : TÉLÉCHARGEMENT EN COURS ---
        // On affiche la croix au-dessus et la barre de progression en dessous
        return Padding(
          padding: padding,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    i18n().action_stop_download,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Theme.of(context).primaryColor),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  onPressed: () => publication.cancelDownload(),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(JwIcons.x, size: 20),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s8),
            LinearProgressIndicator(
              value: value == -1 ? null : value,
              minHeight: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
              backgroundColor: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.grey[800] 
                  : Colors.grey[300],
            ),
          ],
          ),
        );
      },
    );
}

  Widget _buildMidweekContentState(BuildContext context, Publication midweekPub, Map<String, dynamic> midweekMeeting, double menuItemHeight) {
    return _buildMeetingDocumentTile(midweekPub, midweekMeeting, midweekMeeting['Subtitle'], menuItemHeight);
  }

  Widget _buildWeekendContent(BuildContext context, Publication weekendPub, Map<String, dynamic> weekendMeeting, double menuItemHeight) {
    return _buildMeetingDocumentTile(weekendPub, weekendMeeting, weekendMeeting['ContextTitle'], menuItemHeight);
  }

  /// Même tuile que dans le menu d'une publication (durée vidéo, nuage, liste de lecture, voir le texte...).
  Widget _buildMeetingDocumentTile(Publication publication, Map<String, dynamic> meeting, String? contextTitle, double menuItemHeight) {
    final int mepsDocumentId = meeting['MepsDocumentId'];
    final String? filePath = meeting['FilePath'];
    final String title = (meeting['Title'] ?? '').toString().trim();

    return Directionality(
      textDirection: publication.mepsLanguage.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: DocumentTile(
        publication: publication,
        mepsDocumentId: mepsDocumentId,
        title: title,
        subtitle: contextTitle,
        imagePath: filePath != null && publication.path != null ? '${publication.path!}/$filePath' : null,
        height: menuItemHeight,
        qrTitle: title,
        isWorkship: true,
        onPresentationChanged: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  Widget _isConventionContentIsDownload(BuildContext context) {
    // Mode debug : fige le skeleton (le titre de la carte reste réel)
    if (debugForceSkeletons.value) return _buildSkeletonList(AppDimensions.menuItemHeight(), 3);

    return ValueListenableBuilder<Publication?>(
      valueListenable: AppDataService().conventionPub,
      builder: (context, conventionPub, _) {
        if (conventionPub == null) {
          return _buildEmptyState(
            context,
            i18n().workship_no_program_convention,
            JwIcons.watchtower,
          );
        }

        return ValueListenableBuilder<bool>(
          valueListenable: conventionPub.isDownloadedNotifier,
          builder: (context, isDownloaded, _) {
            // La clé combine l'ID et l'état de téléchargement pour forcer le refresh
            return KeyedSubtree(
              key: ValueKey('conv_${conventionPub.id}_$isDownloaded'),
              child: !isDownloaded
                  ? _buildDownloadState(context, conventionPub)
                  : PublicationMenuPage(
                      publication: conventionPub,
                      showAppBar: false,
                    ),
            );
          },
        );
      },
    );
  }

  Widget _isCircuitBrContentIsDownload(BuildContext context) {
    // Mode debug : fige le skeleton (le titre de la carte reste réel)
    if (debugForceSkeletons.value) return _buildSkeletonList(AppDimensions.menuItemHeight(), 3);

    return ValueListenableBuilder<Publication?>(
      valueListenable: AppDataService().circuitBrPub,
      builder: (context, circuitBrPub, _) {
        if (circuitBrPub == null) {
          return _buildEmptyState(
            context,
            i18n().workship_no_program_circuit_br,
            JwIcons.watchtower,
          );
        }

        return ValueListenableBuilder<bool>(
          valueListenable: circuitBrPub.isDownloadedNotifier,
          builder: (context, isDownloaded, _) {
            return KeyedSubtree(
              key: ValueKey('br_${circuitBrPub.id}_$isDownloaded'),
              child: !isDownloaded
                  ? _buildDownloadState(context, circuitBrPub)
                  : PublicationMenuPage(
                      publication: circuitBrPub,
                      showAppBar: false,
                    ),
            );
          },
        );
      },
    );
  }

  Widget _isCircuitCoContentIsDownload(BuildContext context) {
    // Mode debug : fige le skeleton (le titre de la carte reste réel)
    if (debugForceSkeletons.value) return _buildSkeletonList(AppDimensions.menuItemHeight(), 3);

    return ValueListenableBuilder<Publication?>(
      valueListenable: AppDataService().circuitCoPub,
      builder: (context, circuitCoPub, _) {
        if (circuitCoPub == null) {
          return _buildEmptyState(
            context,
            i18n().workship_no_program_circuit_co,
            JwIcons.watchtower,
          );
        }

        return ValueListenableBuilder<bool>(
          valueListenable: circuitCoPub.isDownloadedNotifier,
          builder: (context, isDownloaded, _) {
            return KeyedSubtree(
              key: ValueKey('co_${circuitCoPub.id}_$isDownloaded'),
              child: !isDownloaded
                  ? _buildDownloadState(context, circuitCoPub)
                  : PublicationMenuPage(
                      publication: circuitCoPub,
                      showAppBar: false,
                    ),
            );
          },
        );
      },
    );
  }
}
/// Place du bloc « mon assemblée » (icône et trois lignes) pendant sa lecture.
class _CongregationSkeleton extends StatelessWidget {
  const _CongregationSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 5, bottom: 20),
    child: Row(
      children: [
        SizedBox(width: 20),
        SkeletonBox(width: 50, height: 50, radius: 25),
        Expanded(
          child: Column(
            children: [
              SizedBox(height: 22, child: Center(child: SkeletonBox(width: 190, height: 13))),
              SizedBox(height: 22, child: Center(child: SkeletonBox(width: 210, height: 13))),
              SizedBox(height: 22, child: Center(child: SkeletonBox(width: 180, height: 13))),
            ],
          ),
        ),
      ],
    ),
  );
}
