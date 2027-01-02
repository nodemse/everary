import 'package:everary/shared/widgets/jw_card_grid.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Centre le contenu et borne sa largeur (kMaxMenuItemWidth par défaut) : comme JW Library,
/// jamais de contenu qui s'étire d'un bord à l'autre d'une fenêtre large. À mettre dans le
/// `body` de n'importe quelle page (Accueil, Bibliothèque, Prédication…).
class CenteredMaxWidth extends StatelessWidget {
  const CenteredMaxWidth({super.key, required this.child, this.maxWidth = kMaxMenuItemWidth});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      left: false,
      right: false,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

/// Page standard des fonctionnalités Everary : barre de titre, contenu centré, bouton d'ajout.
class EveraryPage extends StatelessWidget {
  const EveraryPage({
    super.key,
    required this.title,
    required this.body,
    this.subTitle,
    this.actions = const [],
    this.onAdd,
    this.addIcon = JwIcons.plus,
    this.maxWidth = kMaxMenuItemWidth,
  });

  final String title;
  final String? subTitle;
  final Widget body;
  final List<IconTextButton> actions;
  final VoidCallback? onAdd;
  final IconData addIcon;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: MainAppBar(
        title: title,
        subTitle: subTitle,
        actions: [
          if (onAdd != null) IconTextButton(icon: Icon(addIcon), text: i18n().action_add, onPressed: (_) => onAdd!()),
          ...actions,
        ],
      ),
      body: CenteredMaxWidth(maxWidth: maxWidth, child: body),
    );
  }
}

/// Liste rechargée automatiquement quand le dépôt Everary change.
class EveraryListBuilder<T> extends StatefulWidget {
  const EveraryListBuilder({super.key, required this.load, required this.builder, this.refreshKey});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final Object? refreshKey;

  @override
  State<EveraryListBuilder<T>> createState() => _EveraryListBuilderState<T>();
}

class _EveraryListBuilderState<T> extends State<EveraryListBuilder<T>> {
  T? _data;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    EveraryStore.instance.addListener(_reload);
    _reload();
  }

  @override
  void didUpdateWidget(EveraryListBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) _reload();
  }

  @override
  void dispose() {
    EveraryStore.instance.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final data = await widget.load();
    if (!mounted) return;
    setState(() {
      _data = data;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return getLoadingWidget(Theme.of(context).primaryColor);
    return widget.builder(context, _data as T);
  }
}

Color subduedColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? AppColors.greyC0C0C0 : const Color(0xFF626262);

/// Ligne « icône encadrée + titre + sous-titre » (même présentation que la page Prédication).
class EveraryTile extends StatelessWidget {
  const EveraryTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.iconColor,
    this.dense = false,
    this.strikethrough = false,
    this.padding = const EdgeInsets.symmetric(vertical: AppSpacing.s8, horizontal: AppSpacing.s16),
  });

  /// À zéro horizontalement quand la page a déjà sa propre marge.
  final EdgeInsetsGeometry padding;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? iconColor;
  final bool dense;
  final bool strikethrough;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Nouveau design : le même carré partout
    final double box = AppDimensions.thumbnailSize();
    final Color grey = subduedColor(context);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            leading ??
                Container(
                  width: box,
                  height: box,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.r4),
                  ),
                  child: Icon(icon, size: 32, color: iconColor ?? (isDark ? AppColors.greyC0C0C0 : AppColors.grey111111)),
                ),
            const SizedBox(width: AppSpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, decoration: strikethrough ? TextDecoration.lineThrough : null),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!, style: TextStyle(color: grey, fontSize: 13)),
                  ],
                ],
              ),
            ),
            ?trailing,
            if (trailing == null && onTap != null) Icon(JwIcons.chevron_right, color: grey, size: 22),
          ],
        ),
      ),
    );
  }
}

class EverarySectionTitle extends StatelessWidget {
  const EverarySectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s20, AppSpacing.s16, AppSpacing.s8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          ?trailing,
        ],
      ),
    );
  }
}

class EveraryCard extends StatelessWidget {
  const EveraryCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(AppSpacing.s16)});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s4),
      child: JwOutlineCard(onTap: onTap, padding: padding, child: child),
    );
  }
}

/// Barre de progression fine avec libellé.
class EveraryProgress extends StatelessWidget {
  const EveraryProgress({super.key, required this.value, this.label});
  final double value;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r4),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 7,
            color: Theme.of(context).primaryColor,
            backgroundColor: Colors.grey.withValues(alpha: 0.2),
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: AppSpacing.s4),
          Text(label!, style: TextStyle(fontSize: 12, color: subduedColor(context))),
        ],
      ],
    );
  }
}

/// Menu « … » d'une ligne.
class EveraryMenu extends StatelessWidget {
  const EveraryMenu({super.key, required this.entries});
  final Map<String, VoidCallback> entries;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      useRootNavigator: true,
      icon: Icon(JwIcons.three_dots_horizontal, color: subduedColor(context)),
      onSelected: (key) => entries[key]?.call(),
      itemBuilder: (context) => [for (final key in entries.keys) appPopupMenuItem<String>(value: key, icon: actionIcon(key), title: key)],
    );
  }
}

Future<bool> confirmDeletion(BuildContext context, String name) async {
  final result = await showAppDialog<bool>(
    context: context,
    titleText: i18n().action_delete,
    contentText: i18n().everary_delete_confirm(name),
    buttons: [
      AppDialogButton(label: i18n().action_cancel_uppercase, result: false),
      AppDialogButton(label: i18n().action_delete_uppercase, closeDialog: false, onPressed: (ctx) => Navigator.pop(ctx, true)),
    ],
  );
  return result == true;
}

/// L'icône qui accompagne un libellé d'action dans un menu.
IconData actionIcon(String label) => <String, IconData>{
  i18n().action_edit: JwIcons.pencil,
  i18n().action_delete: JwIcons.trash,
  i18n().theme_edit: JwIcons.pencil,
  i18n().theme_duplicate: JwIcons.document_stack,
  i18n().bk_restore: JwIcons.arrow_circular_left_clock,
  i18n().bk_export: JwIcons.share,
  i18n().rp_read: JwIcons.bible,
  i18n().rp_set_active: JwIcons.check_circle,
  i18n().rp_restart: JwIcons.arrows_circular,
  i18n().let_mark_sent: JwIcons.share,
  i18n().let_mark_replied: JwIcons.speech_balloon_three_dots,
  i18n().let_mark_follow: JwIcons.clock,
  i18n().let_mark_draft: JwIcons.text_pencil,
  i18n().terr_place_on_map: JwIcons.target_arrow,
  i18n().terr_go: JwIcons.square_arrow_up_right,
}[label] ?? JwIcons.check;

/// Page avec la recherche de la page Articles dans la barre du haut : [body] reçoit le texte
/// cherché, normalisé (vide quand on ne cherche rien).
class SearchablePage extends StatefulWidget {
  const SearchablePage({super.key, required this.title, required this.body});

  final String title;
  final Widget Function(BuildContext context, String query) body;

  @override
  State<SearchablePage> createState() => _SearchablePageState();
}

class _SearchablePageState extends State<SearchablePage> {
  String _query = '';

  void _search(String text) => setState(() => _query = normalize(text.trim()));

  @override
  Widget build(BuildContext context) => AppPage(
        appBar: AppSearchBar(
          title: widget.title,
          onSearchTextChanged: _search,
          onSubmit: _search,
          onReset: () => _search(''),
        ),
        body: SafeArea(left: false, right: false, child: widget.body(context, _query)),
      );
}
