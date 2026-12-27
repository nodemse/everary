import 'package:dio/dio.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/utils/watch_now_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/media_images.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/meps_language.dart';

/// « Regarder maintenant » : le programme que jw.org sert à JW Library, dans son ordre.
/// Hors connexion, un tirage au hasard dans le catalogue de l'appareil.
Future<List<Media>> loadWatchNow(MepsLanguage language) async {
  final database = MediatorDatabase();
  try {
    final response = await JwApi.httpGet(JwApi.watchNow(language.symbol), responseType: ResponseType.json);
    final medias = await Future.wait(
      watchNowItems(response.data).map((item) async {
        final key = item['languageAgnosticNaturalKey'] as String;
        // Une vidéo absente du catalogue est décrite à partir de la réponse ;
        // le lecteur retrouve son fichier avec la clé, à la qualité choisie.
        return await database.getMediaItemFromLank(key, language.symbol) ?? _video(item, key, language);
      }),
    );
    if (medias.isNotEmpty) return medias;
  } catch (_) {}
  return database.shuffleMedias(language.symbol, limit: 30);
}

Video _video(Map<String, dynamic> item, String key, MepsLanguage language) {
  final parts = mediaKeyParts(key);
  return Video(
    naturalKey: key,
    keySymbol: parts.keySymbol,
    documentId: parts.documentId,
    issueTagNumber: parts.issue,
    track: parts.track,
    mepsLanguage: language,
    title: item['title'] as String? ?? '',
    duration: (item['duration'] as num?)?.toDouble() ?? 0,
    primaryCategoryKey: item['primaryCategory'] as String? ?? '',
    firstPublished: DateTime.tryParse(item['firstPublished'] as String? ?? ''),
    images: MediaImages.fromApiJson(item['images'], isCategory: false),
  );
}
