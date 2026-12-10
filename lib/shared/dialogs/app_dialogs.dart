import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:open_device_settings/open_device_settings.dart';
import 'package:open_device_settings/settings_panel.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/features/settings/pages/settings_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/translate_dialog.dart';
import 'package:everary/shared/widgets/app_safe_area.dart';

// --- Style "Windows 11" des dialogues sur desktop ---
const double _kDesktopDialogRadius = 8;
const double _kDesktopDialogPadding = 24;
const double _kDesktopButtonHeight = 32;
const double _kDesktopButtonGap = 8;
const Color _kDesktopBorderDark = Color(0xFF3A3A3A);
const Color _kDesktopBorderLight = Color(0xFFD0D0D0);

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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  isDesktop() ? _kDesktopDialogRadius : kRoundedBorderRadius,
                ),
                side: isDesktop()
                    ? BorderSide(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? _kDesktopBorderDark
                            : _kDesktopBorderLight,
                      )
                    : BorderSide.none,
              ),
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
  });

  Widget _buildButton(BuildContext context, AppDialogButton btn) {
    Widget buildBtn(bool isEnabled) {
      return TextButton(
        onPressed: isEnabled
            ? () {
                if (btn.closeDialog) {
                  Navigator.of(context).pop(btn.result);
                }
                btn.onPressed?.call(context);
              }
            : null,
        child: Text(
          btn.label,
          textAlign: buttonDirection == Axis.vertical ? TextAlign.end : TextAlign.center,
          style: TextStyle(
            height: 2.5,
            fontFamily: 'Roboto',
            letterSpacing: 1,
            fontWeight: FontWeight.bold,
            color: isEnabled ? Theme.of(context).primaryColor : Theme.of(context).disabledColor,
          ),
        ),
      );
    }

    if (btn.enabled == null) return buildBtn(true);
    return ValueListenableBuilder<bool>(
      valueListenable: btn.enabled!,
      builder: (_, isEnabled, _) => buildBtn(isEnabled),
    );
  }

  // ---------------------------------------------------------------------------
  // Variante desktop (Windows 11) : titre léger, boutons pleins sur toute la
  // largeur, côte à côte et de même taille, coins peu arrondis, bordure fine.
  // ---------------------------------------------------------------------------

  /// "ANNULER" -> "Annuler" : sur Windows les boutons ne sont pas en capitales.
  String _desktopLabel(String label) {
    if (label.isEmpty || label != label.toUpperCase()) return label;
    return label[0] + label.substring(1).toLowerCase();
  }

  AppDialogButton? get _primaryButton => resolveAppDefaultButton(leftButtons, buttons);

  Widget _buildDesktopButton(BuildContext context, AppDialogButton btn, bool isDark) {
    final FluentColors c = FluentColors.forBrightness(isDark ? Brightness.dark : Brightness.light);
    final Color accent = Theme.of(context).primaryColor;
    final Color onAccent = ThemeData.estimateBrightnessForColor(accent) == Brightness.dark ? Colors.white : Colors.black;
    final bool primary = identical(btn, _primaryButton);
    final Color accentDisabled = isDark ? const Color(0x28FFFFFF) : const Color(0x37000000);

    Widget buildBtn(bool isEnabled) {
      return SizedBox(
        height: _kDesktopButtonHeight,
        child: TextButton(
          style: ButtonStyle(
            minimumSize: WidgetStateProperty.all(Size.zero),
            padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 12)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            side: WidgetStateProperty.all(primary ? BorderSide.none : BorderSide(color: c.stroke)),
            shape: WidgetStateProperty.all<OutlinedBorder>(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(FluentRadius.control)),
            ),
            backgroundColor: WidgetStateProperty.resolveWith<Color?>((s) {
              final bool dis = s.contains(WidgetState.disabled);
              final bool prs = s.contains(WidgetState.pressed);
              final bool hov = s.contains(WidgetState.hovered);
              if (primary) {
                if (dis) return accentDisabled;
                if (prs) return accent.withValues(alpha: 0.8);
                if (hov) return accent.withValues(alpha: 0.9);
                return accent;
              }
              if (dis) return c.controlFillDisabled;
              if (prs) return c.controlFillPressed;
              if (hov) return c.controlFillHover;
              return c.controlFill;
            }),
            foregroundColor: WidgetStateProperty.resolveWith<Color?>((s) {
              if (s.contains(WidgetState.disabled)) return c.textDisabled;
              if (primary) return s.contains(WidgetState.pressed) ? onAccent.withValues(alpha: 0.7) : onAccent;
              return s.contains(WidgetState.pressed) ? c.textSecondary : c.text;
            }),
          ),
          onPressed: isEnabled
              ? () {
                  if (btn.closeDialog) {
                    Navigator.of(context).pop(btn.result);
                  }
                  btn.onPressed?.call(context);
                }
              : null,
          child: Text(
            _desktopLabel(btn.label),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400),
          ),
        ),
      );
    }

    if (btn.enabled == null) return buildBtn(true);
    return ValueListenableBuilder<bool>(
      valueListenable: btn.enabled!,
      builder: (_, isEnabled, _) => buildBtn(isEnabled),
    );
  }

  Widget _buildDesktopButtons(BuildContext context, bool isDark) {
    final List<AppDialogButton> all = [...leftButtons, ...buttons];

    if (buttonDirection == Axis.vertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < all.length; i++) ...[
            if (i > 0) const SizedBox(height: _kDesktopButtonGap),
            _buildDesktopButton(context, all[i], isDark),
          ],
        ],
      );
    }

    return Row(
      children: [
        // Un seul bouton : il occupe la moitié droite (comme sur Windows).
        if (all.length == 1) const Expanded(child: SizedBox.shrink()),
        for (int i = 0; i < all.length; i++) ...[
          if (i > 0 || all.length == 1) const SizedBox(width: _kDesktopButtonGap),
          Expanded(child: _buildDesktopButton(context, all[i], isDark)),
        ],
      ],
    );
  }

  Widget _buildDesktop(BuildContext context, bool isDark) {
    final bool hasTitle = title != null || titleText != null;
    final bool hasContent = content != null || contentText != null;
    final bool hasButtons = buttons.isNotEmpty || leftButtons.isNotEmpty;

    // Material (et non Container+BoxDecoration) pour que les ListTile enfants
    // puissent peindre leur fond et leurs ink splashes.
    return Material(
      color: FluentColors.forBrightness(isDark ? Brightness.dark : Brightness.light).dialog,
      borderRadius: BorderRadius.circular(_kDesktopDialogRadius),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: _kDesktopDialogPadding),

          if (title != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _kDesktopDialogPadding),
              child: title,
            ),
          if (titleText != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _kDesktopDialogPadding),
              child: Text(
                titleText!,
                style: TextStyle(
                  color: isDark ? AppColors.white : AppColors.grey212121,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          if (hasTitle && hasContent) const SizedBox(height: 16),

          if (content != null)
            adaptHeightToContent
                // Hauteur du contenu, mais défilable (avec barre) s'il n'y a pas la place (paysage…)
                ? Flexible(
                    fit: FlexFit.loose,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: useHorizontalPadding ? _kDesktopDialogPadding : 0,
                      ),
                      child: _DialogScrollable(child: content!),
                    ),
                  )
                : Flexible(
                    fit: FlexFit.loose,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: useHorizontalPadding ? _kDesktopDialogPadding : 0,
                      ),
                      child: content!,
                    ),
                  ),

          if (contentText != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _kDesktopDialogPadding),
              child: Text(
                contentText!,
                style: TextStyle(
                  color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B,
                  fontSize: 14,
                ),
              ),
            ),

          if (hasButtons) ...[
            const SizedBox(height: _kDesktopDialogPadding),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _kDesktopDialogPadding),
              child: SizedBox(
                width: double.infinity,
                child: _buildDesktopButtons(context, isDark),
              ),
            ),
          ],

          const SizedBox(height: _kDesktopDialogPadding),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (isDesktop()) return _buildDesktop(context, isDark);

    // Construction de la liste globale de tous les boutons selon la direction
    final List<Widget> allLeftWidgets = leftButtons.map((btn) => _buildButton(context, btn)).toList();
    final List<Widget> allRightWidgets = buttons.map((btn) => _buildButton(context, btn)).toList();

    Widget buttonsWidget;

    if (buttonDirection == Axis.vertical) {
      // Conversion de MainAxisAlignment en CrossAxisAlignment équivalent
      CrossAxisAlignment crossAlign;
      switch (buttonAxisAlignment) {
        case MainAxisAlignment.end:
          crossAlign = CrossAxisAlignment.end;
          break;
        case MainAxisAlignment.center:
          crossAlign = CrossAxisAlignment.center;
          break;
        case MainAxisAlignment.spaceBetween:
        case MainAxisAlignment.spaceAround:
        case MainAxisAlignment.spaceEvenly:
        case MainAxisAlignment.start:
        crossAlign = CrossAxisAlignment.start;
          break;
      }

      buttonsWidget = Column(
        crossAxisAlignment: crossAlign, // <--- Utilise l'alignement demandé
        mainAxisSize: MainAxisSize.min,
        children: [
          ...allLeftWidgets,
          ...allRightWidgets,
        ],
      );
    } else {
      // Si la direction est horizontale, on conserve le comportement avec les boutons à gauche et à droite
      buttonsWidget = Row(
        mainAxisAlignment: buttonAxisAlignment,
        children: [
          if (leftButtons.isNotEmpty) Row(children: allLeftWidgets),
          if (leftButtons.isNotEmpty && buttons.isNotEmpty && buttonAxisAlignment == MainAxisAlignment.spaceBetween)
            const Spacer(),
          if (buttons.isNotEmpty) Row(children: allRightWidgets),
        ],
      );
    }

    // Material (et non Container+BoxDecoration) pour que les ListTile enfants
    // puissent peindre leur fond et leurs ink splashes.
    return Material(
      color: isDesktop()
          ? (isDark ? AppColors.grey202020 : AppColors.greyF3F3F3)
          : (isDark ? AppColors.grey333333 : AppColors.white),
      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null || titleText != null) const SizedBox(height: AppSpacing.s20),
          if (title != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: useHorizontalPadding ? kDialogContentPadding : 0),
              child: title,
            ),
          if (titleText != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: kDialogContentPadding),
              child: Text(
                titleText!,
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.white
                      : AppColors.grey212121,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          if (content != null || contentText != null)
            SizedBox(height: (title == null && titleText == null) ? 18 : 15),
          
          // 5. Condition pour s'adapter à la hauteur du contenu au lieu d'imposer un Flexible
          if (content != null)
            adaptHeightToContent
                // Hauteur du contenu, mais défilable (avec barre) s'il n'y a pas la place (paysage…)
                ? Flexible(
                    fit: FlexFit.loose,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: useHorizontalPadding ? kDialogContentPadding : 0,
                      ),
                      child: _DialogScrollable(child: content!),
                    ),
                  )
                : Flexible(
                    fit: FlexFit.loose,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: useHorizontalPadding ? kDialogContentPadding : 0,
                      ),
                      child: content!,
                    ),
                  ),

          if (contentText != null)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: kDialogContentPadding),
              child: Text(
                contentText!,
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.greyC0C0C0
                      : AppColors.grey5B5B5B,
                  fontSize: 16,
                ),
              ),
            ),
          
          const SizedBox(height: AppSpacing.s10),

          if (buttons.isNotEmpty || leftButtons.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s10),
              child: SizedBox(
                width: double.infinity,
                child: buttonsWidget,
              ),
            ),
          const SizedBox(height: AppSpacing.s5),
        ],
      ),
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

        return SizedBox(
          width: 400,
          height: 360,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
              Flexible(
                child: ValueListenableBuilder<DateTime>(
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