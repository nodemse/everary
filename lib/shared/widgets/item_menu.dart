import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/new_window.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/widgets/services/home_widget_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/audio_actions.dart';
import 'package:everary/shared/actions/media_menu_items.dart';
import 'package:everary/shared/actions/publication_actions.dart';
import 'package:everary/shared/actions/video_actions.dart';

// Le menu « ⋯ » d'une publication, d'une vidéo ou d'un audio est défini ICI et nulle part ailleurs :
// il propose les mêmes entrées, dans le même ordre, sur toutes les pages.

/// Entrées du menu d'une publication.
List<PopupMenuEntry> publicationMenuItems(BuildContext context, Publication publication) => [
  getPubFavoriteItem(publication),
  getPubCollectionItem(publication),
  getPubDownloadItem(context, publication),
  getPubLanguagesItem(context, i18n().label_languages_more, publication),
  getPubShareItem(context, publication),
  if (NewWindow.available) getPubNewWindowItem(publication),
  if (HomeWidgetService().canPin) getPubAddToHomeItem(context, publication),
];

/// Entrées du menu d'une vidéo ou d'un audio. [query] : recherche à surligner dans les paroles.
List<PopupMenuEntry> mediaMenuItems(BuildContext context, Media media, {String query = ''}) {
  final bool busy = media.isDownloadingNotifier.value;
  return [
    getMediaFavoriteItem(media),
    getMediaCollectionItem(media),
    getMediaAddPlaylistItem(context, media),
    if (media is Audio) ...[
      if (media.isDownloadedNotifier.value && !busy) getAudioDownloadItem(context, media),
      getAudioLanguagesItem(context, media),
    ] else if (media is Video) ...[
      if (!busy) getVideoDownloadItem(context, media),
      getVideoLanguagesItem(context, media),
    ],
    getMediaShareItem(context, media),
    if (NewWindow.available) getMediaNewWindowItem(media),
    if (HomeWidgetService().canPin) getMediaAddToHomeItem(context, media),
    if (media is Audio) ...[
      getAudioLyricsItem(context, media, query: query),
      getCopyLyricsItem(media),
    ] else if (media is Video) ...[
      getVideoAddNoteItem(context, media),
      getShowSubtitlesItem(context, media, query: query),
      getCopySubtitlesItem(context, media),
    ],
  ];
}

/// Entrées qu'une page ajoute au menu des éléments qu'elle contient (ex. « Retirer de la collection »).
class ExtraMenuItems extends InheritedWidget {
  const ExtraMenuItems({super.key, required this.items, required super.child});

  final List<PopupMenuEntry> items;

  static List<PopupMenuEntry> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ExtraMenuItems>()?.items ?? const [];

  @override
  bool updateShouldNotify(ExtraMenuItems oldWidget) => true;
}

/// Le bouton « ⋯ » : même icône et même ouverture partout.
class ItemMenuButton extends StatelessWidget {
  const ItemMenuButton({super.key, required this.itemBuilder, this.color, this.onImage = false, this.compact = false});

  final List<PopupMenuEntry> Function(BuildContext) itemBuilder;

  /// Couleur de l'icône ; par défaut le gris des listes (ou l'accent avec le nouveau design).
  final Color? color;

  /// Posé sur une image : icône blanche ombrée.
  final bool onImage;

  /// Sans marge autour, à côté d'un titre.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color iconColor = onImage
        ? AppColors.white
        // Gris et non la couleur principale : sur de longues listes, les « ••• » colorés prenaient le dessus
        : color ?? (isDark ? AppColors.grey8E8E8E : AppColors.grey757575);
    final extra = ExtraMenuItems.of(context);
    return PopupMenuButton(
      useRootNavigator: true,
      padding: compact ? EdgeInsets.zero : const EdgeInsets.all(8),
      iconSize: compact ? 20 : 24,
      popUpAnimationStyle: const AnimationStyle(curve: Curves.ease, duration: Duration(milliseconds: 200)),
      icon: Icon(
        JwIcons.three_dots_horizontal,
        color: iconColor,
        shadows: onImage ? const [Shadow(color: AppColors.black, blurRadius: 5)] : null,
      ),
      itemBuilder: extra.isEmpty
          ? itemBuilder
          : (context) => [...itemBuilder(context), const PopupMenuDivider(), ...extra],
    );
  }
}
