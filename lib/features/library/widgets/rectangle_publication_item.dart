import 'package:everary/features/settings/personalization.dart';
import 'package:everary/features/study/collections_page.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/jw_design_theme.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/multi_value_listenable_builder.dart';

/// Mise en page commune des lignes « vignette + texte » : la zone cliquable (et sa surbrillance)
/// commence au bord de la vignette et en prend la hauteur (un peu plus sur petit écran, pour le texte).
class ThumbnailRow {
  /// Hauteur minimale nécessaire au texte d'une ligne.
  static const double _minTextHeight = 68;

  final double itemHeight;

  /// Marge autour de la vignette (nulle dans l'ancien design).
  final double inset;

  ThumbnailRow(this.itemHeight, {bool enabled = true}) : inset = enabled ? AppDimensions.thumbnailInset(itemHeight) : 0;

  /// Côté de la vignette.
  double get thumb => itemHeight - 2 * inset;

  double get _vertical => math.min(inset, math.max(0, (itemHeight - _minTextHeight) / 2));

  /// Hauteur de la zone cliquable.
  double get height => itemHeight - 2 * _vertical;

  BorderRadius get radius => BorderRadius.circular(inset > 0 ? kRoundedBorderRadius : 0);

  /// Entoure la zone cliquable : la place occupée par la ligne ne change pas.
  Widget box(Widget child) => Padding(
        padding: EdgeInsetsDirectional.only(start: inset, top: _vertical, bottom: _vertical),
        child: child,
      );

  Widget thumbnail(Widget child) => SizedBox(
        width: thumb,
        height: height,
        child: Center(child: SizedBox.square(dimension: thumb, child: child)),
      );
}

class RectanglePublicationItem extends StatefulWidget {
  final Publication publication;
  final double? height;
  final bool isWorkShip;
  final bool searchWidget;
  final bool refreshPendingUpdateTab;
  final bool showSize;
  final bool favorite;

  /// Clic personnalisé. Par défaut : ouverture du menu de la publication.
  final VoidCallback? onTap;

  const RectanglePublicationItem({
    super.key,
    required this.publication,
    this.height,
    this.isWorkShip = false,
    this.searchWidget = false,
    this.refreshPendingUpdateTab = false,
    this.showSize = false,
    this.favorite = false,
    this.onTap,
  });

  @override
  State<RectanglePublicationItem> createState() => _RectanglePublicationItemState();
}

class _RectanglePublicationItemState extends State<RectanglePublicationItem> {
  // Calculés une seule fois (et non à chaque build)
  late String _yearSymbol;
  late String _categoryName;

  @override
  void initState() {
    super.initState();
    _computeStatic();
  }

