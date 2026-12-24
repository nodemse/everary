import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:media_kit/media_kit.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/media/media_kit_audio_handler.dart';
import 'package:everary/app/services/media/media_kit_setup.dart';
import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media_category.dart';
import 'package:everary/data/models/publication/publication.dart';

class MediaPlayer {
  static final MediaPlayer _instance = MediaPlayer._internal();
  factory MediaPlayer() => _instance;
  MediaPlayer._internal();

  Player? _player;
  Player get player => _player!;

  // Handler audio_service partagé (remplace FlutterMediaSession + son
  // adapter). Il est aussi "réclamé" par les lecteurs vidéo lorsqu'ils
  // jouent — voir MediaKitAudioHandler pour le fonctionnement du partage.
  MediaKitAudioHandler? _audioHandler;

  /// Exposé pour que les lecteurs vidéo (VideoPlayerCore) puissent réclamer
  /// la notification/lock screen à leur tour quand ils jouent.
  MediaKitAudioHandler? get audioHandler => _audioHandler;

  MediaCategory? category;
  Publication? publication;

  bool isShuffle = false;

  // true quand la playlist actuellement chargée a été mélangée côté Dart
  // (et non par mpv). Sert à savoir si on peut réutiliser la playlist en
  // faisant un simple `jump`.
  bool _playlistShuffledInDart = false;

  // Filet de sécurité pour les métadonnées de la notification.
  // media_kit reconstruit la playlist (sans extras garantis, et parfois avec
  // un index à -1) après un `playlist-shuffle` ; on garde donc nous-mêmes
  // les extras par URI, et l'URI de la piste censée être en cours.
  final Map<String, Map<String, dynamic>> _extrasByUri = {};
  String? _fallbackUri;
  double playbackSpeed = 1.0;
  int pitchSemitones = 0;
  double audioVolume = 100.0;
  PlaylistMode currentLoopMode = PlaylistMode.none;

  final StreamController<Playlist?> _playlistStreamController = StreamController<Playlist?>.broadcast();
  Stream<Playlist?> get playlistStream => _playlistStreamController.stream;

  Future<void> initialize() async {
    _player = MediaKitSetup.createPlayer();

    // Réglages audio mémorisés (indépendants de ceux de la vidéo). Ils sont réappliqués
    // au moteur à chaque ouverture de playlist / média (voir setPlaylist, playAudioFromLink).
    final AppSharedPreferences prefs = AppSharedPreferences();
    playbackSpeed = prefs.getAudioPlaybackSpeed();
    pitchSemitones = prefs.getAudioPitchSemitones();
    audioVolume = prefs.getAudioVolume();
    currentLoopMode = PlaylistMode.values[prefs.getAudioLoopMode().clamp(0, PlaylistMode.values.length - 1)];

    // Configure la session audio (focus / ducking / interruptions)
    await MediaKitSetup.configureAudioSession();

    // Réagit aux interruptions système : appel entrant, ou une autre appli
    // qui redemande/obtient le focus -> on se met en pause plutôt que de
    // continuer à jouer par-dessus (l'inverse du "on prend le focus pour
    // couper Spotify" : ici c'est nous qui devons céder la place).
    final session = await AudioSession.instance;
    session.interruptionEventStream.listen((event) {
      if (event.begin && player.state.playing) {
        pause();
      }
    });

    // Casque/Bluetooth débranché -> pause pour ne pas basculer brutalement
    // sur le haut-parleur sans prévenir l'utilisateur.
    session.becomingNoisyEventStream.listen((_) {
      if (player.state.playing) pause();
    });

    // AudioService.init doit être appelé une seule fois pour toute la durée
    // de vie de l'app ; le handler retourné écoute déjà les streams du
    // player (voir MediaKitAudioHandler) et pilote la notification / le
    // lock screen / les boutons casque.
    _audioHandler = await AudioService.init(
      builder: () => MediaKitAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'app.nodemse.everary.media',
        androidNotificationChannelName: '${Constants.appName} Notifications',
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: true,
      ),
    );

