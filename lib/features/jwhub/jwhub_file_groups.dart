import 'package:path/path.dart' as p;

const Set<String> jwVideoExtensions = {'.mp4', '.m4v', '.3gp'};

/// Un fichier joint : les différentes résolutions d'une même vidéo n'en font qu'un.
typedef JwFile = ({String url, String name, bool video, bool audioDescription});

/// Regroupe les résolutions de chaque vidéo et garde la meilleure jusqu'à 720p.
List<JwFile> groupJwFiles(List<String> urls) {
  final resolution = RegExp(r'_r(\d+)P$', caseSensitive: false);
  final best = <String, ({String url, int score})>{};
  for (final url in urls) {
    final file = Uri.parse(url).pathSegments.last;
    final video = jwVideoExtensions.contains(p.extension(file).toLowerCase());
    var key = file;
    var score = 0;
    if (video) {
      final stem = p.basenameWithoutExtension(file);
      final found = resolution.firstMatch(stem);
      final height = int.tryParse(found?.group(1) ?? '') ?? 0;
      key = stem.replaceFirst(resolution, '');
      // Au-delà de 720p, on ne choisit que s'il n'y a rien de plus léger
      score = height <= 720 ? 10000 + height : 10000 - height;
    }
    final current = best[key];
    if (current == null || score > current.score) best[key] = (url: url, score: score);
  }
  return [
    for (final entry in best.entries)
      (
        url: entry.value.url,
        name: entry.key,
        video: jwVideoExtensions.contains(p.extension(Uri.parse(entry.value.url).pathSegments.last).toLowerCase()),
        audioDescription: RegExp(r'_s-Vad_', caseSensitive: false).hasMatch(entry.key),
      ),
  ];
}
