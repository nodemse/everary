import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/video_marker.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Liste des marqueurs (panneau de droite de la page langue des signes).
/// - le marqueur en cours de lecture a une barre blanche à gauche ;
/// - un clic sur la ligne amène la vidéo au marqueur ;
/// - la flèche déplie les éléments rattachés :
///   · extrait de publication : vignette, titre et référence en dessous ;
///   · citation biblique : la référence seule ;
///   · image / vidéo du paragraphe : vignette et légende.
class MarkerListPanel extends StatefulWidget {
  final Publication publication;
  final List<VideoMarker> markers;
  final ValueListenable<int> activeIndex;

  /// Notifié quand les éléments rattachés viennent d'être chargés.
  final Listenable? refresh;

  /// Extrait : marqueurs concernés par l'extrait (pointillés + flèche sur la barre de gauche).
  /// Valeur de [SignLanguageVideoInfo.extractRange].
  final ({int start, int end})? extractRange;

  final ValueChanged<int> onMarkerTap;
  final void Function(VideoMarker marker, MarkerAttachment attachment)
  onAttachmentTap;

  const MarkerListPanel({
    super.key,
    required this.publication,
    required this.markers,
    required this.activeIndex,
    required this.onMarkerTap,
    required this.onAttachmentTap,
    this.refresh,
    this.extractRange,
  });

  @override
  State<MarkerListPanel> createState() => _MarkerListPanelState();
}

class _MarkerListPanelState extends State<MarkerListPanel> {
  static const Color _defaultBackground = Color(0xFF292929);

  /// Lignes légèrement transparentes : on devine la vidéo derrière le panneau.
  static const double _rowOpacity = 0.82;

