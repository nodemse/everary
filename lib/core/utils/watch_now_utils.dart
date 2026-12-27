/// Lecture de la réponse de l'API « watch-now ».
library;

/// Les vidéos du programme, dans l'ordre du serveur. Les entrées sans clé sont ignorées.
List<Map<String, dynamic>> watchNowItems(Object? response) => [
  if (response case {'media': final List<dynamic> medias})
    for (final media in medias)
      if (media case {'languageAgnosticNaturalKey': final String _})
        Map<String, dynamic>.from(media),
];

/// Publication (ou document), numéro et piste lus dans une clé telle que « pub-jwb_201702_9_VIDEO ».
({String? keySymbol, int? documentId, int? issue, int? track}) mediaKeyParts(String key) {
  final match = RegExp(r'^(?:pub-(.+?)|docid-(\d+))(?:_(\d{6,8}))?(?:_(\d+))?_VIDEO$').firstMatch(key);
  return (
    keySymbol: match?[1],
    documentId: int.tryParse(match?[2] ?? ''),
    issue: int.tryParse(match?[3] ?? ''),
    track: int.tryParse(match?[4] ?? ''),
  );
}
