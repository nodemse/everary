import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:flutter/services.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/favorites_page.dart';
import 'package:everary/features/home/widgets/favorite_document_cover.dart';
import 'package:everary/features/home/widgets/square_mediaitem_item.dart';
import 'package:everary/features/home/widgets/square_publication_item.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/favorite_document_actions.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

class FavoritesSection extends StatelessWidget {
  const FavoritesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final data = AppDataService();

    return ListenableBuilder(
      listenable: Listenable.merge([data.favorites, data.favoritesLoaded, debugForceSkeletons]),
      builder: (context, _) {
        final favorites = data.favorites.value;
        final bool loaded = data.favoritesLoaded.value;

        final double contentPadding = AppDimensions.getContentPadding();
        final double itemHeight = AppDimensions.itemHeight();
        final double itemSpacing = AppDimensions.itemSpacing();

        // Squelette tant que les favoris ne sont pas lus (ou en mode debugForceSkeletons).
        if (debugForceSkeletons.value || (favorites.isEmpty && !loaded)) {
          return _buildSkeleton(context, contentPadding, itemHeight, itemSpacing);
        }
        if (favorites.isEmpty) return const SizedBox.shrink();

        return _buildFavorites(context, favorites, contentPadding, itemHeight, itemSpacing);
      },
    );
  }

  /// Titre « Favoris > » : le même pour le squelette et la vraie liste (jamais de skeleton dessus).
  Widget _buildHeader(BuildContext context, double contentPadding) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => showPage(const FavoritesPage()),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: contentPadding),
        child: HomeSectionTitleRow(text: i18n().navigation_favorites),
      ),
    );
  }

  Widget _buildSkeleton(BuildContext context, double contentPadding, double itemHeight, double itemSpacing) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context, contentPadding),
        const SizedBox(height: kSpacingTitle),
        SkeletonRow.tiles(
          extra: 40,
          padding: contentPadding,
          spacing: itemSpacing,
        ),
      ],
    );
  }

  Widget _buildFavorites(
    BuildContext context,
    List<dynamic> favorites,
    double contentPadding,
    double itemHeight,
    double itemSpacing,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context, contentPadding),
        const SizedBox(height: kSpacingTitle),
        SizedBox(
          height: AppDimensions.rowHeight(40),
          child: DesktopScrollArrows(
            arrowAreaHeight: AppDimensions.itemImageHeight(), // flèches centrées sur l'image
            builder: (context, controller) => _EdgeAutoScroll(
              controller: controller,
              builder: (onDragStart, onDragEnd) => ReorderableListView.builder(
                scrollController: controller,
                padding: EdgeInsets.symmetric(horizontal: contentPadding),
                buildDefaultDragHandles: isMobile(),
                physics: isDesktop() ? const NeverScrollableScrollPhysics() : const ScrollPhysics(),
                scrollDirection: Axis.horizontal,
                onReorderStart: (int index) {
                  HapticFeedback.mediumImpact();
                  onDragStart();
                },
                onReorderEnd: (int index) => onDragEnd(),
                onReorderItem: (int oldIndex, int newIndex) {
                  UserdataDatabase().reorderFavorites(oldIndex, newIndex);
                },
                proxyDecorator: (child, index, animation) => Opacity(
                  opacity: 0.8,
                  child: Material(
                    elevation: 6,
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: child,
                  ),
                ),
                itemCount: favorites.length,
                itemBuilder: (context, index) {
                  final item = favorites[index];
                  return ReorderableDragStartListener(
                    enabled: isDesktop(),
                    key: ValueKey(item),
                    index: index,
                    child: Padding(
                      padding: EdgeInsets.only(right: itemSpacing),
                      child: HomeFavoriteItemWidget(item: item, itemHeight: itemHeight),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Défilement automatique d'une liste horizontale pendant un réordonnancement à la souris (desktop) :
/// quand le pointeur approche d'un bord de la liste, celle-ci défile (comme le fait le tactile sur mobile),
/// ce qui permet d'atteindre le début / la fin de la liste.
class _EdgeAutoScroll extends StatefulWidget {
  final ScrollController controller;
  final Widget Function(VoidCallback onDragStart, VoidCallback onDragEnd) builder;

  const _EdgeAutoScroll({required this.controller, required this.builder});

  @override
  State<_EdgeAutoScroll> createState() => _EdgeAutoScrollState();
}

class _EdgeAutoScrollState extends State<_EdgeAutoScroll> {
  static const double _edgeZone = 80; // largeur (px) de la zone sensible à chaque bord
  static const double _maxStep = 14; // défilement max (px) par tick

  Timer? _timer;
  double? _pointerX;

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _pointerX = null;
  }

  void _tick() {
    final x = _pointerX;
    if (x == null || !mounted || !widget.controller.hasClients) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;

    final width = box.size.width;
    double step = 0;
    if (x < _edgeZone) {
      step = -_maxStep * ((_edgeZone - x) / _edgeZone).clamp(0.0, 1.0);
    } else if (x > width - _edgeZone) {
      step = _maxStep * ((x - (width - _edgeZone)) / _edgeZone).clamp(0.0, 1.0);
    }
    if (step == 0) return;

    final pos = widget.controller.position;
    final target = (pos.pixels + step).clamp(pos.minScrollExtent, pos.maxScrollExtent).toDouble();
    if (target != pos.pixels) widget.controller.jumpTo(target);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Le pointeur est lu en coordonnées physiques (gauche → droite) : on inverse le sens en RTL.
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    return Listener(
      onPointerMove: (e) {
        if (_timer == null) return;
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        _pointerX = isRtl ? box.size.width - e.localPosition.dx : e.localPosition.dx;
      },
      onPointerUp: (_) => _stop(),
      onPointerCancel: (_) => _stop(),
      child: widget.builder(_start, _stop),
    );
  }
}

// Extraction du sous-widget pour de meilleures performances d'affichage
class HomeFavoriteItemWidget extends StatelessWidget {
  final dynamic item;
  final double itemHeight;

  const HomeFavoriteItemWidget({super.key, required this.item, required this.itemHeight});

  @override
  Widget build(BuildContext context) {
    if (item == null) return const SizedBox.shrink();

    if (item is Publication) {
      final pub = PublicationRepository().getPublicationWithMepsLanguageId(
        item.keySymbol, item.issueTagNumber, item.mepsLanguage.languageId,
      );
      if (pub != null) return HomeSquarePublicationItem(publication: pub, favorite: true);
    } else if (item is Media) {
      return HomeSquareMediaItemItem(media: item, favorite: true);
    }

    final bool isDocument = isFavoriteDocumentRow(item);
    final pub = isDocument
        ? null
        : PublicationRepository().getPublicationWithMepsLanguageId(
            item['KeySymbol'] ?? '',
            item['IssueTagNumber'] ?? 0,
            item['MepsLanguage'] ?? 0,
          );
    if (pub != null) return HomeSquarePublicationItem(publication: pub, favorite: true);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color backgroundColor = isDark ? AppColors.grey4F4F4F : AppColors.grey8E8E8E;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (isDocument) {
            openFavoriteDocument(item);
          }
          else if(item['Type'] == 3 || item['Type'] == 2) {
            showImportMedia(context,
              keySymbol: item['KeySymbol'],
              documentId: item['DocumentId'],
              issueTagNumber: item['IssueTagNumber'],
              mepsLanguageId: item['MepsLanguage'],
            );
          }
          else {
            showImportPublication(
              context,
              item['KeySymbol'] ?? '',
              item['IssueTagNumber'] ?? 0,
              item['MepsLanguage'] ?? 0,
            );
          }
        },
        child: SizedBox(
          width: AppDimensions.itemWidth(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(EverarySettings().isNewDesign ? kRoundedBorderRadius : AppRadius.r2),
                    child: isDocument
                        ? FavoriteDocumentCover(
                            item: item,
                            width: AppDimensions.itemWidth(),
                            height: AppDimensions.itemImageHeight(),
                          )
                        : Container(
                            color: backgroundColor,
                            height: AppDimensions.itemImageHeight(),
                            width: AppDimensions.itemWidth(),
                            child: const Center(
                              child: Icon(
                                JwIcons.publication_video_music,
                                size: 40,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                  ),

                  PositionedDirectional(
                    top: -5,
                    end: -8,
                    child: PopupMenuButton(
                       icon: const Icon(
                        JwIcons.three_dots_horizontal,
                        color: AppColors.white,
                      ),
                      itemBuilder: (context) => isDocument
                          ? favoriteDocumentMenuItems(context, item)
                          : [
                        AppPopupMenuItem(
                          onTap: () async => await UserdataDatabase().removeAFavorite(item),
                          child: Row(
                            children: [
                              const Icon(JwIcons.star_crossed),
                              const SizedBox(width: AppSpacing.s8),
                              Text(i18n().action_favorites_remove),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.s4),

              SizedBox(
                width: AppDimensions.itemWidth(),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 2.0, end: 4.0),
                  child: Text(
                    isDocument
                        ? '${favoriteDocumentTitle(item)}\n${favoriteSubtitle(item, withLanguage: false)}'
                        : favoriteSubtitle(item),
                    style: context.appStyles.squareTitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.start,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}