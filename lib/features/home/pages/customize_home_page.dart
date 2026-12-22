import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/home/home_layout.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

class CustomizeHomePage extends StatefulWidget {
  const CustomizeHomePage({super.key});

  @override
  State<CustomizeHomePage> createState() => _CustomizeHomePageState();
}

class _CustomizeHomePageState extends State<CustomizeHomePage> {
  late final List<String> _order = HomeLayout.load().order;
  late final Set<String> _hidden = HomeLayout.load().hidden;

  @override
  Widget build(BuildContext context) {
    return EveraryPage(
      title: i18n().home_customize,
      subTitle: i18n().home_customize_hint,
      body: ReorderableListView(
        buildDefaultDragHandles: false,
        onReorderItem: (from, to) {
          setState(() => _order.insert(to, _order.removeAt(from)));
          HomeLayout.save(_order, _hidden);
        },
        children: [
          for (var i = 0; i < _order.length; i++)
            SwitchListTile(
              key: ValueKey(_order[i]),
              title: Text(HomeLayout.label(_order[i])),
              secondary: ReorderableDragStartListener(index: i, child: const Icon(JwIcons.six_dots_vertical)),
              value: !_hidden.contains(_order[i]),
              onChanged: (value) {
                setState(() => value ? _hidden.remove(_order[i]) : _hidden.add(_order[i]));
                HomeLayout.save(_order, _hidden);
              },
            ),
        ],
      ),
    );
  }
}
