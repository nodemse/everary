import 'package:dio/dio.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/utils/watch_now_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/meps_language.dart';

/// « Regarder maintenant » de jw.org : un enchaînement de vidéos tirées de quelques chaînes
/// diffusées en continu. Hors connexion, le tirage se fait dans le catalogue de l'appareil.
Future<List<Media>> loadWatchNow(MepsLanguage language, {int channels = 3, int length = 30}) async {
  final database = MediatorDatabase();
  try {
    Future<Object?> category(String key) async {
      final response = await JwApi.httpGet(
        '${JwApi.getMediasInCategories(language.symbol, key)}?detailed=1&clientType=www',
        responseType: ResponseType.json,
      );
      return response.data['category'];
    }

    final keys = watchNowChannels(await category('VideoOnDemand'))..shuffle();
    final loaded = await Future.wait(keys.take(channels).map(category));
    final videos = {for (final channel in loaded) ...videoKeys(channel)}.toList()..shuffle();

    final medias = <Media>[];
    for (final key in videos) {
      final media = await database.getMediaItemFromLank(key, language.symbol);
      if (media != null) medias.add(media);
      if (medias.length == length) break;
    }
    if (medias.isNotEmpty) return medias;
  } catch (_) {}
  return database.shuffleMedias(language.symbol, limit: length);
}
