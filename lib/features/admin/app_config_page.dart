import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/admin/app_config_editor.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/app_switch.dart';

/// Réglages de l'application pour tous les utilisateurs (administrateur).
class AppConfigPage extends StatefulWidget {
  const AppConfigPage({super.key});

  @override
  State<AppConfigPage> createState() => _AppConfigPageState();
}

class _AppConfigPageState extends State<AppConfigPage> {
  final _token = TextEditingController();
  final Map<String, TextEditingController> _fields = {};
  Map<String, dynamic>? _json;
  bool _busy = false;
  bool _showAgain = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    AppConfigEditor.token().then((value) {
      _token.text = value;
      if (value.isNotEmpty) _load();
    });
  }

  @override
  void dispose() {
    _token.dispose();
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _section(Map<String, dynamic> parent, String key) =>
      parent.putIfAbsent(key, () => <String, dynamic>{}) as Map<String, dynamic>;

  Map<String, dynamic> get _app => _section(_json!, 'app');
  Map<String, dynamic> get _banner => _section(_section(_json!, 'messages'), 'banner');
  Map<String, dynamic> get _dialog => _section(_section(_json!, 'messages'), 'dialog');
  Map<String, dynamic> get _toolbox => _section(_json!, 'teachingToolbox');

  String _explain(Object error) {
    if (error is DioException) {
      return switch (error.response?.statusCode) {
        401 => 'Jeton refusé par GitHub.',
        403 || 404 => "Le jeton n'a pas le droit d'écrire dans le dépôt (Contents : Read and write).",
        409 || 422 => 'Le fichier a changé entre-temps : réessayez.',
        _ => 'Connexion à GitHub impossible.',
      };
    }
    return '$error';
  }

  void _fill(Map<String, dynamic> json) {
    _json = json;
    String text(Map map, String key) => '${map[key] ?? ''}';
    final values = {
      'bannerTitle': text(_banner, 'title'),
      'bannerContent': text(_banner, 'content'),
      'dialogTitle': text(_dialog, 'title'),
      'dialogContent': text(_dialog, 'content'),
      'disabledMessage': text(_app, 'disabledMessage'),
      'minSupportedVersion': text(_app, 'minSupportedVersion'),
      'blacklistedDevices': (_app['blacklistedDevices'] as List? ?? const []).join('\n'),
      'memorials': (json['memorials'] as Map? ?? const {}).values.join('\n'),
    };
    values.forEach((key, value) => _fields.putIfAbsent(key, TextEditingController.new).text = value);
  }

  Future<void> _load() async {
    await AppConfigEditor.saveToken(_token.text);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final current = await AppConfigEditor.load();
      _fill(current.json);
    } catch (e) {
      _error = _explain(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    String value(String key) => _fields[key]!.text.trim();
    List<String> lines(String key) => value(key).split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    final memorials = <String, String>{};
    for (final line in lines('memorials')) {
      final date = DateTime.tryParse(line);
      if (date == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(line)) {
        showBottomMessage('Date du Mémorial à écrire AAAA-MM-JJ : $line');
        return;
      }
      memorials['${date.year}'] = line;
    }

    _banner
      ..['title'] = value('bannerTitle')
      ..['content'] = value('bannerContent');
    _dialog
      ..['title'] = value('dialogTitle')
      ..['content'] = value('dialogContent');
    // Un dialogue n'est montré qu'une fois par identifiant : un nouveau le réaffiche à tous
    if (_showAgain || '${_dialog['id'] ?? ''}'.isEmpty) _dialog['id'] = '${DateTime.now().millisecondsSinceEpoch}';
    _app
      ..['disabledMessage'] = value('disabledMessage')
      ..['minSupportedVersion'] = value('minSupportedVersion')
      ..['blacklistedDevices'] = lines('blacklistedDevices');
    _json!['memorials'] = memorials;

    final confirmed = await showAppDialog<bool>(
      context: context,
      titleText: 'Publier pour tout le monde ?',
      contentText: _app['enabled'] == false
          ? "Attention : l'application sera BLOQUÉE pour tous les utilisateurs."
          : 'Ces réglages seront appliqués chez tous les utilisateurs.',
      buttons: [
        AppDialogButton(label: 'ANNULER'),
        AppDialogButton(label: 'PUBLIER', result: true),
      ],
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final published = await AppConfigEditor.save(_json!);
      await AppSharedPreferences().setAppConfigCache(jsonEncode(published));
      AppConfigService().applyLocal(published);
      _fill(published);
      _showAgain = false;
      showBottomMessage('Publié. Visible par tous dans quelques minutes.');
    } catch (e) {
      _error = _explain(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.s16, bottom: AppSpacing.s8),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      );

  Widget _input(String key, String label, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s10),
        child: TextField(
          controller: _fields[key],
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines * 3,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        ),
      );

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged) => Row(
        children: [
          Expanded(child: Text(label)),
          AppSwitch(value: value, onChanged: (v) => setState(() => onChanged(v))),
        ],
      );

  /// Ordre d'une grille de la boîte à outils : on fait glisser ; -1 est un séparateur.
  Widget _order(String key, String title) {
    final titles = AppDataService().toolboxTitles;
    final order = List<int>.from((_toolbox[key] as List? ?? const []).map((e) => (e as num).toInt()));
    void write() => setState(() => _toolbox[key] = order);
    final missing = titles.keys.where((id) => !order.contains(id)).toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(title),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          onReorderItem: (from, to) {
            final id = order.removeAt(from);
            order.insert(to, id);
            write();
          },
          children: [
            for (final (index, id) in order.indexed)
              ListTile(
                key: ValueKey('$key-$index-$id'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(id == -1 ? '— séparateur —' : titles[id] ?? 'Publication n° $id'),
                leading: IconButton(
                  tooltip: 'Retirer',
                  icon: const Icon(JwIcons.x, size: 18),
                  onPressed: () {
                    order.removeAt(index);
                    write();
                  },
                ),
              ),
          ],
        ),
        Wrap(
          spacing: AppSpacing.s8,
          children: [
            ActionChip(
              label: const Text('+ séparateur'),
              onPressed: () {
                order.add(-1);
                write();
              },
            ),
            for (final id in missing)
              ActionChip(
                label: Text('+ ${titles[id]}'),
                onPressed: () {
                  order.add(id);
                  write();
                },
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(title: "Configuration de l'application"),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          TextField(
            controller: _token,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Jeton GitHub', border: OutlineInputBorder()),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'github.com → Settings → Developer settings → Fine-grained tokens : dépôt everary seulement, '
            'permission « Contents : Read and write ». Ne le partagez jamais.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          TextButton(onPressed: _busy ? null : _load, child: const Text('CHARGER LA CONFIGURATION')),
          if (_busy) const LinearProgressIndicator(),
          if (_error.isNotEmpty) Text(_error, style: const TextStyle(color: Colors.red)),
          if (_json != null) ...[
            _title('Bannière'),
            _switch('Afficher la bannière', _banner['enabled'] == true, (v) => _banner['enabled'] = v),
            const SizedBox(height: AppSpacing.s8),
            _input('bannerTitle', 'Titre (le texte de la bannière)'),
            _input('bannerContent', 'Détail au toucher (HTML)', lines: 3),
            _title('Message au démarrage'),
            _switch('Afficher le message', _dialog['enabled'] == true, (v) => _dialog['enabled'] = v),
            _switch('Le remontrer à ceux qui l\'ont déjà vu', _showAgain, (v) => _showAgain = v),
            const SizedBox(height: AppSpacing.s8),
            _input('dialogTitle', 'Titre'),
            _input('dialogContent', 'Contenu (HTML)', lines: 3),
            _title('Application et mises à jour'),
            _switch('Application active', _app['enabled'] != false, (v) => _app['enabled'] = v),
            _switch('Mise à jour obligatoire', _app['mandatory'] == true, (v) => _app['mandatory'] = v),
            _switch('Mise à jour pour les administrateurs seulement', _app['adminOnlyUpdate'] == true,
                (v) => _app['adminOnlyUpdate'] = v),
            const SizedBox(height: AppSpacing.s8),
            _input('minSupportedVersion', 'Version minimale acceptée'),
            _input('disabledMessage', "Message quand l'application est désactivée", lines: 2),
            _input('blacklistedDevices', 'Comptes bloqués (un identifiant par ligne)', lines: 2),
            _title('Mémorial'),
            _input('memorials', 'Une date AAAA-MM-JJ par ligne', lines: 3),
            _order('toolboxOrder', 'Boîte à outils'),
            _order('tractsOrder', 'Tracts'),
            const SizedBox(height: AppSpacing.s16),
            FilledButton(onPressed: _busy ? null : _save, child: const Text('PUBLIER')),
            const SizedBox(height: AppSpacing.s16),
          ],
        ],
      ),
    );
  }
}
