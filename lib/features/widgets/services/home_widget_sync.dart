import 'package:everary/app/services/congregation/congregation_service.dart';
import 'package:everary/features/study/reading_plan.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/data/services/daily_text_service.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/services/meetings_pubs_service.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/i18n/i18n.dart';

/// Va chercher les VRAIES données de l'app et les envoie aux widgets de l'écran d'accueil.
///
/// Quand ça se met à jour :
///  - au démarrage (quelques secondes après, pour ne pas ralentir l'ouverture) ;
///  - quand l'app revient au premier plan ;
///  - dès qu'une donnée change : texte du jour, réunions chargées, période de service ajoutée,
///    date du Mémorial (config), langue du texte de l'année ;
///  - juste avant d'épingler un widget (il n'apparaît jamais vide).
class HomeWidgetSync with WidgetsBindingObserver {
  HomeWidgetSync._();
  static final HomeWidgetSync _instance = HomeWidgetSync._();
  factory HomeWidgetSync() => _instance;

  final HomeWidgetService _service = HomeWidgetService();
  final Map<String, Timer> _timers = {};
  bool _started = false;

  /// À appeler une fois, au démarrage de la page principale.
  void start() {
    _service.checkPinSupport();
    if (_started || !_service.isSupported) return;
    _started = true;

    WidgetsBinding.instance.addObserver(this);

    final data = AppDataService();
    data.dailyTextHtml.addListener(() => _later('daily', syncDailyText));
    data.midweekMeeting.addListener(() => _later('meetings', syncMeeting));
    data.weekendMeeting.addListener(() => _later('meetings', syncMeeting));
    AppConfigService().config.addListener(() => _later('memorial', syncMemorial));
    EverarySettings().yearTextLanguage.addListener(() => _later('year', syncYearText));
    EveraryStore.instance.addListener(() => _later('reading', syncReading));
    PredicationRepository.ministryRevision.addListener(() {
      _later('ministry', syncMinistry);
      _later('people', syncPeople);
    });

    // Après le démarrage : le travail lourd (bases, réunions) est déjà lancé
    Future<void>.delayed(const Duration(seconds: 4), syncAll);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _later('all', syncAll);
  }

  /// Regroupe les rafraîchissements rapprochés (un seul envoi par type).
  void _later(String key, Future<void> Function() task) {
    _timers[key]?.cancel();
    _timers[key] = Timer(const Duration(milliseconds: 800), () => _guard(key, task));
  }

  Future<void> _guard(String name, Future<void> Function() task) async {
    try {
      await task();
    } catch (e, s) {
      AppLogger.logger.e('Widget écran d\'accueil ($name)', error: e, stackTrace: s);
    }
  }

  // ───────────────────────── Tout synchroniser ─────────────────────────

  Future<void> syncAll() async {
    if (!_service.isSupported) return;
    await Future.wait([
      _guard('daily', syncDailyText),
      _guard('meetings', syncMeeting),
      _guard('ministry', syncMinistry),
      _guard('people', syncPeople),
      _guard('memorial', syncMemorial),
      _guard('year', syncYearText),
      _guard('reading', syncReading),
      _guard('quick', _service.updateQuickOpen),
    ]);
  }

  /// Prépare les données du widget puis demande son épinglage.
  Future<bool> pin(HomeWidgetType type) async {
    await _guard('prepare ${type.name}', () => _prepare(type));
    return _service.pin(type);
  }

  Future<void> _prepare(HomeWidgetType type) {
    switch (type) {
      case HomeWidgetType.dailyText:
        return syncDailyText();
      case HomeWidgetType.meeting:
        return syncMeeting();
      case HomeWidgetType.ministry:
        return syncMinistry();
      case HomeWidgetType.visits:
      case HomeWidgetType.studies:
        return syncPeople();
      case HomeWidgetType.memorial:
        return syncMemorial();
      case HomeWidgetType.yearText:
        return syncYearText();
      case HomeWidgetType.reading:
        return syncReading();
      case HomeWidgetType.quickOpen:
        return _service.updateQuickOpen();
      case HomeWidgetType.publication:
        return Future.value(); // données déposées par la page de la publication
    }
  }

