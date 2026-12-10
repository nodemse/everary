import 'dart:async';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:path/path.dart' as p;

import 'package:media_metadata/media_metadata.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/data/databases/media_collections_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/repositories/media_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';


// ═════════════════════════════════════════════════════════════════════════════
// Modèles
// ═════════════════════════════════════════════════════════════════════════════

/// Extensions acceptées (sans le point, pour FilePicker)
const List<String> kVideoExtensions = ['mp4', 'm4v', '3gp'];
const List<String> kAudioExtensions = ['mp3'];

bool isVideoExtension(String ext) => kVideoExtensions.contains(ext.toLowerCase().replaceFirst('.', ''));
bool isAudioExtension(String ext) => kAudioExtensions.contains(ext.toLowerCase().replaceFirst('.', ''));
bool isMediaExtension(String ext) => isVideoExtension(ext) || isAudioExtension(ext);

String _videoMimeType(String ext) => ext.toLowerCase().endsWith('3gp') ? 'video/3gpp' : 'video/mp4';

/// Un fichier à importer.
///  - [displayName] : nom ORIGINAL du fichier (pour un content:// copié dans le cache, le nom du cache peut différer).
///  - [isTemp]      : fichier temporaire (cache Android) à supprimer une fois traité.
///  - [matcher]     : si fourni (import depuis « Importer » dans les actions), le média trouvé via le checksum
///                    doit satisfaire ce test ; le nom du fichier n'est alors pas obligatoire.
class ImportSource {
  final File file;
  final String displayName;
  final bool isTemp;
  final bool Function(Media candidate)? matcher;

  /// Média attendu (import depuis les actions) : sert à compléter DocumentId / BookNumber si le fichier n'est pas dans le mediator.
  final Media? expected;

  ImportSource({
    required this.file,
    String? displayName,
    this.isTemp = false,
    this.matcher,
    this.expected,
  }) : displayName = (displayName == null || displayName.isEmpty) ? p.basename(file.path) : displayName;
}

enum ImportStatus { pending, importing, done, failed, cancelled }

class ImportItem {
  final ImportSource source;
  ImportStatus status = ImportStatus.pending;
  String? error;

  ImportItem(this.source);

  String get name => source.displayName;
}

class ImportException implements Exception {
  final String message;
  ImportException(this.message);

  @override
  String toString() => message;
}

/// L'utilisateur a refusé d'importer un fichier non vérifié
class _ImportSkipped implements Exception {}

/// Compare deux IssueTagNumber en ignorant le suffixe jour (202611 == 20261100).
bool sameIssueTag(int? a, int? b) {
  String norm(int? v) {
    final s = (v ?? 0).toString();
    return s.length >= 6 ? s.substring(0, 6) : s;
  }

  return norm(a) == norm(b);
}

/// Normalise un IssueTagNumber à l'import : 202609 -> 20260900 (0 reste 0, 8 chiffres inchangé).
int normalizeIssueTag(int? v) {
  if (v == null || v == 0) return 0;
  return v.toString().length == 6 ? v * 100 : v;
}

bool sameMediaKey(Media a, Media b) =>
    a.keySymbol == b.keySymbol &&
    (a.documentId ?? 0) == (b.documentId ?? 0) &&
    (a.track ?? 0) == (b.track ?? 0) &&
    sameIssueTag(a.issueTagNumber, b.issueTagNumber) &&
    a.mepsLanguageSymbol == b.mepsLanguageSymbol &&
    (a is Video) == (b is Video);

// ═════════════════════════════════════════════════════════════════════════════
// Nom de fichier
//   vidéo : symbol_LANG_[issueTag_]track_r240P.mp4|m4v|3gp   (mwbv_F_202611_01_r240P / jwbvod26_F_38_r240P)
//   audio : symbol_LANG_[issueTag_]track.mp3         (thg_E_005 / mwb_F_202611_01)
// ═════════════════════════════════════════════════════════════════════════════

class ParsedMediaFileName {
  final String keySymbol;
  final String mepsLanguageSymbol;
  final int issueTagNumber; // 0 si absent
  final int track;
  final String? label; // "240p" (vidéo uniquement)
  final bool isVideo;

