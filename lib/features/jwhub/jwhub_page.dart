import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:intl/intl.dart' show DateFormat;
import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/maps_utils.dart';
import 'package:everary/features/jwhub/jwhub_event_dialog.dart';
import 'package:everary/features/jwhub/jwhub_api.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_service.dart';
import 'package:everary/features/jwhub/jwhub_sync_webview.dart';
import 'package:everary/features/personal/pages/edit_me_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';

/// Photo du compte, ou icône tant qu'il n'y en a pas.
class JwHubAvatar extends StatelessWidget {
  final double radius;

  const JwHubAvatar({super.key, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    // Écoute le compte : l'avatar est `const`, un setState du parent ne le redessine pas
    return ListenableBuilder(
      listenable: JwHubService.instance,
      builder: (context, _) {
        final photo = JwHubService.instance.photoFile;
        return CircleAvatar(
          radius: radius,
          backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
          foregroundImage: photo == null ? null : FileImage(photo),
          // L'icône ne sert qu'en l'absence de photo
          child: photo == null ? Icon(JwIcons.brother, size: radius, color: Theme.of(context).primaryColor) : null,
        );
      },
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

  /// La WebView ne s'affiche que pour se connecter, à la demande si un compte existe.
  late bool _syncing = !_account.isConnected;

  /// Connecté : la WebView termine la synchronisation, cachée derrière le compte.
  bool _background = false;

  bool _loading = false;

  Future<void> _refresh() async {
    if (_syncing) {
      setState(() => _syncing = false);
      return;
    }
    setState(() => _loading = true);
    final done = await JwHubApi.refresh();
    if (!mounted) return;
    setState(() => _loading = false);
    // Session expirée : on le signale, sans ouvrir la WebView de force
    if (!done) _account.markNeedsLogin();
  }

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
            if (_account.isConnected && !_background) ...[
              IconTextButton(
                text: 'Actualiser',
                icon: const Icon(JwIcons.arrows_circular),
                onPressed: (_) => _refresh(),
              ),
              IconTextButton(text: 'Se reconnecter', icon: const Icon(JwIcons.brother), inMenu: true, onPressed: (_) => setState(() => _syncing = true)),
              IconTextButton(text: 'Se déconnecter', icon: const Icon(JwIcons.x), inMenu: true, onPressed: (_) => _disconnect()),
            ],
          ],
        ),
        body: Stack(
          children: [
            if (_syncing)
              Positioned.fill(
                child: JwHubSyncWebview(
                  onConnected: () => setState(() => _background = true),
                  onSynced: () => setState(() {
                    _syncing = false;
                    _background = false;
                  }),
                ),
              ),
            // Posé par-dessus la WebView, qui continue de charger tant qu'elle reste montée
            if (!_syncing || _background)
              Positioned.fill(
                child: ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: Column(
                    children: [
                      if (_loading || _background) const LinearProgressIndicator(),
                      if (_account.needsLogin)
                        ListTile(
                          title: Text(i18n().hub_session_expired),
                          trailing: TextButton(onPressed: () => setState(() => _syncing = true), child: const Text('Se reconnecter')),
                        ),
                      Expanded(child: _buildAccount(context)),
                    ],
                  ),
                ),
              ),
          ],
        ),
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
            if (_account.syncErrors.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s12),
                child: Text(
                  'Non actualisé : ${_account.syncErrors.join(', ')}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            _section('Informations personnelles', [
              if (_account.birthDate != null)
                _tile(JwIcons.calendar, _day(_account.birthDate!), 'Date de naissance · ${_age(_account.birthDate!)} ans'),
              if (_account.birthCountry.isNotEmpty) _tile(JwIcons.language, _account.birthCountry, 'Pays de naissance'),
              if (_account.nationalities.isNotEmpty) _tile(JwIcons.language, _account.nationalities.join(', '), 'Nationalité'),
              if (_account.baptismDate != null) _tile(JwIcons.calendar, _day(_account.baptismDate!), 'Date de baptême'),
              if (_account.maritalStatus.isNotEmpty) _tile(JwIcons.brother, _account.maritalStatus, 'Situation familiale'),
              if (_account.spouseName.isNotEmpty) _tile(JwIcons.brother, _account.spouseName, 'Conjoint'),
              if (_account.marriageDate != null) _tile(JwIcons.calendar, _day(_account.marriageDate!), 'Date de mariage'),
              if (_account.fullPhotoFile != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.s8),
                      child: Image.file(_account.fullPhotoFile!, height: 220),
                    ),
                  ),
                ),
            ]),
            _section('Disponibilités', [
              if (_account.constructionAvailable != null)
                _tile(JwIcons.kingdom_hall, _account.constructionAvailable! ? 'Disponible' : 'Non disponible', 'Construction'),
              for (final (start, end) in _account.unavailablePeriods)
                _tile(JwIcons.x, _period(start, end), 'Indisponibilité'),
              if (_account.serviceAvailabilities.isNotEmpty)
                _tile(JwIcons.checklist, _account.serviceAvailabilities.join(', '), 'Service'),
              for (final (name, start, end, available) in _account.eventAvailabilities)
                _tile(
                  JwIcons.arena,
                  name,
                  [if (start != null) _period(start, end ?? start), available ? 'Disponible' : 'Non disponible'].join('\n'),
                ),
            ]),
            _section('Mes demandes', [
              for (final application in _account.applications)
                _tile(
                  JwIcons.envelope,
                  application.title,
                  [
                    application.status,
                    if (application.submittedOn != null) 'Envoyée le ${_day(application.submittedOn!)}',
                    if (application.expiresOn != null) 'Expire le ${_day(application.expiresOn!)}',
                  ].where((e) => e.isNotEmpty).join('\n'),
                ),
            ]),
            _section('Demandes possibles', [
              for (final application in _account.availableApplications)
                Material(
                  color: Colors.transparent,
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    leading: Icon(JwIcons.text_pencil, color: Theme.of(context).primaryColor),
                    title: Text(application.title),
                    subtitle: application.dueDate == null ? null : Text('À envoyer avant le ${_day(application.dueDate!)}'),
                    children: [if (application.details.isNotEmpty) Text(application.details)],
                  ),
                ),
            ]),
            _section('Événements à venir', [
              for (final event in _account.upcomingEvents)
                _tile(
                  event.isAssembly ? JwIcons.arena : JwIcons.calendar,
                  event.label,
                  [formatJwHubEventDates(event), event.title, event.location].where((e) => e.isNotEmpty).join('\n'),
                  () => showHubEventDialog(context, event),
                  [(JwIcons.plus, i18n().cal_add, () => addHubEventToCalendar(event))],
                ),
            ]),
            _section('Coordonnées', [
              for (final email in _account.emails)
                _tile(JwIcons.envelope, email, null, () => _open(Uri(scheme: 'mailto', path: email))),
              for (final phone in _account.phones)
                _tile(JwIcons.brother, phone, null, () => _open(Uri(scheme: 'tel', path: _digits(phone))), [
                  (JwIcons.speech_balloon, 'SMS', () => _open(Uri(scheme: 'sms', path: _digits(phone)))),
                ]),
              for (final address in _account.addresses)
                _tile(JwIcons.kingdom_hall, address, null, () => openDirections(address.replaceAll('\n', ', ')), [
                  (JwIcons.compass, i18n().terr_go, () => openDirections(address.replaceAll('\n', ', '))),
                ]),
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

  static String _day(DateTime date) => DateFormat('d MMMM y', getSafeLocale()).format(date);

  static String _period(DateTime start, DateTime end) =>
      DateUtils.isSameDay(start, end) ? _day(start) : 'Du ${_day(start)} au ${_day(end)}';

  static int _age(DateTime birth) {
    final now = DateTime.now();
    final hadBirthday = now.month > birth.month || (now.month == birth.month && now.day >= birth.day);
    return now.year - birth.year - (hadBirthday ? 0 : 1);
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

  static String _digits(String phone) => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  static Future<void> _open(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

  /// Ligne du profil ; [onTap] l'ouvre (e-mail, appel, itinéraire) et un appui long la copie.
  Widget _tile(IconData icon, String title,
          [String? subtitle, VoidCallback? onTap, List<(IconData, String, VoidCallback)> actions = const []]) =>
      Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: Theme.of(context).primaryColor),
          title: onTap == null ? SelectableText(title) : Text(title),
          subtitle: subtitle == null || subtitle.isEmpty ? null : Text(subtitle),
          onTap: onTap,
          onLongPress: onTap == null ? null : () => Clipboard.setData(ClipboardData(text: title)),
          trailing: actions.isEmpty
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  for (final (actionIcon, label, run) in actions)
                    IconButton(tooltip: label, icon: Icon(actionIcon, size: 22), onPressed: run),
                ]),
        ),
      );
}
