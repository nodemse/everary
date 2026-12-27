import 'package:everary/shared/widgets/color_picker_host.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/features/settings/personalization.dart';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/app/services/config/app_settings_controller.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/webview/webview_settings_service.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Applique un thème à toute l'application, documents ouverts compris.
Future<void> applyTheme(BuildContext context, EveraryTheme theme) async {
  final mode = AppSettingsController().themeMode;
  final isDark = mode == ThemeMode.system
      ? MediaQuery.platformBrightnessOf(context) == Brightness.dark
      : mode == ThemeMode.dark;
  await EveraryThemes.select(theme);
  EverarySettings().newDesign.value = theme.newDesign;
  EveraryThemes.changes.value++;
  WebViewSettingsService().updateTheme(isDark);
}

/// Fenêtre de choix du thème, avec l'aperçu de chacun : même présentation que l'historique.
Future<void> showThemeDialog(BuildContext context) async {
  final themes = [...EveraryThemes.builtIn, ...await loadCustomThemes()];
  final dialogContext = GlobalKeyService.currentPageKey?.currentContext ?? context;
  if (!dialogContext.mounted) return;

  final Color subtitleColor = Theme.of(dialogContext).brightness == Brightness.dark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
  final searchController = TextEditingController();
  var filtered = themes;
  EveraryTheme? picked;

  await showAppDialog<void>(
    context: dialogContext,
    titleText: i18n().theme_label,
    maxWidth: kMaxDialogWidth,
    useHorizontalPadding: true,
    content: StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          DialogSearchField(
            controller: searchController,
            hintText: i18n().search_hint,
            useHorizontalPadding: false,
            onChanged: (query) => setState(() {
              filtered = [
                for (final theme in themes)
                  if (normalize(theme.label).contains(normalize(query))) theme,
              ];
            }),
          ),
          const SizedBox(height: AppSpacing.s8),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final theme = filtered[index];
                final custom = !EveraryThemes.builtIn.contains(theme);
                return Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      picked = theme;
                      Navigator.of(context).pop();
                    },
                    child: Padding(
                      // 16 px = marge intérieure du champ de recherche : texte aligné avec celui du champ
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: AppSpacing.s6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(theme.label, style: const TextStyle(fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text(
                                  custom
                                      ? i18n().theme_mine
                                      : theme.newDesign
                                          ? i18n().theme_new
                                          : i18n().theme_classic,
                                  style: TextStyle(fontSize: 13, color: subtitleColor),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (EveraryThemes.current.id == theme.id) ...[
                            const SizedBox(width: AppSpacing.s8),
                            Icon(JwIcons.check, size: 20, color: Theme.of(context).primaryColor),
                          ],
                          const SizedBox(width: AppSpacing.s20),
                          SizedBox.square(dimension: 32, child: FittedBox(child: _ThemeSwatch(theme: theme))),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
    buttons: [
      AppDialogButton(label: i18n().theme_manage.toUpperCase(), closeDialog: true, onPressed: (_) => showPage(const ThemesPage())),
      AppDialogButton(label: i18n().action_close_upper, closeDialog: true),
    ],
  );
  if (picked != null && context.mounted) await applyTheme(context, picked!);
}

/// Thèmes créés par l'utilisateur.
Future<List<EveraryTheme>> loadCustomThemes() async {
  final items = await EveraryStore.instance.list(EveraryTypes.theme);
  return [
    for (final item in items) EveraryTheme.fromJson({...item.data, 'id': item.guid}),
  ];
}

class ThemesPage extends StatelessWidget {
  const ThemesPage({super.key});

  Future<void> _import() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    final path = files.isEmpty ? null : files.first.path;
    if (path == null) return;
    try {
      final json = jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
      if (json['format'] != 'everary-theme') throw const FormatException();
      final theme = EveraryTheme.fromJson(json);
      await EveraryStore.instance.save(EveraryItem(type: EveraryTypes.theme, data: theme.toJson()..remove('id')));
    } catch (_) {
      showBottomMessage(i18n().theme_import_error);
    }
  }

  Future<void> _export(EveraryTheme theme) async {
    final json = {...theme.toJson()..remove('id'), 'format': 'everary-theme'};
    final safeName = theme.label.replaceAll(RegExp(r'[^\p{L}\p{N} _-]', unicode: true), '').trim();
    final fileName = '${safeName.isEmpty ? 'theme' : safeName}.everarytheme';
    final bytes = utf8.encode(jsonEncode(json));
    if (isDesktop()) {
      await FilePicker.saveFile(fileName: fileName, bytes: bytes);
    } else {
      final file = File(p.join(PathService().userDataDirectory.parent.path, fileName));
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    }
  }

  Widget _tile(BuildContext context, EveraryTheme theme, {bool custom = false}) {
    final selected = EveraryThemes.current.id == theme.id;
    return EveraryTile(
      title: theme.label,
      leading: _ThemeSwatch(theme: theme),
      onTap: () => applyTheme(context, theme),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) Icon(JwIcons.check, color: Theme.of(context).primaryColor),
          EveraryMenu(
            entries: {
              if (custom) i18n().theme_edit: () => showPage(ThemeEditorPage(theme: theme)),
              i18n().theme_duplicate: () => showPage(
                ThemeEditorPage(
                  theme: EveraryTheme(
                    id: '',
                    name: theme.label,
                    newDesign: theme.newDesign,
                    light: theme.light,
                    dark: theme.dark,
                  ),
                ),
              ),
              i18n().theme_share: () => _export(theme),
              if (custom)
                i18n().action_delete: () async {
                  if (!await confirmDeletion(context, theme.label)) return;
                  await EveraryStore.instance.delete(theme.id);
                  if (selected && context.mounted) await applyTheme(context, EveraryThemes.builtIn.first);
                },
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().theme_label,
      subTitle: i18n().theme_subtitle,
      onAdd: () => showPage(const ThemeEditorPage()),
      actions: [
        IconTextButton(
          text: i18n().common_reset,
          icon: const Icon(JwIcons.arrows_circular),
          onPressed: (_) async {
            await Personalization.resetKeys(['accent']);
            if (context.mounted) await applyTheme(context, EveraryThemes.builtIn.first);
          },
        ),
      ],
      body: ValueListenableBuilder<int>(
        valueListenable: EveraryThemes.changes,
        builder: (context, _, _) => EveraryListBuilder<List<EveraryTheme>>(
          load: loadCustomThemes,
          builder: (context, custom) => ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              EverarySectionTitle(i18n().theme_mine),
              for (final theme in custom) _tile(context, theme, custom: true),
              EveraryTile(title: i18n().theme_new_custom, icon: JwIcons.plus, onTap: () => showPage(const ThemeEditorPage())),
              EveraryTile(title: i18n().theme_import, icon: JwIcons.arrow_down, onTap: _import),
              EverarySectionTitle(i18n().theme_ready),
              for (final theme in EveraryThemes.builtIn) _tile(context, theme),
            ],
          ),
        ),
      ),
    );
  }
}

/// Couleurs effectivement affichées pour un mode d'un thème.
({Color accent, Color background, Color surface, Color bar, Color text}) _resolve(EveraryTheme theme, bool dark) {
  final colors = dark ? theme.dark : theme.light;
  final design = dark ? JwDesignColors.dark : JwDesignColors.light;
  final background = colors.background ?? (dark ? const Color(0xFF121212) : Colors.white);
  return (
    accent: colors.accent ?? (theme.newDesign ? design.link : const Color(0xFF4A6DA7)),
    background: background,
    surface: colors.surface ?? (dark ? const Color(0xFF1D1D1D) : const Color(0xFFF1F1F1)),
    bar: colors.bar ?? background,
    text: colors.text ?? (background.computeLuminance() < 0.4 ? Colors.white : const Color(0xFF222222)),
  );
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.theme});
  final EveraryTheme theme;

  Widget _half(bool dark) {
    final c = _resolve(theme, dark);
    return Expanded(
      child: ColoredBox(
        color: c.background,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 10, child: ColoredBox(color: c.bar)),
            Expanded(child: Center(child: CircleAvatar(radius: 6, backgroundColor: c.accent))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.newDesign ? AppRadius.r10 : 0),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.newDesign ? AppRadius.r10 : 0),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_half(false), _half(true)]),
    );
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.theme, required this.dark});
  final EveraryTheme theme;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final c = _resolve(theme, dark);
    final radius = theme.newDesign ? AppRadius.r10 : 0.0;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s8),
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.s6),
              decoration: BoxDecoration(color: c.bar, borderRadius: BorderRadius.circular(radius)),
              child: Text(dark ? i18n().theme_dark_part : i18n().theme_light_part, style: TextStyle(color: c.text, fontWeight: FontWeight.bold, fontSize: 13)),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.s8),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(radius)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i18n().theme_preview_text, style: TextStyle(color: c.text, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text('Jean 3:16', style: TextStyle(color: c.accent, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ThemeEditorPage extends StatefulWidget {
  const ThemeEditorPage({super.key, this.theme});

  /// Thème à modifier ; un id vide crée une copie.
  final EveraryTheme? theme;

  @override
  State<ThemeEditorPage> createState() => _ThemeEditorPageState();
}

class _ThemeEditorPageState extends State<ThemeEditorPage> {
  late final TextEditingController _name = TextEditingController(text: widget.theme?.name ?? i18n().theme_new_custom);
  late bool _newDesign = widget.theme?.newDesign ?? true;
  late ThemeColors _light = widget.theme?.light ?? const ThemeColors();
  late ThemeColors _dark = widget.theme?.dark ?? const ThemeColors();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  EveraryTheme get _theme => EveraryTheme(
    id: widget.theme?.id ?? '',
    name: _name.text.trim().isEmpty ? i18n().theme_new_custom : _name.text.trim(),
    newDesign: _newDesign,
    light: _light,
    dark: _dark,
  );

  Future<void> _save({required bool apply}) async {
    var theme = _theme;
    final item = (theme.id.isEmpty ? null : await EveraryStore.instance.get(theme.id)) ?? EveraryItem(type: EveraryTypes.theme);
    item.data = theme.toJson()..remove('id');
    await EveraryStore.instance.save(item);
    theme = EveraryTheme.fromJson({...item.data, 'id': item.guid});
    if (!mounted) return;
    if (apply || EveraryThemes.current.id == theme.id) await applyTheme(context, theme);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _pick(String title, Color initial, void Function(Color?) set) async {
    var picked = initial;
    await showAppDialog<void>(
      context: context,
      titleText: title,
      content: SingleChildScrollView(
        child: ColorPickerHost(child: ColorPicker(
          pickerColor: initial,
          labelTypes: const [],
          enableAlpha: false,
          hexInputBar: true,
          portraitOnly: true,
          colorPickerWidth: (MediaQuery.sizeOf(context).width * 0.7).clamp(200.0, 300.0),
          onColorChanged: (color) => picked = color,
        )),
      ),
      leftButtons: [
        AppDialogButton(label: i18n().theme_reset_color.toUpperCase(), onPressed: (_) => setState(() => set(null))),
      ],
      buttons: [
        AppDialogButton(label: i18n().action_cancel.toUpperCase()),
        AppDialogButton(label: i18n().action_ok.toUpperCase(), onPressed: (_) => setState(() => set(picked))),
      ],
    );
  }

  List<Widget> _colorRows(bool dark) {
    final colors = dark ? _dark : _light;
    final resolved = _resolve(_theme, dark);
    void update(ThemeColors next) => dark ? _dark = next : _light = next;
    Widget row(String title, String key, Color? own, Color shown) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
      title: Text(title),
      trailing: CircleAvatar(
        radius: 16,
        backgroundColor: Colors.grey.withValues(alpha: 0.5),
        child: CircleAvatar(radius: 15, backgroundColor: own ?? shown),
      ),
      onTap: () => _pick(title, own ?? shown, (color) => update((dark ? _dark : _light).replace(key, color))),
    );

    return [
      EverarySectionTitle(dark ? i18n().theme_dark_part : i18n().theme_light_part),
      row(i18n().theme_accent, 'accent', colors.accent, resolved.accent),
      row(i18n().theme_background, 'background', colors.background, resolved.background),
      row(i18n().theme_surface, 'surface', colors.surface, resolved.surface),
      row(i18n().theme_bar, 'bar', colors.bar, resolved.bar),
      row(i18n().theme_text, 'text', colors.text, resolved.text),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: widget.theme == null || widget.theme!.id.isEmpty ? i18n().theme_new_custom : i18n().theme_edit,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: TextField(controller: _name, decoration: InputDecoration(labelText: i18n().theme_name)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ThemePreview(theme: _theme, dark: false),
                const SizedBox(width: AppSpacing.s8),
                _ThemePreview(theme: _theme, dark: true),
              ],
            ),
          ),
          EverarySectionTitle(i18n().theme_base),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Wrap(
              spacing: AppSpacing.s8,
              children: [
                ChoiceChip(label: Text(i18n().theme_classic), selected: !_newDesign, onSelected: (_) => setState(() => _newDesign = false)),
                ChoiceChip(label: Text(i18n().theme_new), selected: _newDesign, onSelected: (_) => setState(() => _newDesign = true)),
              ],
            ),
          ),
          ..._colorRows(false),
          ..._colorRows(true),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton(onPressed: () => _save(apply: false), child: Text(i18n().everary_save)),
                FilledButton(onPressed: () => _save(apply: true), child: Text(i18n().theme_apply)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