  const ParsedMediaFileName({
    required this.keySymbol,
    required this.mepsLanguageSymbol,
    required this.issueTagNumber,
    required this.track,
    required this.label,
    required this.isVideo,
  });

  static ParsedMediaFileName? tryParse(String fileName) {
    final ext = p.extension(fileName).toLowerCase();
    if (!isMediaExtension(ext)) return null;
    final isVideo = isVideoExtension(ext);

    // Tolère le suffixe « (1) » ajouté par les navigateurs / l'OS aux doublons
    var base = p.basenameWithoutExtension(fileName).replaceFirst(RegExp(r'\s*\(\d+\)$'), '');
    final tokens = base.split('_');

    String? label;
    if (isVideo) {
      final m = RegExp(r'^r(\d{3,4})p$', caseSensitive: false).firstMatch(tokens.last);
      if (m == null) return null;
      label = '${m.group(1)}p';
      tokens.removeLast();
    }

    // Reste : symbol, lang, [issueTag], track
    if (tokens.length != 3 && tokens.length != 4) return null;

    final keySymbol = tokens[0];
    if (keySymbol.isEmpty) return null;

    String? lang = tokens[1];
    if (MepsLanguages.fromSymbol(lang) == null) {
      lang = MepsLanguages.fromSymbol(lang.toUpperCase()) != null ? lang.toUpperCase() : null;
    }
    if (lang == null) return null;

    int issueTag = 0;
    if (tokens.length == 4) {
      if (!RegExp(r'^\d{6}(\d{2})?$').hasMatch(tokens[2])) return null;
      issueTag = int.parse(tokens[2]);
    }

    final track = int.tryParse(tokens.last);
    if (track == null) return null;

    return ParsedMediaFileName(
      keySymbol: keySymbol,
      mepsLanguageSymbol: lang,
      issueTagNumber: issueTag,
      track: track,
      label: label,
      isVideo: isVideo,
    );
  }

  bool matches(Media m) =>
      m.keySymbol == keySymbol &&
      (m.track ?? 0) == track &&
      m.mepsLanguageSymbol == mepsLanguageSymbol &&
      (issueTagNumber == 0 || sameIssueTag(m.issueTagNumber, issueTagNumber)) &&
      (m is Video) == isVideo;
}

// ═════════════════════════════════════════════════════════════════════════════
// Service
// ═════════════════════════════════════════════════════════════════════════════

/// Point d'entrée UNIQUE pour importer des .mp3 / .mp4 / .m4v / .3gp :
///  - drag & drop (importFiles)
///  - « Ouvrir avec » le système (DeeplinkService)
///  - « Importer » dans les actions audio / vidéo (importMedia)
///
/// Tous les fichiers qui arrivent (même au fil de l'eau) sont ajoutés à la même file et au même dialog.
class MediaImportService extends ChangeNotifier {
  static final MediaImportService _instance = MediaImportService._();
  factory MediaImportService() => _instance;
  MediaImportService._();

  final List<ImportItem> _items = [];
  bool _running = false;
  bool _dialogOpen = false;
  BuildContext? _dialogContext;

  /// Pilotent l'état actif/grisé des boutons du dialog (ANNULER pendant l'import, TERMINÉ à la fin)
  final ValueNotifier<bool> _cancelEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<bool> _doneEnabled = ValueNotifier<bool>(false);

  @override
  void notifyListeners() {
    final finished = isFinished;
    _cancelEnabled.value = !finished;
    _doneEnabled.value = finished;
    super.notifyListeners();
  }

  List<ImportItem> get items => List.unmodifiable(_items);
  int get remaining => _items.where((i) => i.status == ImportStatus.pending || i.status == ImportStatus.importing).length;
  int get doneCount => _items.where((i) => i.status == ImportStatus.done).length;
  int get failedCount => _items.where((i) => i.status == ImportStatus.failed).length;
  bool get isFinished => remaining == 0;

  /// Ajoute des fichiers à la file. Retourne immédiatement (le dialog affiche l'avancement).
  Future<void> importFiles(List<ImportSource> sources, {BuildContext? context}) async {
    if (sources.isEmpty) return;

    for (final s in sources) {
      _items.add(ImportItem(s));
    }
    notifyListeners();

    if (!_dialogOpen) unawaited(_openDialog(context));
    if (!_running) unawaited(_pump());
  }

