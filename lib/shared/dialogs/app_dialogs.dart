import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:open_device_settings/open_device_settings.dart';
import 'package:open_device_settings/settings_panel.dart';

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/features/settings/pages/settings_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/translate_dialog.dart';
import 'package:everary/shared/widgets/app_safe_area.dart';


class AppDialogButton {
  final String label;
  final bool closeDialog;
  final Function(BuildContext)? onPressed;
  final dynamic result;
  /// Si renseigné, le bouton est grisé et inactif tant que la valeur est false.
  final ValueListenable<bool>? enabled;
  /// Desktop : bouton d'accent (rempli). Par défaut, le dernier bouton de droite
  /// quand le dialogue a au moins deux boutons.
  final bool isPrimary;

  AppDialogButton({
    required this.label,
    this.closeDialog = true,
    this.onPressed,
    this.result,
    this.enabled,
    this.isPrimary = false,
  });
}

Future<T?> showAppDialog<T>({
  required BuildContext context,
  Widget? title,
  String? titleText,
  Widget? content,
  String? contentText,
  bool adaptHeightToContent = false,
  bool useHorizontalPadding = false,
  List<AppDialogButton> leftButtons = const [],
  List<AppDialogButton> buttons = const [],
  MainAxisAlignment buttonAxisAlignment = MainAxisAlignment.end,
  Axis buttonDirection = Axis.horizontal,
  double? maxWidth,
  bool barrierDismissible = true,
  bool openKeyboard = false,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: Duration.zero,
    pageBuilder: (BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
      return PopScope(
        canPop: barrierDismissible, // false = retour Android / Échap bloqués
        child: ValueListenableBuilder(
        valueListenable: GlobalKeyService.everaryAppKey.currentState!.globalFixedKeyboardHeight,
        builder: (context, keyboardBottom, child) {
          return AppSafeArea(
            child: Dialog(
              insetPadding: EdgeInsets.only(bottom: keyboardBottom + 20, left: AppSpacing.s20, right: AppSpacing.s20, top: AppSpacing.s20),
              constraints: BoxConstraints(maxWidth: maxWidth ?? kMaxDialogWidth),
              backgroundColor: Colors.transparent,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(JwDesignRadius.dialog)),
              child: AppDialogKeyboard(
                barrierDismissible: barrierDismissible,
                leftButtons: leftButtons,
                buttons: buttons,
                openKeyboard: openKeyboard,
                child: AppDialogContent(
                title: title,
                titleText: titleText,
                content: content,
                contentText: contentText,
                useHorizontalPadding: useHorizontalPadding,
                adaptHeightToContent: adaptHeightToContent,
                leftButtons: leftButtons,
                buttons: buttons,
                buttonAxisAlignment: buttonAxisAlignment,
                buttonDirection: buttonDirection,
                canClose: barrierDismissible,
              ),
              ),
            ),
          );
        },
      ));
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) => child,
  );
}

/// Bouton "par défaut" d'un dialogue : celui marqué `isPrimary`, sinon le dernier
/// bouton de droite. C'est celui qui est accentué (desktop) ET validé par Entrée.
AppDialogButton? resolveAppDefaultButton(List<AppDialogButton> leftButtons, List<AppDialogButton> buttons) {
  for (final b in [...leftButtons, ...buttons]) {
    if (b.isPrimary) return b;
  }
  return buttons.isNotEmpty ? buttons.last : null;
}

/// Clavier des dialogues sur desktop, comme Windows :
/// Échap = ferme (si barrierDismissible), Entrée = bouton par défaut.
/// Entrée est laissée au contrôle ciblé quand c'est un bouton ou un champ multiligne.
class AppDialogKeyboard extends StatefulWidget {
  final bool barrierDismissible;
  final List<AppDialogButton> leftButtons;
  final List<AppDialogButton> buttons;
  final bool openKeyboard; // 3. Ajout dans le widget
  final Widget child;

  const AppDialogKeyboard({
    super.key,
    required this.barrierDismissible,
    required this.leftButtons,
    required this.buttons,
    this.openKeyboard = false,
    required this.child,
  });

  @override
  State<AppDialogKeyboard> createState() => _AppDialogKeyboardState();
}

class _AppDialogKeyboardState extends State<AppDialogKeyboard> {
  final FocusNode _node = FocusNode(debugLabel: 'AppDialogKeyboard');

