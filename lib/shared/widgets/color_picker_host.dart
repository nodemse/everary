import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as fm;

/// `flutter_colorpicker` repose sur le Material de Flutter, l'application sur `material_ui` :
/// on lui fournit ici les traductions, le thème et la surface que son champ Hex attend.
class ColorPickerHost extends fm.StatelessWidget {
  const ColorPickerHost({super.key, required this.child});

  final fm.Widget child;

  @override
  fm.Widget build(fm.BuildContext context) {
    final brightness = fm.MediaQuery.platformBrightnessOf(context);
    final color = fm.DefaultTextStyle.of(context).style.color;
    return fm.Localizations.override(
      context: context,
      delegates: const [_AnyLocaleMaterialLocalizations()],
      child: fm.Theme(
        data: fm.ThemeData(
          brightness: color == null ? brightness : (color.computeLuminance() > 0.5 ? fm.Brightness.dark : fm.Brightness.light),
        ),
        child: fm.Material(type: fm.MaterialType.transparency, child: child),
      ),
    );
  }
}

/// Le délégué fourni par Flutter n'accepte que l'anglais ; le champ Hex n'affiche aucun de ses textes.
class _AnyLocaleMaterialLocalizations extends fm.LocalizationsDelegate<fm.MaterialLocalizations> {
  const _AnyLocaleMaterialLocalizations();

  @override
  bool isSupported(fm.Locale locale) => true;

  @override
  Future<fm.MaterialLocalizations> load(fm.Locale locale) =>
      SynchronousFuture<fm.MaterialLocalizations>(const fm.DefaultMaterialLocalizations());

  @override
  bool shouldReload(_AnyLocaleMaterialLocalizations old) => false;
}
