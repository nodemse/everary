import 'package:material_ui/material_ui.dart';

import 'package:everary/shared/dialogs/share_dialog.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/features/widgets/services/home_widget_pin.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/playlist_actions.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';


AppPopupMenuItem getMediaShareItem(BuildContext context, Media media) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.share),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().action_share),
      ],
    ),
    onTap: () => showMediaShareDialog(context, media),
  );
}

AppPopupMenuItem getMediaAddToHomeItem(BuildContext context, Media media) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.article),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().widget_add_to_home),
      ],
    ),
    onTap: () => HomeWidgetPin.pinMedia(context, media),
  );
}

AppPopupMenuItem getMediaAddPlaylistItem(BuildContext context, Media media) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.list_plus),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().action_add_to_playlist),
      ],
    ),
    onTap: () {
      showAddItemToPlaylistDialog(context, media);
    },
  );
}

AppPopupMenuItem getMediaFavoriteItem(Media media) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        Icon(media.isFavoriteNotifier.value ? JwIcons.star_crossed : JwIcons.star),
        const SizedBox(width: AppSpacing.s16),
        Text(media.isFavoriteNotifier.value ? i18n().action_favorites_remove : i18n().action_favorites_add),
      ],
    ),
    onTap: () async {
      if(media.isFavoriteNotifier.value) {
        await UserdataDatabase().removeAFavorite(media);
        media.isFavoriteNotifier.value = false;
      }
      else {
        await UserdataDatabase().addInFavorite(media);
        media.isFavoriteNotifier.value = true;
      }
    },
  );
}
