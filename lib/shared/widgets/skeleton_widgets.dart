import 'package:everary/core/ui/app_dimens.dart';
import 'package:material_ui/material_ui.dart';

/// En mode debug, permet de figer l'affichage des skeletons pour les ajuster visuellement.
final ValueNotifier<bool> debugForceSkeletons = ValueNotifier<bool>(false);

/// Wrapper pratique pour basculer automatiquement entre le skeleton et le contenu réel
/// selon l'état de chargement ou le bouton de debug `debugForceSkeletons`.
class DebugSkeletonWrapper extends StatelessWidget {
  final bool isLoading;
  final Widget skeleton;
  final Widget child;

  const DebugSkeletonWrapper({
    super.key,
    this.isLoading = false,
    required this.skeleton,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: debugForceSkeletons,
      builder: (context, force, _) {
        if (force || isLoading) return skeleton;
        return child;
      },
    );
  }
}

/// Placeholders STATIQUES (aucune animation) utilisés à la place du
/// CircularProgressIndicator pendant les chargements.
///
/// Pourquoi : un spinner anime et repeint à chaque frame. Posé par-dessus une
/// WebView (platform view) ou pendant des requêtes SQLite / un décodage, il
/// force une recomposition à chaque frame et se met à ramer. Un squelette
/// statique ne coûte rien et montre déjà la forme du contenu à venir.
Color skeletonColor(BuildContext context) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? const Color(0xFF2B2B2B) : const Color(0xFFE4E4E4);
}

