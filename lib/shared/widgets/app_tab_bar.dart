import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';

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
      // Onglets resserrés comme sur JW Documents : le trait déborde un peu du libellé, et le premier
      // libellé reste aligné sur le contenu de la page
      labelPadding: const EdgeInsets.symmetric(horizontal: _gap),
      indicatorSize: TabBarIndicatorSize.tab,
      tabAlignment: TabAlignment.start,
      padding: EdgeInsetsDirectional.only(start: startPadding > _gap ? startPadding - _gap : 0),
      tabs: [for (final label in labels) Tab(text: label)],
      dividerHeight: 1,
      dividerColor: EverarySettings().isNewDesign ? null : AppColors.grey5B5B5B,
    ),
  );
}