  final Set<int> _expanded = {};
  final Map<int, GlobalKey> _rowKeys = {};
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.activeIndex.addListener(_onActiveChanged);
  }

  @override
  void didUpdateWidget(covariant MarkerListPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      oldWidget.activeIndex.removeListener(_onActiveChanged);
      widget.activeIndex.addListener(_onActiveChanged);
    }
  }

  @override
  void dispose() {
    widget.activeIndex.removeListener(_onActiveChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onActiveChanged() {
    final int index = widget.activeIndex.value;
    if (index < 0) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _rowKeys[index]?.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.25,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.activeIndex,
        if (widget.refresh != null) widget.refresh!,
      ]),
      builder: (context, _) {
        final int active = widget.activeIndex.value;
        final markers = widget.markers;
        return SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < markers.length; i++)
                _buildRow(i, markers[i], i == active),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRow(int index, VideoMarker marker, bool active) {
    final Color background = (marker.style.background ?? _defaultBackground)
        .withValues(alpha: _rowOpacity);
    final attachments = marker.attachments
        .where((attachment) => !attachment.isSignLanguageMultimedia)
        .toList();
    final bool hasAttachments = attachments.isNotEmpty;
    final bool expanded = _expanded.contains(index);
    final key = _rowKeys.putIfAbsent(index, () => GlobalKey());

    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: background,
          constraints: const BoxConstraints(minHeight: 72),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: widget.extractRange == null ? 3 : 8,
                  child: CustomPaint(
                    painter: _RangeBarPainter(
                      active: active,
                      inRange: widget.extractRange != null &&
                          index >= widget.extractRange!.start &&
                          index <= widget.extractRange!.end,
                      isRangeEnd: widget.extractRange?.end == index,
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => widget.onMarkerTap(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          if (marker.style.icon != null) ...[
                            Icon(
                              marker.style.icon,
                              size: 18,
                              color: marker.style.textColor,
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  marker.label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: marker.style.textColor,
                                    fontSize: 16,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  formatMarkerDuration(marker.duration),
                                  style: TextStyle(
                                    color: marker.style.textColor.withValues(
                                      alpha: 0.85,
                                    ),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (hasAttachments)
                  InkWell(
                    onTap: () => setState(() {
                      expanded ? _expanded.remove(index) : _expanded.add(index);
                    }),
                    child: SizedBox(
                      width: 44,
                      child: Icon(
                        expanded ? JwIcons.chevron_up : JwIcons.chevron_down,
                        color: marker.style.textColor,
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 44),
              ],
            ),
          ),
        ),
        if (hasAttachments && expanded)
          _buildAttachments(marker, background, attachments),
      ],
    );
  }

  Widget _buildAttachments(
    VideoMarker marker,
    Color rowBackground,
    List<MarkerAttachment> attachments,
  ) {
    final Color background = Color.alphaBlend(
      Colors.black.withValues(alpha: 0.35),
      rowBackground,
    );

    return Container(
      color: background,
      padding: const EdgeInsetsDirectional.only(
        start: 12,
        end: 8,
        top: 6,
        bottom: 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final attachment in attachments)
            _buildAttachment(marker, attachment),
        ],
      ),
    );
  }

  Widget _buildAttachment(VideoMarker marker, MarkerAttachment attachment) {
    final Widget content;

    switch (attachment.kind) {
      // Citation biblique : seulement la référence
      case MarkerAttachmentKind.citation:
        content = Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            attachment.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              height: 1.2,
            ),
          ),
        );
        break;

      // Extrait de publication : vignette, titre, et la référence en dessous
      case MarkerAttachmentKind.extract:
        content = _thumbnailTile(
          attachment,
          title: attachment.title,
          subtitle: attachment.subtitle,
          placeholderIcon: JwIcons.article,
        );
        break;

      // Image / vidéo du paragraphe
      case MarkerAttachmentKind.multimedia:
        content = _thumbnailTile(
          attachment,
          title: attachment.title,
          subtitle: null,
          placeholderIcon: attachment.isVideo
              ? JwIcons.play__fill
              : Icons.image_outlined,
        );
        break;
    }

    return InkWell(
      onTap: () => widget.onAttachmentTap(marker, attachment),
      child: content,
    );
  }

  Widget _thumbnailTile(
    MarkerAttachment attachment, {
    required String title,
    required String? subtitle,
    required IconData placeholderIcon,
  }) {
    final String? imagePath = attachment.imagePath;
    final String? imageUrl = attachment.imageUrl;

    Widget placeholder() => Container(
      width: 56,
      height: 56,
      color: AppColors.grey8E8E8E,
      alignment: Alignment.center,
      child: Icon(placeholderIcon, color: Colors.white, size: 28),
    );

    Widget thumbnail() {
      if (imagePath != null && imagePath.isNotEmpty) {
        return Image.file(
          File(imagePath),
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder(),
        );
      }
      // Image réseau de la publication : mise en cache comme partout ailleurs
      if (imageUrl != null && imageUrl.isNotEmpty) {
        return ImageCachedWidget(
          imageUrl: imageUrl,
          icon: placeholderIcon,
          width: 56,
          height: 56,
        );
      }
      return placeholder();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(2), child: thumbnail()),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title.isNotEmpty)
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1.15,
                    ),
                  ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre de gauche d'une ligne :
/// - marqueur en cours de lecture : trait blanc plein ;
/// - marqueur compris dans l'extrait : pointillés ;
/// - dernier marqueur de l'extrait : flèche (la lecture s'y arrête).
class _RangeBarPainter extends CustomPainter {
  final bool active;
  final bool inRange;
  final bool isRangeEnd;

  const _RangeBarPainter({
    required this.active,
    required this.inRange,
    required this.isRangeEnd,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    if (active) {
      canvas.drawRect(Rect.fromLTWH(0, 0, 3, size.height), paint);
    } else if (inRange) {
      paint.color = Colors.white.withValues(alpha: 0.85);
      for (double y = 1; y < size.height; y += 4) {
        canvas.drawCircle(Offset(1.5, y), 1, paint);
      }
    }

    if (isRangeEnd) {
      paint.color = Colors.white.withValues(alpha: 0.9);
      final double bottom = size.height;
      canvas.drawPath(
        Path()
          ..moveTo(0, bottom - 9)
          ..lineTo(6, bottom - 5)
          ..lineTo(0, bottom - 1)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RangeBarPainter old) =>
      old.active != active || old.inRange != inRange || old.isRangeEnd != isRangeEnd;
}