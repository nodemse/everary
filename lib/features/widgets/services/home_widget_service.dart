import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/i18n/i18n.dart';

/// Les widgets de l'écran d'accueil. [provider] = nom de la classe Kotlin (AndroidManifest).
enum HomeWidgetType {
  publication('HomeScreenWidgetProvider'),
  dailyText('DailyTextWidgetProvider'),
  meeting('MeetingWidgetProvider'),
  ministry('MinistryWidgetProvider'),
  visits('VisitsWidgetProvider'),
  studies('StudiesWidgetProvider'),
  memorial('MemorialWidgetProvider'),
  yearText('YearTextWidgetProvider'),
  quickOpen('QuickOpenWidgetProvider'),
  reading('ReadingWidgetProvider');

  final String provider;
  const HomeWidgetType(this.provider);

  /// Nom complet de la classe (package = namespace Gradle). Le plugin résout sinon le nom court contre l'applicationId,
  /// qui vaut `nodemse.app.everary.debug` en debug (applicationIdSuffix) → ClassNotFoundException.
  String get qualifiedProvider => 'nodemse.app.everary.$provider';
}

/// Écrit les données des widgets (SharedPreferences natives) puis demande leur rafraîchissement.
///
/// Règles :
///  - tous les textes sont traduits ICI (i18n()) dans la langue de l'app : Kotlin ne fait qu'afficher ;
///  - les dates sont envoyées en millisecondes (texte) : Kotlin recalcule seul « dans N jours » ;
///  - la couleur d'accent de l'app (clair / sombre) accompagne chaque envoi.
class HomeWidgetService {
  HomeWidgetService._();
  static final HomeWidgetService _instance = HomeWidgetService._();
  factory HomeWidgetService() => _instance;

  /// Les widgets n'existent que sur Android (iOS demande une extension WidgetKit native).
  bool get isSupported => isMobile();

  bool _pinSupported = false;

  /// L'appareil / le lanceur accepte-t-il l'épinglage d'un widget ? (Android 8+ avec un lanceur compatible.)
  /// Faux tant que la vérification ([checkPinSupport], au démarrage) n'a pas répondu : l'entrée « Ajouter à l'écran d'accueil »
  /// n'apparaît que sur les appareils qui peuvent vraiment le faire.
  bool get canPin => isSupported && _pinSupported;

