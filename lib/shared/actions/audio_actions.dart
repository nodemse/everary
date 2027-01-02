import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/online/jworg_service.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/audio/controllers/media_player.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/import_actions.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';

void showAudioPlayerForLink(BuildContext context, String url, Map<String, dynamic> extras, {Duration initialPosition = Duration.zero, Duration? endPosition}) async {
  if(await hasInternetConnection(context: context, type: 'stream')) {
    MediaPlayer().playAudioFromLink(url, extras, initialPosition: initialPosition, endPosition: endPosition);
  }
}

void showAudioPlayerPublicationLink(BuildContext context, Publication publication, int id, {Duration? start, Duration? end}) async {
  Audio audio = publication.audiosNotifier.value.elementAt(id);

  if(publication.audiosNotifier.value.isNotEmpty) {
    // Audio local : aucune vérification réseau (sinon dialog inutile en mode hors ligne)
    if(audio.isDownloadedNotifier.value || await hasInternetConnection(context: context, type: 'stream')) {
      MediaPlayer().playAudioFromPublicationLink(publication, id, start ?? Duration.zero, end: end);
    }
  }
}

AppPopupMenuItem getAudioLanguagesItem(BuildContext context, Audio audio) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.language),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().label_languages_more),
      ],
    ),
    onTap: () async {
      showAudioLanguageDialog(context, audio);
    },
  );
}

Future<void> showAudioLanguageDialog(BuildContext context, Audio audio) async {
  if(await hasInternetConnection(context: context)) {
    final naturalKey = await audio.getNaturalKey();
    String link = JwApi.getMediaLanguageAvailability(naturalKey);
    final response = await JwApi.httpGet(link, responseType: ResponseType.json);
    if (response.statusCode == 200) {

      await showLanguageDialog(context, languagesListJson: response.data['languages'], media: audio, type: 'media').then((language) async {
        if (language == null) return;
        
        String link = JwApi.getMediaUrl(language['Symbol'], naturalKey);

        final response = await JwApi.httpGet(link, responseType: ResponseType.json);
        if (response.statusCode == 200) {

          final mediaList = response.data['media'] as List<dynamic>?;
          final media = mediaList != null && mediaList.isNotEmpty
              ? mediaList.first as Map<String, dynamic>
              : null;

          final filesList = media?['files'] as List<dynamic>?;
          final files = filesList != null && filesList.isNotEmpty
              ? filesList.first as Map<String, dynamic>
              : null;

          final images = media?['images'] as Map<String, dynamic>?;

          final audioMap = {
            'KeySymbol': audio.keySymbol,
            'DocumentId': audio.documentId,
            'BookNumber': audio.bookNumber,
            'IssueTagNumber': audio.issueTagNumber,
            'Track': audio.track,
            'MepsLanguage': language['Symbol'],
            'Title': media?['title'] ?? '',
            'Duration': media?['duration'] ?? 0,
            'FirstPublished': media?['firstPublished'] ?? '',
            'NaturalKey': media?['languageAgnosticNaturalKey'] ?? '',
            'FileUrl': files?['progressiveDownloadURL'] ?? '',
            'ImagePath': images?['cvr']?['md'] ?? images?['sqr']?['md'] ?? '',
          };

          Audio a = Audio.fromJson(json: audioMap);
          a.showPlayer(context);
        }
      });
    }
  }
}

AppPopupMenuItem getAudioDownloadItem(BuildContext context, Audio audio) {
  bool isDownload = audio.isDownloadedNotifier.value;

  return AppPopupMenuItem(
    child: Row(
      children: [
        isDownload ? Icon(JwIcons.trash) : Icon(JwIcons.cloud_arrow_down),
        const SizedBox(width: AppSpacing.s16),
        isDownload ? Text(i18n().action_delete) : Text(i18n().action_download),
      ],
    ),
    onTap: () async {
      if (isDownload) {
        audio.remove(context);
      }
      else {
        audio.download(context);
      }
    },
  );
}

AppPopupMenuItem getAudioImportItem(BuildContext context, Audio audio) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.document),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().action_import_file),
      ],
    ),
    onTap: () {
      importMedia(context, audio);
    },
  );
}

AppPopupMenuItem getAudioLyricsItem(BuildContext context, Audio audio, {String query=''}) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.caption),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().action_show_lyrics),
      ],
    ),
    onTap: () async {
      if(await hasInternetConnection(context: context)) {
        final naturalKey = await audio.getNaturalKey();
        String link = JwApi.jwOrgFinderUrl(JwOrgUri(wtlocale: audio.mepsLanguage.symbol, lank: naturalKey));
        // Même lecture que les articles jw.org : la page des paroles est récupérée sur jw.org et
        // affichée dans la page de lecture (surlignage, notes, recherche…)
        await showPageArticle(
          audio.title,
          link,
          language: audio.mepsLanguage,
          publicationTitle: audio.getCategoryName(),
          wordsSelected: query.trim().isEmpty ? null : query.split(' '),
          // La page suit le passage chanté pendant la lecture de ce cantique
          followAudio: audio,
        );
      }
    },
  );
}

AppPopupMenuItem getCopyLyricsItem(Audio audio) {
  return AppPopupMenuItem(
    child: Row(
      children: [
        const Icon(JwIcons.document_stack),
        const SizedBox(width: AppSpacing.s16),
        Text(i18n().action_copy_lyrics),
      ],
    ),
    onTap: () async {
      if(await hasInternetConnection(context: GlobalKeyService.mainPageKey.currentContext!)) {
        final naturalKey = await audio.getNaturalKey();
        String link = JwApi.jwOrgFinderUrl(JwOrgUri(wtlocale: audio.mepsLanguage.symbol, lank: naturalKey));
        try {
          // Même récupération que l'affichage des paroles (page jw.org nettoyée)
          final page = await JwOrgClient(audio.mepsLanguage.symbol).loadArticleUrl(Uri.parse(link));
          final text = htmlToPlainText(page.html);
          if (text.isEmpty) {
            showBottomMessage(i18n().message_no_content);
            return;
          }
          await Clipboard.setData(ClipboardData(text: text));
        } catch (e) {
          AppLogger.logger.w('Paroles introuvables : $e');
          showBottomMessage(i18n().message_no_content);
        }
      }
    },
  );
}