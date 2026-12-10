import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/fluent_theme.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/ui/icons.dart';

class AppDropdownMenu<T> extends StatelessWidget {
  final bool enabled;
  final double? width;
  final double? menuHeight;
  final Widget? leadingIcon;
  final Widget? trailingIcon;
  final bool showTrailingIcon;
  final FocusNode? trailingIconFocusNode;
  final Widget? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final Widget? selectedTrailingIcon;
  final bool enableFilter;
  final bool enableSearch;
  final TextInputType? keyboardType;
  final TextStyle? textStyle;
  final TextAlign textAlign;
  final Object? inputDecorationTheme;
  final MenuStyle? menuStyle;
  final TextEditingController? controller;
  final T? initialSelection;
  final ValueChanged<T?>? onSelected;
  final FocusNode? focusNode;
  final bool? requestFocusOnTap;
  final bool selectOnly;
  final EdgeInsetsGeometry? expandedInsets;
  final FilterCallback<T>? filterCallback;
  final SearchCallback<T>? searchCallback;
  final Offset? alignmentOffset;
  final List<DropdownMenuEntry<T>> dropdownMenuEntries;
  final List<TextInputFormatter>? inputFormatters;
  final DropdownMenuCloseBehavior closeBehavior;
  final int maxLines;
  final TextInputAction? textInputAction;
  final double? cursorHeight;
  final String? restorationId;
  final MenuController? menuController;
  final EdgeInsets scrollPadding;
  
  // Paramètres personnalisés pour votre design
  final bool hasBorder;
  final double? height;

  const AppDropdownMenu({
    super.key,
    this.enabled = true,
    this.width,
    this.menuHeight,
    this.leadingIcon,
    this.trailingIcon,
    this.showTrailingIcon = true,
    this.trailingIconFocusNode,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.selectedTrailingIcon,
    this.enableFilter = false,
    this.enableSearch = true,
    this.keyboardType,
    this.textStyle,
    this.textAlign = TextAlign.start,
    this.inputDecorationTheme,
    this.menuStyle,
    this.controller,
    this.initialSelection,
    this.onSelected,
    this.focusNode,
    this.requestFocusOnTap,
    this.selectOnly = false,
    this.expandedInsets,
    this.filterCallback,
    this.searchCallback,
    this.alignmentOffset,
    required this.dropdownMenuEntries,
    this.inputFormatters,
    this.closeBehavior = DropdownMenuCloseBehavior.all,
    this.maxLines = 1,
    this.textInputAction,
    this.cursorHeight,
    this.restorationId,
    this.menuController,
    this.scrollPadding = const EdgeInsets.all(20.0),
    this.hasBorder = false,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color iconColor = isDark ? Colors.white : Colors.black;
    final Color containerColor = isDark ? AppColors.grey282828 : Colors.white;
    final Color borderColor = isDark ? Colors.white : Colors.black;

    // ---- Desktop : liste déroulante Fluent (ComboBox Windows 11), 32px de haut ----
    final bool desktop = isDesktop();
    final FluentColors fc = FluentColors.of(context);
    final Color accent = Theme.of(context).primaryColor;
    FluentInputBorder fluentBorder(Color bottom, double w) =>
        FluentInputBorder(borderSide: BorderSide(color: fc.stroke), bottomColor: bottom, bottomWidth: w);

    final double fieldHeight = height ?? 32.0;
    final InputDecorationTheme desktopInputTheme = InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: fc.controlFill,
      hoverColor: fc.controlFillHover,
      focusColor: fc.focusFill,
      contentPadding: const EdgeInsets.only(left: 12, right: 0, top: 0, bottom: 0),
      constraints: BoxConstraints(minHeight: fieldHeight, maxHeight: fieldHeight),
      suffixIconConstraints: BoxConstraints(minWidth: 32, minHeight: 28, maxHeight: fieldHeight),
      border: fluentBorder(fc.strokeStrong, 1),
      enabledBorder: fluentBorder(fc.strokeStrong, 1),
      disabledBorder: fluentBorder(fc.stroke, 1),
      focusedBorder: fluentBorder(accent, 2),
      hintStyle: TextStyle(color: fc.textSecondary, fontSize: 14),
    );
    final MenuStyle desktopMenuStyle = MenuStyle(
      backgroundColor: WidgetStateProperty.all(fc.flyout),
      surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
      shadowColor: WidgetStateProperty.all(const Color(0x4D000000)),
      elevation: WidgetStateProperty.all(8),
      padding: WidgetStateProperty.all(const EdgeInsets.symmetric(vertical: 4, horizontal: 4)),
      shape: WidgetStateProperty.all(RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FluentRadius.overlay),
        side: BorderSide(color: fc.stroke),
      )),
    );

    return DropdownMenu<T>(
      enabled: enabled,
      width: width,
      menuHeight: menuHeight,
      leadingIcon: leadingIcon,
      trailingIcon: trailingIcon ?? Icon(JwIcons.chevron_down, color: desktop ? fc.textSecondary : iconColor, size: desktop ? 12 : 16),
      showTrailingIcon: showTrailingIcon,
      trailingIconFocusNode: trailingIconFocusNode,
      label: label,
      hintText: hintText,
      helperText: helperText,
      errorText: errorText,
      selectedTrailingIcon: selectedTrailingIcon ?? Icon(JwIcons.chevron_up, color: desktop ? fc.textSecondary : iconColor, size: desktop ? 12 : 16),
      enableFilter: enableFilter,
      enableSearch: enableSearch,
      keyboardType: keyboardType,
      textStyle: textStyle ?? (desktop ? TextStyle(fontSize: 14, color: fc.text) : null),
      textAlign: textAlign,
      controller: controller,
      initialSelection: initialSelection,
      onSelected: onSelected,
      focusNode: focusNode,
      requestFocusOnTap: requestFocusOnTap,
      selectOnly: selectOnly,
      expandedInsets: expandedInsets,
      filterCallback: filterCallback,
      searchCallback: searchCallback,
      alignmentOffset: alignmentOffset,
      dropdownMenuEntries: dropdownMenuEntries,
      inputFormatters: inputFormatters,
      closeBehavior: closeBehavior,
      maxLines: maxLines,
      textInputAction: textInputAction,
      cursorHeight: cursorHeight,
      restorationId: restorationId,
      menuController: menuController,
      scrollPadding: scrollPadding,
      inputDecorationTheme: inputDecorationTheme ?? (desktop ? desktopInputTheme : InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: containerColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        constraints: BoxConstraints(
          minHeight: height ?? 32.0,
          maxHeight: height ?? 36.0,
        ),
        border: hasBorder
            ? OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: borderColor, width: 1.0))
            : InputBorder.none,
        enabledBorder: hasBorder
            ? OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: borderColor, width: 1.0))
            : InputBorder.none,
        focusedBorder: hasBorder
            ? OutlineInputBorder(borderRadius: BorderRadius.zero, borderSide: BorderSide(color: borderColor, width: 1.5))
            : InputBorder.none,
      )),
      menuStyle: menuStyle ?? (desktop ? desktopMenuStyle : MenuStyle(
        backgroundColor: WidgetStateProperty.all(isDark ? AppColors.grey333333 : containerColor),
        shape: WidgetStateProperty.all(const RoundedRectangleBorder(borderRadius: BorderRadius.zero)),
        elevation: WidgetStateProperty.all(8),
      )),
    );
  }
}