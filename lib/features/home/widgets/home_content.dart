import 'package:everary/features/home/widgets/featured_section.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/layout/page_layout.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/utils/user_activity.dart';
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
  final double sizeDivider;

  const HomeContent({
    super.key,
    required this.sizeDivider,
  });

  /// Section isolée dans sa propre couche de rendu : une animation dans une section (barre de
  /// progression, squelette de chargement, image qui arrive) ne redessine plus toute la page.
  /// Sans cela, le défilement saccadait tant que le chargement du démarrage n'était pas fini.
  static Widget _section(Widget child) => SliverToBoxAdapter(child: RepaintBoundary(child: child));

  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    // Nouveau design : une fine séparation entre chaque section (comme sur le site).
    final bool jw = EverarySettings().isNewDesign;
    Widget gap(double h) => SliverToBoxAdapter(
          child: jw
              ? Divider(height: h < 40 ? 40 : h, thickness: 1, color: isDark ? const Color(0xFF3C3C3C) : const Color(0xFFD8D8D8))
              : SizedBox(height: h),
        );

    final Widget line = SliverToBoxAdapter(
      child: Divider(height: 0.8, thickness: 1, color: isDark ? Colors.grey[800] : Colors.grey[400]),
    );

    // Sections : ordre et visibilité choisis par l'utilisateur
    final Map<String, List<Widget>> sections = {
      'banner': [_section(const AppBanner()), _section(const LinearProgress())],
      'daily': [_section(const DailyTextWidget()), line],
      'articles': [_section(const ArticlesWidget()), gap(AppSpacing.s30)],
      'featured': [_section(const FeaturedSection()), gap(AppSpacing.s30)],
      'lastRead': [_section(const ResumeReadingSection()), gap(AppSpacing.s30)],
      'favorites': [_section(const FavoritesSection())],
      'frequent': [_section(FrequentlyUsedSection(sizeDivider: sizeDivider)), gap(sizeDivider)],
      'toolbox': [_section(const TeachingToolboxSection()), gap(sizeDivider)],
      'news': [_section(const WhatsNewSection()), const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.s4)), gap(sizeDivider)],
      'online': [_section(const OnlineSection())],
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
