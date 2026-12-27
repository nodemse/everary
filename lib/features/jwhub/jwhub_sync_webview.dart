import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/features/jwhub/jwhub_api.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/main.dart' show webViewEnvironment;

/// WebView ouverte sur JW Hub. Dès que la session est valide, elle parcourt les rubriques,
/// lit leurs API, enregistre le tout puis appelle [onSynced].
class JwHubSyncWebview extends StatefulWidget {
  final VoidCallback onSynced;

  /// Appelé dès que la connexion est faite et l'accueil enregistré : les autres
  /// rubriques se lisent ensuite sans que la WebView ait besoin d'être visible.
  final VoidCallback? onConnected;

  const JwHubSyncWebview({super.key, required this.onSynced, this.onConnected});

  @override
  State<JwHubSyncWebview> createState() => _JwHubSyncWebviewState();
}

class _JwHubSyncWebviewState extends State<JwHubSyncWebview> {
  /// Passages (toutes les 2 s) accordés à une rubrique, et essais de lecture de ses API.
  static const int _maxTicks = 15;
  static const int _maxAttempts = 3;

  final List<JwHubSection> _todo = jwHubSections();
  final Map<String, dynamic> _payload = {};
  final Map<String, String> _errors = {};

  WebviewPlusController? _controller;
  Timer? _timer;
  int _step = 0;
  int _ticks = 0;
  int _attempts = 0;
  bool _busy = false;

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

  /// Lance la lecture des API (une fois) sur la rubrique et renvoie le résultat quand il est prêt.
  String _script(JwHubSection step) => '''
(function() {
  if (location.hostname !== 'hub.jw.org' || !location.pathname.startsWith('/${step.section}')) return '';
  if (document.readyState !== 'complete') return '';
  if (window.__everary === undefined) {
    window.__everary = '';
    (async function() {
      const headers = {'Accept': 'application/json', 'X-Requested-With': 'XMLHttpRequest'};
      const token = document.cookie.match(/(?:^|; )XSRF-TOKEN=([^;]*)/);
      if (token) headers['X-XSRF-TOKEN'] = decodeURIComponent(token[1]);
      const data = {}, errors = {};
      await Promise.all(Object.entries(${jsonEncode(step.urls)}).map(async function([key, url]) {
        try {
          const response = await fetch(url, {credentials: 'include', headers: headers, redirect: 'manual'});
          if (!response.ok) throw new Error(response.status || 'redirection');
          data[key] = await response.json();
        } catch (e) {
          errors[key] = e.message;
        }
      }));
      window.__everary = JSON.stringify({data: data, errors: errors, userAgent: navigator.userAgent});
    })();
  }
  return window.__everary || '';
})();
''';

  Future<void> _poll() async {
    final controller = _controller;
    if (controller == null || _busy || _step >= _todo.length) return;
    _busy = true;
    final step = _todo[_step];
    // La première rubrique attend la connexion, sans limite de temps
    final bool isHome = _step == 0;
    try {
      dynamic result = await controller.evaluateJavascript(_script(step));
      // Selon la plateforme, la chaîne revient brute ou ré-encodée en JSON
      while (result is String && result.isNotEmpty) {
        result = jsonDecode(result);
      }
      if (!mounted) return;

      if (result is Map) {
        final data = (result['data'] as Map).cast<String, dynamic>();
        final errors = (result['errors'] as Map).cast<String, dynamic>();
        final bool retry = isHome ? data['whoami'] is! Map : errors.isNotEmpty && ++_attempts < _maxAttempts;
        if (retry) {
          await controller.evaluateJavascript('window.__everary = undefined;');
          return;
        }
        _payload.addAll(data);
        _payload['userAgent'] = result['userAgent'];
        errors.forEach((key, value) => _errors[key] = value.toString());
        if (isHome && widget.onConnected != null) {
          await JwHubService.instance.save({..._payload, 'errors': _errors});
          if (!mounted) return;
          widget.onConnected!();
        }
        await _next(controller);
      } else if (!isHome && ++_ticks >= _maxTicks) {
        for (final key in step.urls.keys) {
          _errors[key] = 'page non chargée';
        }
        await _next(controller);
      }
    } catch (e) {
      debugPrint('JW Hub : page pas encore prête ($e)');
    } finally {
      _busy = false;
    }
  }

  Future<void> _next(WebviewPlusController controller) async {
    _step++;
    _ticks = 0;
    _attempts = 0;
    if (_step < _todo.length) {
      await controller.loadUrl('https://hub.jw.org/${_todo[_step].section}');
      return;
    }
    await JwHubService.instance.save({..._payload, 'errors': _errors, 'cookies': await JwHubApi.readCookies()});
    if (mounted) widget.onSynced();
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
