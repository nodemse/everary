import 'package:everary/i18n/i18n.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/jwhub/jwhub_api.dart';
import 'package:everary/features/jwhub/jwhub_page.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/jwhub/jwhub_sync_webview.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// En-tête de la page Personnel : connexion à JW Hub, puis résumé du compte.
class JwHubBanner extends StatefulWidget {
  const JwHubBanner({super.key});

  @override
  State<JwHubBanner> createState() => _JwHubBannerState();
}

class _JwHubBannerState extends State<JwHubBanner> {
  final JwHubService _account = JwHubService.instance;

  /// Actualisation silencieuse en cours (WebView d'un pixel).
  bool _refreshing = false;
  bool _tried = false;
  Timer? _timeout;

  @override
  void initState() {
    super.initState();
    _account.addListener(_onAccountChanged);
    _onAccountChanged();
  }

  @override
  void dispose() {
    _account.removeListener(_onAccountChanged);
    _timeout?.cancel();
    super.dispose();
  }

  void _onAccountChanged() {
    if (_tried || !_account.isStale) {
      if (mounted) setState(() {});
      return;
    }
    _tried = true;
    _refresh();
  }

  /// Directement avec les cookies ; la WebView ne sert que si une session est à rouvrir.
  Future<void> _refresh() async {
    if (await JwHubApi.refresh() || !mounted) return;
    _refreshing = true;
    _timeout = Timer(const Duration(seconds: 120), () {
      if (!mounted || !_refreshing) return;
      _refreshing = false;
      _account.markNeedsLogin();
    });
    if (mounted) setState(() {});
  }

  void _onSynced() {
    _timeout?.cancel();
    setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final connected = _account.isConnected;
    final next = _account.upcomingEvents.firstOrNull;

    final subtitle = !connected
        ? i18n().hub_sign_in_subtitle
        : _account.needsLogin
            ? i18n().hub_session_expired
            : [
                [..._account.roles, _account.congregationName].where((e) => e.isNotEmpty).join(' · '),
                if (next != null) '${next.label} · ${formatJwHubEventDates(next)}',
              ].where((e) => e.isNotEmpty).join('\n');

    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: () => showPage(const JwHubPage()),
            leading: const JwHubAvatar(),
            title: Text(
              connected ? _account.displayName : i18n().hub_sign_in,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(subtitle, maxLines: 3, overflow: TextOverflow.ellipsis),
            trailing: const Icon(JwIcons.chevron_right, size: AppSpacing.s20),
          ),
        ),
        if (_refreshing)
          IgnorePointer(child: SizedBox(width: 1, height: 1, child: JwHubSyncWebview(onSynced: _onSynced))),
      ],
    );
  }
}
