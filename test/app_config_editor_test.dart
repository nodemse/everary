import 'package:everary/features/admin/app_config_editor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("la publication ne touche ni à la version ni aux liens de téléchargement", () {
    final result = AppConfigEditor.merge({
      'app': {'enabled': true, 'lastVersion': '2.9.13', 'downloads': {'linux': 'a'}},
      'messages': {'banner': {'enabled': false}},
      'resources': {'fonts': 1},
    }, {
      'app': {'enabled': false, 'lastVersion': '1.0.0', 'downloads': {}},
      'messages': {'banner': {'enabled': true}},
    });
    expect(result['app'], {'enabled': false, 'lastVersion': '2.9.13', 'downloads': {'linux': 'a'}});
    expect(result['messages'], {'banner': {'enabled': true}});
    expect(result['resources'], {'fonts': 1});
  });
}