  // ───────────────────────── Dialog ─────────────────────────

  Future<void> _openDialog(BuildContext? context) async {
    final ctx = context ?? GlobalKeyService.mainPageKey.currentContext;
    if (ctx == null) return; // pas d'UI : l'import tourne quand même, résultat dans les logs

    _dialogOpen = true;
    await showAppDialog<void>(
      context: ctx,
      useHorizontalPadding: true,
      titleText: i18n().message_file_importing_title,
      maxWidth: 420.0,
      barrierDismissible: false, // on passe par ANNULER / TERMINÉ
      // Builder : on récupère le context DU DIALOG pour pouvoir le fermer
      content: Builder(builder: (dialogContext) {
        _dialogContext = dialogContext;
        return _ImportDialogBody(service: this);
      }),
      buttons: [
        AppDialogButton(
          label: i18n().action_cancel_uppercase,
          closeDialog: false,
          enabled: _cancelEnabled,
          onPressed: (_) => _cancelPending(),
        ),
        AppDialogButton(
          label: i18n().action_done_uppercase,
          closeDialog: true,
          enabled: _doneEnabled,
        ),
      ],
    );
    _dialogOpen = false;
    _dialogContext = null;

    if (!_running) _items.clear();
  }

  void _closeDialog() {
    final c = _dialogContext;
    if (c != null && c.mounted) Navigator.of(c).pop();
  }

  /// « Annuler » : le fichier en cours se termine, les suivants sont abandonnés.
  void _cancelPending() {
    for (final i in _items) {
      if (i.status == ImportStatus.pending) {
        i.status = ImportStatus.cancelled;
        _cleanupSource(i.source);
      }
    }
    notifyListeners();
    _closeDialog();
  }

  // ───────────────────────── Traitement ─────────────────────────

  Future<void> _pump() async {
    _running = true;
    notifyListeners();
    try {
      while (true) {
        final item = _items.firstWhereOrNull((i) => i.status == ImportStatus.pending);
        if (item == null) break;

        item.status = ImportStatus.importing;
        notifyListeners();

        try {
          await _import(item.source);
          item.status = ImportStatus.done;
        } on _ImportSkipped {
          item.status = ImportStatus.cancelled;
        } on ImportException catch (e) {
          item.status = ImportStatus.failed;
          item.error = e.message;
        } catch (e, s) {
          AppLogger.logger.e('Erreur import média: ${item.name}', error: e, stackTrace: s);
          item.status = ImportStatus.failed;
          item.error = i18n().message_file_import_fail;
        } finally {
          await _cleanupSource(item.source);
        }
        notifyListeners();
      }
    } finally {
      _running = false;
      notifyListeners();
      if (!_dialogOpen) _items.clear();
    }
  }

  Future<void> _cleanupSource(ImportSource s) async {
    if (!s.isTemp) return;
    try {
      final dir = s.file.parent;
      if (p.basename(dir.parent.path) == 'shared_imports') {
        await dir.delete(recursive: true);
      } else if (await s.file.exists()) {
        await s.file.delete();
      }
    } catch (_) {}
  }

