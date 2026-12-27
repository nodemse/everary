import 'package:everary/core/api/jw_api.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/meps_language.dart';

/// Les « Dernières vidéos » de jw.org (API des médias), complétées par le catalogue local.
/// Hors connexion, la catégorie locale est utilisée.
Future<List<Media>> loadLatestVideos(MepsLanguage language) async {
  final database = MediatorDatabase();
  try {
    final response = await JwApi.httpGet(JwApi.getMediasInCategories(language.symbol, 'LatestVideos'));
    final keys = [
      for (final item in (response.data['category']['media'] as List))
        '${(item as Map)['languageAgnosticNaturalKey']}',
    ];
    final found = [for (final key in keys) ?await database.getMediaItemFromLank(key, language.symbol)];
    if (found.isNotEmpty) return found;
  } catch (_) {}
  final local = await database.loadLatestMedias(language);
  return local.whereType<Video>().toList();
}