  @override
  void initState() {
    super.initState();
    // Focus automatique sur Desktop, ou sur Mobile uniquement si openKeyboard == true
    if (!isDesktop() && !widget.openKeyboard) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fields = _editableTexts();
      if (fields.isNotEmpty) {
        if (!fields.any((f) => f.widget.focusNode.hasFocus)) {
          fields.first.widget.focusNode.requestFocus();
        }
      } else if (isDesktop() && FocusScope.of(context).focusedChild == null) {
        _node.requestFocus();
      }
    });
  }

  /// Champs de texte du dialogue, dans l'ordre d'affichage.
  List<EditableTextState> _editableTexts() {
    final List<EditableTextState> result = [];
    void visit(Element element) {
      if (element is StatefulElement && element.state is EditableTextState) {
        result.add(element.state as EditableTextState);
      }
      element.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    return result;
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final bool isDown = event is KeyDownEvent;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      if (isDown && widget.barrierDismissible) Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }

    final FocusNode? primaryNode = FocusManager.instance.primaryFocus;
    final List<EditableTextState> fields = _editableTexts();
    final int fieldIndex = fields.indexWhere((f) => f.widget.focusNode == primaryNode);
    final bool inTextField = fieldIndex != -1;

    // Retour arrière : dans un champ de texte il efface le texte (on le laisse faire) ;
    // ailleurs on l'empêche de naviguer derrière le dialogue.
    if (key == LogicalKeyboardKey.backspace) {
      return inTextField ? KeyEventResult.ignored : KeyEventResult.handled;
    }

    // Flèches haut / bas : on passe d'un champ de texte (une ligne) à l'autre
    if (inTextField && fields.length > 1 && fields[fieldIndex].widget.maxLines == 1 &&
        (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowUp)) {
      final int target = key == LogicalKeyboardKey.arrowDown ? fieldIndex + 1 : fieldIndex - 1;
      if (target >= 0 && target < fields.length) {
        if (isDown) fields[target].widget.focusNode.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      final FocusNode? primary = FocusManager.instance.primaryFocus;
      final BuildContext? ctx = primary?.context;
      final EditableText? editable = ctx == null
          ? null
          : (ctx.widget is EditableText ? ctx.widget as EditableText : ctx.findAncestorWidgetOfExactType<EditableText>());

      if (editable != null) {
        if (editable.maxLines != 1) return KeyEventResult.ignored; // multiligne : retour à la ligne

        // Entrée dans un champ qui n'est pas le dernier : on passe au champ suivant
        if (fieldIndex != -1 && fieldIndex < fields.length - 1) {
          if (isDown) fields[fieldIndex + 1].widget.focusNode.requestFocus();
          return KeyEventResult.handled;
        }
      } else if (primary != _node) {
        return KeyEventResult.ignored; // un bouton / contrôle gère Entrée lui-même
      }

      final AppDialogButton? btn = resolveAppDefaultButton(widget.leftButtons, widget.buttons);
      if (btn == null) return KeyEventResult.ignored;
      if (isDown && (btn.enabled?.value ?? true)) {
        if (btn.closeDialog) Navigator.of(context).pop(btn.result);
        btn.onPressed?.call(context);
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    if (!isDesktop()) return widget.child;
    return Focus(focusNode: _node, onKeyEvent: _onKey, child: widget.child);
  }
}

/// Contenu de dialogue à hauteur naturelle qui devient défilable, avec une barre de
/// défilement visible, quand la hauteur disponible est insuffisante (ex. mode paysage).
/// La barre n'apparaît que si le contenu dépasse réellement.
class _DialogScrollable extends StatefulWidget {
  final Widget child;
  const _DialogScrollable({required this.child});

  @override
  State<_DialogScrollable> createState() => _DialogScrollableState();
}

class _DialogScrollableState extends State<_DialogScrollable> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _controller,
        child: widget.child,
      ),
    );
  }
}

class AppDialogContent extends StatelessWidget {
  final Widget? title;
  final String? titleText;
  final Widget? content;
  final String? contentText;
  final bool useHorizontalPadding;
  final bool adaptHeightToContent;
  final List<AppDialogButton> leftButtons;
  final List<AppDialogButton> buttons;
  final MainAxisAlignment buttonAxisAlignment;
  final Axis buttonDirection;

