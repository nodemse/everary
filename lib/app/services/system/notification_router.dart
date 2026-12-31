import 'dart:async';

import 'package:everary/app/services/cloud/feedback_notifier.dart';
import 'package:everary/app/services/system/background_checks.dart';
import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/app/startup/auto_update.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/everary/everary_links.dart';
import 'package:everary/app/services/system/news_links.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Ouvre ce qu'une notification désigne, que l'application soit déjà ouverte ou en train de démarrer.
Future<void> openNotificationPayload(String payload) async {
  if (payload.isEmpty) return;
  try {
    // Au démarrage, la page principale puis le catalogue doivent être là, sinon rien ne s'ouvre
    await _waitFor(() => GlobalKeyService.mainPageKey.currentState != null, seconds: 15);
    await Future.delayed(const Duration(milliseconds: 300));

    if (payload == BackgroundChecks.payloadUpdate) {
      await EveraryAutoUpdater.updateNow();
      return;
    }
    await _waitFor(() => CatalogDatabase().ready.value, seconds: 15);

    if (payload == BackgroundChecks.payloadHome) {
      // Annonce : on l'affiche, sans s'arrêter à l'accueil
      await _waitFor(() => AppDataService().alerts.value.isNotEmpty, seconds: 8);
      GlobalKeyService.mainPageKey.currentState?.changeNavBarIndex(0, goToFirstPage: true);
      final alerts = AppDataService().alerts.value;
      if (alerts.isNotEmpty) showPageAlerts(alerts: alerts);
    } else if (payload.startsWith(NewsLinks.prefix)) {
      NewsLinks.open(payload);
    } else if (payload.startsWith(FeedbackNotifier.payloadPrefix)) {
      FeedbackNotifier.instance.open(payload);
    } else if (payload.startsWith(EveraryLinks.scheme)) {
      EveraryLinks.open(payload);
    } else {
      // Texte du jour : sa publication est repérée un peu après le catalogue
      if (payload.contains('daily')) {
        await _waitFor(() => AppDataService().dailyTextPublication.value != null, seconds: 8);
      }
      await DeeplinkService().processJwOrgUrl(payload);
    }
  } catch (e, stack) {
    AppLogger.logger.e('Notification non ouverte : $payload', error: e, stackTrace: stack);
  }
}

Future<void> _waitFor(bool Function() ready, {required int seconds}) async {
  for (var i = 0; i < seconds * 10 && !ready(); i++) {
    await Future.delayed(const Duration(milliseconds: 100));
  }
}
