import 'package:everary/shared/widgets/color_picker_host.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('le champ Hex du sélecteur de couleur s\'affiche', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ColorPickerHost(
              child: ColorPicker(
                pickerColor: const Color(0xFF4A6DA7),
                onColorChanged: (_) {},
                labelTypes: const [],
                enableAlpha: false,
                hexInputBar: true,
                portraitOnly: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final hex = tester.widget<EditableText>(find.byType(EditableText)).controller.text;
    expect(hex.toUpperCase(), contains('4A6DA7'));
  });
}