  /// Nouveau design : affiche la croix de fermeture (dialogue fermable).
  final bool canClose;

  const AppDialogContent({
    super.key,
    this.title,
    this.titleText,
    this.content,
    this.contentText,
    required this.useHorizontalPadding,
    this.adaptHeightToContent = false,
    this.leftButtons = const [],
    required this.buttons,
    required this.buttonAxisAlignment,
    required this.buttonDirection,
    this.canClose = true,
  });

  // ---------------------------------------------------------------------------
  // Variante « nouveau design » : titre + croix de fermeture en haut à droite,
  // plus de boutons Fermer / Annuler (la croix les remplace). Seuls les boutons
  // d'action restent, en boutons arrondis.
  // ---------------------------------------------------------------------------

  /// Bouton qui ne fait que fermer (Fermer, Annuler, OK sans action).
  bool _isDismissOnly(AppDialogButton b) =>
      b.closeDialog && b.onPressed == null && b.enabled == null && (b.result == null || b.result == false);

  Widget _buildJwButton(BuildContext context, AppDialogButton btn, bool primary, bool isDark, {bool compact = false}) {
    final JwDesignColors c = JwDesignColors.forBrightness(isDark ? Brightness.dark : Brightness.light);
    final Color accent = jwAccentFill(context);
    final Color onAccent = ThemeData.estimateBrightnessForColor(accent) == Brightness.dark ? Colors.white : Colors.black;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(JwDesignRadius.control));

