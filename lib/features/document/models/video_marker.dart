import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/databases/tiles_cache_database.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/document.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Utilitaires
// ─────────────────────────────────────────────────────────────────────────────

/// 1 tick = 100 ns → 10 ticks = 1 µs.
Duration ticksToDuration(int? ticks) {
  if (ticks == null || ticks <= 0) return Duration.zero;
  return Duration(microseconds: ticks ~/ 10);
}

/// « 00:04:40.747 » (format de l'API pub-media) → Duration.
Duration parseMarkerTime(dynamic raw) {
  final String s = raw?.toString().trim() ?? '';
  if (s.isEmpty) return Duration.zero;
  final parts = s.split(':');
  if (parts.length > 3) return Duration.zero;
  final double seconds = double.tryParse(parts.last) ?? 0;
  final int minutes = parts.length >= 2 ? int.tryParse(parts[parts.length - 2]) ?? 0 : 0;
  final int hours = parts.length == 3 ? int.tryParse(parts[0]) ?? 0 : 0;
  return Duration(hours: hours, minutes: minutes, microseconds: (seconds * 1e6).round());
}

int? _asInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}'));

/// 0:07, 3:05, 1:02:03
String formatMarkerDuration(Duration d) {
  final int total = d.inSeconds < 0 ? 0 : d.inSeconds;
  final int h = total ~/ 3600;
  final int m = (total % 3600) ~/ 60;
  final int s = total % 60;
  final String ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}

/// Choix « vidéo / texte » mémorisé par publication.
/// Stocké dans la même table de préférences que le choix image/texte, avec la clé "<symbole>#video".
/// null = jamais choisi (la vidéo est ouverte par défaut).
extension SignLanguagePresentation on Publication {
  String? get userVideoPresentation => AppSharedPreferences().getPublicationPresentation('$keySymbol#video');

  Future<void> setUserVideoPresentation(String presentation) {
    return AppSharedPreferences().setPublicationPresentation('$keySymbol#video', presentation);
  }
}