  Future<void> _import(ImportSource src) async {
    final file = src.file;
    if (!await file.exists()) throw ImportException(i18n().message_file_unknown_type);

    final ext = p.extension(src.displayName).toLowerCase();
    if (!isMediaExtension(ext)) {
      throw ImportException(i18n().message_file_unknown_type);
    }
    final isVideoFile = isVideoExtension(ext);

    // 1. Nom de fichier (impératif, sauf si le checksum prouve que c'est le média attendu)
    final parsed = ParsedMediaFileName.tryParse(src.displayName);
    if (src.matcher == null && parsed == null) {
      throw ImportException(i18n().message_file_wrong);
    }

    // 2. Checksum (en flux : pas de readAsBytes sur un gros fichier)
    final checksum = (await md5.bind(file.openRead()).first).toString();

    // 3. Vérification dans la base mediator
    Media? verified = await _findVerifiedMedia(checksum, isVideoFile, src.matcher, parsed);

    // 3b. Pas dans le mediator : si le nom est valide, on demande confirmation à l'utilisateur
    if (verified == null) {
      if (parsed == null) throw ImportException(i18n().message_file_not_recognized);

      final unverified = await _buildUnverifiedMedia(parsed, src.expected, isVideoFile);
      if (src.matcher != null && !src.matcher!(unverified)) {
        throw ImportException(i18n().message_file_not_recognized);
      }
      if (!await _confirmUnverified(src)) throw _ImportSkipped();
      verified = unverified;
    }
    final Media candidate = verified;

    // 4. Métadonnées (titre, durée, bitrate, image…)
    Metadata? meta;
    try {
      meta = await MediaMetadata.read(file.path, createThumbnail: isVideoFile); // ⚠️ vérifie le nom du paramètre
    } catch (e) {
      AppLogger.logger.w('Lecture des métadonnées impossible pour ${src.displayName}: $e');
    }

    // 5. Copie dans le dossier audio / vidéo
    final label = parsed?.label ?? (meta?.videoHeight != null ? '${meta!.videoHeight}p' : null);
    final dir = PathService().getMediaDirectory(candidate); // crée le dossier si besoin
    // Le nom du fichier importé n'est JAMAIS modifié : on garde exactement le nom d'origine
    final dest = File(p.join(dir.path, p.basename(src.displayName)));

    await _removePreviousFile(candidate, dest.path);
    if (!p.equals(p.canonicalize(file.path), p.canonicalize(dest.path))) {
      await file.copy(dest.path);
    }

    // 6. Image intégrée → Tiles
    final img = meta?.imageMetadata;
    if (img?.data != null && img!.data!.isNotEmpty) {
      final imgPath = await _saveArtwork(img.data!, img.type, p.basenameWithoutExtension(dest.path));
      if (imgPath != null) candidate.imagePath = imgPath;
    }

    // 7. Remplissage des colonnes
    final size = await dest.length();
    final modified = normalizeModifiedDateTime((await dest.lastModified()).toUtc().toIso8601String())!;
    final seconds = meta?.duration != null ? meta!.duration!.inMilliseconds / 1000.0 : null;
    final metaTitle = meta?.title?.trim();
    final title = (metaTitle != null && metaTitle.isNotEmpty) ? metaTitle : (candidate.title);

    // ⚠️ Suppose que ces champs sont modifiables (non final) sur Audio / Video
    if (candidate is Video) {
      candidate.title = title;
      candidate.filePath = dest.path;
      candidate.checkSum = checksum;
      candidate.fileSize = size;
      candidate.mimeType = _videoMimeType(ext);
      candidate.bitRate = _kbps(meta?.videoBitrate, size, seconds) ?? 0;
      candidate.frameRate = meta?.frameRate ?? 0;
      candidate.frameWidth = meta?.videoWidth ?? 0;
      candidate.frameHeight = meta?.videoHeight ?? 0;
      candidate.label = label ?? '';
      candidate.version = 1;
      candidate.duration = seconds ?? candidate.duration;
      candidate.source = 1;
      candidate.lastModified = modified;
    } else if (candidate is Audio) {
      candidate.title = title;
      candidate.filePath = dest.path;
      candidate.checkSum = checksum;
      candidate.fileSize = size;
      candidate.version = 1;
      candidate.mimeType = 'audio/mpeg';
      candidate.bitRate = _kbps(meta?.audioBitrate, size, seconds) ?? 0;
      candidate.duration = seconds ?? candidate.duration;
      candidate.source = 1;
      candidate.lastModified = modified;
    }

    // 8. Base de données + état en mémoire
    final db = MediaCollectionsDatabase();
    await db.deleteMedia(candidate); // évite les doublons (insertVideo ne dédoublonne pas)

    // 202609 -> 20260900 : on supprime aussi une éventuelle ancienne entrée au format 8 chiffres
    final normalizedIssueTag = normalizeIssueTag(candidate.issueTagNumber);
    if (normalizedIssueTag != (candidate.issueTagNumber ?? 0)) {
      candidate.issueTagNumber = normalizedIssueTag;
      await db.deleteMedia(candidate);
    }

    await db.insertMedia(candidate);

    if (candidate is Audio) {
      db.audios.removeWhere((a) => sameMediaKey(a, candidate));
      db.audios.add(candidate);
    } else if (candidate is Video) {
      db.videos.removeWhere((v) => sameMediaKey(v, candidate));
      db.videos.add(candidate);
    }

    _syncRepository(candidate);
    AppLogger.logger.i('Média importé: ${dest.path}');
  }

