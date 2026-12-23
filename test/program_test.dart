import 'package:flutter_test/flutter_test.dart';

import 'package:everary/features/workship/pages/meeting_program.dart';

void main() {
  test('horaire du cahier Vie et ministère : 1 h 45', () {
    var pid = 0;
    final nodes = <ProgramNode>[];
    void add(String title, String section, [int? minutes]) {
      nodes.add((heading: true, text: title, pid: ++pid, section: section));
      if (minutes != null) nodes.add((heading: false, text: '($minutes min) texte', pid: ++pid, section: section));
    }

    add('Cantique 128 et prière | Paroles d’introduction (1 min)', '');
    add('1. Discours', 'gems', 10);
    add('2. Perles', 'gems', 10);
    add('3. Lecture', 'gems', 4);
    add('4. A', 'ministry', 3);
    add('5. B', 'ministry', 4);
    add('6. C', 'ministry', 5);
    add('Cantique 139', 'life');
    add('7. Besoins', 'life', 15);
    add('8. Étude', 'life', 30);
    add('Paroles de conclusion (3 min) | Cantique 154 et prière', 'life');

    // Réunion à 19:30 : 1. à 19:36, 4. à 20:01, 7. à 20:21, étude à 20:36, conclusion à 21:06, fin à 21:15
    expect(parseProgram(nodes).map((p) => p.offset).toList(), [0, 6, 16, 26, 31, 35, 40, 46, 51, 66, 96]);
    expect(parseProgram(nodes).last.offset + parseProgram(nodes).last.minutes, meetingMinutes);
  });
}