    // Écoute de la playlist pour le Widget UI de l'app, + réclame la
    // notification système dès que l'audio joue (ou que la piste change
    // pendant qu'il joue déjà — ex: passage à la piste suivante).
    player.stream.playlist.listen((playlist) {
      _playlistStreamController.add(playlist);
      if (player.state.playing) _claimNotificationFocus();
      _updateRearDisplay();
    });
    player.stream.playing.listen((playing) {
      if (playing) _claimNotificationFocus();
      _updateRearDisplay();
    });
    // Reprise après une erreur de lecture (réseau coupé en arrière-plan, etc.)
    player.stream.error.listen(_onPlayerError);
    player.stream.playlist.listen((pl) {
      if (player.state.playing && pl.index >= 0) _goodIndex = pl.index;
    });
    // Mise à jour de la position pour l'écran arrière
    player.stream.position.listen((pos) {
      _checkRangeEnd(pos);
      if (player.state.playing && pos > const Duration(seconds: 1)) {
        _goodPosition = pos;
        _errorRetries = 0;
      }
      _updateRearDisplayPosition();
    });
  }

  // ── Reprise après erreur ──
  // Quand le réseau est coupé (application en arrière-plan, économie d'énergie…), mpv échoue sur la
  // piste en cours puis enchaîne sur les suivantes, qui échouent aussi, jusqu'à la DERNIÈRE où tout
  // s'arrête. On mémorise la dernière piste qui jouait bien et on y revient (3 essais maximum).
  int? _goodIndex;
  Duration _goodPosition = Duration.zero;
  int _errorRetries = 0;
  bool _recovering = false;

  void _resetErrorRecovery() {
    _goodIndex = null;
    _goodPosition = Duration.zero;
    _errorRetries = 0;
  }

  Future<void> _onPlayerError(String error) async {
    AppLogger.logger.w('Erreur du lecteur audio : $error');
    final index = _goodIndex;
    if (index == null || _recovering || _errorRetries >= 3) return;
    _recovering = true;
    _errorRetries++;
    try {
      await Future.delayed(Duration(seconds: 2 * _errorRetries));
      final pl = player.state.playlist;
      if (index < 0 || index >= pl.medias.length) return;
      await player.jump(index);
      await _seekWhenReady(_goodPosition);
      await player.play();
    } catch (e) {
      AppLogger.logger.w('Reprise de lecture impossible : $e');
    } finally {
      _recovering = false;
    }
  }

  /// Timer pour limiter les mises à jour de position sur l'écran arrière
  Timer? _rearDisplayTimer;

  /// Met à jour l'écran arrière avec les contrôles média
  void _updateRearDisplay() {
    if (!isMobile() || !RearDisplayService.instance.isAvailable) return;

    final mediaItem = _buildCurrentMediaItem();
    if (mediaItem.id == '${Constants.appRepo}-audio') {
      // Pas de média valide, afficher l'horloge
      RearDisplayService.instance.showClock();
      return;
    }

    RearDisplayService.instance.showMediaControls(
      title: mediaItem.title,
      artist: mediaItem.album,
      albumArt: mediaItem.artUri?.toString(),
      isPlaying: player.state.playing,
      position: player.state.position,
      duration: player.state.duration,
    );
  }

  /// Met à jour uniquement la position (throttled pour éviter trop d'appels)
  void _updateRearDisplayPosition() {
    if (!isMobile() || !RearDisplayService.instance.isAvailable) return;
    if (!player.state.playing) return;

    // Limiter à une mise à jour toutes les 2 secondes
    _rearDisplayTimer?.cancel();
    _rearDisplayTimer = Timer(const Duration(seconds: 2), _updateRearDisplay);
  }

  void _claimNotificationFocus() {
    _audioHandler?.claim(buildAudioSessionSource());
  }

  /// Construit la description de ce lecteur pour le handler partagé.
  /// Public pour permettre à d'autres lecteurs (ex: une vidéo qui se ferme)
  /// de repasser la main à l'audio de façon atomique via
  /// `handler.release(videoPlayer, fallback: MediaPlayer().buildAudioSessionSource())`.
  AudioSessionSource buildAudioSessionSource() {
    return AudioSessionSource(
      player: player,
      metadataBuilder: _buildCurrentMediaItem,
      onPlay: play,
      onPause: pause,
      onSeek: seek,
      onSkipToNext: next,
      onSkipToPrevious: previous,
      // Ne stoppe QUE le player ; MediaPlayer.close() appelle déjà
      // _audioHandler.stop() lui-même, qui invoque ce callback -> pas de
      // rappel circulaire vers close() ici.
      onStop: () => player.stop(),
    );
  }

  MediaItem _buildCurrentMediaItem() {
    final playlist = player.state.playlist;
    final index = playlist.index;
    final validIndex = index >= 0 && index < playlist.medias.length;

    String? uri;
    Map<String, dynamic>? extras;

    if (validIndex) {
      final media = playlist.medias[index];
      uri = media.uri;
      extras = media.extras;
    } else {
      // Index pas (encore) valide, typiquement juste après un shuffle :
      // on se rabat sur la piste qu'on sait être celle en cours.
      uri = _fallbackUri;
    }

    if ((extras == null || extras.isEmpty) && uri != null) {
      extras = _extrasByUri[uri];
    }

    if (uri == null || extras == null || extras.isEmpty) {
      return const MediaItem(id: '${Constants.appRepo}-audio', title: Constants.appName);
    }

    return MediaItem(
      id: uri,
      title: extras['title']?.toString() ?? 'Unknown Title',
      album: extras['album']?.toString(),
      artist: extras['album']?.toString(),
      artUri: MediaKitAudioHandler.resolveArtUri(extras['artworkUri']?.toString()),
      duration: player.state.duration,
      extras: extras,
    );
  }

  /// URI de la piste actuellement sélectionnée dans le player (null si l'index
  /// n'est pas valide).
  String? _currentUri() {
    final pl = player.state.playlist;
    if (pl.index < 0 || pl.index >= pl.medias.length) return null;
    return pl.medias[pl.index].uri;
  }

  /// Positionne le curseur UNE seule fois, sur la piste courante, une fois le
  /// fichier chargé. Remplace `Media(start: ...)` qui, lui, est mémorisé par
  /// Media et se réappliquerait à chaque lecture de la piste.
  Future<void> _seekWhenReady(Duration position) async {
    if (position <= Duration.zero) return;
    try {
      if (player.state.duration <= Duration.zero) {
        await player.stream.duration
            .firstWhere((d) => d > Duration.zero)
            .timeout(const Duration(seconds: 10));
      }
    } catch (_) {
      // Timeout : on tente quand même le seek.
    }
    await player.seek(position);
  }

  // Setters persistants pour appliquer la configuration au moteur libmpv
  Future<void> setShuffle(bool shuffle) async {
    isShuffle = shuffle;
    await player.setShuffle(shuffle);
  }

  Future<void> setPlaybackSpeed(double speed) async {
    playbackSpeed = speed;
    AppSharedPreferences().setAudioPlaybackSpeed(speed);
    await player.setRate(speed);
  }

  Future<void> setPitchBySemitone(int semitones) async {
    pitchSemitones = semitones;
    AppSharedPreferences().setAudioPitchSemitones(semitones);
    await player.setPitch(pow(2, semitones / 12).toDouble());
  }

  Future<void> setAudioVolume(double volume) async {
    audioVolume = volume;
    AppSharedPreferences().setAudioVolume(volume);
    await player.setVolume(volume);
  }

  Future<void> setLoopMode(PlaylistMode mode) async {
    currentLoopMode = mode;
    AppSharedPreferences().setAudioLoopMode(mode.index);
    await player.setPlaylistMode(mode);
  }

  Future<void> fetchAudioData(Audio audio) async {
    if (audio.fileUrl != null) {
      await setPlaylist([audio]);
      return;
    }

    final naturalKey = await audio.getNaturalKey();

    // Si naturalKey est null, on essaie de le récupérer d'abord
    if (naturalKey.isEmpty) {
      AppLogger.logger.w('Impossible de récupérer les données audio : naturalKey manquante');
      return;
    }

    // À ce stade, audio.naturalKey est garanti d'être présent (ou non vide)
    category = null;
    final String lang = audio.mepsLanguage.symbol;

    final apiUrl = JwApi.getMediaUrl(lang, naturalKey);
    try {
      final response = await JwApi.httpGet(apiUrl, responseType: ResponseType.json);

      if (response.statusCode == 200) {
        final rows = await MediatorDatabase().database.query(
          MediatorDatabase.tableCategory,
          where: 'Key = ? AND LanguageSymbol = ?',
          whereArgs: [audio.primaryCategoryKey, lang],
          limit: 1,
        );

        if (rows.isNotEmpty) {
          category = await MediatorDatabase().loadCategoryTree(rows.first);
        }

        final apiMedia = response.data['media'][0];
        audio.fileUrl = apiMedia['files'][0]['progressiveDownloadURL'];
        audio.lastModified = apiMedia['files'][0]['modifiedDatetime'];
        audio.bitRate = apiMedia['files'][0]['bitRate'];
        audio.duration = apiMedia['files'][0]['duration'];
        audio.mimeType = apiMedia['files'][0]['mimetype'];
        await setPlaylist([audio]);
      } else {
        AppLogger.logger.w('Chargement erreur: ${response.statusCode}');
      }
    } catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des données audio', error: e);
    }
  }

  Future<void> fetchAudiosCategoryData(MediaCategory category, List<Audio> audios, Audio first, bool hasConnection, {bool shuffle = false}) async {
    List<Audio> finalAudios = [];

    if(shuffle || _playlistShuffledInDart || this.category != category || player.state.playlist.medias.length < audios.length) {
      this.category = category;
      String languageSymbol = category.languageSymbol ?? EverarySettings().libraryLanguage.value.symbol;

      if(hasConnection) {
        final apiUrl = JwApi.getMediasInCategories(languageSymbol, category.key);
        final response = await JwApi.httpGet(apiUrl, responseType: ResponseType.json);

        if (response.statusCode == 200) {
          bool onlineIsNotEmpty = response.data['category'] != null && response.data['category']['media'] != null;

          for (int i = 0; i < audios.length; i++) {
            Audio audio = audios[i];

            if (audio.isDownloadedNotifier.value) {
              finalAudios.add(audio);
            }
            else {
              final apiMedia = response.data['category']['media'][i];
              if (onlineIsNotEmpty) {
                if (apiMedia['naturalKey'] != null) {
                  audio.fileUrl = apiMedia['files'][0]['progressiveDownloadURL'];
                  audio.lastModified = apiMedia['files'][0]['modifiedDatetime'];
                  audio.bitRate = apiMedia['files'][0]['bitRate'];
                  audio.duration = apiMedia['files'][0]['duration'];
                  audio.mimeType = apiMedia['files'][0]['mimetype'];
                  finalAudios.add(audio);
                }
              }
            }
          }
        }
        else {
          finalAudios.addAll(audios);
        }
      }
      else {
        finalAudios.addAll(audios);
      }

      int startIndex = audios.indexOf(first);

      if (shuffle) {
        // Mélange fait ici, en Dart, avant de donner la liste à media_kit :
        // l'ordre, l'index et les extras sont donc toujours cohérents (on
        // n'utilise plus `playlist-shuffle` de mpv, qui casse l'état de la
        // playlist). La piste choisie passe en tête pour démarrer dessus.
        finalAudios.shuffle();
        if (finalAudios.remove(first)) finalAudios.insert(0, first);
        startIndex = 0;
      }

      await setPlaylist(finalAudios, id: startIndex);
      _playlistShuffledInDart = shuffle;
    }
    else {
      await player.jump(audios.indexOf(first));
      await player.seek(Duration.zero);
    }
  }

  Future<void> setPlaylist(List<Audio> audios, {Publication? pub, int? id = 0, Duration? initialPosition = Duration.zero, bool random = false}) async {
    _clearRange();
    _resetErrorRecovery();
    if (pub != null && pub == publication) {
      if (id != null) await player.jump(id);
      if (initialPosition != null) await player.seek(initialPosition);
    }
    else {
      publication = pub;

      List<Media> medias = [];
      _extrasByUri.clear();

      for (int i = 0; i < audios.length; i++) {
        final audio = audios[i];
        String? imagePath = audio.imagePath ?? audio.images?.squareImageUrl ?? audio.images?.squareFullSizeImageUrl;

        if (pub != null && (imagePath == null || imagePath.isEmpty)) {
          imagePath = pub.documentsManager?.documents
              .firstWhereOrNull((doc) => 
                doc.mepsDocumentId == audio.documentId || 
                (doc.bookNumber == audio.bookNumber)
              )
              ?.getImagePath() ?? pub.imageSqr;
        }
          

        final Map<String, dynamic> extras = {
          'title': audio.title.replaceAll('&nbsp;', ' '),
          'album': pub != null ? pub.getTitle() : audio.getCategoryName(),
          'artworkUri': imagePath,
          'keySymbol': audio.keySymbol,
          'documentId': audio.documentId,
          'bookNumber': audio.bookNumber,
          'track': audio.track,
          'mepsLanguage': audio.mepsLanguageSymbol,
          'issueTagNumber': audio.issueTagNumber,
          'stream': !audio.isDownloadedNotifier.value,
        };

        Map<String, String>? httpHeaders = !audio.isDownloadedNotifier.value ? ApiService.getHeaders() : null;

        medias.add(
          Media(
            audio.isDownloadedNotifier.value ? audio.filePath! : audio.fileUrl!,
            // Pas de `start:` ici : il serait mémorisé sur chaque Media et
            // réappliqué à chaque lecture. Le seek est fait une seule fois
            // après l'ouverture (voir _seekWhenReady).
            httpHeaders: httpHeaders,
            extras: extras,
          ),
        );
        _extrasByUri[medias.last.uri] = extras;
      }

      // Le handler audio_service écoute en continu player.stream.playlist,
      // il se met donc à jour automatiquement dès `player.open` plus bas
      // (plus besoin de "bind"/"activate" manuel comme avec flutter_media_session).
      showAudioWidget();

      Playlist playlist = Playlist(medias, index: id ?? 0);
      await player.open(playlist, play: false);
      isShuffle = false; // open() remet le shuffle de media_kit à false
      _playlistShuffledInDart = false;
      _fallbackUri = _currentUri();

      // Réapplication des paramètres lors du changement de playlist
      await player.setRate(playbackSpeed);
      await setPitchBySemitone(pitchSemitones);
      await player.setVolume(audioVolume);
      await player.setPlaylistMode(currentLoopMode);

      await Future.delayed(Duration.zero);

      _playlistStreamController.add(player.state.playlist);

      if (initialPosition != null && initialPosition > Duration.zero) {
        await _seekWhenReady(initialPosition);
      }
    }
  }

  /// Lecture vocale : des fichiers lus par la synthèse du système, joués comme n'importe quel audio
  /// (lecteur en bas, notification, vitesse). Les suivants sont ajoutés au fur et à mesure.
  Future<void> playSpeech(List<Media> medias) async {
    _clearRange();
    _resetErrorRecovery();
    publication = null;
    category = null;
    _extrasByUri.clear();
    for (final media in medias) {
      _extrasByUri[media.uri] = media.extras ?? {};
    }
    showAudioWidget();
    await player.open(Playlist(medias), play: false);
    isShuffle = false;
    _playlistShuffledInDart = false;
    _fallbackUri = _currentUri();
    await player.setRate(playbackSpeed);
    await setPitchBySemitone(pitchSemitones);
    await player.setVolume(audioVolume);
    await player.setPlaylistMode(currentLoopMode);
    _playlistStreamController.add(player.state.playlist);
    await play();
  }

  Future<void> addSpeech(Media media) async {
    _extrasByUri[media.uri] = media.extras ?? {};
    await player.add(media);
  }

  Future<void> playAudio(Audio audio, {Duration initialPosition = Duration.zero}) async {
    HistoryDatabase().insertAudio(audio);

    if(audio.isDownloadedNotifier.value) {
      await setPlaylist([audio], initialPosition: initialPosition);
    }
    else {
      await fetchAudioData(audio);
    }
    await play();
  }

  Future<void> playAudios(MediaCategory category, List<Audio> audios, {Audio? first, bool randomMode = false}) async {
    if(audios.isEmpty) return;
    final downloadedAudios = audios.where((element) => element.isDownloadedNotifier.value).toList();

    if(await hasInternetConnection(context: downloadedAudios.isEmpty || (first != null && !downloadedAudios.contains(first)) ? GlobalKeyService.mainPageKey.currentContext : null, type: 'stream')) {
      Audio firstAudio = first ?? audios.first;

      if(randomMode) {
        firstAudio = audios[Random().nextInt(audios.length)];
      }

      HistoryDatabase().insertAudio(firstAudio);

      // Au cas où un shuffle mpv aurait été activé depuis l'UI : on remet
      // l'ordre d'origine pour que les index de `audios` restent valides.
      await setShuffle(false);
      await fetchAudiosCategoryData(category, audios, firstAudio, true, shuffle: randomMode);
      isShuffle = randomMode;
      await play();
    }
    else if (downloadedAudios.isNotEmpty) {
      Audio firstAudio = first ?? downloadedAudios.first;

      if(!downloadedAudios.contains(firstAudio)) return;

      if(randomMode) {
        firstAudio = downloadedAudios[Random().nextInt(downloadedAudios.length)];
      }

      HistoryDatabase().insertAudio(firstAudio);

      await setShuffle(false);
      await fetchAudiosCategoryData(category, downloadedAudios, firstAudio, false, shuffle: randomMode);
      isShuffle = randomMode;
      await play();
    }
  }

  Future<void> playAudioFromLink(String link, Map<String, dynamic> extras, {Duration initialPosition = Duration.zero, Duration? endPosition}) async {
    Media media = Media(link, httpHeaders: ApiService.getHeaders(), extras: extras, start: initialPosition, end: endPosition);
    await player.open(media, play: false);

    player.setRate(playbackSpeed);
    setPitchBySemitone(pitchSemitones);
    player.setVolume(audioVolume);
    player.setPlaylistMode(currentLoopMode);

    await play();
  }

  Future<void> playAudioFromPublicationLink(Publication publication, int id, Duration position, {Duration? end}) async {
    Audio audio = publication.audiosNotifier.value.elementAt(id);
    HistoryDatabase().insertAudio(audio);

    await setShuffle(false);
    await setPlaylist(publication.audiosNotifier.value, pub: publication, id: id, initialPosition: position);

    // Extrait : la lecture se met en pause quand on atteint la fin (voir _checkRangeEnd).
    _rangeEnd = end;
    _rangeStart = position;
    _rangeUri = end != null ? _currentUri() : null;
    await play();
  }

  // ── Lecture d'un extrait (pause automatique à la fin) ──
  Duration? _rangeEnd;
  Duration _rangeStart = Duration.zero;
  String? _rangeUri;

  void _clearRange() {
    _rangeEnd = null;
    _rangeUri = null;
  }

  void _checkRangeEnd(Duration position) {
    final end = _rangeEnd;
    if (end == null) return;
    // Autre piste (changement manuel) : l'extrait n'est plus d'actualité
    if (_rangeUri != null && _currentUri() != _rangeUri) {
      _clearRange();
      return;
    }
    if (position >= end && position >= _rangeStart && player.state.playing) {
      _clearRange();
      pause();
    }
  }

  void showAudioWidget() {
    if (!GlobalKeyService.mainPageKey.currentState!.audioWidgetVisible.value) {
      GlobalKeyService.mainPageKey.currentState!.toggleAudioWidgetVisibility(true);
    }
  }

  /// Demande le focus audio avant de lancer la lecture : c'est cet appel
  /// qui envoie à Spotify (ou toute autre appli en cours de lecture)
  /// l'interruption "AUDIOFOCUS_LOSS", ce qui la met en pause. Si le focus
  /// est refusé (ex: appel téléphonique en cours), on ne lance pas la
  /// lecture.
  Future<void> play() async {
    final granted = await MediaKitSetup.requestFocus();
    if (!granted) return;
    await player.play();
  }

  Future<void> pause() async {
    await player.pause();
  }

  Future<void> next() async {
    _clearRange();
    await player.next();
  }

  Future<void> previous() async {
    _clearRange();
    const threshold = Duration(seconds: 3);
    if (player.state.position > threshold) {
      await player.seek(Duration.zero);
    } else {
      await player.previous();
    }
  }

  Future<void> seek(Duration position) async {
    _clearRange();
    await player.seek(position);
  }

  Future<void> close() async {
    _clearRange();
    category = null;
    publication = null;
    _fallbackUri = null;
    _extrasByUri.clear();

    // Annuler le timer de mise à jour de l'écran arrière
    _rearDisplayTimer?.cancel();
    _rearDisplayTimer = null;

    // Remettre l'horloge sur l'écran arrière
    if (isMobile() && RearDisplayService.instance.isAvailable) {
      RearDisplayService.instance.showClock();
    }

    // Arrête le player ET la session/notification audio_service.
    await _audioHandler?.stop();
    _audioHandler?.release(player);

    // Relâche le focus audio : sinon Spotify resterait en pause
    // indéfiniment même après la fermeture complète du lecteur.
    await MediaKitSetup.releaseFocus();

    GlobalKeyService.mainPageKey.currentState!.toggleAudioWidgetVisibility(false);
  }
}