  // ───────────────────────── Texte du jour ─────────────────────────

  Future<void> syncDailyText() async {
    // Même langue et même format de date que l'en-tête de l'accueil
    final locale = EverarySettings().dailyTextLanguage.value.getSafeLocale().languageCode;
    String label(DateTime d) => capitalize(DateFormat('EEEE d MMMM', locale).format(d));

    final now = DateTime.now();
    final todayKey = DateFormat('yyyyMMdd').format(now);

    // Textes des 14 prochains jours (lecture hors ligne de la publication) : le widget change seul à minuit.
    final pub = AppDataService().dailyTextPublication.value;
    Map<String, String> upcoming = const {};
    if (pub != null) {
      try {
        upcoming = await fetchDailyTextsAhead(pub);
      } catch (e, s) {
        AppLogger.logger.w('Widget texte du jour : textes à venir indisponibles', error: e, stackTrace: s);
      }
    }

    final text = AppDataService().dailyTextHtml.value.isNotEmpty ? AppDataService().dailyTextHtml.value : (upcoming[todayKey] ?? '');
    if (text.isEmpty) return; // pas encore lu : le widget garde son dernier texte

    await _service.updateDailyText(
      date: label(now),
      text: text,
      dayKey: todayKey,
      ahead: {
        for (final e in upcoming.entries)
          e.key: (
            date: label(DateTime(int.parse(e.key.substring(0, 4)), int.parse(e.key.substring(4, 6)), int.parse(e.key.substring(6, 8)))),
            text: e.value,
          ),
      },
    );
  }

  // ───────────────────────── Réunions ─────────────────────────

  /// Lundi de la semaine de [d] (les réunions sont organisées par semaine).
  static DateTime _weekStart(DateTime d) => DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

  static bool _sameWeek(DateTime a, DateTime b) => _weekStart(a) == _weekStart(b);

  /// Les données de réunion chargées valent-elles pour la semaine de [date] ?
  /// (la page Réunions peut afficher une autre semaine : on ne mélange jamais.)
  bool _meetingsLoadedFor(DateTime date) {
    final loaded = lastRequestedMeetingsDate;
    return loaded != null && _sameWeek(loaded, date);
  }

  String _join(Iterable<Object?> parts) =>
      parts.map((e) => (e ?? '').toString().trim()).where((e) => e.isNotEmpty).join(' · ');

  Future<void> syncMeeting() async {
    final congregations = await CongregationService.getMine();
    final congregation = congregations.isEmpty ? null : congregations.first;

    if (congregation == null) {
      await _service.updateMeeting(title: i18n().widget_meeting_none, subtitle: i18n().widget_meeting_none_hint);
      return;
    }
    final next = congregation.nextMeeting(DateTime.now());
    if (next == null) {
      await _service.updateMeeting(title: i18n().widget_meeting_none, subtitle: '');
      return;
    }

    final date = next['date'] as DateTime;
    final isMidweek = next['type'] == 'midweek';
    final locale = getSafeLocale();

    // Même formulation que la carte « prochaine réunion » de la page Réunions
    final subtitle = capitalize(i18n().label_date_next_meeting(
      DateFormat('EEEE d MMMM', locale).format(date),
      DateFormat('HH', locale).format(date),
      DateFormat('mm', locale).format(date),
    ));

    // Programme : seulement si les données chargées sont bien celles de CETTE semaine
    String program = '';
    if (_meetingsLoadedFor(date)) {
      final data = isMidweek ? AppDataService().midweekMeeting.value : AppDataService().weekendMeeting.value;
      if (data != null) {
        program = isMidweek ? _join([data['Title'], data['Subtitle']]) : _join([data['Title']]);
      }
    }

    await _service.updateMeeting(
      title: isMidweek ? i18n().widget_meeting_midweek : i18n().widget_meeting_weekend,
      subtitle: subtitle,
      when: date,
      program: program,
      type: isMidweek ? 'midweek' : 'weekend',
    );
  }

  // ───────────────────────── Service ─────────────────────────

