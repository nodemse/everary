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
  /// Vrai si le compte a été relu et enregistré. Comme avec la Webview, une API
  /// secondaire en échec est signalée sans annuler le reste. Faux : la session est
  /// à rouvrir avec la Webview (ou il n'y a aucun cookie à utiliser).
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

      // Nos cookies enregistrés d'abord : sous Windows, ceux de la Webview sont
      // illisibles tant qu'aucune n'a été créée depuis le lancement
      final jar = Map<String, String>.of(JwHubService.instance.cookies);
      final payload = <String, dynamic>{};
      final errors = <String, String>{};
      for (final section in jwHubSections()) {
        final url = 'https://hub.jw.org/${section.section}/';
        for (final entry in section.urls.entries) {
          final cookies = jar[section.section] ?? await WebviewCookieManager.getCookies(url);
          if (cookies == null) {
            errors[entry.key] = 'aucun cookie';
            continue;
          }
          final token = RegExp(r'(?:^|; )XSRF-TOKEN=([^;]*)').firstMatch(cookies)?.group(1);
          try {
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
            jar[section.section] = _mergeCookies(cookies, renewed ?? const []);
            payload[entry.key] = jsonDecode(response.data!);
          } on DioException catch (e) {
            errors[entry.key] = '${e.response?.statusCode ?? e.type.name}';
          } on FormatException {
            errors[entry.key] = 'réponse illisible';
          }
        }
      }
      // Ne jamais journaliser les en-têtes : ils contiennent les cookies
      if (errors.isNotEmpty) debugPrint('JW Hub : actualisation directe, échecs : $errors');
      if (payload['whoami'] is! Map) return false;
      await JwHubService.instance.save({...payload, 'errors': errors, 'cookies': jar});
      return true;
    } catch (e) {
      debugPrint('JW Hub : actualisation directe impossible (${e.runtimeType})');
      return false;
    }
  }

  /// Les cookies de chaque rubrique, à lire tant que la Webview de connexion est ouverte.
  static Future<Map<String, String>> readCookies() async {
    final jar = <String, String>{};
    for (final section in jwHubSections()) {
      final cookies = await WebviewCookieManager.getCookies('https://hub.jw.org/${section.section}/');
      if (cookies != null) jar[section.section] = cookies;
    }
    return jar;
  }

  /// Applique des en-têtes `Set-Cookie` à une valeur d'en-tête `Cookie`.
  static String _mergeCookies(String header, List<String> setCookies) {
    final cookies = <String, String>{};
    for (final pair in [...header.split('; '), for (final line in setCookies) line.split(';').first]) {
      final separator = pair.indexOf('=');
      if (separator <= 0) continue;
      final name = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1);
      // Valeur vide : le serveur supprime le cookie
      value.isEmpty ? cookies.remove(name) : cookies[name] = value;
    }
    return cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }
}
