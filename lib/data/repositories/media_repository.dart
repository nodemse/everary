import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/media/media.dart';

class MediaRepository {
  static final MediaRepository _instance = MediaRepository._internal();

  factory MediaRepository() => _instance;

  MediaRepository._internal();

  final Map<String, Media> _medias = {};

  void addMedia(Media media) {
    _medias[media.getUniqueKey()] = media;
  }

  /// Retourne toutes les publications centralisées
  List<Media> getAllMedias() {
    return _medias.values.toList();
  }

  List<Media> getAllDownloadedMedias() {
    return _medias.values.where((p) => p.isDownloadedNotifier.value).toList();
  }

  /// (Optionnel) Vérifie si une publication est déjà enregistrée
  bool contains(Media media) {
    return _medias.containsKey(media.getUniqueKey());
  }

  List<Media> getMediasFromLanguage(MepsLanguage language) {
    return _medias.values.where((media) => media.mepsLanguage == language && media.isDownloadedNotifier.value).toList();
  }

  Media? getMediaWithLanguage(String keySymbol, int documentId, int bookNumber, int issueTagNumber, int track, MepsLanguage mepsLanguage, bool isAudio) {
    final type = isAudio ? "AUDIO" : "VIDEO";
    final key = "${keySymbol}_${documentId}_${bookNumber}_${issueTagNumber}_${track}_${mepsLanguage.symbol}_$type";
    return _medias[key];
  }
}
