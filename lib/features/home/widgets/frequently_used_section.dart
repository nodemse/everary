import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/frequently_used_page.dart';
import 'package:everary/features/home/widgets/square_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class FrequentlyUsedSection extends StatelessWidget {
  final double sizeDivider;
  const FrequentlyUsedSection({super.key, required this.sizeDivider});

  @override
  Widget build(BuildContext context) {
    final data = AppDataService();

    return ListenableBuilder(
      listenable: Listenable.merge([data.frequentlyUsed, data.frequentlyUsedLoaded, debugForceSkeletons]),
      builder: (context, _) {
        final frequentlyUsed = data.frequentlyUsed.value;
        final bool loaded = data.frequentlyUsedLoaded.value;

        final double contentPadding = AppDimensions.getContentPadding();
        final double itemHeight = AppDimensions.itemHeight();
        final double itemSpacing = AppDimensions.itemSpacing();

        // Squelette tant que la liste n'est pas lue (ou en mode debugForceSkeletons).
        final bool showSkeleton = debugForceSkeletons.value || (frequentlyUsed.isEmpty && !loaded);
        if (!showSkeleton && frequentlyUsed.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: sizeDivider),
            _buildHeader(context, contentPadding),
            const SizedBox(height: kSpacingTitle),
            if (showSkeleton)
              SkeletonRow(
                itemHeight: itemHeight,
                itemWidth: itemHeight,
                textHeight: 40,
                padding: contentPadding,
                spacing: itemSpacing,
              )
            else
              SizedBox(
                height: itemHeight + 40,
                child: DesktopScrollArrows(
                  arrowAreaHeight: itemHeight, // flèches centrées sur l'image
                  builder: (context, controller) => ListView.separated(
                    controller: controller,
                    padding: EdgeInsets.symmetric(horizontal: contentPadding),
                    scrollDirection: Axis.horizontal,
                    itemCount: frequentlyUsed.length,
                    separatorBuilder: (context, index) => SizedBox(width: itemSpacing),
                    itemBuilder: (context, index) {
                      final publication = frequentlyUsed[index];
                      return HomeSquarePublicationItem(
                        key: ValueKey(publication.getUniqueKey()),
                        publication: publication,
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// Titre « Fréquemment utilisés > » : le même pour le squelette et la vraie liste.
  Widget _buildHeader(BuildContext context, double contentPadding) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showPage(const FrequentlyUsedPage()),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: contentPadding),
        child: Row(
          children: [
            Text(i18n().navigation_frequently_used, style: context.appStyles.labelTitle),
            const SizedBox(width: kSpacingTitle),
            Icon(
              JwIcons.chevron_right,
              color: Theme.of(context).secondaryHeaderColor,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}