/// Couleur des barres posées sur une CARTE (ex. tuile de playlist : fond 292929 en sombre,
/// quasi identique à la couleur normale du skeleton → on éclaircit un peu pour qu'elles restent visibles).
Color skeletonOnCardColor(BuildContext context) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? const Color(0xFF3A3A3A) : const Color(0xFFE4E4E4);
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final Color? color;

  const SkeletonBox({super.key, this.width, required this.height, this.radius = 4, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? skeletonColor(context),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Lignes de texte factices (la dernière est plus courte).
class SkeletonLines extends StatelessWidget {
  final int lines;
  final double lineHeight;
  final double spacing;
  final CrossAxisAlignment alignment;

  const SkeletonLines({
    super.key,
    this.lines = 3,
    this.lineHeight = 12,
    this.spacing = 8,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        for (int i = 0; i < lines; i++) ...[
          if (i > 0) SizedBox(height: spacing),
          FractionallySizedBox(
            widthFactor: i == lines - 1 ? 0.6 : 1,
            child: SkeletonBox(height: lineHeight),
          ),
        ],
      ],
    );
  }
}

/// Une ligne de réunion : même géométrie que la vraie tuile (vignette arrondie de `height` à gauche,
/// texte aligné en haut : titre de contexte + titre sur 2 lignes).
class MeetingItemSkeleton extends StatelessWidget {
  final double height;

  const MeetingItemSkeleton({super.key, required this.height});

  Widget _line(double lineHeight, double barHeight, {double? width, double factor = 1}) {
    return SizedBox(
      height: lineHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: width != null
            ? SkeletonBox(width: width, height: barHeight)
            : FractionallySizedBox(widthFactor: factor, child: SkeletonBox(height: barHeight)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsetsDirectional.only(end: 10),
            child: SkeletonBox(width: height, height: height, radius: kRoundedBorderRadius),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(top: 1, end: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(14, 9, width: 90), // titre de contexte (12 px)
                  const SizedBox(height: 2),
                  _line(16, 12), // titre, 1re ligne (14.5 px)
                  _line(16, 12, factor: 0.65), // titre, 2e ligne
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rangée horizontale de vignettes factices (Home : en attendant publications / médias).
/// Réserve la hauteur exacte de la vraie rangée : aucun décalage quand le contenu arrive.
/// Sous chaque vignette : 1 ou 2 lignes de titre (largeurs alternées pour un rendu moins « template »).
/// 2 lignes tiennent dans 30 px (section « En ligne »), 1 ligne dans 16 px.
class SkeletonRow extends StatelessWidget {
  final double itemHeight;
  final double itemWidth;
  final double textHeight;
  final double padding;
  final double spacing;
  final int count;

  /// Nombre de lignes de titre sous la vignette (1 ou 2).
  final int textLines;

  const SkeletonRow({
    super.key,
    required this.itemHeight,
    required this.itemWidth,
    this.textHeight = 40,
    required this.padding,
    required this.spacing,
    this.count = 8,
    this.textLines = 2,
  });

  /// Rangée de l'accueil aux dimensions des vraies vignettes (carrées ou 2:1 selon le design).
  SkeletonRow.tiles({
    super.key,
    required double extra,
    required this.padding,
    required this.spacing,
    this.count = 8,
    this.textLines = 2,
  }) : itemHeight = AppDimensions.itemImageHeight(),
       itemWidth = AppDimensions.itemWidth(),
       textHeight = AppDimensions.rowHeight(extra) - AppDimensions.itemImageHeight();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: itemHeight + textHeight,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: padding),
        itemCount: count,
        separatorBuilder: (_, _) => SizedBox(width: spacing),
        itemBuilder: (_, index) {
          final bool alt = index.isOdd;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: itemWidth, height: itemHeight, radius: kRoundedBorderRadius),
              const SizedBox(height: 6),
              SkeletonBox(width: itemWidth * (alt ? 0.7 : 0.85), height: 10),
              if (textLines > 1) ...[
                const SizedBox(height: 4),
                SkeletonBox(width: itemWidth * (alt ? 0.4 : 0.55), height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Texte du jour : 2 lignes de verset centrées (la date avec ses icônes est toujours affichée
/// pour de vrai par DailyTextWidget, elle n'a donc pas de skeleton).
class DailyTextSkeleton extends StatelessWidget {
  const DailyTextSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FractionallySizedBox(widthFactor: 0.92, child: SkeletonBox(height: 14)),
          SizedBox(height: 9),
          FractionallySizedBox(widthFactor: 0.55, child: SkeletonBox(height: 14)),
        ],
      ),
    );
  }
}

/// Emplacement de l'article de la Home : même structure que le vrai billboard
/// (large : image 380 avec le texte en bas à gauche ; étroit : image puis bloc de texte).
class ArticleSkeleton extends StatelessWidget {
  const ArticleSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final bool isWide = width >= 760;
        final bool isBig = width >= 960;

        if (isWide) {
          return SizedBox(
            height: 380,
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: skeletonColor(context))),
                PositionedDirectional(
                  start: 48,
                  bottom: 36,
                  width: width * (isBig ? 0.45 : 0.6),
                  child: const _ArticleTextSkeleton(onImage: true, titleHeight: 28),
                ),
              ],
            ),
          );
        }

        final double imageHeight = (width / 2).clamp(0.0, 500.0).toDouble();
        return Column(
          children: [
            SkeletonBox(height: imageHeight, radius: 0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: skeletonColor(context).withValues(alpha: 0.45),
              child: const _ArticleTextSkeleton(onImage: false, titleHeight: 22),
            ),
          ],
        );
      },
    );
  }
}

/// Contexte + titre (2 lignes) + description (2 lignes) + bouton.
class _ArticleTextSkeleton extends StatelessWidget {
  final bool onImage;
  final double titleHeight;

  const _ArticleTextSkeleton({required this.onImage, required this.titleHeight});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    // Sur l'image, les barres sont un peu plus claires que le fond pour rester visibles.
    final Color? bar = onImage
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: isDark ? 0.07 : 0.55),
            skeletonColor(context),
          )
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 120, height: 12, color: bar),
        const SizedBox(height: 10),
        FractionallySizedBox(widthFactor: 1, child: SkeletonBox(height: titleHeight, color: bar)),
        const SizedBox(height: 8),
        FractionallySizedBox(widthFactor: 0.6, child: SkeletonBox(height: titleHeight, color: bar)),
        const SizedBox(height: 16),
        FractionallySizedBox(widthFactor: 1, child: SkeletonBox(height: 12, color: bar)),
        const SizedBox(height: 7),
        FractionallySizedBox(widthFactor: 0.8, child: SkeletonBox(height: 12, color: bar)),
        const SizedBox(height: 16),
        SkeletonBox(width: 150, height: 40, radius: 0, color: bar),
      ],
    );
  }
}