  @override
  void didUpdateWidget(covariant RectanglePublicationItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.publication, widget.publication)) _computeStatic();
  }

  void _computeStatic() {
    final pub = widget.publication;
    _yearSymbol = pub.listSubtitle;
    _categoryName = widget.searchWidget ? pub.category.getName() : '';
  }

  // Menu contextuel unifié (similaire à RectangleMediaItemItem)
  Widget _buildPopupMenu(BuildContext context, Color greyColor) {
    return PositionedDirectional(
      top: -5,
      end: -8,
      child: RepaintBoundary(
        child: PopupMenuButton(
          useRootNavigator: true,
          popUpAnimationStyle: AnimationStyle.lerp(
            const AnimationStyle(curve: Curves.ease),
            const AnimationStyle(curve: Curves.ease),
            0.5,
          ),
          icon: Icon(JwIcons.three_dots_horizontal, color: jwIconColor(context, greyColor)),
          itemBuilder: (context) => [
            getPubFavoriteItem(widget.publication),
            getPubCollectionItem(widget.publication),
            getPubDownloadItem(context, widget.publication),
            getPubLanguagesItem(context, i18n().label_languages_more, widget.publication),
            getPubShareItem(context, widget.publication),
            if (HomeWidgetService().canPin) getPubAddToHomeItem(context, widget.publication),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pub = widget.publication;
    final bool isWorkShip = widget.isWorkShip;
    final double defaultHeight = AppDimensions.itemHeight();
    final double itemHeight = widget.height ?? defaultHeight;
    final bool isDefaultHeight = itemHeight == defaultHeight;

    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    // Nouveau design : ligne sans carte (fond de page), vignette arrondie, titre en couleur lien.
    final bool jw = EverarySettings().isNewDesign;
    // Nouveau design : ligne sans carte (comme jw.org), vignette arrondie, titre en couleur lien,
    // symbole juste sous le titre (hors page Culte qui garde sa mise en page).
    final bool jwList = jw && !isWorkShip;
    final Color background = (isWorkShip || jw) ? Colors.transparent : (isDark ? AppColors.grey292929 : AppColors.white);
    final Color subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final Color titleColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    final Color greyColor = isDark ? AppColors.grey8E8E8E : AppColors.grey757575;

    final bool hasIssueTitle = pub.issueTitle.isNotEmpty;
    final bool hasCoverTitle = pub.coverTitle.isNotEmpty;

    final double startPadding = 6 + (isWorkShip ? 4 : 0) + (jwList ? 4 : 0);
    final ThumbnailRow row = ThumbnailRow(itemHeight, enabled: jw && !isWorkShip);
    final double topPadding = hasIssueTitle || widget.searchWidget || isWorkShip ? 2 : 4;

    final TextStyle titleStyle = (isWorkShip || jw)
        ? TextStyle(fontSize: 14.5, color: titleColor, height: 1.1)
        : TextStyle(height: 1.2, fontSize: isDefaultHeight ? 14.5 : 14, color: theme.secondaryHeaderColor);
    final TextStyle contextStyle = isWorkShip
        ? TextStyle(fontSize: 12, color: subtitleColor, height: 1.1)
        : TextStyle(fontSize: isDefaultHeight ? 11 : 10, color: subtitleColor, height: 1.2);

    // RepaintBoundary : un item qui change (progression, favori) ne repeint pas les voisins
    return RepaintBoundary(
      child: Material(
        color: background,
        child: row.box(InkWell(
          onTap: widget.onTap ?? () => pub.showMenu(context, showDownloadDialog: false),
          borderRadius: row.radius,
          child: SizedBox(
            height: row.height,
            child: Stack(
              children: [
                Row(
                  children: [
                    row.thumbnail(
                      // Vignette arrondie : nouveau design, et toujours sur la page Culte (isWorkShip)
                      (jw || isWorkShip)
                          // Page Culte : vignette pleine taille, comme les tuiles de réunion (DocumentTile)
                          ? ClipRRect(
                                borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                                child: ImageCachedWidget(
                                  imageUrl: pub.imageSqr,
                                  icon: pub.category.icon,
                                  height: row.thumb,
                                  width: row.thumb,
                                ),
                              )
                          : ImageCachedWidget(
                              imageUrl: pub.imageSqr,
                              icon: pub.category.icon,
                              height: row.thumb,
                              width: row.thumb,
                            ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsetsDirectional.only(start: startPadding + row.inset, end: 25.0, top: topPadding, bottom: 2.0),
                        child: Column(
                          mainAxisAlignment: jwList ? MainAxisAlignment.start : MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!hasIssueTitle && !hasCoverTitle && widget.searchWidget)
                              Text(_categoryName,
                                  style: TextStyle(fontSize: 12, color: subtitleColor),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            if (hasIssueTitle)
                              Text(pub.issueTitle, style: contextStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                            if (hasCoverTitle)
                              Text(pub.coverTitle, style: titleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                            if (!hasIssueTitle && !hasCoverTitle)
                              Text(pub.title, style: titleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                            if (jwList) const SizedBox(height: AppSpacing.s4) else const Spacer(),
                            if (Personalization.showYearSymbol) Text(_yearSymbol, style: TextStyle(fontSize: 11, color: subtitleColor, height: 1.2)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                _buildPopupMenu(context, greyColor),
                PublicationDynamicButton(publication: pub, showSize: widget.showSize, greyColor: greyColor, favorite: widget.favorite),
                PublicationProgressBar(publication: pub, itemHeight: row.thumb + row.inset, greyColor: greyColor),
              ],
            ),
          ),
        )),
      ),
    );
  }
}

class PublicationDynamicButton extends StatelessWidget {
  final Publication publication;
  final bool showSize;
  final Color greyColor;
  final bool favorite;

  /// false : le nuage seul, sans la taille en dessous (ex. liste des Nouveautés, nuages alignés).
  final bool showSizeLabel;

  const PublicationDynamicButton({required this.publication, required this.showSize, required this.greyColor, this.favorite = false, this.showSizeLabel = true});

  @override
  Widget build(BuildContext context) {
    return MultiValueListenableBuilder(
      listenables: [
        publication.isDownloadingNotifier,
        publication.isDownloadedNotifier,
        publication.hasUpdateNotifier,
        publication.isFavoriteNotifier,
      ],
      builder: (context) {
        final bool isDownloading = publication.isDownloadingNotifier.value;
        final bool isDownloaded = publication.isDownloadedNotifier.value;
        final bool hasUpdate = publication.hasUpdateNotifier.value;
        final bool isFavorite = publication.isFavoriteNotifier.value;

        if (isDownloading) {
          return PositionedDirectional(
            bottom: -4,
            end: 2,
            height: 40,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => publication.cancelDownload(),
              icon: Icon(JwIcons.x, color: greyColor, size: 20),
            ),
          );
        }

        if (!isDownloaded || hasUpdate || showSize) {
          return Stack(
            children: [
              if (!showSize || hasUpdate)
                PositionedDirectional(
                  bottom: 2,
                  end: 3,
                  height: 40,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => hasUpdate ? publication.update(context) : publication.download(context),
                    icon: Icon(
                      hasUpdate ? JwIcons.arrows_circular : JwIcons.cloud_arrow_down,
                      size: hasUpdate ? 20 : 24,
                      color: greyColor,
                    ),
                  ),
                ),
              if ((showSizeLabel && Personalization.showFileSize && publication.size > 0) || showSize)
              PositionedDirectional(
                bottom: hasUpdate ? 0 : (showSize ? 2 : 0),
                end: 2,
                child: Text(
                  formatFileSize(hasUpdate ? publication.size : (showSize ? publication.expandedSize : publication.size)),
                  style: TextStyle(fontSize: hasUpdate ? 10 : (showSize ? 12 : 10), color: greyColor),
                ),
              ),
            ],
          );
        }

        if (isFavorite && !favorite) {
          return PositionedDirectional(
            bottom: -4,
            end: 3,
            height: 40,
            child: Icon(JwIcons.star, color: greyColor, size: 22),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

class PublicationProgressBar extends StatelessWidget {
  final Publication publication;
  final double itemHeight;
  final Color greyColor;

  const PublicationProgressBar({required this.publication, required this.itemHeight, required this.greyColor});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: publication.isDownloadingNotifier,
      builder: (context, isDownloading, _) {
        if (!isDownloading) return const SizedBox.shrink();

        return PositionedDirectional(
          bottom: 0,
          start: itemHeight,
          end: 0,
          height: 2,
          child: RepaintBoundary(
            child: ValueListenableBuilder<double>(
              valueListenable: publication.progressNotifier,
              builder: (context, progress, _) => LinearProgressIndicator(
                value: progress == -1 ? null : progress,
                valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
                backgroundColor: greyColor,
                minHeight: 2,
              ),
            ),
          ),
        );
      },
    );
  }
}