  /// Même format que la page Prédication : 3h30
  static String _fmtHours(double totalHours) {
    final h = totalHours.floor();
    final m = ((totalHours - h) * 60).round();
    return '${h}h${m.toString().padLeft(2, '0')}';
  }

  /// Reproduit la carte de la page Prédication : mois + statut + barre d'objectif,
  /// puis (pionnier permanent) l'année de service et sa barre.
  Future<void> syncMinistry() async {
    final now = DateTime.now();
    final repo = PredicationRepository();
    final status = await repo.getMyMinistryStatus();
    final monthHours = await repo.getMonthlyHours(now.year, now.month);
    final locale = getSafeLocale();
    final l = i18n();

    bool hasMonthBar = false;
    double monthProgress = 0;
    String monthGoal = '';
    bool hasYear = false;
    String yearHours = '';
    double yearProgress = 0;
    String yearGoal = '';

    if (status.isAnnual && status.targetHours != null) {
      // Pionnier permanent : barre du mois (objectif annuel / 12) + année de service
      final monthlyTarget = status.targetHours! / 12;
      hasMonthBar = monthlyTarget > 0;
      monthProgress = hasMonthBar ? (monthHours / monthlyTarget).clamp(0.0, 1.0) : 0;
      final monthlyRemaining = monthlyTarget - monthHours;
      monthGoal = monthlyRemaining <= 0
          ? '${l.predication_goal_reached} (${_fmtHours(monthlyTarget)})'
          : l.predication_monthly_goal_remaining(_fmtHours(monthlyTarget), _fmtHours(monthlyRemaining));

      hasYear = status.hasGoal;
      yearHours = _fmtHours(status.achievedHours);
      yearProgress = status.progress;
      yearGoal = status.isGoalReached
          ? '${l.predication_goal_annual_reached} (${_fmtHours(status.targetHours!)})'
          : l.predication_annual_goal_remaining(_fmtHours(status.targetHours!), _fmtHours(status.remainingHours));
    } else if (status.hasGoal) {
      // Pionnier auxiliaire / spécial : objectif mensuel
      hasMonthBar = true;
      monthProgress = status.progress;
      monthGoal = status.isGoalReached
          ? '${l.predication_goal_reached} (${_fmtHours(status.targetHours!)})'
          : l.predication_goal_remaining(_fmtHours(status.targetHours!), _fmtHours(status.remainingHours));
    }

    await _service.updateMinistry(
      month: capitalize(DateFormat('MMMM yyyy', locale).format(now)),
      hours: _fmtHours(monthHours),
      status: status.statusLabel,
      hasMonthBar: hasMonthBar,
      monthProgress: monthProgress,
      monthGoal: monthGoal,
      hasYear: hasYear,
      yearLabel: l.predication_service_year,
      yearHours: yearHours,
      yearProgress: yearProgress,
      yearGoal: yearGoal,
    );
  }

  // ───────────────────────── Visites & cours bibliques ─────────────────────────

  static String _personName(Map<String, dynamic> row) =>
      '${row['FirstName'] ?? ''} ${row['LastName'] ?? ''}'.trim();

  Future<void> syncPeople() async {
    final repo = PredicationRepository();
    final l = i18n();
    final locale = getSafeLocale();

    // Nouvelles visites : personnes à revoir (dernière visite en sous-titre)
    final visits = await repo.getVisitsWithPersons();
    await _service.updateList(
      HomeWidgetType.visits,
      prefix: 'visits',
      label: l.predication_new_visits,
      count: visits.length,
      subtitle: visits.isEmpty
          ? l.predication_no_visits_in_progress
          : (visits.length == 1 ? l.predication_people_to_revisit_count_one : l.predication_people_to_revisit_count_other(visits.length.toString())),
      items: [
        for (final v in visits.take(3))
          (
            _personName(v).isEmpty ? '—' : _personName(v),
            () {
              final d = DateTime.tryParse((v['LastVisitDate'] ?? '').toString());
              return d == null ? '' : DateFormat('d MMMM', locale).format(d);
            }(),
          ),
      ],
    );

    // Cours bibliques : dernier lieu en sous-titre
    final studies = await repo.getBibleStudiesWithStudents();
    await _service.updateList(
      HomeWidgetType.studies,
      prefix: 'studies',
      label: l.predication_bible_studies,
      count: studies.length,
      subtitle: studies.isEmpty
          ? l.predication_no_bible_studies
          : (studies.length == 1 ? l.predication_active_bible_studies_count_one : l.predication_active_bible_studies_count_other(studies.length.toString())),
      items: [
        for (final st in studies.take(3))
          (_personName(st).isEmpty ? '—' : _personName(st), (st['LastLocationTitle'] ?? '').toString()),
      ],
    );
  }

