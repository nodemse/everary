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

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TabBar(
      controller: controller,
      isScrollable: true,
      padding: EdgeInsetsDirectional.only(start: startPadding),
      tabs: [for (final label in labels) Tab(text: label)],
      dividerHeight: 1,
      dividerColor: EverarySettings().isNewDesign ? null : AppColors.grey5B5B5B,
    ),
  );
}