/// Ligne factice « Nouveautés » : même géométrie que _FeedRow (vignette + catégorie / titre / date).
class CardSkeleton extends StatelessWidget {
  /// Par défaut : la même taille que la vraie vignette.
  final double? imageSize;

  /// Sert à varier légèrement les largeurs et le nombre de lignes du titre.
  final int index;

  const CardSkeleton({super.key, this.imageSize, this.index = 0});

  @override
  Widget build(BuildContext context) {
    final double size = imageSize ?? AppDimensions.menuItemHeight();
    final bool twoLines = index % 3 != 1;
    final double categoryWidth = 70.0 + (index % 3) * 18;
    final double dateWidth = 56.0 + (index % 2) * 14;

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsetsDirectional.only(start: 5, end: 10),
            child: SkeletonBox(width: size, height: size, radius: kRoundedBorderRadius),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 30, top: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Catégorie (12 px → ligne de ~14)
                  _line(lineHeight: 14, barHeight: 9, width: categoryWidth),
                  const SizedBox(height: 4),
                  // Titre (16.5 px, interligne 1.1 → ~18 par ligne)
                  _line(lineHeight: 18, barHeight: 13, factor: 1),
                  if (twoLines) _line(lineHeight: 18, barHeight: 13, factor: 0.6),
                  const SizedBox(height: 4),
                  // Date (11 px)
                  _line(lineHeight: 13, barHeight: 8, width: dateWidth),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Une « ligne de texte » : une barre plus basse que la ligne, centrée verticalement,
  /// pour imiter l'espace réel qu'occupe un texte.
  Widget _line({
    required double lineHeight,
    required double barHeight,
    double? width,
    double factor = 1,
  }) {
    return SizedBox(
      height: lineHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: width != null
            ? SkeletonBox(width: width, height: barHeight)
            : FractionallySizedBox(
                widthFactor: factor,
                child: SkeletonBox(height: barHeight),
              ),
      ),
    );
  }
}

/// Catégories (tags) : mêmes pastilles que la vraie liste (Wrap espacé de 6, ~30 px de haut,
/// forme « stadium », 15 px au-dessus sur la page Personnel).
class TagsSkeleton extends StatelessWidget {
  /// Espace au-dessus (15 sur la page Personnel, 0 sur la page « Notes et catégories »).
  final double topPadding;

  /// Hauteur des pastilles (mesurée sur la vraie liste).
  final double height;

  const TagsSkeleton({super.key, this.topPadding = 15, this.height = 30});

  static const List<double> _widths = [94, 82, 62, 98, 90, 124, 76, 108, 125, 74];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: topPadding),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final double width in _widths) SkeletonBox(width: width, height: height, radius: height / 2),
        ],
      ),
    );
  }
}

/// Notes de la page Personnel : même structure que la vraie liste.
///  - liste (écran étroit) : lignes de 45 px avec une bordure fine ;
///  - grille (écran large) : cartes de 115 px de haut, 2 lignes de `crossAxisCount` cartes.
class NotesSkeleton extends StatelessWidget {
  final bool isGrid;
  final int crossAxisCount;

  /// Nombre de lignes en mode liste (la vraie liste en affiche 4 au maximum).
  final int count;

  const NotesSkeleton({super.key, this.isGrid = false, this.crossAxisCount = 1, this.count = 4});

