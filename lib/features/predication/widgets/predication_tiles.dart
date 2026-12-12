import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';

/// Palette et styles communs, alignés sur [RectanglePublicationItem]
/// (voir features/library/widgets/rectangle_publication_item.dart) afin que
/// les pages "Cours bibliques" et "Nouvelles visites" partagent la même
/// identité visuelle que la bibliothèque de publications.
class PredicationTheme {
  const PredicationTheme._();

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Fond des tuiles (identique aux tuiles de publication).
  static Color itemBackground(BuildContext context) =>
      isDark(context) ? AppColors.grey292929 : AppColors.white;

  /// Couleur "titre" utilisée pour les titres de publication.
  static Color titleColor(BuildContext context) =>
      isDark(context) ? AppColors.linkBlueDark : AppColors.linkBlueLight;

  /// Couleur "sous-titre" utilisée pour les infos secondaires.
  static Color subtitleColor(BuildContext context) =>
      isDark(context) ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;

  /// Couleur des icônes discrètes (bouton de menu "...", etc.).
  static const Color iconGrey = AppColors.greyC0C0C0;
}

/// Tuile pour les listes "Cours bibliques" / "Nouvelles visites" (page
/// principale), avec le même agencement que [RectanglePublicationItem] :
/// pastille à gauche, titre en couleur d'accent, sous-titres discrets, menu
/// "..." aligné à droite.
class PredicationPersonTile extends StatelessWidget {
  final String initials;
  final String title;
  final String? highlightedSubtitle; // ex: dernier lieu de rendez-vous
  final String subtitle; // ex: date du dernier cours/visite
  final List<PopupMenuEntry<String>> menuItems;
  final ValueChanged<String>? onMenuSelected;
  final VoidCallback onTap;

  const PredicationPersonTile({
    super.key,
    required this.initials,
    required this.title,
    this.highlightedSubtitle,
    required this.subtitle,
    required this.menuItems,
    required this.onMenuSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final background = PredicationTheme.itemBackground(context);
    final titleColor = PredicationTheme.titleColor(context);
    final subtitleColor = PredicationTheme.subtitleColor(context);

    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: titleColor.withValues(alpha: 0.15),
                child: Text(
                  initials,
                  style: TextStyle(
                    color: titleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (highlightedSubtitle != null && highlightedSubtitle!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s2),
                      Text(
                        highlightedSubtitle!,
                        style: TextStyle(color: titleColor.withValues(alpha: 0.85), fontSize: 12.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s2),
                    Text(
                      subtitle,
                      style: TextStyle(color: subtitleColor, fontSize: 12.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Enveloppé dans un Stack pour positionner le bouton
              Stack(
                clipBehavior: Clip.none,
                children: [
                  const SizedBox(width: 48, height: 48), // Espace réservé pour le bouton
                  PositionedDirectional(
                    top: -5,
                    end: -8,
                    child: RepaintBoundary(
                      child: PopupMenuButton<String>(
                        icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, PredicationTheme.iconGrey)),
                        onSelected: onMenuSelected,
                        itemBuilder: (context) => menuItems,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tuile pour les séances / visites (page de détail), reprenant le même
/// vocabulaire visuel (pastille d'icône grise, titre en couleur d'accent,
/// sous-titres discrets, menu "...").
class PredicationSessionTile extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? highlightedSubtitle;
  final String? notes;
  final List<PopupMenuEntry<String>> menuItems;
  final ValueChanged<String>? onMenuSelected;
  final VoidCallback? onTap;
  final VoidCallback? onIconTap; // <--- Ajouter un callback spécifique pour le cercle

  const PredicationSessionTile({
    super.key,
    required this.icon,
    this.iconColor,
    required this.title,
    this.highlightedSubtitle,
    this.notes,
    required this.menuItems,
    required this.onMenuSelected,
    this.onTap,
    this.onIconTap, // <--- Ajouter au constructeur
  });

  @override
  Widget build(BuildContext context) {
    final isDark = PredicationTheme.isDark(context);
    final background = PredicationTheme.itemBackground(context);
    final titleColor = PredicationTheme.titleColor(context);
    final subtitleColor = PredicationTheme.subtitleColor(context);

    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rendre l'icône cliquable séparément du reste de la tuile
              GestureDetector(
                onTap: onIconTap, // <--- Intercepte le clic sur le cercle
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: subtitleColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.r10),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? (isDark ? AppColors.greyC0C0C0 : AppColors.grey111111),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: titleColor),
                    ),
                    if (highlightedSubtitle != null && highlightedSubtitle!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s2),
                      Text(
                        highlightedSubtitle!,
                        style: TextStyle(color: titleColor.withValues(alpha: 0.85), fontSize: 12.5),
                      ),
                    ],
                    if (notes != null && notes!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s2),
                      Text(notes!, style: TextStyle(color: subtitleColor, fontSize: 12.5)),
                    ],
                  ],
                ),
              ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  const SizedBox(width: 48, height: 48),
                  PositionedDirectional(
                    top: -5,
                    end: -8,
                    child: RepaintBoundary(
                      child: PopupMenuButton<String>(
                        icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, PredicationTheme.iconGrey)),
                        onSelected: onMenuSelected,
                        itemBuilder: (context) => menuItems,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