  // ───────────────────────── Mémorial ─────────────────────────

  Future<void> syncMemorial() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final config = AppConfigService();

    // Cette année si elle n'est pas passée, sinon l'année prochaine
    DateTime? date = config.memorialDate(now.year);
    if (date == null || DateTime(date.year, date.month, date.day).isBefore(today)) {
      date = config.memorialDate(now.year + 1);
    }
    if (date != null && DateTime(date.year, date.month, date.day).isBefore(today)) date = null;

    await _service.updateMemorial(
      date: date,
      formattedDate: date == null ? '' : DateFormat('d MMMM yyyy', getSafeLocale()).format(date),
    );
  }

  // ───────────────────────── Texte de l'année ─────────────────────────

  /// Le prochain passage : la lecture (programme ou personnelle) utilisée le plus récemment, comme le lien ouvert.
  Future<void> syncReading() async {
    final plan = await ReadingPlan.current();
    final personal = await PersonalReading.load();
    if (personal != null && (plan == null || (personal.item.lastModified ?? '').compareTo(plan.item.lastModified ?? '') > 0)) {
      await _service.updateReading(passage: personal.next.label);
    } else if (plan != null) {
      await _service.updateReading(passage: plan.todayLabel ?? plan.name, detail: plan.todayLabel == null ? '' : plan.name);
    } else {
      await _service.updateReading(passage: i18n().w_reading_none);
    }
  }

  Future<void> syncYearText() async {
    final wtlocale = EverarySettings().yearTextLanguage.value.symbol;
    final html = await _fetchYearTextHtml(wtlocale);
    if (html == null) return; // hors ligne et jamais téléchargé : le widget garde son état

    final lines = _htmlToLines(html);
    if (lines.isEmpty) return;

    // Dernière ligne courte = référence biblique (« — Romains 10:17 »)
    String reference = '';
    if (lines.length > 1 && lines.last.length <= 40) {
      reference = lines.removeLast().replaceFirst(RegExp(r'^[\s‒-―\-]+'), '').trim();
    }
    await _service.updateYearText(text: lines.join(' '), reference: reference);
  }

  /// HTML du texte de l'année : cache disque (partagé avec le second écran), sinon API WOL.
  Future<String?> _fetchYearTextHtml(String wtlocale) async {
    try {
      final year = DateTime.now().year.toString();
      final dir = Directory(p.join(PathService().yearTextDirectory.path, year));
      final file = File(p.join(dir.path, wtlocale));
      if (await file.exists()) return await file.readAsString();

      final response = await JwApi.httpGetUri(JwApi.wolYeartextUri(wtlocale: wtlocale));
      final String? html = response.data['content'];
      if (html == null) return null;

      if (!await dir.exists()) await dir.create(recursive: true);
      await file.writeAsString(html);
      return html;
    } catch (e) {
      AppLogger.logger.w('Texte de l\'année indisponible pour le widget ($wtlocale): $e');
      return null;
    }
  }

  /// HTML → lignes de texte (balises retirées, entités décodées).
  static List<String> _htmlToLines(String html) {
    var s = html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</(p|div|li|h[1-6])\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '');
    s = s.replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'), (m) {
      final code = int.tryParse(m.group(2)!, radix: m.group(1) == 'x' ? 16 : 10);
      return code == null ? m.group(0)! : String.fromCharCode(code);
    });
    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&');
    return s
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'[ \t\r]+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }
}
