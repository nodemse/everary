import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/main.dart' show webViewEnvironment;

/// WebView ouverte sur JW Hub. Dès que la session est valide, elle lit les API
/// du compte, les enregistre puis appelle [onSynced].
class JwHubSyncWebview extends StatefulWidget {
  final VoidCallback onSynced;

  const JwHubSyncWebview({super.key, required this.onSynced});

  @override
  State<JwHubSyncWebview> createState() => _JwHubSyncWebviewState();
}

class _JwHubSyncWebviewState extends State<JwHubSyncWebview> {
  WebviewPlusController? _controller;
  Timer? _timer;
  bool _busy = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // La connexion passe par plusieurs redirections : on vérifie régulièrement
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Lance la lecture des API (une fois) sur hub.jw.org et renvoie le résultat quand il est prêt.
  String _script() {
    final now = DateTime.now();
    String day(DateTime d) => d.toIso8601String().substring(0, 10);
    final start = day(DateTime(now.year, now.month - 2, 1));
    final end = day(DateTime(now.year + 1, now.month, 1));

    return '''
(function() {
  if (location.hostname !== 'hub.jw.org') return '';
  if (window.__everary === undefined) {
    window.__everary = '';
    (async function() {
      try {
        const token = document.cookie.match(/(?:^|; )XSRF-TOKEN=([^;]*)/);
        const headers = {'Accept': 'application/json', 'X-Requested-With': 'XMLHttpRequest'};
        if (token) headers['X-XSRF-TOKEN'] = decodeURIComponent(token[1]);
        const get = async function(url) {
          const response = await fetch(url, {credentials: 'include', headers: headers, redirect: 'manual'});
          if (!response.ok) throw new Error(response.status);
          return response.json();
        };
        const optional = (url) => get(url).catch(() => null);
        const whoami = await get('/home/api/whoami');
        const [overview, events, access] = await Promise.all([
          optional('/profile/api/overview?languageGuid=c6d09e3c-9644-4f06-ac58-8c146429474e'),
          optional('/home/api/person/events?timeZone=Europe%2FParis&startDate=$start&endDate=$end'),
          optional('/home/api/personAccess'),
        ]);
        window.__everary = JSON.stringify({whoami: whoami, overview: overview, events: events, access: access});
      } catch (e) {
        window.__everary = undefined; // pas encore connecté : nouvel essai au prochain passage
      }
    })();
  }
  return window.__everary || '';
})();
''';
  }

  Future<void> _poll() async {
    final controller = _controller;
    if (controller == null || _busy || _done) return;
    _busy = true;
    try {
      dynamic result = await controller.evaluateJavascript(_script());
      // Selon la plateforme, la chaîne revient brute ou ré-encodée en JSON
      while (result is String && result.isNotEmpty) {
        result = jsonDecode(result);
      }
      if (result is Map && result['whoami'] is Map && mounted) {
        _done = true;
        await JwHubService.instance.save(result.cast<String, dynamic>());
        if (mounted) widget.onSynced();
      }
    } catch (e) {
      debugPrint('JW Hub : page pas encore prête ($e)');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WebviewWidget(
      webViewEnvironment: webViewEnvironment,
      initialUrl: 'https://hub.jw.org/home',
      onWebViewCreated: (controller) => _controller = controller,
    );
  }
}