  Future<void> checkPinSupport() async {
    if (!isSupported) return;
    try {
      _pinSupported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (e) {
      debugPrint('HomeWidgetService.checkPinSupport: $e');
      _pinSupported = false;
    }
  }

  // ───────────────────────── Épinglage ─────────────────────────

  /// Demande au lanceur d'épingler le widget. Retourne false si impossible.
  Future<bool> pin(HomeWidgetType type) async {
    if (!canPin) return false;
    try {
      await HomeWidget.requestPinWidget(name: type.provider, qualifiedAndroidName: type.qualifiedProvider);
      return true;
    } catch (e) {
      debugPrint('HomeWidgetService.pin(${type.name}): $e');
      return false;
    }
  }

  // ───────────────────────── Envoi des données ─────────────────────────

  static String _hex(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  Future<void> _push(HomeWidgetType type, Map<String, String> data) async {
    if (!isSupported) return;
    try {
      final settings = EverarySettings();
      final all = <String, String>{
        'accent_light': _hex(settings.lightPrimaryColor.toARGB32()),
        'accent_dark': _hex(settings.darkPrimaryColor.toARGB32()),
        ...data,
      };
      for (final e in all.entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      await HomeWidget.updateWidget(name: type.provider, qualifiedAndroidName: type.qualifiedProvider);
    } catch (e) {
      debugPrint('HomeWidgetService._push(${type.name}): $e');
    }
  }

  /// Valeur déjà enregistrée pour [key] (null si aucune).
  Future<String?> stored(String key) async {
    if (!isSupported) return null;
    try {
      return await HomeWidget.getWidgetData<String>(key);
    } catch (_) {
      return null;
    }
  }

  /// Texte du jour : [date] et [text] vont ensemble (le widget affiche la date du texte).
  ///
  /// [dayKey] (`yyyyMMdd`) = le jour auquel appartient [text]. [ahead] = les textes des jours suivants
  /// (`yyyyMMdd` → date affichée + texte) : le widget choisit tout seul celui de la date du jour, donc il change
  /// à minuit même si l'app n'est pas ouverte. Sans ça, il affichait le texte d'hier jusqu'à la prochaine ouverture.
  Future<void> updateDailyText({
    required String date,
    required String text,
    String reference = '',
    String dayKey = '',
    Map<String, ({String date, String text})> ahead = const {},
  }) =>
      _push(HomeWidgetType.dailyText, {
        'daily_text_label': i18n().widget_daily_text,
        'daily_text_date': date,
        'daily_text_text': text,
        'daily_text_reference': reference,
        'daily_text_day': dayKey,
        for (final e in ahead.entries) ...{
          'daily_text_${e.key}_date': e.value.date,
          'daily_text_${e.key}_text': e.value.text,
        },
      });

  /// Prochaine réunion. [when] = null → état vide ([title] / [subtitle] expliquent pourquoi).
  Future<void> updateMeeting({
    required String title,
    required String subtitle,
    DateTime? when,
    String program = '',
    String type = '',
  }) =>
      _push(HomeWidgetType.meeting, {
        'meeting_label': i18n().widget_meeting_next,
        'meeting_title': title,
        'meeting_subtitle': subtitle,
        'meeting_program': program,
        // midweek / weekend : le clic ouvre directement le document de cette réunion
        'meeting_type': type,
        'meeting_ts': when == null ? '' : when.millisecondsSinceEpoch.toString(),
        // Modèles du compte à rebours : Kotlin remplace {days} et recalcule chaque jour
        'meeting_tpl_today': i18n().widget_meeting_today,
        'meeting_tpl_days': i18n().widget_meeting_countdown('{days}'),
      });

  /// Service : même contenu que la page Prédication (mois, statut, barres de progression, année de service).
  Future<void> updateMinistry({
    required String month,
    required String hours,
    required String status,
    bool hasMonthBar = false,
    double monthProgress = 0,
    String monthGoal = '',
    bool hasYear = false,
    String yearLabel = '',
    String yearHours = '',
    double yearProgress = 0,
    String yearGoal = '',
  }) =>
      _push(HomeWidgetType.ministry, {
        'ministry_label': i18n().widget_ministry,
        'ministry_month': month,
        'ministry_hours_text': hours,
        'ministry_status': status,
        'ministry_has_month_bar': hasMonthBar ? '1' : '0',
        'ministry_month_pct': (monthProgress * 100).round().toString(),
        'ministry_month_goal': monthGoal,
        'ministry_has_year': hasYear ? '1' : '0',
        'ministry_year_label': yearLabel,
        'ministry_year_hours': yearHours,
        'ministry_year_pct': (yearProgress * 100).round().toString(),
        'ministry_year_goal': yearGoal,
        'ministry_footer': i18n().widget_ministry_add_time,
      });

  /// Widget « liste » (visites / cours bibliques) : compteur + 3 premières lignes.
  Future<void> updateList(
    HomeWidgetType type, {
    required String prefix,
    required String label,
    required int count,
    required String subtitle,
    required List<(String, String)> items,
  }) =>
      _push(type, {
        '${prefix}_label': label,
        '${prefix}_count': count.toString(),
        '${prefix}_subtitle': subtitle,
        for (var i = 0; i < 3; i++) ...{
          '${prefix}_item${i + 1}': i < items.length ? items[i].$1 : '',
          '${prefix}_item${i + 1}_sub': i < items.length ? items[i].$2 : '',
        },
      });

  /// Mémorial. [date] null → « date non encore annoncée ».
  Future<void> updateMemorial({required DateTime? date, String formattedDate = ''}) =>
      _push(HomeWidgetType.memorial, {
        'memorial_label': i18n().widget_memorial,
        'memorial_date': formattedDate,
        'memorial_ts': date == null ? '' : date.millisecondsSinceEpoch.toString(),
        'memorial_unknown': i18n().widget_memorial_unknown,
        'memorial_tpl_today': i18n().widget_memorial_today,
        'memorial_tpl_days': i18n().widget_memorial_countdown('{days}'),
      });

  /// Texte de l'année.
  Future<void> updateReading({required String passage, String detail = ''}) =>
      _push(HomeWidgetType.reading, {
        'reading_label': i18n().layout_reading,
        'reading_passage': passage,
        'reading_detail': detail,
      });

  Future<void> updateYearText({required String text, String reference = ''}) =>
      _push(HomeWidgetType.yearText, {
        'yeartext_label': '${i18n().widget_yeartext} ${DateTime.now().year}',
        'yeartext_text': text,
        'yeartext_reference': reference,
      });

  /// Barre d'accès rapide (libellés dans la langue de l'app).
  Future<void> updateQuickOpen() => _push(HomeWidgetType.quickOpen, {
        'quick_bible': i18n().navigation_bible,
        'quick_meetings': i18n().navigation_workship,
        'quick_media': i18n().navigation_library,
        'quick_search': i18n().widget_quick_search,
      });

  /// Rafraîchit l'affichage de tous les widgets déjà posés.
  Future<void> refreshAll() async {
    if (!isSupported) return;
    for (final type in HomeWidgetType.values) {
      try {
        await HomeWidget.updateWidget(name: type.provider, qualifiedAndroidName: type.qualifiedProvider);
      } catch (e) {
        debugPrint('HomeWidgetService.refreshAll(${type.name}): $e');
      }
    }
  }
}