  @override
  Widget build(BuildContext context) {
    final Color background = skeletonColor(context).withValues(alpha: 0.45);
    final BoxBorder border = Border.all(color: skeletonColor(context), width: 0.6);

    if (!isGrid) {
      return Column(
        children: [
          for (int i = 0; i < count; i++)
            Container(
              height: 45,
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: AlignmentDirectional.centerStart,
              decoration: BoxDecoration(color: background, border: border),
              child: FractionallySizedBox(
                widthFactor: i.isEven ? 0.55 : 0.4,
                child: const SkeletonBox(height: 13),
              ),
            ),
        ],
      );
    }

    final int total = crossAxisCount * 2 > 20 ? 20 : crossAxisCount * 2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: total,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisExtent: 115,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemBuilder: (_, index) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: background, border: border),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FractionallySizedBox(widthFactor: index.isEven ? 0.5 : 0.65, child: const SkeletonBox(height: 14)),
            const SizedBox(height: 8),
            const SkeletonBox(height: 11),
            const SizedBox(height: 7),
            const SkeletonBox(height: 11),
            const SizedBox(height: 7),
            FractionallySizedBox(widthFactor: index.isEven ? 0.7 : 0.45, child: const SkeletonBox(height: 11)),
          ],
        ),
      ),
    );
  }
}

/// Playlists de la page Personnel : la même grille de tuiles que la vraie liste
/// (vignette carrée de `itemHeight` + nom sur 2 lignes, fond de carte, 15 px au-dessus).
class PlaylistsSkeleton extends StatelessWidget {
  final double itemHeight;
  final double spacing;

  /// Largeur minimale d'une tuile (kMinItemWidth) : détermine le nombre de colonnes.
  final double minItemWidth;

  /// Nombre de lignes de tuiles affichées.
  final int rows;

  const PlaylistsSkeleton({
    super.key,
    required this.itemHeight,
    required this.spacing,
    required this.minItemWidth,
    this.rows = 2,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardColor = isDark ? const Color(0xFF292929) : Colors.white;
    final Color bar = skeletonOnCardColor(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final int raw = (width / (minItemWidth + spacing)).floor();
        final int columns = raw > 0 ? raw : 1;
        final double itemWidth = (width - spacing * (columns - 1)) / columns;

        return Padding(
          padding: const EdgeInsets.only(top: 15),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: columns * rows,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: spacing,
              crossAxisSpacing: spacing,
              childAspectRatio: itemWidth / itemHeight,
            ),
            itemBuilder: (_, index) => Container(
              color: cardColor,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: itemHeight, height: itemHeight, radius: 0, color: bar),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8, end: 25, top: 4, bottom: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 17, child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FractionallySizedBox(widthFactor: 1, child: SkeletonBox(height: 12, color: bar)),
                          )),
                          const SizedBox(height: 3),
                          SizedBox(height: 17, child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FractionallySizedBox(
                              widthFactor: index.isEven ? 0.55 : 0.35,
                              child: SkeletonBox(height: 12, color: bar),
                            ),
                          )),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Carte de note factice (page « Notes et catégories » : cartes de 260 px ; page d'une catégorie :
/// notes complètes). Le nombre de lignes s'adapte à la hauteur de la carte.
class NoteCardSkeleton extends StatelessWidget {
  final double height;
  final int index;

  const NoteCardSkeleton({super.key, required this.height, this.index = 0});

  @override
  Widget build(BuildContext context) {
    // Titre (15) + 10 d'espace, puis des lignes de 11 séparées de 8, dans une carte de padding 12.
    int lines = ((height - 24 - 25 + 8) / 19).floor();
    if (lines < 1) lines = 1;
    if (lines > 8) lines = 8;

    return Container(
      height: height,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: skeletonColor(context).withValues(alpha: 0.45),
        border: Border.all(color: skeletonColor(context), width: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FractionallySizedBox(widthFactor: index.isEven ? 0.45 : 0.6, child: const SkeletonBox(height: 15)),
          const SizedBox(height: 10),
          for (int i = 0; i < lines; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            FractionallySizedBox(
              widthFactor: i == lines - 1 ? 0.6 : 1,
              child: const SkeletonBox(height: 11),
            ),
          ],
        ],
      ),
    );
  }
}
/// Tuiles « carré + deux lignes » en attente : même géométrie que les vraies, rien ne se décale à l'arrivée.
class TileSkeletons extends StatelessWidget {
  const TileSkeletons({super.key, required this.box, this.count = 2});

  final double box;
  final int count;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (int i = 0; i < count; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SkeletonBox(width: box, height: box, radius: 10),
              const SizedBox(width: 16),
              const Expanded(child: SkeletonLines(lines: 2)),
            ],
          ),
        ),
    ],
  );
}
