import 'package:flutter_test/flutter_test.dart';

import 'package:everary/features/workship/pages/meeting_program.dart';

void main() {
  test('horaire estimé du cahier Vie et ministère', () {
    final nodes = <({bool heading, String text})>[];
    for (final (title, minutes) in [('1. Discours', 10), ('2. Perles', 10), ('3. Lecture', 4), ('4. A', 3), ('5. B', 4), ('6. C', 5), ('7. Besoins', 15), ('8. Étude', 30)]) {
      nodes.add((heading: true, text: title));
      nodes.add((heading: false, text: '($minutes min) texte'));
    }
    nodes.add((heading: true, text: 'Paroles de conclusion (3 min)'));
    final parts = parseProgram(nodes);
    expect(parts.length, 9);
    expect(parts.first.offset, 6);
    expect(parts[2].offset, 26);
    expect(parts[6].title, '7. Besoins');
    expect(parts[6].offset, 51);
    expect(parts.last.offset + parts.last.minutes, 99);
  });
}