  // ───────────────────────── Helpers ─────────────────────────

  /// null = checksum inconnu du mediator (le fichier n'est pas vérifiable).
  Future<Media?> _findVerifiedMedia(
    String checksum,
    bool isVideoFile,
    bool Function(Media)? matcher,
    ParsedMediaFileName? parsed,
  ) async {
    final rows = await MediatorDatabase().database.query(
      MediatorDatabase.tableMediaChecksumMap,
      columns: ['MediaId'],
      where: 'Checksum = ?',
      whereArgs: [checksum],
    );

    if (rows.isEmpty) return null;

    for (final row in rows) {
      final media = await MediatorDatabase().getMediaItemById(row['MediaId'] as String);
      if (media == null) continue;
      if ((media is Video) != isVideoFile) continue;

      final ok = matcher != null ? matcher(media) : parsed!.matches(media);
      if (ok) return media;
    }

    // Média attendu différent → fichier non reconnu ; contenu valide mais nom incohérent → nom erroné
    throw ImportException(matcher != null ? i18n().message_file_not_recognized : i18n().message_file_wrong);
  }

  /// Média déduit du nom : celui du mediator s'il existe (même clé, autre fichier), sinon créé à partir du nom.
  Future<Media> _buildUnverifiedMedia(ParsedMediaFileName n, Media? expected, bool isVideoFile) async {
    final known = await MediatorDatabase().getMediaItem(
      keySymbol: n.keySymbol,
      track: n.track,
      issueTagNumber: n.issueTagNumber,
      mepsLanguage: n.mepsLanguageSymbol,
      isVideo: isVideoFile,
    );
    if (known != null) return known;

    // Pas de 'FirstPublished' : fromJson fait DateTime.parse() dessus (une chaîne vide plante).
    // Clés absentes = null / valeurs par défaut dans fromJson.
    final json = <String, dynamic>{
      'KeySymbol': n.keySymbol,
      'DocumentId': expected?.documentId ?? 0,
      'BookNumber': expected?.bookNumber ?? 0,
      'IssueTagNumber': normalizeIssueTag(n.issueTagNumber),
      'Track': n.track,
      'MepsLanguage': n.mepsLanguageSymbol,
      'Title': '',
    };
    return isVideoFile ? Video.fromJson(json: json) : Audio.fromJson(json: json);
  }

  Future<bool> _confirmUnverified(ImportSource src) async {
    final ctx = GlobalKeyService.mainPageKey.currentContext;
    if (ctx == null) return false;

    final result = await showAppDialog<bool>(
      context: ctx,
      titleText: i18n().message_file_not_recognized_title,
      // TODO i18n
      contentText: 'Le nom de « ${src.displayName} » est valide, mais ce fichier n\'a pas pu être vérifié : '
          'il ne correspond à aucun contenu connu. Voulez-vous quand même l\'importer ?',
      buttons: [
        AppDialogButton(label: i18n().action_cancel_uppercase, closeDialog: true, result: false),
        AppDialogButton(label: i18n().label_import_uppercase, closeDialog: true, result: true),
      ],
    );
    return result == true;
  }

