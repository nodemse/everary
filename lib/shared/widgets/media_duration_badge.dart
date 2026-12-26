import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';

/// Bandeau « logo + durée » posé sur la vignette d'une vidéo ou d'un audio : le même partout.
class MediaDurationBadge extends StatelessWidget {
  const MediaDurationBadge({super.key, required this.label, required this.audio});

  /// Durée déjà mise en forme (« 14:54 ») ; vide : le logo seul.
  final String label;
  final bool audio;

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.black.withValues(alpha: 0.8),
    padding: const EdgeInsetsDirectional.only(
      start: AppSpacing.s2,
      end: AppSpacing.s4,
      top: AppSpacing.s2,
      bottom: AppSpacing.s2,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(audio ? JwIcons.headphones__simple : Icons.play_arrow, size: 8, color: AppColors.white),
        if (label.isNotEmpty) ...[
          const SizedBox(width: AppSpacing.s5),
          // Une durée se lit de gauche à droite, même en arabe
          Text(label, textDirection: TextDirection.ltr, style: const TextStyle(color: AppColors.white, fontSize: 10.5, height: 1.1)),
        ],
      ],
    ),
  );
}
