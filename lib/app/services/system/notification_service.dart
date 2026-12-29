import 'dart:io' hide Platform;
import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/app/services/system/news_links.dart';
import 'package:everary/core/platform/platform.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:everary/app/services/system/background_checks.dart';
import 'package:everary/data/everary/everary_links.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:everary/app/services/cloud/feedback_notifier.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/uri/uri_handler.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) async {
  print('Notification tapée depuis le fond - Action: ${notificationResponse.actionId}, Payload: ${notificationResponse.payload}');

  if (notificationResponse.actionId == 'id_dismiss') {
    print('Bouton "Plus tard" pressé');
    return;
  }

  if (notificationResponse.payload != null && notificationResponse.payload!.isNotEmpty) {
    try {
      // Option A : Si tu souhaites simplement laisser Flutter Local Notifications 
      // passer le payload lors de la relance de l'app, getNotificationAppLaunchDetails() 
      // dans le main() récupérera automatiquement ce clic. On évite de toucher à une variable statique ici.
      
      print('Payload de notification en arrière-plan reçu : ${notificationResponse.payload}');
      
      // Option B de secours (Recommandé si getNotificationAppLaunchDetails a du mal en cold-start) :
      // On écrit le lien dans un stockage persistant accessible par l'app principale au démarrage.
      // import 'package:shared_preferences/shared_preferences.dart';
      final prefs = AppSharedPreferences().sharedPreferences;
      await prefs.setString('pending_notification_url', notificationResponse.payload!);
      
    } catch (e) {
      print('ERREUR notificationTapBackground: $e');
    }
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final notificationPlugin = FlutterLocalNotificationsPlugin();

  Future<void> initNotification() async {
    // Initialiser les fuseaux horaires
    tz.initializeTimeZones();

    tz.setLocalLocation(deviceLocation());

    const initSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');

    const initSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettingsWindows = WindowsInitializationSettings(
      appName: Constants.appName,
      appUserModelId: 'Everary.App.Id', 
      guid: 'dc2c0252-2577-41f6-a6a6-7c890a68c9fc',
      iconPath: 'resources/app_icon.ico',
    );

    const initSettingsLinux = LinuxInitializationSettings(
      defaultActionName: Constants.appName,
      //defaultIcon: FilePathLinuxIcon(p.join('assets', 'icons', 'everary.png'),
    );

    const initSettingsMacOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: initSettingsAndroid,
      iOS: initSettingsIOS,
      windows: initSettingsWindows,
      linux: initSettingsLinux,
      macOS: initSettingsMacOS,
    );

    // Gérer les actions des notifications (bouton "Ouvrir")
    await notificationPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground
    );
  }

  // Callback quand une notification ou action est tapée
  void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapée - Action: ${response.actionId}, Payload: ${response.payload}');

    if (response.actionId == 'id_dismiss') {
      print('Bouton "Plus tard" pressé');
      return;
    }

    // Certaines notifications (ex. rapport de prédication) n'ont pas de lien à ouvrir
    if (response.payload == null || response.payload!.isEmpty) return;

    // Alertes et nouveautés : l'application s'ouvre sur l'accueil, où elles s'affichent
    if (response.payload == BackgroundChecks.payloadHome) return;

    if (response.payload == BackgroundChecks.payloadUpdate) {
      EveraryAutoUpdater.updateNow();
      return;
    }

    if (response.payload!.startsWith(NewsLinks.prefix)) {
      NewsLinks.open(response.payload!);
      return;
    }

    if (response.payload!.startsWith(FeedbackNotifier.payloadPrefix)) {
      FeedbackNotifier.instance.open(response.payload!);
      return;
    }

    if (response.payload!.startsWith(EveraryLinks.scheme)) {
      EveraryLinks.open(response.payload!);
      return;
    }

    try {
      final uri = JwOrgUri.parse(response.payload!);
      handleUri(uri);
    }
    catch (e) {
      print('ERREUR: $e');
    }
  }

  // Annuler une notification
  Future<void> cancelNotification(int id) async {
    await notificationPlugin.cancel(id: id);
  }

  NotificationDetails notificationDetails() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
          '${Constants.appRepo}_channel_id',
          '${Constants.appName} Notifications',
          channelDescription: '${Constants.appName} Channel',
          importance: Importance.max,
          priority: Priority.max,
          enableVibration: true,
          playSound: true,
          actions: [
            AndroidNotificationAction(
              'id_open',
              i18n().action_open,
              showsUserInterface: true,
            ),
          ]
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  // Notification simple (votre méthode originale)
  Future<void> showNotification({
    int id = 0,
    String? title,
    String? body,
  }) async {
    try {
      // Vérifier les permissions avant d'afficher
      final hasPermission = await _checkNotificationPermission();
      if (!hasPermission) {
        print('Permission de notification refusée');
        return;
      }

      print('Tentative d\'affichage de notification: $title - $body');
      await notificationPlugin.show(
          id: id,
          title: title,
          body: body,
          notificationDetails: notificationDetails()
      );
      print('Notification envoyée avec succès');
    } catch (e) {
      print('Erreur lors de l\'affichage de la notification: $e');
    }
  }

  /// « J'aime » / commentaire sur le forum ; [payload] = « feedback:<id> ».
  Future<void> showFeedbackNotification({
    required int id,
    required String title,
    required String body,
    required String payload,
    bool askPermission = true,
  }) async {
    try {
      if (askPermission && !await _checkNotificationPermission()) return;
      await notificationPlugin.show(
        id: id,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'feedback_channel_id',
            'Forum',
            channelDescription: "J'aime et commentaires du forum",
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
          linux: LinuxNotificationDetails(),
        ),
      );
    } catch (e) {
      print('Erreur notification forum: $e');
    }
  }

  // Notification de progression (pour le téléchargement)
  Future<void> showProgressNotification({
    int id = 1,
    String? title,
    String? body,
    int progress = 0,
    int maxProgress = 100,
  }) async {
    try {
      if (progress == 0) {
        final hasPermission = await _checkNotificationPermission();
        if (!hasPermission) return;
      }

      final androidDetails = AndroidNotificationDetails(
        'download_channel_id',
        i18n().notification_downloads_channel,
        channelDescription: i18n().notification_download_progress_description,
        importance: Importance.low, // Low pour éviter les sons répétés
        priority: Priority.low,
        showProgress: true,
        maxProgress: maxProgress,
        progress: progress,
        ongoing: progress < maxProgress, // Reste affichée tant que pas terminée
        autoCancel: false, // Ne disparaît pas au tap
        playSound: false, // Pas de son pour chaque update
      );

      await notificationPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: androidDetails),
      );
    } catch (e) {
      print('Erreur notification de progression: $e');
    }
  }

  // Notification de fin avec bouton "Ouvrir"
  Future<void> showCompletionNotification({
    int id = 1,
    String? title,
    String? body,
    String? payload,
  }) async {
    try {
      final hasPermission = await _checkNotificationPermission();
      if (!hasPermission) return;

      final androidDetails = AndroidNotificationDetails(
        'completion_channel_id',
        i18n().notification_downloads_complete_channel,
        channelDescription: i18n().notification_download_complete_description,
        importance: Importance.low,
        priority: Priority.defaultPriority,
        enableVibration: true,
        playSound: true,
        ongoing: false,
        autoCancel: true,
        actions: [
          AndroidNotificationAction(
            'id_open',
            i18n().action_open,
            showsUserInterface: true,
          ),
        ],
      );

      await notificationPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(android: androidDetails),
        payload: payload,
      );
    } catch (e) {
      print('Erreur notification de fin: $e');
    }
  }

  // Notification quotidienne pour le texte du jour
  Future<void> scheduleDailyTextReminder({
    int hour = 8,
    int minute = 0,
  }) async {
    try {
      final hasPermission = await _checkNotificationPermission();
      if (!hasPermission) return;

      // Demander permission pour les alarmes exactes (Android 12+)
      await _requestExactAlarmPermission();

      final androidDetails = AndroidNotificationDetails(
        'daily_text_channel_id',
        'Texte du jour',
        channelDescription: 'Rappel quotidien pour lire le texte du jour',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        actions: [
          AndroidNotificationAction(
            'id_read_text',
            i18n().notification_read_text,
            showsUserInterface: true,
          ),
          AndroidNotificationAction(
            'id_dismiss',
            i18n().action_later,
          ),
        ],
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      // Calculer la prochaine occurrence à 8h
      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

      // Si l'heure est déjà passée aujourd'hui, programmer pour demain
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      await notificationPlugin.zonedSchedule(
        id: 100,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exact,
        title: i18n().notification_daily_text_title,
        body: i18n().notification_daily_text_body,
        matchDateTimeComponents: DateTimeComponents.time, // Répète chaque jour à la même heure
        payload: JwOrgUri.dailyText(
          wtlocale: EverarySettings().dailyTextLanguage.value.symbol,
          date: 'today'
        ).toString(),
      );

      print('Notification quotidienne programmée pour ${hour}h${minute.toString().padLeft(2, '0')}');
    } catch (e) {
      print('Erreur lors de la programmation du rappel quotidien: $e');
    }
  }

  /// [silent] : reprogrammation au démarrage, sans demander d'autorisation ni afficher de message.
  Future<void> scheduleBibleReadingReminder({
    int hour = 8,
    int minute = 0,
    bool silent = false,
  }) async {
    try {
      if (silent) {
        if (!(await Permission.notification.status).isGranted) return;
      } else {
        final hasPermission = await _checkNotificationPermission();
        if (!hasPermission) return;

        // Demander permission pour les alarmes exactes (Android 12+)
        await _requestExactAlarmPermission();
      }

      final androidDetails = AndroidNotificationDetails(
        'bible_reading_channel_id',
        'Lecture de la Bible',
        channelDescription: 'Rappel quotidien pour lire la Bible',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        actions: [
          AndroidNotificationAction(
            'id_read_bible',
            i18n().notification_read_bible,
            showsUserInterface: true,
          ),
          AndroidNotificationAction(
            'id_dismiss',
            i18n().action_later,
          ),
        ],
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      // Calculer la prochaine occurrence à 8h
      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

      // Si l'heure est déjà passée aujourd'hui, programmer pour demain
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      final bool exact = !silent || (await Permission.scheduleExactAlarm.status).isGranted;
      // Au démarrage la Bible n'est pas encore chargée : le rappel ouvre de toute façon la lecture
      if (silent || PublicationRepository().getLookUpBible() != null) {
        await notificationPlugin.zonedSchedule(
          id: 101,
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: exact ? AndroidScheduleMode.exact : AndroidScheduleMode.inexactAllowWhileIdle,
          title: i18n().notification_bible_reading_title,
          body: i18n().notification_bible_reading_body,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: EveraryLinks.reading,
        );
      }
      else {
        // Vous n'avez pas de bible téléchargé...
        showBottomMessage("Vous n'avez pas de bible téléchargé");
      }

      print('Notification quotidienne programmée pour ${hour}h${minute.toString().padLeft(2, '0')}');
    }
    catch (e) {
      print('Erreur lors de la programmation du rappel quotidien: $e');
    }
  }

  // Rappel mensuel du rapport de prédication : toujours le 1er du mois
  Future<void> schedulePreachingReportReminder({
    int hour = 8,
    int minute = 0,
  }) async {
    try {
      final hasPermission = await _checkNotificationPermission();
      if (!hasPermission) return;

      await _requestExactAlarmPermission();

      final androidDetails = AndroidNotificationDetails(
        'preaching_report_channel_id',
        'Rapport de prédication',
        channelDescription: 'Rappel mensuel pour envoyer le rapport de prédication',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        actions: [
          AndroidNotificationAction(
            'id_dismiss',
            i18n().action_later,
          ),
        ],
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      // Prochain 1er du mois à l'heure choisie
      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, 1, hour, minute);

      // Si le 1er de ce mois est déjà passé, programmer pour le mois suivant
      // (TZDateTime gère le dépassement de mois : 13 => janvier de l'année suivante)
      if (scheduledDate.isBefore(now)) {
        scheduledDate = tz.TZDateTime(tz.local, now.year, now.month + 1, 1, hour, minute);
      }

      await notificationPlugin.zonedSchedule(
        id: 102,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exact,
        title: 'Rapport de prédication',
        body: "N'oubliez pas d'envoyer votre rapport du mois de prédication.",
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime, // Répète chaque mois le même jour à la même heure
      );

      print('Rappel du rapport de prédication programmé le 1er à ${hour}h${minute.toString().padLeft(2, '0')}');
    } catch (e) {
      print('Erreur lors de la programmation du rappel du rapport de prédication: $e');
    }
  }

  Future<void> cancelPreachingReportReminder() async {
    await cancelNotification(102);
    print('Rappel du rapport de prédication annulé');
  }

  Future<bool> isPreachingReportReminderActive() async {
    final pendingNotifications = await notificationPlugin.pendingNotificationRequests();
    return pendingNotifications.any((notification) => notification.id == 102);
  }

  // Demander permission pour les alarmes exactes (Android 12+)
  Future<void> _requestExactAlarmPermission() async {
    if (await Permission.scheduleExactAlarm.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  // Annuler le rappel quotidien
  Future<void> cancelDailyTextReminder() async {
    await cancelNotification(100);
    print('Rappel quotidien annulé');
  }

  Future<void> cancelBibleReadingReminder() async {
    await cancelNotification(101);
    print('Rappel quotidien annulé');
  }

  // Vérifier si le rappel est programmé
  Future<bool> isDailyTextReminderActive() async {
    final pendingNotifications = await notificationPlugin.pendingNotificationRequests();
    return pendingNotifications.any((notification) => notification.id == 100);
  }

  Future<bool> isBibleReadingReminderActive() async {
    final pendingNotifications = await notificationPlugin.pendingNotificationRequests();
    return pendingNotifications.any((notification) => notification.id == 101);
  }

  /// Au premier lancement : demande l'autorisation des alertes, une seule fois.
  Future<void> requestPermissionOnce() async {
    if (!Platform.isAndroid) return;
    final prefs = AppSharedPreferences().sharedPreferences;
    if (prefs.getBool('notification_permission_asked') ?? false) return;
    await prefs.setBool('notification_permission_asked', true);
    await _checkNotificationPermission();
  }

  Future<bool> _checkNotificationPermission() async {
    final status = await Permission.notification.status;
    print('Status actuel des notifications: $status');

    if (status.isGranted) {
      return true;
    } 
    else if (status.isDenied) {
      final result = await Permission.notification.request();
      return result.isGranted;
    }

    return false;
  }
}

/// Fuseau de l'appareil, sans greffon natif : la zone dont le décalage correspond toute l'année à celui du
/// système (heure d'été comprise). Sert à programmer les rappels à l'heure locale.
tz.Location deviceLocation() {
  final year = DateTime.now().year;
  final samples = [for (var month = 1; month <= 12; month++) DateTime.utc(year, month, 15, 12)];
  bool matches(tz.Location location) => samples.every(
    (at) => tz.TZDateTime.from(at, location).timeZoneOffset == at.toLocal().timeZoneOffset,
  );
  final locations = tz.timeZoneDatabase.locations;
  // Les zones les plus courantes d'abord : à décalage égal, elles suivent les mêmes règles à l'avenir
  for (final name in const [
    'Europe/Paris', 'Europe/London', 'America/New_York', 'America/Chicago', 'America/Denver',
    'America/Los_Angeles', 'America/Sao_Paulo', 'America/Martinique', 'America/Guadeloupe', 'America/Cayenne',
    'America/Toronto', 'Africa/Abidjan', 'Africa/Kinshasa', 'Indian/Reunion', 'Indian/Antananarivo',
    'Pacific/Noumea', 'Pacific/Tahiti', 'Asia/Tokyo', 'Australia/Sydney',
  ]) {
    final location = locations[name];
    if (location != null && matches(location)) return location;
  }
  return locations.values.firstWhere(matches, orElse: () => tz.UTC);
}