String _stripTags(String html) {
  return html
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&#160;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(' ', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Légende d'un extrait : `<span class="eloc">sjj 1</span> <span class="etitle">Les attributs de Jéhovah</span>`
/// → titre « Les attributs de Jéhovah » et référence « sjj 1 » (sans balises).
({String title, String? ref}) parseExtractCaption(String raw) {
  String? grab(String cssClass) {
    final match = RegExp(
      '<span[^>]*class="[^"]*\\b$cssClass\\b[^"]*"[^>]*>(.*?)</span>',
      dotAll: true,
    ).firstMatch(raw);
    if (match == null) return null;
    final text = _stripTags(match.group(1)!);
    return text.isEmpty ? null : text;
  }

  final String? loc = grab('eloc');
  final String? title = grab('etitle');

  if (title != null) return (title: title, ref: loc);
  if (loc != null) return (title: loc, ref: null);
  return (title: _stripTags(raw), ref: null);
}

// ─────────────────────────────────────────────────────────────────────────────
// Style d'un marqueur (colonne VideoMarker.Style)
// ─────────────────────────────────────────────────────────────────────────────

class MarkerStyle {
  final IconData? icon;
  final Color? background;
  final Color textColor;

  const MarkerStyle({this.icon, this.background, this.textColor = Colors.white});

  factory MarkerStyle.parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const MarkerStyle();

    IconData? icon;
    Color? background;
    Color textColor = Colors.white;

    for (final token in raw.split(RegExp(r'\s+'))) {
      switch (token) {
        // --- Icônes ---
        case 'dc-icon--gem':
          icon = JwIcons.gem;
          break;
        case 'dc-icon--wheat':
          icon = JwIcons.wheat;
          break;
        case 'dc-icon--sheep':
          icon = JwIcons.sheep;
          break;
        case 'dc-icon--person-mirror':
          icon = JwIcons.person_mirror;
          break;
        case 'dc-icon--puzzle-pieces':
          icon = JwIcons.puzzle_pieces;
          break;
        case 'dc-icon--binoculars':
          icon = JwIcons.binoculars;
          break;
        case 'dc-icon--bible':
          icon = JwIcons.bible;
          break;
        case 'dc-icon--square-magnifying-glass':
          icon = JwIcons.square_magnifying_glass;
          break;
        case 'dc-icon--arrow-circular-left-question':
          icon = JwIcons.arrow_circular_left_question;
          break;
        case 'dc-icon--target-arrow':
          icon = JwIcons.target_arrow;
          break;

        // --- Couleurs de fond ---
        case 'du-bgColor--teal-700':
          background = const Color(0xFF2A6B77);
          break;
        case 'du-bgColor--gold-700':
          background = const Color(0xFF9B6D17);
          break;
        case 'du-bgColor--maroon-600':
          background = const Color(0xFF942926);
          break;
        case 'du-bgColor--orange-700':
          background = const Color(0xFFAC4700);
          break;
        case 'du-bgColor--coolGray-500':
          background = const Color(0xFF597477);
          break;

        // --- Couleurs de texte ---
        case 'du-color--white':
          textColor = Colors.white;
          break;
      }
    }

    return MarkerStyle(icon: icon, background: background, textColor: textColor);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Éléments rattachés à un marqueur (extraits, citations bibliques, images)
// ─────────────────────────────────────────────────────────────────────────────

enum MarkerAttachmentKind { extract, citation, multimedia }

class MarkerAttachment {
  final MarkerAttachmentKind kind;

  /// Extrait : titre (etitle). Citation : la référence (« Jérémie 49:1-6 »). Média : la légende.
  final String title;

  /// Extrait : la référence (eloc, « sjj 1 »).
  final String? subtitle;

  /// Chemin local de l'image (vignette de l'extrait = image de la publication, image du paragraphe).
  final String? imagePath;

  /// Extrait : image réseau de la publication (si non téléchargée), mise en cache à l'affichage.
  final String? imageUrl;

  /// Extrait : ligne ExtractMultimedia du média extrait. Média : ligne Multimedia.
  final Map<String, dynamic>? media;

  /// Extrait : ses marqueurs = ce qu'il faut lire dans le média extrait.
  /// Récupérés en ligne à l'ouverture de l'extrait ([SignLanguageRepository.loadExtractMarkers]).
  final List<VideoMarker> extractMarkers;

  /// Extrait WOL : partie de la vidéo citée (début + durée), au lieu d'une référence de paragraphes.
  final Duration? extractFrom;
  final Duration? extractLength;

  /// Citation : première et dernière référence (livre, chapitre, verset).
  final ({int book, int chapter, int verse})? first;
  final ({int book, int chapter, int verse})? last;

  const MarkerAttachment({
    required this.kind,
    required this.title,
    this.subtitle,
    this.imagePath,
    this.imageUrl,
    this.media,
    this.extractMarkers = const [],
    this.extractFrom,
    this.extractLength,
    this.first,
    this.last,
  });

  String get mediaMimeType => (media?['MimeType'] ?? '').toString();
  bool get isVideo => mediaMimeType.startsWith('video');
  bool get isImage => mediaMimeType.startsWith('image');

  /// Extrait lisible dans un [SignLanguageDocumentPage] : un média vidéo.
  bool get isPlayableExtract => kind == MarkerAttachmentKind.extract && isVideo;

  /// Vidéo de langue des signes (Multimedia.CategoryType = 1) : jamais affichée dans la liste des marqueurs.
  bool get isSignLanguageMultimedia {
    final type = media?['CategoryType'];
    final int? categoryType = type is int ? type : int.tryParse('$type');
    return kind == MarkerAttachmentKind.multimedia && categoryType == 1;
  }
}

class VideoMarker {
  final int id;
  final String label;
  final String? caption;
  final MarkerStyle style;
  final Duration start;
  final Duration duration;

  /// mepsParagraphId des paragraphes auxquels le marqueur est rattaché (même id que le data-pid du texte).
  final Set<int> ordinals = {};

  /// Bible : numéros des versets du marqueur.
  final Set<int> verseNumbers = {};
  final List<MarkerAttachment> attachments = [];

  VideoMarker({
    required this.id,
    required this.label,
    required this.style,
    required this.start,
    required this.duration,
    this.caption,
  });

  Duration get end => start + duration;

  /// Ligne VideoMarker ou ExtractVideoMarker (publication téléchargée).
  factory VideoMarker.fromMap(Map<String, dynamic> map) {
    return VideoMarker(
      id: (map['VideoMarkerId'] ?? map['ExtractVideoMarkerId'] ?? -1) as int,
      label: (map['Label'] ?? '').toString(),
      caption: map['Caption']?.toString(),
      style: MarkerStyle.parse(map['Style']?.toString()),
      start: ticksToDuration(map['StartTimeTicks'] as int?),
      duration: ticksToDuration(map['DurationTicks'] as int?),
    );
  }

  /// Marqueurs de l'API pub-media. L'API répète un marqueur une fois par paragraphe
  /// (même startTime / label, mepsParagraphId différent) : on les regroupe en un seul marqueur.
  static List<VideoMarker> fromOnlineList(dynamic raw) {
    if (raw is! List) return [];

    final Map<String, VideoMarker> groups = {};
    for (final item in raw) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      final String label = (m['label'] ?? '').toString();
      final key = '${m['startTime']}|${m['duration']}|$label';

      final marker = groups.putIfAbsent(
        key,
        () => VideoMarker(
          id: groups.length,
          label: label,
          caption: m['caption']?.toString(),
          style: MarkerStyle.parse(m['style']?.toString()),
          start: parseMarkerTime(m['startTime']),
          duration: parseMarkerTime(m['duration']),
        ),
      );

      final int? paragraphId = _asInt(m['mepsParagraphId']);
      if (paragraphId != null) marker.ordinals.add(paragraphId);
      final int? verse = _asInt(m['verseNumber']);
      if (verse != null) marker.verseNumbers.add(verse);
    }

    return groups.values.toList()
      ..sort((a, b) {
        final c = a.start.compareTo(b.start);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
  }
}

/// Une vidéo d'une publication telle que renvoyée par pub-media, avec ses marqueurs (vides si elle n'en a pas).
class PubVideoMedia {
  final String keySymbol;
  final int issueTagNumber;
  final int track;
  final int bookNumber;

  /// MEPS document id (markers.documentId) : relie la vidéo à un document de la publication.
  final int? documentId;
  final String langSymbol;
  final String title;
  final Duration duration;
  final List<VideoMarker> markers;

  const PubVideoMedia({
    required this.keySymbol,
    required this.issueTagNumber,
    required this.track,
    required this.bookNumber,
    required this.documentId,
    required this.langSymbol,
    required this.title,
    required this.duration,
    required this.markers,
  });

  /// Fin du dernier marqueur.
  Duration get markersEnd {
    Duration max = Duration.zero;
    for (final m in markers) {
      if (m.end > max) max = m.end;
    }
    return max;
  }

  /// Même forme qu'une ligne Multimedia (pour [SignLanguageRepository.buildVideo] / resolveVideo).
  Map<String, dynamic> toMultimedia() => {
        'KeySymbol': keySymbol,
        'IssueTagNumber': issueTagNumber,
        'Track': track,
        'BookNumber': bookNumber,
        'MepsLanguage': langSymbol,
        'Label': title,
        'Caption': title,
        'MimeType': 'video/mp4',
      };

  /// [filesByFormat] = files[langue] de la réponse (« MP4 », « M4V », « 3GP »…).
  /// Une entrée par résolution : on les regroupe par média, les marqueurs sont sur l'une d'elles (ex. 720p).
  static List<PubVideoMedia> parseAll(Map<String, dynamic> filesByFormat, String langSymbol, int issueTagNumber) {
    final Map<String, List<Map<String, dynamic>>> groups = {};

    for (final format in const ['MP4', 'M4V', '3GP']) {
      final list = filesByFormat[format];
      if (list is! List) continue;
      for (final raw in list.whereType<Map>()) {
        final item = Map<String, dynamic>.from(raw);
        final key = [item['pub'], item['track'] ?? 0, item['booknum'] ?? 0, item['docid'] ?? 0].join('|');
        (groups[key] ??= []).add(item);
      }
    }

    final List<PubVideoMedia> result = [];
    for (final group in groups.values) {
      final withMarkers = group.firstWhereOrNull((i) {
        final m = i['markers'];
        return m is Map && m['markers'] is List && (m['markers'] as List).isNotEmpty;
      });
      final item = withMarkers ?? group.first;
      final markersJson = item['markers'];

      final int? docId = _asInt(markersJson is Map ? markersJson['documentId'] : null) ?? _asInt(item['docid']);
      final double seconds = (item['duration'] is num) ? (item['duration'] as num).toDouble() : 0;

      result.add(PubVideoMedia(
        keySymbol: (item['pub'] ?? '').toString(),
        issueTagNumber: issueTagNumber,
        track: _asInt(item['track']) ?? 0,
        bookNumber: _asInt(item['booknum']) ?? 0,
        documentId: (docId == null || docId == 0) ? null : docId,
        langSymbol: langSymbol,
        title: (item['title'] ?? '').toString(),
        duration: Duration(milliseconds: (seconds * 1000).round()),
        markers: withMarkers == null ? const [] : VideoMarker.fromOnlineList(markersJson['markers']),
      ));
    }
    return result;
  }
}

class SignLanguageVideoInfo {
  final Publication publication;
  final Document document;

  /// Ligne Multimedia de la vidéo principale du document (ou ExtractMultimedia pour un extrait).
  final Map<String, dynamic> multimedia;
  final List<VideoMarker> markers;
  bool attachmentsLoaded = false;

  /// true : marqueurs lus depuis l'API en ligne (publication non téléchargée) ; false : lus dans le jwpub.
  final bool fromApi;

  /// true : vidéo d'un extrait de publication (ses marqueurs viennent de l'API en ligne).
  final bool isExtract;

  /// Titre / sous-titre à afficher (extrait : titre et référence de l'extrait).
  final String? displayTitle;
  final String? displaySubtitle;

  /// Extrait : plage de marqueurs (indices dans [markers]) correspondant aux paragraphes cités par la
  /// référence de l'extrait (« lmd 9:3 » → § 3, « lmd 1:5-5b » → § 5, § 5a, § 5b).
  /// null = référence sans paragraphe ou marqueurs introuvables : la vidéo se lit depuis le début.
  final ({int start, int end})? extractRange;

  SignLanguageVideoInfo({
    required this.publication,
    required this.document,
    required this.multimedia,
    required this.markers,
    this.isExtract = false,
    this.displayTitle,
    this.displaySubtitle,
    this.extractRange,
    this.fromApi = false,
  });

  /// Début de l'extrait dans la vidéo (début du premier paragraphe cité).
  Duration? get extractStart => extractRange == null ? null : markers[extractRange!.start].start;

  /// Fin de l'extrait dans la vidéo (fin du dernier paragraphe cité) : c'est là qu'on met en pause.
  /// null si la durée du dernier marqueur est inconnue.
  Duration? get extractEnd {
    final range = extractRange;
    if (range == null) return null;
    final Duration end = markers[range.end].end;
    return end > markers[range.start].start ? end : null;
  }

  /// Vidéo d'un extrait de publication : le média de l'extrait et ses marqueurs (en ligne, voir
  /// [SignLanguageRepository.loadExtractMarkers] ; passés dans [markers] ou déjà dans l'extrait).
  factory SignLanguageVideoInfo.fromExtract(Publication publication, Document document, MarkerAttachment extract, {List<VideoMarker>? markers}) {
    final list = List<VideoMarker>.from(markers ?? extract.extractMarkers)
      ..sort((a, b) {
        final c = a.start.compareTo(b.start);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    return SignLanguageVideoInfo._fromExtractMarkers(publication, document, extract, list);
  }

  factory SignLanguageVideoInfo._fromExtractMarkers(Publication publication, Document document, MarkerAttachment extract, List<VideoMarker> markers) {

    if (markers.isEmpty) {
      markers.add(VideoMarker(id: -1, label: extract.title, style: const MarkerStyle(), start: Duration.zero, duration: Duration.zero));
    }

    return SignLanguageVideoInfo(
      publication: publication,
      document: document,
      multimedia: Map<String, dynamic>.from(extract.media ?? const {}),
      markers: markers,
      isExtract: true,
      displayTitle: extract.title,
      displaySubtitle: extract.subtitle,
      extractRange: extract.extractFrom != null
          ? SignLanguageRepository.extractMarkerRangeByTime(markers, extract.extractFrom!, extract.extractLength ?? Duration.zero)
          : SignLanguageRepository.extractMarkerRange(markers, extract.subtitle ?? extract.title),
    )..attachmentsLoaded = true;
  }

  int get multimediaId => (multimedia['MultimediaId'] ?? multimedia['ExtractMultimediaId'] ?? -1) as int;
  String get label => (multimedia['Label'] ?? multimedia['Caption'] ?? '').toString();

  /// Durée totale déduite des marqueurs.
  Duration get totalDuration {
    Duration max = Duration.zero;
    for (final m in markers) {
      if (m.end > max) max = m.end;
    }
    return max;
  }
}

/// Ce que l'utilisateur ajoute à une playlist depuis la page langue des signes :
/// la vidéo complète ([markerIndexes] vide) ou une sélection de marqueurs (indices dans [SignLanguageVideoInfo.markers]).
class SignLanguagePlaylistSelection {
  final SignLanguageVideoInfo info;
  final Video video;
  final String title;
  final List<int> markerIndexes;

  /// Capture d'image de la vidéo à une position (JPEG), pour la vignette d'un marqueur.
  /// null = pas de lecteur disponible : on prend l'image du document ou de la publication.
  final Future<Uint8List?> Function(Duration position)? captureFrame;

  const SignLanguagePlaylistSelection({
    required this.info,
    required this.video,
    required this.title,
    this.markerIndexes = const [],
    this.captureFrame,
  });

  bool get isFullVideo => markerIndexes.isEmpty;
}

/// Vidéo à marqueurs d'un document (ligne Multimedia + durée).
class DocumentVideoInfo {
  final Duration duration;
  final Map<String, dynamic> multimedia;
  const DocumentVideoInfo(this.duration, this.multimedia);
}

// ─────────────────────────────────────────────────────────────────────────────
// Requêtes
// ─────────────────────────────────────────────────────────────────────────────

class _Positioned {
  final int? begin;
  final int? end;
  final MarkerAttachment attachment;
  const _Positioned(this.begin, this.end, this.attachment);
}

class SignLanguageRepository {
  SignLanguageRepository._();

  static final Map<String, SignLanguageVideoInfo> _cache = {};

  static String _key(Publication pub, Document doc) => doc.isBibleChapter()
      ? '${pub.getUniqueKey()}_${pub.hash}_b${doc.bookNumber}_${doc.chapterNumberBible}'
      : '${pub.getUniqueKey()}_${pub.hash}_${doc.documentId}';

  /// Paragraphes cités par la référence d'un extrait :
  /// « lmd 9:3 » → 3 ; « lmd 1:5-5b » → de 5 à 5b. null si la référence n'a pas de paragraphe.
  static ({String from, String to, bool isRange})? parseExtractParagraphs(String? ref) {
    if (ref == null) return null;
    final int colon = ref.lastIndexOf(':');
    if (colon < 0) return null;

    final parts = ref.substring(colon + 1).split(RegExp(r'\s*[-–—]\s*')).map(_normalizeParagraph).toList();
    final RegExp valid = RegExp(r'^\d+[a-z]?$');
    if (parts.isEmpty || parts.length > 2 || parts.any((p) => !valid.hasMatch(p))) return null;

    return (from: parts.first, to: parts.last, isRange: parts.length == 2);
  }

  /// « § 5a » → « 5a »
  static String _normalizeParagraph(String label) => label.replaceAll('§', '').replaceAll(RegExp(r'\s+'), '').toLowerCase();

  /// Plage de marqueurs d'un extrait, d'après le label des marqueurs (« § 3 », « § 5a »…).
  /// Fin d'une plage sans lettre (« 3-5 ») : on inclut aussi les sous-paragraphes (§ 5a, § 5b…).
  static ({int start, int end})? extractMarkerRange(List<VideoMarker> markers, String? ref) {
    final paragraphs = parseExtractParagraphs(ref);
    if (paragraphs == null) return null;

    final List<String> labels = [for (final m in markers) _normalizeParagraph(m.label)];
    final int start = labels.indexOf(paragraphs.from);
    if (start < 0) return null;

    int end = labels.indexOf(paragraphs.to, start);
    if (end < 0) end = start;

    if (paragraphs.isRange && RegExp(r'^\d+$').hasMatch(paragraphs.to)) {
      final RegExp sub = RegExp('^${paragraphs.to}[a-z]\$');
      while (end + 1 < labels.length && sub.hasMatch(labels[end + 1])) {
        end++;
      }
    }
    return (start: start, end: end);
  }

  /// Plage de marqueurs d'un extrait WOL d'après le début et la durée cités (data-playlist),
  /// avec 1 s de tolérance. null si aucun marqueur n'est dans la plage.
  static ({int start, int end})? extractMarkerRangeByTime(List<VideoMarker> markers, Duration from, Duration length) {
    if (markers.isEmpty || length <= Duration.zero) return null;
    const tolerance = Duration(seconds: 1);
    final Duration to = from + length;

    int? first;
    int? last;
    for (int i = 0; i < markers.length; i++) {
      if (markers[i].start >= from - tolerance && markers[i].end <= to + tolerance) {
        first ??= i;
        last = i;
      }
    }
    return first == null ? null : (start: first, end: last!);
  }

  /// Extrait lisible dans [SignLanguageDocumentPage] à partir d'une vidéo en ligne (extrait WOL).
  static MarkerAttachment attachmentFromOnlineVideo(PubVideoMedia media, {required String title, String? subtitle, Duration? from, Duration? length}) {
    return MarkerAttachment(
      kind: MarkerAttachmentKind.extract,
      title: title,
      subtitle: subtitle,
      media: media.toMultimedia(),
      extractMarkers: media.markers,
      extractFrom: from,
      extractLength: length,
    );
  }

  /// Clé naturelle d'un média (Multimedia ou ExtractMultimedia) : symbole + numéro + piste + langue + livre.
  /// Les ids des deux tables n'ont rien à voir entre eux, c'est cette clé qui permet de savoir
  /// qu'un média de la section « médias » est le même qu'un média déjà pris via un extrait.
  /// null = pas de clé exploitable (ex. image sans KeySymbol) → jamais considéré comme doublon.
  static String? _mediaKey(Map<String, dynamic>? m) {
    if (m == null) return null;
    final String symbol = (m['KeySymbol'] ?? '').toString();
    if (symbol.isEmpty) return null;
    return [
      symbol,
      m['IssueTagNumber'] ?? 0,
      m['Track'] ?? 0,
      m['MepsLanguageIndex'] ?? 0,
      m['BookNumber'] ?? 0,
    ].join('|');
  }

  /// Construit le [Video] d'une ligne Multimedia / ExtractMultimedia.
  ///
  /// Jamais de documentId (ni de chemin relatif du jwpub) : la vidéo est retrouvée par sa clé
  /// (symbole, numéro, piste, langue), comme une vidéo de la médiathèque. Ainsi une vidéo déjà
  /// téléchargée est reconnue, et l'API de résolutions est appelée sans documentId.
  static Video buildVideo(Map<String, dynamic> multimedia, {String? title, Duration? duration}) {
    final json = Map<String, dynamic>.from(multimedia);
    for (final key in const ['DocumentId', 'MepsDocumentId', 'FilePath', 'FileSize', 'LanguageAgnosticNaturalKey']) {
      json.remove(key);
    }
    json['Title'] = title ?? (json['Label'] ?? json['Caption'] ?? '').toString();
    if (duration != null && duration > Duration.zero) json['Duration'] = duration.inSeconds;
    return Video.fromJson(json: json);
  }

  /// Comme [buildVideo], mais retrouve d'abord la vidéo dans la base de la médiathèque (MediatorDatabase) :
  /// on obtient ainsi son vrai titre, ses images et son état de téléchargement.
  /// Clé de recherche : symbole, piste, numéro (IssueTagNumber) et langue, jamais le documentId.
  static Future<Video> resolveVideo(Publication? publication, Map<String, dynamic> multimedia, {String? title, Duration? duration}) async {
    try {
      final String? keySymbol = multimedia['KeySymbol']?.toString();
      final int? track = multimedia['Track'] is int ? multimedia['Track'] as int : int.tryParse('${multimedia['Track']}');
      final int? issueTag = multimedia['IssueTagNumber'] is int ? multimedia['IssueTagNumber'] as int : int.tryParse('${multimedia['IssueTagNumber']}');

      final int bookNumber = multimedia['BookNumber'] is int ? multimedia['BookNumber'] as int : 0;

      // Livres de la Bible : clé = livre + chapitre (la médiathèque n'a pas de numéro de livre),
      // on laisse Video.fromJson retrouver la vidéo avec bookNumber / track
      if (bookNumber == 0 && keySymbol != null && keySymbol.isNotEmpty && track != null) {
        final mediator = MediatorDatabase();

        // Langue du média, sinon celle de la publication
        final dynamic languages = [
          if (multimedia['MepsLanguageIndex'] is int) multimedia['MepsLanguageIndex'],
          if (publication != null) publication.mepsLanguage.symbol,
        ];

        for (final language in languages) {
          final media = await mediator.getMediaItem(
            keySymbol: keySymbol,
            track: track,
            issueTagNumber: issueTag,
            mepsLanguage: language,
            isVideo: true,
          );
          if (media is Video) return media;
        }
      }
    } catch (e) {
      AppLogger.logger.w('Vidéo introuvable dans la médiathèque : $e');
    }
    return buildVideo(multimedia, title: title, duration: duration);
  }

  /// Vidéo d'un élément de playlist en langue des signes, retrouvée depuis sa Location (sans ouvrir la publication) :
  /// symbole, numéro, piste, langue ; pour un chapitre de Bible : BookNumber + piste = chapitre.
  /// Même système que le lecteur de langue des signes : le lien avec l'API se fait par ces clés, jamais par documentId.
  static Future<Video> videoFromLocation(Map<String, dynamic> location, {String? title}) async {
    int? asInt(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}');

    final int? book = asInt(location['BookNumber']);
    final int? chapter = asInt(location['ChapterNumber']);
    final bool isBible = book != null && book != 0 && chapter != null && chapter != 0;

    final Map<String, dynamic> multimedia = {
      'KeySymbol': location['KeySymbol'],
      'IssueTagNumber': asInt(location['IssueTagNumber']) ?? 0,
      'Track': isBible ? chapter : asInt(location['Track'] ?? location['track']),
      'MepsLanguageIndex': asInt(location['MepsLanguage']),
      'BookNumber': isBible ? book : 0,
      'MimeType': 'video/mp4',
    };
    return resolveVideo(null, multimedia, title: title);
  }

  // ───────────── Bible en langue des signes ─────────────

  static final Map<String, bool> _signBibleCache = {};

  /// true si cette Bible contient des vidéos à marqueurs (table VideoMarkerBibleVerseLocation non vide) :
  /// détection automatique, quelle que soit la langue.
  static Future<bool> isSignLanguageBible(Publication bible, Database db) async {
    final key = '${bible.getUniqueKey()}_${bible.hash}';
    final cached = _signBibleCache[key];
    if (cached != null) return cached;

    bool result = false;
    try {
      final rows = await db.rawQuery('SELECT 1 AS X FROM VideoMarkerBibleVerseLocation LIMIT 1');
      result = rows.isNotEmpty;
    } catch (_) {
      result = false;
    }
    _signBibleCache[key] = result;
    return result;
  }

  /// true si au moins un verset de la plage [startId, endId] a un marqueur vidéo
  /// (VideoMarkerBibleVerseLocation.BibleVerseId → VideoMarkerId). Sinon le verset s'affiche en texte classique.
  static Future<bool> verseRangeHasVideo(Database db, int startId, int endId) async {
    if (startId < 0 && endId < 0) return false;
    try {
      final rows = await db.rawQuery(
        'SELECT 1 AS X FROM VideoMarkerBibleVerseLocation WHERE BibleVerseId BETWEEN ? AND ? LIMIT 1',
        [startId < 0 ? endId : startId, endId < 0 ? startId : endId],
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Numérotation MEPS utilisée par une Bible (même règle que le dialogue des versets).
  static String bibleTypeKey(Publication bible) => bible.keySymbol.contains('nwt') ? 'NWTR' : 'NWT';

  /// BibleVerseId de début et de fin d'une sélection de versets d'un chapitre.
  static Future<({int start, int end})?> bibleVerseRange(Publication bible, int book, int chapter, int verse, int? lastVerse) async {
    try {
      final segments = await BibleCluesInfo().getBibleVerseId(book, chapter, verse, verse2: lastVerse ?? verse);
      final segment = segments[bibleTypeKey(bible)];
      if (segment == null) return null;
      final int start = segment['start'] ?? 0;
      final int end = segment['end'] ?? start;
      if (start <= 0 && end <= 0) return null;
      return (start: start, end: end);
    } catch (e) {
      AppLogger.logger.d('Plage de versets introuvable : $e');
      return null;
    }
  }

  /// Index du premier marqueur lié à un verset de la plage [startVerse, endVerse] (numéros de versets du chapitre).
  static int? markerIndexForVerses(SignLanguageVideoInfo info, int startVerse, int? endVerse) {
    final int a = endVerse ?? startVerse;
    final int from = startVerse <= a ? startVerse : a;
    final int to = startVerse <= a ? a : startVerse;

    for (int i = 0; i < info.markers.length; i++) {
      for (final verse in info.markers[i].verseNumbers) {
        if (verse >= from && verse <= to) return i;
      }
    }
    return null;
  }

  /// true si la publication est téléchargée (jwpub ouvrable) : ses marqueurs viennent alors de la base.
  /// Sinon (lecture en ligne, DocumentsManager.online) ils viennent de l'API pub-media.
  static bool isLocal(Publication publication) {
    final dm = publication.documentsManager;
    if (dm != null && dm.online) return false;
    return dm != null || (publication.databasePath?.isNotEmpty ?? false);
  }

  /// Vidéo en ligne (API) d'un document (mepsDocumentId) ou d'un chapitre de Bible (livre + chapitre),
  /// sans avoir besoin du jwpub ni d'un [Document] : sert la lecture HTML en ligne.
  static Future<PubVideoMedia?> findOnlineMedia(Publication publication, {int? mepsDocumentId, int? bookNumber, int? chapterNumber}) async {
    try {
      await publication.fetchMedias();
      final bool isBible = bookNumber != null && chapterNumber != null;
      return publication.pubVideos.firstWhereOrNull((v) =>
          v.markers.isNotEmpty &&
          (isBible ? (v.bookNumber == bookNumber && v.track == chapterNumber) : v.documentId == mepsDocumentId));
    } catch (e) {
      AppLogger.logger.d('Pas de vidéo en ligne pour ce document : $e');
      return null;
    }
  }

  static Future<SignLanguageVideoInfo?> _findForBibleChapter(Publication publication, Document document, String key) async {
    if (isLocal(publication)) return _findForBibleChapterLocal(publication, document, key);

    // Lecture en ligne : marqueurs de l'API. BookNumber = livre, Track = chapitre.
    try {
      final int book = document.bookNumber!;
      final int chapter = document.chapterNumberBible!;

      final media = await findOnlineMedia(publication, bookNumber: book, chapterNumber: chapter);
      if (media == null) return null;

      final info = SignLanguageVideoInfo(
        publication: publication,
        document: document,
        multimedia: media.toMultimedia()..['BookNumber'] = book..['Track'] = chapter,
        markers: media.markers,
        fromApi: true,
      )..attachmentsLoaded = true;

      _cache[key] = info;
      return info;
    } catch (e) {
      AppLogger.logger.d('Pas de vidéo à marqueurs pour ce chapitre : $e');
      return null;
    }
  }

  static Future<SignLanguageVideoInfo?> _findForBibleChapterLocal(Publication publication, Document document, String key) async {
    Database? db;
    try {
      db = await publication.getDatabase();
      if(db == null) return null;

      if (!await isSignLanguageBible(publication, db)) return null;

      final int book = document.bookNumber!;
      final int chapter = document.chapterNumberBible!;

      final chapterRows = await db.rawQuery(
        'SELECT FirstVerseId, LastVerseId FROM BibleChapter WHERE BookNumber = ? AND ChapterNumber = ?',
        [book, chapter],
      );
      if (chapterRows.isEmpty) return null;

      final int firstId = chapterRows.first['FirstVerseId'] as int;
      final int lastId = chapterRows.first['LastVerseId'] as int;

      // 1. Comme pour les documents : DocumentMultimedia sans ordinaux de paragraphe + Multimedia.CategoryType = 1
      final candidates = await db.rawQuery('''
        SELECT m.MultimediaId AS MultimediaId
        FROM DocumentMultimedia dm
        INNER JOIN Multimedia m ON m.MultimediaId = dm.MultimediaId
        WHERE dm.DocumentId = ?
          AND (dm.BeginParagraphOrdinal IS NULL OR dm.BeginParagraphOrdinal = '')
          AND (dm.EndParagraphOrdinal IS NULL OR dm.EndParagraphOrdinal = '')
          AND (m.CategoryType = 1 OR m.CategoryType = 5)
        ORDER BY m.MultimediaId
      ''', [document.documentId]);

      int? multimediaId;

      // Plusieurs vidéos possibles (document partagé) : celle dont les marqueurs touchent les versets du chapitre
      for (final c in candidates) {
        final id = c['MultimediaId'] as int;
        final hit = await db.rawQuery('''
          SELECT 1 AS X
          FROM VideoMarkerBibleVerseLocation l
          INNER JOIN VideoMarker vm ON vm.VideoMarkerId = l.VideoMarkerId
          WHERE vm.MultimediaId = ? AND l.BibleVerseId BETWEEN ? AND ?
          LIMIT 1
        ''', [id, firstId, lastId]);
        if (hit.isNotEmpty) {
          multimediaId = id;
          break;
        }
      }
      if (multimediaId == null && candidates.length == 1) {
        multimediaId = candidates.first['MultimediaId'] as int;
      }

      // 2. Secours : la vidéo dont les marqueurs sont liés aux versets du chapitre
      if (multimediaId == null) {
        final mediaRows = await db.rawQuery('''
          SELECT vm.MultimediaId AS MultimediaId, COUNT(*) AS C
          FROM VideoMarkerBibleVerseLocation l
          INNER JOIN VideoMarker vm ON vm.VideoMarkerId = l.VideoMarkerId
          INNER JOIN Multimedia m ON m.MultimediaId = vm.MultimediaId AND (m.CategoryType = 1 OR m.CategoryType = 5)
          WHERE l.BibleVerseId BETWEEN ? AND ?
          GROUP BY vm.MultimediaId
          ORDER BY C DESC
          LIMIT 1
        ''', [firstId, lastId]);
        if (mediaRows.isEmpty) return null;
        multimediaId = mediaRows.first['MultimediaId'] as int;
      }

      final multimediaRows = await db.rawQuery('SELECT * FROM Multimedia WHERE MultimediaId = ?', [multimediaId]);
      if (multimediaRows.isEmpty) return null;

      final markerRows = await db.rawQuery(
        'SELECT * FROM VideoMarker WHERE MultimediaId = ? ORDER BY StartTimeTicks, VideoMarkerId',
        [multimediaId],
      );
      if (markerRows.isEmpty) return null;

      // Vidéo d'un chapitre : BookNumber = numéro du livre, Track = numéro du chapitre, jamais de documentId
      final bibleMultimedia = Map<String, dynamic>.from(multimediaRows.first)
        ..['BookNumber'] = book
        ..['Track'] = chapter;

      final info = SignLanguageVideoInfo(
        publication: publication,
        document: document,
        multimedia: bibleMultimedia,
        markers: markerRows.map((r) => VideoMarker.fromMap(Map<String, dynamic>.from(r))).toList(),
      );

      final locationRows = await db.rawQuery('''
        SELECT l.VideoMarkerId AS VideoMarkerId, l.BibleVerseId AS BibleVerseId
        FROM VideoMarkerBibleVerseLocation l
        INNER JOIN VideoMarker vm ON vm.VideoMarkerId = l.VideoMarkerId
        WHERE vm.MultimediaId = ?
      ''', [multimediaId]);

      // BibleVerseId → numéro de verset du chapitre : même représentation (verseNumbers) qu'en ligne
      final byId = {for (final m in info.markers) m.id: m};
      for (final r in locationRows) {
        final marker = byId[r['VideoMarkerId']];
        final verseId = r['BibleVerseId'];
        if (marker == null || verseId is! int) continue;
        try {
          final c = await BibleCluesInfo().getVerseCoordinates(verseId);
          if (c != null && c.book == book && c.chapter == chapter) marker.verseNumbers.add(c.verse);
        } catch (_) {}
      }

      _cache[key] = info;
      return info;
    } catch (e) {
      AppLogger.logger.d('Pas de vidéo à marqueurs pour ce chapitre : $e');
      return null;
    } finally {
      if (db != null) {
        try {
          await publication.closeDatabase(db);
        } catch (_) {}
      }
    }
  }

  // ───────────── Document ─────────────

  /// Vidéo principale du document. Publication téléchargée : DocumentMultimedia (ordinaux vides) +
  /// Multimedia.CategoryType = 1, puis ses VideoMarker (jwpub). En ligne : vidéo de l'API dont
  /// markers.documentId = MepsDocumentId. null si le document n'a pas de vidéo (ou pas de marqueurs).
  static Future<SignLanguageVideoInfo?> findForDocument(Publication publication, Document document) async {
    final key = _key(publication, document);
    final cached = _cache[key];
    if (cached != null) return cached;

    if (document.isBibleChapter()) return _findForBibleChapter(publication, document, key);
    if (isLocal(publication)) return _findForDocumentLocal(publication, document, key);

    final media = await findOnlineMedia(publication, mepsDocumentId: document.mepsDocumentId);
    if (media == null) return null;

    final info = SignLanguageVideoInfo(
      publication: publication,
      document: document,
      multimedia: media.toMultimedia(),
      markers: media.markers,
      fromApi: true,
    )..attachmentsLoaded = true;
    _cache[key] = info;
    return info;
  }

  static Future<SignLanguageVideoInfo?> _findForDocumentLocal(Publication publication, Document document, String key) async {
    Database? db;
    try {
      db = await publication.getDatabase();
      if(db == null) return null;

      final rows = await db.rawQuery('''
        SELECT m.*
        FROM DocumentMultimedia dm
        INNER JOIN Multimedia m ON m.MultimediaId = dm.MultimediaId
        WHERE dm.DocumentId = ?
          AND (dm.BeginParagraphOrdinal IS NULL OR dm.BeginParagraphOrdinal = '')
          AND (dm.EndParagraphOrdinal IS NULL OR dm.EndParagraphOrdinal = '')
          AND (m.CategoryType = 1 OR m.CategoryType = 5)
          AND m.MimeType = 'video/mp4'
        ORDER BY m.MultimediaId
        LIMIT 1
      ''', [document.documentId]);

      if (rows.isEmpty) return null;
      final multimedia = Map<String, dynamic>.from(rows.first);

      final markerRows = await db.rawQuery('''
        SELECT * FROM VideoMarker
        WHERE MultimediaId = ?
        ORDER BY StartTimeTicks, VideoMarkerId
      ''', [multimedia['MultimediaId']]);

      if (markerRows.isEmpty) return null;

      final info = SignLanguageVideoInfo(
        publication: publication,
        document: document,
        multimedia: multimedia,
        markers: markerRows.map((r) => VideoMarker.fromMap(Map<String, dynamic>.from(r))).toList(),
      );
      _cache[key] = info;
      return info;
    } catch (e) {
      // Table VideoMarker absente (publication classique) : pas de mode vidéo
      AppLogger.logger.d('Pas de vidéo à marqueurs pour ce document : $e');
      return null;
    } finally {
      if (db != null) {
        try {
          await publication.closeDatabase(db);
        } catch (_) {}
      }
    }
  }

  /// true si le document doit s'ouvrir en vidéo : une vidéo existe ET l'utilisateur n'a pas choisi « texte ».
  /// Chapitre de Bible avec une sélection de versets : la vidéo n'est ouverte que si un de ces versets
  /// a un marqueur ; sinon la Bible s'affiche de façon classique.
  static Future<bool> shouldOpenVideo(Publication publication, Document document, {int? startVerse, int? endVerse}) async {
    if (publication.userVideoPresentation == 'text') return false;

    final info = await findForDocument(publication, document);
    if (info == null) return false;

    if (document.isBibleChapter() && startVerse != null) {
      return markerIndexForVerses(info, startVerse, endVerse) != null;
    }
    return true;
  }

  /// Position de départ du marqueur lié au paragraphe (ou verset) touché dans le texte.
  /// Sans correspondance exacte : le marqueur précédent le plus proche, sinon le premier.
  static Future<Duration?> startForTextTarget(SignLanguageVideoInfo info, {required bool isBible, required int id}) async {
    if (info.markers.isEmpty) return null;
    // Jwpub : ordinaux lus dans la base ; en ligne ils viennent déjà des marqueurs de l'API
    if (!isBible && !info.fromApi) await loadAttachments(info);
    return _startIn(info.markers, isBible: isBible, id: id);
  }

  /// Comme [startForTextTarget] pour une vidéo en ligne ([findOnlineMedia]) : id = verset (Bible) ou paragraphe (mepsParagraphId).
  static Duration? startForOnlineTarget(PubVideoMedia media, {required bool isBible, required int id}) =>
      _startIn(media.markers, isBible: isBible, id: id);

  static Duration? _startIn(List<VideoMarker> markers, {required bool isBible, required int id}) {
    if (markers.isEmpty) return null;

    int bestKey = -1;
    Duration? bestStart;
    for (final marker in markers) {
      for (final key in (isBible ? marker.verseNumbers : marker.ordinals)) {
        if (key == id) return marker.start;
        if (key < id && key > bestKey) {
          bestKey = key;
          bestStart = marker.start;
        }
      }
    }
    return bestStart ?? markers.first.start;
  }

  /// Extrait de publication lu depuis les tables de la publication elle-même :
  /// Extract (légende) → ExtractMultimedia (média). Marqueurs : jwpub si téléchargé (ExtractVideoMarker), sinon en ligne ([loadExtractMarkers]).
  static Future<MarkerAttachment?> loadExtractAttachment(Publication publication, int extractId) async {
    Database? db;
    try {
      db = await publication.getDatabase();
      if(db == null) return null;

      final extractRows = await _safeQuery(db, 'SELECT ExtractId, Caption FROM Extract WHERE ExtractId = ?', [extractId]);
      final mmRows = await _safeQuery(db, 'SELECT * FROM ExtractMultimedia WHERE ExtractId = ? ORDER BY ExtractMultimediaId', [extractId]);

      Map<String, dynamic>? media;
      for (final m in mmRows) {
        final mime = (m['MimeType'] ?? '').toString();
        if ((mime.startsWith('video') || mime.startsWith('audio')) && (media == null || mime.startsWith('video'))) {
          media = Map<String, dynamic>.from(m);
        }
      }
      if (media == null) return null;

      final int? mediaId = media['ExtractMultimediaId'] as int?;
      final markerRows = mediaId == null
          ? <Map<String, Object?>>[]
          : await _safeQuery(db, 'SELECT * FROM ExtractVideoMarker WHERE ExtractMultimediaId = ? ORDER BY StartTimeTicks, ExtractVideoMarkerId', [mediaId]);

      final caption = (extractRows.isNotEmpty ? extractRows.first['Caption'] : null) ?? media['Caption'] ?? media['Label'] ?? '';
      final parsed = parseExtractCaption(caption.toString());

      return MarkerAttachment(
        kind: MarkerAttachmentKind.extract,
        title: parsed.title,
        subtitle: parsed.ref,
        media: media,
        extractMarkers: markerRows.map((r) => VideoMarker.fromMap(Map<String, dynamic>.from(r))).toList(),
      );
    } catch (e) {
      AppLogger.logger.e('Erreur lors du chargement de l\'extrait vidéo', error: e);
      return null;
    } finally {
      if (db != null) {
        try {
          await publication.closeDatabase(db);
        } catch (_) {}
      }
    }
  }

  static final Map<String, List<VideoMarker>> _extractMarkersCache = {};

  /// Marqueurs en ligne (pub-media) du média d'un extrait, d'après sa clé (symbole, numéro, piste, langue, livre).
  static Future<List<VideoMarker>> loadExtractMarkers(Publication publication, MarkerAttachment extract) async {
    // Publication téléchargée : marqueurs déjà lus dans le jwpub ; en ligne : API
    if (extract.extractMarkers.isNotEmpty || isLocal(publication)) return extract.extractMarkers;

    final media = extract.media;
    final String? key = _mediaKey(media);
    if (media == null || key == null) return const [];

    final cached = _extractMarkersCache[key];
    if (cached != null) return cached;
    if (!await hasInternetConnection()) return const [];

    final int? langId = _asInt(media['MepsLanguageIndex']);
    final markers = await JwApi.fetchVideoMarkers(
      keySymbol: media['KeySymbol'].toString(),
      langId: langId,
      langSymbol: langId == null ? (media['MepsLanguage']?.toString() ?? publication.mepsLanguage.symbol) : null,
      issueTagNumber: _asInt(media['IssueTagNumber']),
      track: _asInt(media['Track']),
      bookNumber: _asInt(media['BookNumber']),
    );
    if (markers.isNotEmpty) _extractMarkersCache[key] = markers;
    return markers;
  }

  /// true si l'extrait a une vidéo dans ExtractMultimedia (lisible sans télécharger la publication de l'extrait).
  static Future<bool> extractHasVideo(Publication publication, int extractId) async {
    Database? db;
    try {
      db = await publication.getDatabase();
      if(db == null) return false;

      final rows = await _safeQuery(db, "SELECT 1 AS X FROM ExtractMultimedia WHERE ExtractId = ? AND MimeType LIKE 'video%' LIMIT 1", [extractId]);
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    } finally {
      if (db != null) {
        try {
          await publication.closeDatabase(db);
        } catch (_) {}
      }
    }
  }

  static final Map<String, Future<Map<int, DocumentVideoInfo>>> _documentVideosCache = {};

  /// MepsDocumentId → vidéo à marqueurs du document (+ durée = fin du dernier marqueur), en une seule requête.
  /// Mis en cache par publication : toutes les tuiles d'un menu partagent le même résultat.
  static Future<Map<int, DocumentVideoInfo>> getDocumentVideos(Publication publication) {
    final key = '${publication.getUniqueKey()}_${publication.hash}';
    final cached = _documentVideosCache[key];
    if (cached != null) return cached;

    final future = _loadDocumentVideos(publication).then((result) {
      // Rien (hors ligne, publication sans vidéo) : pas de mise en cache, on pourra réessayer
      if (result.isEmpty) _documentVideosCache.remove(key);
      return result;
    });
    return _documentVideosCache[key] = future;
  }

  /// Vidéos en langue des signes de la publication (dédoublonnées), prêtes à être téléchargées :
  /// chaque vidéo à marqueurs de [getDocumentVideos] est retrouvée dans la médiathèque (titre, état de téléchargement).
  /// Pour une Bible, [bookNumber] limite aux vidéos du livre. Liste vide = publication sans vidéos en langue des signes.
  static Future<List<Video>> getSignLanguageVideos(Publication publication, {int? bookNumber}) async {
    final infos = await getDocumentVideos(publication);
    final seen = <String>{};
    final videos = <Video>[];

    for (final info in infos.values) {
      final mm = info.multimedia;
      if (bookNumber != null && mm['BookNumber'] != bookNumber) continue;
      // Les médias sjjm ne sont jamais pris (ni dans « Vidéos », ni dans les vidéos supplémentaires)
      if ((mm['KeySymbol'] ?? '').toString().toLowerCase() == 'sjjm') continue;
      // Plusieurs documents peuvent pointer vers la même vidéo
      if (!seen.add('${mm['MultimediaId'] ?? '${mm['KeySymbol']}|${mm['BookNumber']}|${mm['Track']}|${mm['IssueTagNumber']}'}')) continue;
      videos.add(await resolveVideo(publication, mm, duration: info.duration));
    }
    return videos;
  }

  static Future<Map<int, DocumentVideoInfo>> _loadDocumentVideos(Publication publication) =>
      isLocal(publication) ? _loadDocumentVideosLocal(publication) : _loadDocumentVideosOnline(publication);

  static Future<Map<int, DocumentVideoInfo>> _loadDocumentVideosLocal(Publication publication) async {
    final Map<int, DocumentVideoInfo> result = {};
    Database? db;
    try {
      db = await publication.getDatabase();
      if(db == null) return result;

      final rows = await db.rawQuery('''
        SELECT d.MepsDocumentId AS DocMepsDocumentId,
               m.*,
               (SELECT MAX(vm.StartTimeTicks + vm.DurationTicks)
                FROM VideoMarker vm
                WHERE vm.MultimediaId = m.MultimediaId) AS EndTicks
        FROM Document d
        INNER JOIN DocumentMultimedia dm
          ON dm.DocumentId = d.DocumentId
         AND (dm.BeginParagraphOrdinal IS NULL OR dm.BeginParagraphOrdinal = '')
         AND (dm.EndParagraphOrdinal IS NULL OR dm.EndParagraphOrdinal = '')
        INNER JOIN Multimedia m
          ON m.MultimediaId = dm.MultimediaId AND m.CategoryType = 1
        ORDER BY m.MultimediaId
      ''');

      for (final row in rows) {
        final id = row['DocMepsDocumentId'];
        final ticks = row['EndTicks'];
        if (id is int && ticks is int && ticks > 0 && !result.containsKey(id)) {
          result[id] = DocumentVideoInfo(ticksToDuration(ticks), Map<String, dynamic>.from(row));
        }
      }
    } catch (_) {
      // pas de table VideoMarker : aucune vidéo
    } finally {
      if (db != null) {
        try {
          await publication.closeDatabase(db);
        } catch (_) {}
      }
    }
    return result;
  }

  static Future<Map<int, DocumentVideoInfo>> _loadDocumentVideosOnline(Publication publication) async {
    final Map<int, DocumentVideoInfo> result = {};
    try {
      // Vidéos et marqueurs viennent de l'API pub-media (en ligne), plus de la base
      await publication.fetchMedias();

      for (final media in publication.pubVideos) {
        final id = media.documentId;
        if (id == null || media.markers.isEmpty || result.containsKey(id)) continue;
        final Duration end = media.markersEnd;
        result[id] = DocumentVideoInfo(end > Duration.zero ? end : media.duration, media.toMultimedia());
      }
    } catch (e) {
      AppLogger.logger.d('Vidéos à marqueurs indisponibles : $e');
    }
    return result;
  }

  static Future<List<Map<String, Object?>>> _safeQuery(Database db, String sql, [List<Object?>? args]) async {
    try {
      return await db.rawQuery(sql, args);
    } catch (e) {
      AppLogger.logger.d('Requête ignorée : $e');
      return [];
    }
  }

  static bool _matches(VideoMarker marker, int? begin, int? end) {
    if (begin == null && end == null) return false;
    final int b = begin ?? end!;
    final int e = end ?? begin!;
    for (final o in marker.ordinals) {
      if (o >= b && o <= e) return true;
    }
    return false;
  }

  /// Charge, pour tous les marqueurs : paragraphes liés (jwpub), extraits, citations bibliques, images.
  static Future<void> loadAttachments(SignLanguageVideoInfo info) async {
    if (info.attachmentsLoaded) return;

    final publication = info.publication;
    final document = info.document;
    Database? db;

    try {
      db = await publication.getDatabase();
      if(db == null) return;

      // Jwpub uniquement : en ligne les ordinaux viennent des marqueurs de l'API
      if (!info.fromApi) {
      // 1. Paragraphes auxquels chaque marqueur est rattaché
      //    VideoMarkerParagraphLocation.DocumentParagraphId = DocumentParagraph.DocumentParagraphId (unique,
      //    pas besoin du DocumentId) ; c'est DocumentParagraph.ParagraphIndex qui sert ensuite d'ordinal pour
      //    retrouver versets, extraits et vidéos du document.
      final byId = {for (final m in info.markers) m.id: m};
      final locations = await _safeQuery(db, '''
        SELECT vmpl.VideoMarkerId AS VideoMarkerId, dp.ParagraphIndex AS Ordinal
        FROM VideoMarkerParagraphLocation vmpl
        INNER JOIN VideoMarker vm ON vm.VideoMarkerId = vmpl.VideoMarkerId
        INNER JOIN DocumentParagraph dp ON dp.DocumentParagraphId = vmpl.DocumentParagraphId
        WHERE vm.MultimediaId = ?
      ''', [info.multimediaId]);

      for (final row in locations) {
        final marker = byId[row['VideoMarkerId']];
        final ordinal = row['Ordinal'];
        if (marker != null && ordinal is int) marker.ordinals.add(ordinal);
      }

      }

      final List<_Positioned> extracts = [];
      final List<_Positioned> citations = [];
      final List<_Positioned> medias = [];

      // 2. Extraits : DocumentExtract → Extract (légende) → ExtractMultimedia (média, image)
      final extractRows = await _safeQuery(db, '''
        SELECT de.BeginParagraphOrdinal AS BeginOrdinal,
               de.EndParagraphOrdinal   AS EndOrdinal,
               e.ExtractId              AS ExtractId,
               e.Caption                AS ExtractCaption,
               rp.Symbol                AS RefSymbol,
               rp.UniqueEnglishSymbol   AS RefUniqueEnglishSymbol,
               rp.IssueTagNumber        AS RefIssueTagNumber,
               rp.MepsLanguageIndex     AS RefMepsLanguageIndex
        FROM DocumentExtract de
        INNER JOIN Extract e ON e.ExtractId = de.ExtractId
        LEFT JOIN RefPublication rp ON rp.RefPublicationId = e.RefPublicationId
        WHERE de.DocumentId = ?
        ORDER BY de.SortPosition, e.ExtractId
      ''', [document.documentId]);

      final extractIds = extractRows.map((r) => r['ExtractId']).whereType<int>().toSet();

      final Map<int, List<Map<String, dynamic>>> multimediaByExtract = {};
      final Map<int, List<VideoMarker>> markersByMultimedia = {};

      if (extractIds.isNotEmpty) {
        final mmRows = await _safeQuery(db, '''
          SELECT * FROM ExtractMultimedia
          WHERE ExtractId IN (${extractIds.join(',')})
          ORDER BY ExtractMultimediaId
        ''');
        for (final row in mmRows) {
          final id = row['ExtractId'];
          if (id is int) (multimediaByExtract[id] ??= []).add(Map<String, dynamic>.from(row));
        }

        final mmIds = mmRows.map((r) => r['ExtractMultimediaId']).whereType<int>().toSet();
        if (mmIds.isNotEmpty) {
          final markerRows = await _safeQuery(db, '''
            SELECT * FROM ExtractVideoMarker
            WHERE ExtractMultimediaId IN (${mmIds.join(',')})
            ORDER BY StartTimeTicks, ExtractVideoMarkerId
          ''');
          for (final row in markerRows) {
            final id = row['ExtractMultimediaId'];
            if (id is int) (markersByMultimedia[id] ??= []).add(VideoMarker.fromMap(Map<String, dynamic>.from(row)));
          }
        }
      }

      for (final row in extractRows) {
        final int? extractId = row['ExtractId'] as int?;
        if (extractId == null) continue;

        final List<Map<String, dynamic>> mediaRows = multimediaByExtract[extractId] ?? const [];

        Map<String, dynamic>? media;
        for (final m in mediaRows) {
          final mime = (m['MimeType'] ?? '').toString();
          if ((mime.startsWith('video') || mime.startsWith('audio')) && (media == null || mime.startsWith('video'))) media = m;
        }

        // Vignette = image de la publication de l'extrait (comme dans les dialogs de DocumentView.js)
        String? pubImagePath;
        String? pubImageUrl;
        try {
          final int issueTag = int.tryParse((row['RefIssueTagNumber'] ?? '0').toString()) ?? 0;
          final String? symbol = (issueTag != 0 ? row['RefSymbol'] : row['RefUniqueEnglishSymbol'])?.toString();
          final int? langIndex = row['RefMepsLanguageIndex'] as int?;
          if (symbol != null && symbol.isNotEmpty && langIndex != null) {
            final Publication? refPub = await CatalogDatabase().searchPub(symbol, issueTag, langIndex);
            if (refPub != null) {
              if (refPub.imageSqr != null && refPub.imageSqr!.isNotEmpty && !refPub.imageSqr!.startsWith('http')) {
                pubImagePath = refPub.imageSqr;
              }
              if (refPub.networkImageSqr != null && refPub.networkImageSqr!.isNotEmpty) pubImageUrl = refPub.networkImageSqr;

              // Pas d'image locale : on la télécharge (et la met en cache) comme dans les dialogs
              if (pubImagePath == null && pubImageUrl != null) {
                final tile = await TilesCacheDatabase().getOrDownloadImage(pubImageUrl);
                final String? downloaded = tile?.file.path;
                if (downloaded != null && downloaded.isNotEmpty) pubImagePath = downloaded;
              }
            }
          }
        } catch (_) {}

        final parsed = parseExtractCaption((row['ExtractCaption'] ?? media?['Caption'] ?? media?['Label'] ?? '').toString());

        final int? mediaId = media?['ExtractMultimediaId'] as int?;

        extracts.add(_Positioned(
          row['BeginOrdinal'] as int?,
          row['EndOrdinal'] as int?,
          MarkerAttachment(
            kind: MarkerAttachmentKind.extract,
            title: parsed.title,
            subtitle: parsed.ref,
            imagePath: pubImagePath,
            imageUrl: pubImageUrl,
            media: media,
            extractMarkers: mediaId == null ? const [] : (markersByMultimedia[mediaId] ?? const []),
          ),
        ));
      }

      // 3. Citations bibliques : BibleCitation.First/LastBibleVerseId = la sélection de versets.
      //    On affiche seulement la référence ; un clic ouvre le chapitre dans la Bible.
      final citationRows = await _safeQuery(db, '''
        SELECT ParagraphOrdinal,
               FirstBibleVerseId AS FirstId,
               LastBibleVerseId  AS LastId
        FROM BibleCitation
        WHERE DocumentId = ? AND ParagraphOrdinal IS NOT NULL AND FirstBibleVerseId IS NOT NULL
        ORDER BY ParagraphOrdinal, FirstBibleVerseId
      ''', [document.documentId]);

      final Map<int, ({int book, int chapter, int verse})?> coordinatesCache = {};
      Future<({int book, int chapter, int verse})?> coordinates(int id) async {
        if (coordinatesCache.containsKey(id)) return coordinatesCache[id];
        try {
          return coordinatesCache[id] = await BibleCluesInfo().getVerseCoordinates(id);
        } catch (_) {
          return coordinatesCache[id] = null;
        }
      }

      final Set<String> seenCitations = {};
      for (final row in citationRows) {
        final int? ordinal = row['ParagraphOrdinal'] as int?;
        final int? firstId = row['FirstId'] as int?;
        int? lastId = row['LastId'] as int?;
        if (ordinal == null || firstId == null) continue;
        lastId ??= firstId;
        if (lastId < firstId) lastId = firstId;

        if (!seenCitations.add('${ordinal}_${firstId}_$lastId')) continue;

        var first = await coordinates(firstId);
        var last = await coordinates(lastId);
        if (first == null || last == null) continue;

        // Une sélection qui commence à la suscription et va plus loin commence au verset 1
        if (first.verse == 0 && lastId != firstId) first = (book: first.book, chapter: first.chapter, verse: 1);

        String ref;
        try {
          ref = BibleCluesInfo().getVerses(first.book, first.chapter, first.verse, last.book, last.chapter, last.verse);
        } catch (_) {
          continue;
        }

        citations.add(_Positioned(
          ordinal,
          ordinal,
          MarkerAttachment(kind: MarkerAttachmentKind.citation, title: ref, first: first, last: last),
        ));
      }

      // 4. Images / vidéos rattachées à des paragraphes
      final mediaRows = await _safeQuery(db, '''
        SELECT m.*,
               dm.BeginParagraphOrdinal AS BeginOrdinal,
               dm.EndParagraphOrdinal   AS EndOrdinal
        FROM DocumentMultimedia dm
        INNER JOIN Multimedia m ON m.MultimediaId = dm.MultimediaId
        WHERE dm.DocumentId = ?
          AND dm.BeginParagraphOrdinal IS NOT NULL
          AND dm.BeginParagraphOrdinal != ''
          AND m.MimeType IN ('image/jpeg', 'video/mp4')
          AND m.CategoryType NOT IN (1, 9, 10)
        GROUP BY m.MultimediaId
        ORDER BY dm.BeginParagraphOrdinal
      ''', [document.documentId]);

      // Médias déjà récupérés via les extraits : on ne les reprend pas
      final Set<String> extractMediaKeys = {
        for (final e in extracts)
          if (_mediaKey(e.attachment.media) != null) _mediaKey(e.attachment.media)!,
      };

      // Dans un même paragraphe, JW Library suit l'ordre des liens du texte (absent des anciennes publications)
      final linkRows = await _safeQuery(db, '''
        SELECT dm.MultimediaId AS MultimediaId, MIN(dh.SortPosition) AS SortPosition
        FROM DocumentMultimedia dm
        INNER JOIN Multimedia m ON m.MultimediaId = dm.MultimediaId
        INNER JOIN Hyperlink h ON m.MepsLanguageIndex = h.MepsLanguageIndex AND m.KeySymbol IS h.KeySymbol
          AND m.Track IS h.Track AND m.MepsDocumentId IS h.MepsDocumentId AND m.IssueTagNumber IS h.IssueTagNumber
        INNER JOIN DocumentHyperlink dh ON dh.HyperlinkId = h.HyperlinkId AND dh.DocumentId = dm.DocumentId
          AND dh.BeginParagraphOrdinal BETWEEN dm.BeginParagraphOrdinal AND dm.EndParagraphOrdinal
        WHERE dm.DocumentId = ?
        GROUP BY dm.MultimediaId
      ''', [document.documentId]);
      final linkOrder = {for (final row in linkRows) row['MultimediaId']: row['SortPosition'] as int? ?? 0};
      final orderedMediaRows = [...mediaRows]..sort((a, b) {
        final byParagraph = ((a['BeginOrdinal'] as int?) ?? 0).compareTo((b['BeginOrdinal'] as int?) ?? 0);
        if (byParagraph != 0) return byParagraph;
        return (linkOrder[a['MultimediaId']] ?? 1 << 30).compareTo(linkOrder[b['MultimediaId']] ?? 1 << 30);
      });

      for (final row in orderedMediaRows) {
        final map = Map<String, dynamic>.from(row);

        // Les médias sjjm ne sont jamais pris dans les médias
        if ((map['KeySymbol'] ?? '').toString().toLowerCase() == 'sjjm') continue;

        final String? key = _mediaKey(map);
        if (key != null && extractMediaKeys.contains(key)) continue;

        final String? file = map['FilePath']?.toString();
        final bool isImage = (map['MimeType'] ?? '').toString().startsWith('image');
        medias.add(_Positioned(
          map['BeginOrdinal'] as int?,
          map['EndOrdinal'] as int?,
          MarkerAttachment(
            kind: MarkerAttachmentKind.multimedia,
            title: (map['Caption'] ?? map['Label'] ?? '').toString(),
            imagePath: (isImage && file != null && file.isNotEmpty) ? publication.getFullPath(file) : null,
            media: map,
          ),
        ));
      }

      // 5. Répartition sur les marqueurs
      for (final marker in info.markers) {
        marker.attachments.clear();
        for (final group in [extracts, citations, medias]) {
          for (final p in group) {
            if (_matches(marker, p.begin, p.end)) marker.attachments.add(p.attachment);
          }
        }
      }

      info.attachmentsLoaded = true;
    } catch (e) {
      AppLogger.logger.e('Erreur lors du chargement des éléments des marqueurs', error: e);
    } finally {
      if (db != null) {
        try {
          await publication.closeDatabase(db);
        } catch (_) {}
      }
    }
  }
}