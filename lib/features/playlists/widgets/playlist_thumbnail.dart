import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/userdata/playlist.dart';

/// Miniature carrée d'une playlist (placeholder gris si aucun fichier ou fichier illisible).
class PlaylistThumbnail extends StatelessWidget {
  final Playlist playlist;
  final double size;

  const PlaylistThumbnail({super.key, required this.playlist, required this.size});

  @override
  Widget build(BuildContext context) {
    final thumbnailFile = playlist.getThumbnailFile();

    final Widget placeholder = Container(
      height: size,
      width: size,
      color: AppColors.greyDADAD9,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(EverarySettings().isNewDesign ? kRoundedBorderRadius : 0),
      child: thumbnailFile == null
          ? placeholder
          : Image.file(
              thumbnailFile,
              height: size,
              width: size,
              fit: BoxFit.cover,
              // Sécurité si le fichier est corrompu sur le disque
              errorBuilder: (context, error, stackTrace) => placeholder,
            ),
    );
  }
}