  /// Si ce média était déjà téléchargé ailleurs, on supprime l'ancien fichier (sinon il reste orphelin).
  Future<void> _removePreviousFile(Media candidate, String newPath) async {
    final db = MediaCollectionsDatabase();
    final Media? previous = candidate is Video
        ? db.videos.firstWhereOrNull((v) => sameMediaKey(v, candidate))
        : db.audios.firstWhereOrNull((a) => sameMediaKey(a, candidate));
    if (previous == null) return;

    final String? oldPath = previous is Video ? previous.filePath : (previous as Audio).filePath;
    if (oldPath == null || oldPath.isEmpty || p.equals(oldPath, newPath)) return;

    try {
      final f = File(oldPath);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  double? _kbps(int? bitsPerSecond, int fileSize, double? seconds) {
    if (bitsPerSecond != null && bitsPerSecond > 0) return bitsPerSecond / 1000.0;
    if (seconds != null && seconds > 0) return fileSize * 8 / seconds / 1000.0;
    return null;
  }

  /// Met à jour l'instance déjà affichée dans l'UI (si elle existe) pour que les boutons passent en « téléchargé ».
  void _syncRepository(Media candidate) {
    final repo = MediaRepository();
    final existing = repo.getMediaWithLanguage(
      candidate.keySymbol ?? '',
      candidate.documentId ?? 0,
      candidate.bookNumber ?? 0,
      candidate.issueTagNumber ?? 0,
      candidate.track ?? 0,
      candidate.mepsLanguage,
      candidate is Audio,
    );

    if (existing == null) {
      candidate.isDownloadedNotifier.value = true;
      repo.addMedia(candidate);
      return;
    }

    if (existing is Video && candidate is Video) {
      existing.filePath = candidate.filePath;
      existing.checkSum = candidate.checkSum;
      existing.fileSize = candidate.fileSize;
    } else if (existing is Audio && candidate is Audio) {
      existing.filePath = candidate.filePath;
      existing.checkSum = candidate.checkSum;
      existing.fileSize = candidate.fileSize;
    }
    existing.isDownloadedNotifier.value = true;
    candidate.isDownloadedNotifier.value = true;
  }

  /// Pochette lue dans le fichier → dossier Tiles
  Future<String?> _saveArtwork(List<int> bytes, String? type, String baseName) async {
    try {
      final dir = PathService().tilesDirectory;
      final ext = (type == null || type.isEmpty) ? 'jpg' : (type == 'jpeg' ? 'jpg' : type);
      final f = File(p.join(dir.path, '$baseName.$ext'));
      await f.writeAsBytes(bytes, flush: true);
      return f.path;
    } catch (e) {
      AppLogger.logger.w('Impossible d\'enregistrer l\'image: $e');
      return null;
    }
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Dialog (à venir / en cours / terminé)
// ═════════════════════════════════════════════════════════════════════════════

class _ImportDialogBody extends StatelessWidget {
  final MediaImportService service;
  const _ImportDialogBody({required this.service});

  String _summary(int done, int failed) {
    if (done == 0) return i18n().message_file_not_recognized_title;
    return done == 1 ? i18n().message_file_success : i18n().message_file_success_multiple(done);
  }

  Widget _statusIcon(BuildContext context, ImportStatus status) {
    switch (status) {
      case ImportStatus.pending:
        return Icon(Icons.schedule, size: 22, color: Theme.of(context).disabledColor);
      case ImportStatus.importing:
        return const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));
      case ImportStatus.done:
        return const Icon(Icons.check_circle_outline, size: 22, color: Colors.green);
      case ImportStatus.failed:
        return const Icon(Icons.error_outline, size: 22, color: Colors.redAccent);
      case ImportStatus.cancelled:
        return Icon(Icons.remove_circle_outline, size: 22, color: Theme.of(context).disabledColor);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final items = service.items;
        final remaining = service.remaining;
        final finished = service.isFinished;

        final header = finished
            ? _summary(service.doneCount, service.failedCount)
            : (remaining == 1 ? i18n().message_file_importing : i18n().message_file_importing_multiple(remaining));

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Row(
              children: [
                if (!finished) ...[
                  Icon(Icons.cancel_outlined, size: 22, color: Theme.of(context).disabledColor),
                  const SizedBox(width: 12),
                ],
                Expanded(child: Text(header)),
              ],
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                              if (item.status == ImportStatus.importing)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    i18n().message_file_importing_name(item.name),
                                    style: TextStyle(fontSize: 12, color: Theme.of(context).disabledColor),
                                  ),
                                ),
                              if (item.error != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    item.error!,
                                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.error),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _statusIcon(context, item.status),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}