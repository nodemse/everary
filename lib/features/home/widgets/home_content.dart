import 'package:everary/features/home/widgets/my_week_section.dart';
import 'package:everary/features/home/widgets/home_greeting.dart';
import 'package:everary/features/settings/personalization.dart';
import 'package:everary/features/home/widgets/featured_section.dart';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/features/home/widgets/meetings_section.dart';

import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/user_activity.dart';
import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:everary/features/daily_text/widgets/daily_text_widget.dart';
import 'package:everary/features/home/widgets/app_banner.dart';
import 'package:everary/features/home/widgets/articles_widget.dart';
import 'package:everary/features/home/widgets/favorite_section.dart';
import 'package:everary/features/home/widgets/frequently_used_section.dart';
import 'package:everary/features/home/widgets/whats_new_section.dart';
import 'package:everary/features/home/widgets/linear_progress.dart';
import 'package:everary/features/home/widgets/online_section.dart';
import 'package:everary/features/home/widgets/resume_reading_card.dart';
import 'package:everary/features/home/widgets/teaching_toolbox_section.dart';

class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  /// Section isolée dans sa propre couche de rendu : une animation dans une section (barre de
  /// progression, squelette de chargement, image qui arrive) ne redessine plus toute la page.
  /// Sans cela, le défilement saccadait tant que le chargement du démarrage n'était pas fini.
  static Widget _section(Widget child) => SliverToBoxAdapter(child: RepaintBoundary(child: child));

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    // Nouveau design : une fine séparation entre chaque section (comme sur le site).
    
    final Color lineColor = isDark ? const Color(0xFF3C3C3C) : const Color(0xFFD8D8D8);

    // Section suivie de sa séparation, toujours aux mêmes distances. Une section vide
    // (aucun article, aucun favori…) ne laisse ni trait ni espace.
    // [fullBleed] : contenu à hauteur fixe ou bord à bord (texte du jour, article), collé aux traits.
    final double topSpace = AppSpacing.s16;
    Widget separated(Widget child, {bool fullBleed = false, bool line = true}) => _section(
          _SectionSeparator(
            top: fullBleed ? 0 : topSpace,
            above: fullBleed || !line ? 0 : AppSpacing.s16,
            color: line && Personalization.homeDividers ? lineColor : null,
            inset: contentPadding,
            child: CenteredMaxWidth(child: child),
          ),
        );

    // Sections : ordre et visibilité choisis par l'utilisateur
    final Map<String, List<Widget>> sections = {
      'banner': [_section(const AppBanner()), _section(const LinearProgress())],
      'daily': [separated(const DailyTextWidget(), fullBleed: true)],
      'meetings': [separated(const MeetingsSection())],
      'week': [separated(const MyWeekSection())],
      'articles': [separated(const ArticlesWidget(), fullBleed: true)],
      'featured': [separated(const FeaturedSection())],
      'lastRead': [separated(const ResumeReadingSection())],
      'favorites': [separated(const FavoritesSection())],
      'frequent': [separated(const FrequentlyUsedSection())],
      'toolbox': [separated(const TeachingToolboxSection())],
      'news': [separated(const WhatsNewSection())],
      'online': [separated(const OnlineSection(), line: false)],
    };

    // Chaque section gère elle-même son skeleton (chargement + debugForceSkeletons).
    return NotificationListener<ScrollUpdateNotification>(
      // Les travaux lourds du démarrage attendent que l'utilisateur arrête de faire défiler
      onNotification: (_) {
        UserActivity.markScroll();
        return false;
      },
      child: ValueListenableBuilder<int>(
        valueListenable: PageLayout.home.changes,
        builder: (context, _, _) {
          final layout = PageLayout.home.load();
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (Personalization.greeting) const SliverToBoxAdapter(child: HomeGreeting()),
              for (final id in layout.order)
                if (!layout.hidden.contains(id)) ...sections[id]!,
              SliverToBoxAdapter(child: CustomizeLayoutButton(PageLayout.home)),
              SliverToBoxAdapter(child: SizedBox(height: contentPadding)),
            ],
          );
        },
      ),
    );
  }
}

/// Espaces d'une section et trait placé dessous, seulement si elle affiche quelque chose.
class _SectionSeparator extends SingleChildRenderObjectWidget {
  const _SectionSeparator({required this.top, required this.above, required this.color, required this.inset, required super.child});

  /// Marge du trait de part et d'autre de la colonne.
  final double inset;

  final double top;
  final double above;

  /// null : espace seul (ancien design).
  final Color? color;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSectionSeparator(top, above, color, inset);

  @override
  void updateRenderObject(BuildContext context, _RenderSectionSeparator renderObject) {
    renderObject
      ..top = top
      ..above = above
      ..color = color
      ..inset = inset
      ..markNeedsLayout();
  }
}

class _RenderSectionSeparator extends RenderShiftedBox {
  _RenderSectionSeparator(this.top, this.above, this.color, this.inset) : super(null);

  double inset;

  double top;
  double above;
  Color? color;

  @override
  void performLayout() {
    child!.layout(constraints, parentUsesSize: true);
    final double height = child!.size.height;
    final double extra = height == 0 ? 0 : top + above + (color == null ? 0 : 1);
    (child!.parentData! as BoxParentData).offset = Offset(0, height == 0 ? 0 : top);
    size = constraints.constrain(Size(math.max(child!.size.width, constraints.maxWidth), height + extra));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final Offset shift = (child!.parentData! as BoxParentData).offset;
    context.paintChild(child!, offset + shift);
    final double height = child!.size.height;
    if (color == null || height == 0) return;
    final double width = math.min(size.width, kMaxMenuItemWidth) - inset * 2;
    context.canvas.drawRect(Rect.fromLTWH(offset.dx + (size.width - width) / 2, offset.dy + shift.dy + height + above, width, 1), Paint()..color = color!);
  }
}
