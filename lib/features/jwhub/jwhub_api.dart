import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/features/jwhub/jwhub_service.dart';

const String _french = 'languageGuid=c6d09e3c-9644-4f06-ac58-8c146429474e';

/// Une rubrique de JW Hub (/home, /profile...) et les API à y lire. Chaque rubrique a sa
/// propre session : ses cookies ne sont envoyés qu'à ses adresses.
typedef JwHubSection = ({String section, Map<String, String> urls});

List<JwHubSection> jwHubSections() {
  final now = DateTime.now();
  String day(DateTime d) => d.toIso8601String().substring(0, 10);
  final start = day(DateTime(now.year, now.month - 2, 1));
  final end = day(DateTime(now.year + 1, now.month, 1));

  return [
    (
      section: 'home',
      urls: {
        'whoami': '/home/api/whoami',
        'events': '/home/api/person/events?timeZone=Europe%2FParis&startDate=$start&endDate=$end',
        'access': '/home/api/personAccess',
      },
    ),
    (
      section: 'profile',
      urls: {
        'overview': '/profile/api/overview?$_french',
        'personal': '/profile/api/personal-information',
        'availability': '/profile/api/availability?$_french',
      },
    ),
    (section: 'applications', urls: {'applications': '/applications/api/publisher?$_french'}),
  ];
}

/// Actualisation du compte avec les cookies de la connexion, sans Webview.
class JwHubApi {
  /// Vrai si tout a été lu et enregistré. Faux : la session d'une rubrique est à
  /// rouvrir avec la Webview (ou les cookies ne sont pas lisibles ici).
  static Future<bool> refresh() async {
    if (kIsWeb) return false;
    try {
      // Même navigateur annoncé que celui qui a ouvert la session
      final userAgent = JwHubService.instance.userAgent;
      final dio = Dio(BaseOptions(
        baseUrl: 'https://hub.jw.org',
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        // Une redirection signifie que la session est expirée
        followRedirects: false,
        responseType: ResponseType.plain,
      ));

      final payload = <String, dynamic>{};
      for (final section in jwHubSections()) {
        final url = 'https://hub.jw.org/${section.section}/';
        for (final entry in section.urls.entries) {
          final cookies = await WebviewCookieManager.getCookies(url);
          if (cookies == null) return false;
          final token = RegExp(r'(?:^|; )XSRF-TOKEN=([^;]*)').firstMatch(cookies)?.group(1);
          final response = await dio.get<String>(
            entry.value,
            options: Options(headers: {
              'Accept': 'application/json',
              'Cookie': cookies,
              'User-Agent': ?userAgent,
              'X-Requested-With': 'XMLHttpRequest',
              if (token != null) 'X-XSRF-TOKEN': Uri.decodeComponent(token),
            }),
          );
          // Cookies renouvelés par le serveur : on les rend à la Webview pour garder la session
          final renewed = response.headers['set-cookie'];
          if (renewed != null) await WebviewCookieManager.setCookies(url, renewed);
          payload[entry.key] = jsonDecode(response.data!);
        }
      }
      if (payload['whoami'] is! Map) return false;
      await JwHubService.instance.save(payload);
      return true;
    } catch (e) {
      // Ne jamais journaliser les en-têtes : ils contiennent les cookies
      debugPrint('JW Hub : actualisation directe impossible (${e.runtimeType})');
      return false;
    }
  }
}