    Widget build(bool enabled) {
      void onTap() {
        if (btn.closeDialog) Navigator.of(context).pop(btn.result);
        btn.onPressed?.call(context);
      }

      // Mode compact (boutons côte à côte dans un dialog étroit) : le libellé passe sur 2 lignes
      // au lieu d'être coupé par « … », et les marges latérales sont réduites.
      final Widget label = compact
          ? Text(_desktopLabel(btn.label), maxLines: 2, textAlign: TextAlign.center, softWrap: true, overflow: TextOverflow.visible)
          : Text(_desktopLabel(btn.label), maxLines: 1, overflow: TextOverflow.ellipsis);
      final EdgeInsets btnPadding = EdgeInsets.symmetric(horizontal: compact ? 8 : 24, vertical: compact ? 8 : 0);
      return primary
          ? FilledButton(
              onPressed: enabled ? onTap : null,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: onAccent,
                shape: shape,
                // Même bordure (transparente) que le bouton contouré : les deux ont exactement la même taille
                side: const BorderSide(color: Colors.transparent),
                minimumSize: const Size(0, 44),
                padding: btnPadding,
                textStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 16, fontWeight: FontWeight.w600),
              ),
              child: label,
            )
          : OutlinedButton(
              onPressed: enabled ? onTap : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.text,
                side: BorderSide(color: c.text.withValues(alpha: 0.4)),
                shape: shape,
                minimumSize: const Size(0, 44),
                padding: btnPadding,
                textStyle: const TextStyle(fontFamily: 'NotoSans', fontSize: 16, fontWeight: FontWeight.w600),
              ),
              child: label,
            );
    }

    if (btn.enabled == null) return build(true);
    return ValueListenableBuilder<bool>(
      valueListenable: btn.enabled!,
      builder: (_, isEnabled, _) => build(isEnabled),
    );
  }

  Widget _buildJw(BuildContext context, bool isDark) {
    final JwDesignColors c = JwDesignColors.forBrightness(isDark ? Brightness.dark : Brightness.light);
    final ThemeColors own = EveraryThemes.colorsFor(isDark ? Brightness.dark : Brightness.light);
    final List<AppDialogButton> allLeft = leftButtons;
    final List<AppDialogButton> allRight = buttons;
    final AppDialogButton? primaryBtn = resolveAppDefaultButton(allLeft, allRight);

    // La croix remplace les boutons qui ne font que fermer.
    final List<AppDialogButton> left = canClose ? allLeft.where((b) => !_isDismissOnly(b)).toList() : allLeft;
    final List<AppDialogButton> right = canClose ? allRight.where((b) => !_isDismissOnly(b)).toList() : allRight;
    final List<AppDialogButton> all = [...left, ...right];

    final bool hasTitle = title != null || titleText != null;
    final bool hasContent = content != null || contentText != null;
    const double pad = 32;
    final EdgeInsets sidePad = EdgeInsets.symmetric(horizontal: useHorizontalPadding ? pad : 0);

    Widget? headerTitle = title ??
        (titleText != null
            ? Text(titleText!, style: TextStyle(color: own.text ?? c.text, fontSize: 22, fontWeight: FontWeight.bold))
            : null);

    final Widget contentBody = content == null
        ? const SizedBox.shrink()
        : Flexible(
            fit: FlexFit.loose,
            child: Padding(
              padding: sidePad,
              child: adaptHeightToContent ? _DialogScrollable(child: content!) : content!,
            ),
          );

    return Material(
      color: own.surface ?? c.surface,
      elevation: 8,
      shadowColor: Colors.black54,
      surfaceTintColor: Colors.transparent,
      borderRadius: BorderRadius.circular(JwDesignRadius.dialog),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasTitle || canClose)
            Padding(
              padding: const EdgeInsets.fromLTRB(pad, 24, 20, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: headerTitle ?? const SizedBox.shrink()),
                  if (canClose)
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      icon: Icon(JwIcons.x, color: c.text, size: 24),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                ],
              ),
            ),
          if (hasTitle && hasContent) const SizedBox(height: 16),
          if (!hasTitle && canClose && hasContent) const SizedBox(height: 0),
          if (content != null) contentBody,
          if (contentText != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: pad),
              child: Text(contentText!, style: TextStyle(color: c.textSubdued, fontSize: 16)),
            ),
          if (all.isNotEmpty) ...[
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: pad),
              child: buttonDirection == Axis.vertical
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < all.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _buildJwButton(context, all[i], identical(all[i], primaryBtn), isDark),
                        ],
                      ],
                    )
                  // Pleine largeur : sinon le Wrap se réduit à son contenu et reste collé à gauche
                  // (le Column parent est aligné à gauche), et l'alignement à droite ne sert à rien.
                  // Tous les boutons ont la même largeur (celle du libellé le plus long) et la même hauteur.
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final double w = _uniformButtonWidth(context, all, constraints.maxWidth);
                        // 2 ou 3 boutons : toujours CÔTE À CÔTE (jamais empilés), à largeur égale ; la largeur
                        // se réduit si l'écran est étroit.
                        if (all.length <= 3) {
                          final double avail = (constraints.maxWidth - 8.0 * (all.length - 1)) / all.length;
                          // Les libellés tiennent sur une ligne : largeur commune « naturelle ».
                          // Sinon : largeur égale pour tous, libellés sur 2 lignes (rien n'est coupé).
                          final bool compact = w > avail;
                          final double each = compact ? avail : w;
                          // IntrinsicHeight + stretch : tous les boutons ont exactement la même hauteur.
                          return IntrinsicHeight(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (int i = 0; i < all.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  SizedBox(
                                    width: each,
                                    child: _buildJwButton(context, all[i], identical(all[i], primaryBtn), isDark, compact: compact),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }
                        return SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final b in all)
                                SizedBox(width: w, child: _buildJwButton(context, b, identical(b, primaryBtn), isDark)),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
          const SizedBox(height: pad),
        ],
      ),
    );
  }

  /// Largeur commune des boutons : libellé le plus long + marges, bornée par la largeur disponible.
  double _uniformButtonWidth(BuildContext context, List<AppDialogButton> all, double maxWidth) {
    double widest = 0;
    for (final b in all) {
      final tp = TextPainter(
        text: TextSpan(text: _desktopLabel(b.label), style: const TextStyle(fontFamily: 'NotoSans', fontSize: 16, fontWeight: FontWeight.w600)),
        maxLines: 1,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      if (tp.width > widest) widest = tp.width;
    }
    return (widest + 48 + 4).clamp(96.0, maxWidth);
  }

  /// "ANNULER" -> "Annuler" : sur Windows les boutons ne sont pas en capitales.
  String _desktopLabel(String label) {
    if (label.isEmpty || label != label.toUpperCase()) return label;
    return label[0] + label.substring(1).toLowerCase();
  }


  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    // Tous les champs de texte des dialogues prennent le style du champ de recherche des langues.
    return Theme(
      data: JwDesignTheme.dialogInputTheme(Theme.of(context)),
      child: Builder(builder: (context) => _buildJw(context, isDark)),
    );
  }
}

