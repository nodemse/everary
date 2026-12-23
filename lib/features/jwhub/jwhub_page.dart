import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/jwhub/jwhub_sync_webview.dart';
import 'package:everary/features/personal/pages/edit_me_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

/// Photo du compte, ou icône tant qu'il n'y en a pas.
class JwHubAvatar extends StatelessWidget {
  final double radius;

  const JwHubAvatar({super.key, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final photo = JwHubService.instance.photoFile;
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
      foregroundImage: photo == null ? null : FileImage(photo),
      child: Icon(JwIcons.brother, size: radius, color: Theme.of(context).primaryColor),
    );
  }
}

String formatJwHubEventDates(JwHubEvent event) {
  final format = DateFormat(event.isAllDay ? 'EEEE d MMMM y' : 'EEEE d MMMM y, HH:mm', getSafeLocale());
  final sameDay = DateUtils.isSameDay(event.start, event.end);
  return sameDay ? format.format(event.start) : '${format.format(event.start)} → ${format.format(event.end)}';
}

/// Mon compte JW Hub : connexion, profil, événements et accès.
class JwHubPage extends StatefulWidget {
  const JwHubPage({super.key});

  @override
  State<JwHubPage> createState() => _JwHubPageState();
}

class _JwHubPageState extends State<JwHubPage> {
  final JwHubService _account = JwHubService.instance;

  /// La WebView est affichée tant qu'il faut se connecter ou actualiser.
  late bool _syncing = !_account.isConnected || _account.needsLogin;

  Future<void> _disconnect() async {
    await _account.disconnect();
    await WebviewCacheManager.clearCookies();
    JwDocsData.cache.clear();
    if (mounted) setState(() => _syncing = true);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _account,
      builder: (context, _) => AppPage(
        appBar: MainAppBar(
          title: 'JW Hub',
          actions: [
            // Informations locales (baptême, statut, objectifs), utilisées par les rapports
            IconTextButton(
              text: 'Modifier mon profil local',
              icon: const Icon(JwIcons.brother),
              inMenu: true,
              onPressed: (_) => showPage(const EditMyProfilePage()),
            ),
            if (_account.isConnected) ...[
              IconTextButton(
                text: 'Actualiser',
                icon: const Icon(JwIcons.arrows_circular),
                onPressed: (_) => setState(() => _syncing = !_syncing),
              ),
              IconTextButton(text: 'Se déconnecter', icon: const Icon(JwIcons.x), inMenu: true, onPressed: (_) => _disconnect()),
            ],
          ],
        ),
        body: _syncing
            ? JwHubSyncWebview(onSynced: () => setState(() => _syncing = false))
            : _buildAccount(context),
      ),
    );
  }

  Widget _buildAccount(BuildContext context) {
    final syncedAt = _account.syncedAt;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
        child: ListView(
          padding: EdgeInsets.all(AppDimensions.getContentPadding()),
          children: [
            Center(child: JwHubAvatar(radius: 56)),
            const SizedBox(height: AppSpacing.s12),
            Text(_account.displayName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(_account.congregationName, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.s8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [for (final role in _account.roles) Chip(label: Text(role))],
            ),
            _section('Événements à venir', [
              for (final event in _account.upcomingEvents)
                _tile(
                  event.isAssembly ? JwIcons.arena : JwIcons.calendar,
                  event.label,
                  [formatJwHubEventDates(event), event.title, event.location].where((e) => e.isNotEmpty).join('\n'),
                ),
            ]),
            _section('Coordonnées', [
              for (final email in _account.emails) _tile(JwIcons.envelope, email),
              for (final phone in _account.phones) _tile(JwIcons.brother, phone),
              for (final address in _account.addresses) _tile(JwIcons.kingdom_hall, address),
              if (_account.identificationNumber.isNotEmpty) _tile(JwIcons.information_packet, _account.identificationNumber, 'Identifiant'),
            ]),
            _section('Langues', [for (final language in _account.languages) _tile(JwIcons.language, language)]),
            _section('Accès', [for (final (name, type) in _account.domains) _tile(JwIcons.checklist, name, type)]),
            if (syncedAt != null) ...[
              const SizedBox(height: AppSpacing.s20),
              Text(
                'Actualisé le ${DateFormat('d MMMM y à HH:mm', getSafeLocale()).format(syncedAt)}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.s20),
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ...children,
      ],
    );
  }

  Widget _tile(IconData icon, String title, [String? subtitle]) => Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: Theme.of(context).primaryColor),
          title: SelectableText(title),
          subtitle: subtitle == null || subtitle.isEmpty ? null : Text(subtitle),
        ),
      );
}
