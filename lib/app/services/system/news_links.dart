import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/media_images.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/core/utils/watch_now_utils.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Contenu d'une notification de nouveauté : un appui ouvre directement l'article ou le média.
class NewsLinks {
  static const String prefix = 'everary-news:';

  static String document({
    required String language,
    required String title,
    String keySymbol = '',
    int issueTagNumber = 0,
    int? docId,
    String type = '',
  }) => '$prefix${jsonEncode({'l': language, 't': title, 'k': keySymbol, 'i': issueTagNumber, 'd': docId, 'y': type})}';

  static String media({required String language, required String naturalKey}) => '$prefix${jsonEncode({'l': language, 'm': naturalKey})}';

  static Map<String, dynamic>? parse(String payload) {
    if (!payload.startsWith(prefix)) return null;
    try {
      final data = jsonDecode(payload.substring(prefix.length));
      return data is Map<String, dynamic> && data['l'] is String ? data : null;
    } on FormatException {
      return null;
    }
  }

  static Future<void> open(String payload) async {
    final data = parse(payload);
    if (data == null) return;
    try {
      // Au lancement, l'application n'a pas encore d'écran principal
      for (var i = 0; i < 50 && GlobalKeyService.mainPageKey.currentContext == null; i++) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
      final context = GlobalKeyService.mainPageKey.currentContext;
      if (context == null || !context.mounted) return;

      final language = data['l'] as String;
      final key = data['m'] as String?;
      if (key != null) {
        final media = await _media(key, language);
        if (media != null && context.mounted) await media.showPlayer(context);
        return;
      }
      await showWhatsNewItem(
        context,
        WhatsNewItem(
          contextTitle: '',
          title: data['t'] as String? ?? '',
          description: '',
          timestamp: '',
          languageSymbol: language,
          keySymbol: data['k'] as String? ?? '',
          issueTagNumber: data['i'] as int? ?? 0,
          mepsDocumentId: data['d'] as int?,
          type: data['y'] as String? ?? '',
          imageNameFragment: '',
        ),
      );
    } catch (e, stack) {
      AppLogger.logger.w('Notification impossible à ouvrir', error: e, stackTrace: stack);
    }
  }

  static Future<Media?> _media(String naturalKey, String languageSymbol) async {
    final local = await MediatorDatabase().getMediaItemFromLank(naturalKey, languageSymbol);
    if (local != null) return local;
    final language = MepsLanguages.fromSymbol(languageSymbol);
    if (language == null) return null;
    final response = await JwApi.httpGet(JwApi.getMediaUrl(languageSymbol, naturalKey), responseType: ResponseType.json);
    final item = (response.data['media'] as List?)?.firstOrNull;
    if (item is! Map<String, dynamic>) return null;
    final parts = mediaKeyParts(naturalKey);
    final title = item['title'] as String? ?? '';
    final duration = (item['duration'] as num?)?.toDouble() ?? 0;
    final images = MediaImages.fromApiJson(item['images'], isCategory: false);
    if (item['type'] == 'audio') {
      return Audio(
        naturalKey: naturalKey,
        keySymbol: parts.keySymbol,
        documentId: parts.documentId,
        issueTagNumber: parts.issue,
        track: parts.track,
        mepsLanguage: language,
        title: title,
        duration: duration,
        images: images,
      );
    }
    return Video(
      naturalKey: naturalKey,
      keySymbol: parts.keySymbol,
      documentId: parts.documentId,
      issueTagNumber: parts.issue,
      track: parts.track,
      mepsLanguage: language,
      title: title,
      duration: duration,
      images: images,
    );
  }
}