Future<void> showNoConnectionDialog(BuildContext context) async {
  showAppDialog(
    context: context,
    contentText: i18n().message_no_internet_connection,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(
        label: i18n().action_ok,
        closeDialog: true,
      ),
      AppDialogButton(
        label: i18n().action_settings_uppercase,
        onPressed: (buildContext) async {
          // Si je suis sur le wifi
          if(await DeviceSettings.isSupported(SettingsPanel.wifi)) {
            // Ouvre les paramètres Wifi
            await DeviceSettings.open(SettingsPanel.wifi);
          }
          else if (await DeviceSettings.isSupported(SettingsPanel.ethernet)) {
            // Ouvre les paramètres Ethernet
            await DeviceSettings.open(SettingsPanel.ethernet);
          }
          else {
            // Ouvre les paramètres générales
            await DeviceSettings.open(SettingsPanel.network);
          }
        },
      ),
    ],
  );
}

Future<bool?> showStreamCellularConnectionDialog(BuildContext context) async {
  return await showAppDialog<bool>(
    context: context,
    titleText: i18n().settings_stream_over_cellular,
    contentText: i18n().message_no_wifi_connection,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttonDirection: Axis.vertical,
    buttons: [
       AppDialogButton(
        label: i18n().action_settings_uppercase,
        onPressed: (buildContext) async {
          await showPage(SettingsPage(scrollToSection: 'stream_cellular'));
        },
        result: false
      ),
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        result: false
      ),
      AppDialogButton(
        label: i18n().action_just_once_uppercase,
        result: true
      ),
    ],
  );
}

Future<bool?> showDownloadCellularConnectionDialog(BuildContext context) async {
  return await showAppDialog<bool>(
    context: context,
    titleText: i18n().settings_download_over_cellular,
    contentText: i18n().message_no_wifi_connection,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttonDirection: Axis.vertical,
    buttons: [
       AppDialogButton(
        label: i18n().action_settings_uppercase,
        onPressed: (buildContext) async {
          await showPage(SettingsPage(scrollToSection: 'download_cellular'));
        },
        result: false
      ),
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        result: false
      ),
      AppDialogButton(
        label: i18n().action_just_once_uppercase,
        result: true
      ),
    ],
  );
}

Future<bool?> showOfflineModeDialog(BuildContext context) async {
  return await showAppDialog<bool>(
    context: context,
    titleText: i18n().settings_offline_mode,
    contentText: i18n().message_offline_mode,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttonDirection: Axis.vertical,
    buttons: [
       AppDialogButton(
        label: i18n().action_settings_uppercase,
        onPressed: (buildContext) async {
          await showPage(
            SettingsPage(scrollToSection: 'offline_mode'),
          );
        },
      ),
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        result: false
      ),
      AppDialogButton(
        label: i18n().action_just_once_uppercase,
        result: true
      ),
    ],
  );
}

