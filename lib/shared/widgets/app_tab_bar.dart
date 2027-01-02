import 'package:everary/core/ui/app_colors.dart';
import 'package:material_ui/material_ui.dart';


/// Barre d'onglets des pages de contenu (bibliothèque, menu d'une publication) : le trait de l'onglet actif
/// est posé sur le filet qui court sur toute la largeur.
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.labels, this.controller, this.startPadding = 0});

  final List<String> labels;
  final TabController? controller;
  final double startPadding;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TabBar(
      controller: controller,
      isScrollable: true,
      // Onglet actif en bleu, comme JW Library
      labelColor: Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight,
      labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      unselectedLabelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      // Onglets resserrés comme sur JW Documents : le trait déborde un peu du libellé, et le premier
      // libellé reste aligné sur le contenu de la page
      labelPadding: const EdgeInsets.symmetric(horizontal: _gap),
      indicatorSize: TabBarIndicatorSize.tab,
      tabAlignment: TabAlignment.start,
      padding: EdgeInsetsDirectional.only(start: startPadding > _gap ? startPadding - _gap : 0),
      tabs: [for (final label in labels) Tab(text: label)],
      dividerHeight: 1,
      dividerColor: null,
    ),
  );
}