Future<DateTime?> showMonthCalendarDialog(BuildContext context, DateTime initialDate) async {
  final locale = EverarySettings().locale.languageCode;

  // Pour afficher le mois et l'année
  String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy', locale).format(date);
  }

  List<DateTime> getCalendarDays(DateTime date) {
    DateTime firstOfMonth = DateTime(date.year, date.month, 1);
    DateTime lastOfMonth = DateTime(date.year, date.month + 1, 0);

    // Début = lundi précédent ou égal au 1er du mois
    DateTime startCalendar = firstOfMonth.subtract(Duration(days: firstOfMonth.weekday - 1));
    // Fin = dimanche suivant ou égal à la fin du mois
    DateTime endCalendar = lastOfMonth.add(Duration(days: 7 - lastOfMonth.weekday));

    List<DateTime> days = [];
    DateTime day = startCalendar;
    while (!day.isAfter(endCalendar)) {
      days.add(day);
      // Incrémentation sécurisée du jour calendaire (évite les pièges du DST / changement d'heure)
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return days;
  }

  bool isDark = Theme.of(context).brightness == Brightness.dark;

  // Utilisation de Notifiers pour gérer l'état réactivement depuis n'importe où (y compris les boutons du bas)
  final displayedMonth = ValueNotifier<DateTime>(DateTime(initialDate.year, initialDate.month));
  final selectedDay = ValueNotifier<DateTime>(initialDate);

  DateTime? result = await showAppDialog<DateTime>(
    context: context,
    maxWidth: 400,
    useHorizontalPadding: true,
    content: ValueListenableBuilder<DateTime>(
      valueListenable: displayedMonth,
      builder: (context, currentDisplayedMonth, child) {
        List<DateTime> days = getCalendarDays(currentDisplayedMonth);

        // Hauteur naturelle (plus de hauteur fixe + spaceBetween qui laissait un grand vide sous les jours de la semaine)
        return SizedBox(
          width: 400,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // En-tête avec mois/année et navigation mois précédent/suivant
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(JwIcons.chevron_left),
                    onPressed: () {
                      displayedMonth.value = DateTime(currentDisplayedMonth.year, currentDisplayedMonth.month - 1);
                    },
                  ),
                  Text(
                    formatMonthYear(currentDisplayedMonth),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(JwIcons.chevron_right),
                    onPressed: () {
                      displayedMonth.value = DateTime(currentDisplayedMonth.year, currentDisplayedMonth.month + 1);
                    },
                  ),
                ],
              ),

              const Divider(),

              // Noms des jours en entête (Lun, Mar, Mer, ...)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (index) {
                  final dayName = DateFormat.E(locale).format(DateTime(2021, 8, index + 2));
                  return Expanded(
                    child: Center(
                      child: Text(
                        dayName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.white : AppColors.black,
                        ),
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: AppSpacing.s8),

              // Grille des jours du mois avec 7 colonnes
              ValueListenableBuilder<DateTime>(
                  valueListenable: selectedDay,
                  builder: (context, currentSelectedDay, child) {
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: days.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 1,
                      ),
                      itemBuilder: (context, index) {
                        DateTime day = days[index];
                        DateTime now = DateTime.now();
                        bool isInMonth = day.month == currentDisplayedMonth.month;
                        bool isSelected = day.year == currentSelectedDay.year &&
                            day.month == currentSelectedDay.month &&
                            day.day == currentSelectedDay.day;
                        bool isToday = day.year == now.year &&
                            day.month == now.month &&
                            day.day == now.day;

                        return GestureDetector(
                          onTap: isInMonth ? () => selectedDay.value = day : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected ? Theme.of(context).primaryColor : Colors.transparent,
                              border: isToday && !isSelected
                                  ? Border.all(color: Theme.of(context).primaryColor, width: 2)
                                  : Border.all(color: Colors.transparent),
                              shape: isDesktop() ? BoxShape.circle : BoxShape.rectangle,
                              borderRadius: isDesktop() ? null : BorderRadius.circular(AppRadius.r4),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    color: isSelected
                                        ? (isDesktop() && ThemeData.estimateBrightnessForColor(Theme.of(context).primaryColor) == Brightness.dark
                                            ? AppColors.white
                                            : AppColors.black)
                                        : isDark
                                            ? (isInMonth ? AppColors.white : Colors.grey.withValues(alpha: 0.3))
                                            : (isInMonth ? AppColors.black : Colors.grey.withValues(alpha: 0.3)),
                                    fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                                    fontSize: 15,
                                  ),
                                ),
                                if (isToday && isSelected)
                                  Container(
                                    margin: const EdgeInsets.only(top: AppSpacing.s2),
                                    width: 4,
                                    height: 4,
                                    decoration: const BoxDecoration(
                                      color: AppColors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        );
      },
    ),
    // Bouton de gauche : Aujourd'hui (met à jour le mois affiché et la date sélectionnée)
    leftButtons: [
      AppDialogButton(
        label: i18n().action_reset_today_uppercase,
        closeDialog: false,
        onPressed: (buildContext) {
          final now = DateTime.now();
          displayedMonth.value = DateTime(now.year, now.month);
          selectedDay.value = now;
        },
      ),
    ],
    // Boutons de droite : Annuler et OK
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: i18n().action_ok,
        closeDialog: false,
        onPressed: (buildContext) async {
          Navigator.of(buildContext).pop(selectedDay.value);
        },
      ),
    ],
  );

  return result;
}

Future<void> showTranslateDialog(BuildContext context, String text, {String? languageIeftCode}) async {
  return await showAppDialog(
    context: context,
    useHorizontalPadding: true,
    titleText: i18n().action_translate,
    buttonAxisAlignment: MainAxisAlignment.end,
    buttons: [
      AppDialogButton(label: i18n().action_ok),
    ],
    content: TranslationContent(
      text: text, 
      initialTargetLang: languageIeftCode
    ),
  );
}