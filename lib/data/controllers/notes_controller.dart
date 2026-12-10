import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/databases/userdata_undo_service.dart';
import 'package:everary/data/models/userdata/location.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/features/daily_text/models/dated_text.dart';
import 'package:everary/features/document/models/document.dart';
import 'package:everary/features/notes/controllers/note_controller.dart';

class NotesController extends ChangeNotifier {
  BuildContext? context;
  List<Note> notes = [];

  bool _isLoaded = false;

  /// true une fois toutes les notes lues (sert aux squelettes de chargement).
  bool get isLoaded => _isLoaded;

  String get formattedTimestamp => DateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'").format(DateTime.now().toUtc());

  Future<void>? _loading;

  /// Incrémenté par [clearAll] (import / suppression de la sauvegarde) : un chargement lancé
  /// sur l'ancienne base ne doit pas écraser les données de la nouvelle.
  int _generation = 0;

  /// Un seul chargement à la fois, même si plusieurs pages l'appellent en même temps.
  Future<void> loadNotes() {
    if (_isLoaded) return Future.value();
    final pending = _loading;
    if (pending != null) return pending;
    late final Future<void> loading;
    loading = _fetchAllNotes().whenComplete(() {
      if (identical(_loading, loading)) _loading = null;
    });
    return _loading = loading;
  }

  Future<void> _fetchAllNotes() async {
    final generation = _generation;
    final fetched = await UserdataDatabase().fetchNotes();
    if (generation != _generation) return; // base remplacée entre-temps

    // éviter doublons (si des notes ont déjà été chargées par document)
    final existingGuids = notes.map((e) => e.guid).toSet();
    final newOnes = fetched.where((n) => !existingGuids.contains(n.guid)).toList();

    // Marqué chargé même s'il n'y a aucune note (avant : une base vide était
    // re-interrogée à chaque appel).
    _isLoaded = true;

    if (newOnes.isNotEmpty) {
      notes = [...notes, ...newOnes];
      notifyListeners();
    }
  }

  Future<Note> addNote({String? title, String? content, List<int>? tagsIds, int? styleIndex, int? colorIndex, int? blockType, int? identifier, Document? document, DatedText? datedText, Media? media}) async {
    Note note = await UserdataDatabase().addNote(
        title: title,
        content: content,
        tagsIds: tagsIds,
        styleIndex: styleIndex,
        colorIndex: colorIndex,
        document: document,
        blockType: blockType,
        identifier: identifier,
        datedText: datedText,
        media: media
    );

    // éviter doublon
    if (!notes.any((n) => n.guid == note.guid)) {
      notes = [...notes, note]; // immutable ajout
      notifyListeners();
    }

    return note;
  }

  Future<Note> addNoteWithGuid(String guid, String title, String? userMarkGuid, int blockType, int identifier, int styleIndex, int colorIndex, {Document? document, DatedText? datedText, Location? location}) async {
    Note note = await UserdataDatabase().addNoteToDocId(
        guid,
        title,
        userMarkGuid,
        blockType,
        identifier,
        styleIndex,
        colorIndex,
        document: document,
        datedText: datedText,
        location: location
    );

    // éviter doublon
    if (!notes.any((n) => n.guid == note.guid)) {
      notes = [...notes, note]; // immutable ajout
      notifyListeners();
    }
    return note;
  }

  Future<void> removeNote(String guid) async {
    await UserdataDatabase().removeNoteWithGuid(guid);

    final before = notes.length;
    notes.removeWhere((n) => n.guid == guid);

    if(NoteController().isVisible) {
      if(NoteController().currentNoteguid == guid) {
        NoteController().hide();
      }
    }

    if (notes.length != before) notifyListeners();
  }

  Future<void> updateNote(String guid, String title, String content) async {
    await UserdataDatabase().updateNoteWithGuid(guid, title, content);

    final index = notes.indexWhere((n) => n.guid == guid);
    if (index != -1) {
      notes[index] = notes[index].copyWith(title: title, content: content, lastModified: formattedTimestamp);
      notifyListeners();
    }
  }

  Future<void> changeNoteColor(String guid, int styleIndex, int colorIndex) async {
    await UserdataDatabase().updateNoteColorWithGuid(guid, styleIndex, colorIndex);

    final index = notes.indexWhere((n) => n.guid == guid);
    if (index != -1) {
      notes[index] = notes[index].copyWith(colorIndex: colorIndex, lastModified: formattedTimestamp);
      notifyListeners();
    }
  }

  Future<void> changeNoteUserMark(String noteGuid, String userMarkGuid, int styleIndex, int colorIndex) async {
    await UserdataDatabase().changeNoteUserMark(noteGuid, userMarkGuid);

    final index = notes.indexWhere((n) => n.guid == noteGuid);
    if (index != -1) {
      notes[index] = notes[index].copyWith(userMarkGuid: userMarkGuid, lastModified: formattedTimestamp);
      notifyListeners();
    }
  }

  Note? getNoteByGuid(String guid) {
    return notes.firstWhereOrNull((n) => n.guid == guid);
  }

  List<Note> getNotesByItem({
    Document? document,
    DatedText? datedText,
    Media? media,
    int? mepsDocumentId,
    String? keySymbol,
    int? mepsLanguageId,
    int? firstBookNumber,
    int? lastBookNumber,
    int? firstChapterNumber,
    int? lastChapterNumber,
    int? firstBlockIdentifier,
    int? lastBlockIdentifier,
  }) {
    // --- 1) CAS : Document fourni ---
    if (document != null) {
      // Cas spécial Bible
      if (document.isBibleChapter()) {
        return notes.where((n) =>
            n.location.bookNumber == document.bookNumber &&
            n.location.chapterNumber == document.chapterNumberBible
        ).toList();
      }

      // Cas document normal
      return notes.where((n) =>
          n.location.mepsDocumentId == document.mepsDocumentId
      ).toList();
    }

    else if (datedText != null) {
      return notes.where((n) {
          final block = n.blockIdentifier ?? -1;
          return n.location.mepsDocumentId == datedText.mepsDocumentId && block >= datedText.beginParagraphOrdinal && block <= datedText.endParagraphOrdinal;
      }).toList();
    }

    else if (media != null) {
      return notes.where((n) {
        return (n.location.keySymbol == media.keySymbol || n.location.mepsDocumentId == media.documentId) && (n.location.issueTagNumber ?? 0) == (media.issueTagNumber ?? 0) && n.location.track == media.track;
      }).toList();
    }

    // --- 2) CAS : Filtrage par plages (Bible ou publication découpée) ---
    final hasFullBibleRange = firstBookNumber != null &&
            lastBookNumber != null &&
            firstChapterNumber != null &&
            lastChapterNumber != null &&
            firstBlockIdentifier != null &&
            lastBlockIdentifier != null;

    if (hasFullBibleRange) {
      int startValue = (firstBookNumber * 1000000) + (firstChapterNumber * 1000) + firstBlockIdentifier;
      int endValue = (lastBookNumber * 1000000) + (lastChapterNumber * 1000) + lastBlockIdentifier;

      return notes.where((n) {
        final b = n.location.bookNumber ?? -1;
        final c = n.location.chapterNumber ?? -1;
        final v = n.blockIdentifier ?? -1;

        int currentValue = (b * 1000000) + (c * 1000) + v;

        // Ici, 19138029 est bien >= 19138001 ET <= 19139024. Ça marche !
        return currentValue >= startValue && currentValue <= endValue;
      }).toList();
    }

    // --- 3) CAS : Filtrage par documentId + block identifier ---
    final hasDocBlockRange = mepsDocumentId != null;

    if (hasDocBlockRange) {
      return notes.where((n) {
        final block = n.blockIdentifier ?? -1;

        if(firstBlockIdentifier == null || lastBlockIdentifier == null) {
          return n.location.mepsDocumentId == mepsDocumentId;
        }
        return n.location.mepsDocumentId == mepsDocumentId && block >= firstBlockIdentifier && block <= lastBlockIdentifier;
      }).toList();
    }

    // Aucun filtre valide → renvoie vide
    return [];
  }

  // Ordre manuel des notes par tag (GUID), issu de TagMap.Position
  final Map<int, List<String>> _tagOrders = {};

  /// Charge l'ordre des notes d'un tag depuis la base.
  Future<void> loadTagOrder(int tagId) async {
    _tagOrders[tagId] = await UserdataDatabase().getNoteGuidsOrderForTag(tagId);
    notifyListeners();
  }

  List<Note> getNotesFromTagId(int tagId) {
    final result = notes.where((n) => n.tagsId.contains(tagId)).toList();
    final order = _tagOrders[tagId];
    if (order == null) return result;

    final pos = {for (int i = 0; i < order.length; i++) order[i]: i};
    const last = 1 << 30; // notes absentes de l'ordre (nouvelles) → à la fin
    result.sort((a, b) => (pos[a.guid] ?? last).compareTo(pos[b.guid] ?? last));
    return result;
  }

  /// Applique et persiste un nouvel ordre pour les notes d'un tag.
  Future<void> reorderNotesInTag(int tagId, List<String> guidsInNewOrder) async {
    _tagOrders[tagId] = List.of(guidsInNewOrder);
    notifyListeners();
    await UserdataDatabase().reorderNotesInTag(tagId, guidsInNewOrder);
  }

  List<Note> getNotes({int? limit}) {
    // 1. Créer une copie (pour ne pas modifier l'original)
    final sortedNotes = notes.toList();

    // 2. Trier la copie (sort modifie en place et retourne void)
    sortedNotes.sort((a, b) => b.lastModified!.compareTo(a.lastModified!));

    // 3. Retourner les 'limit' premiers éléments
    return limit == null ? sortedNotes : sortedNotes.take(limit).toList();
  }

  Future<void> addTagIdToNote(String guid, int tagId) async {
    await UserdataDatabase().addTagToNoteWithGuid(guid, tagId);
    final index = notes.indexWhere((n) => n.guid == guid);

    if (index != -1) {
      final n = notes[index];
      notes[index] = n.copyWith(tagsId: [...n.tagsId, tagId], lastModified: formattedTimestamp);
      notifyListeners();
    }
  }

  Future<void> removeTagIdFromNote(String guid, int tagId) async {
    await UserdataDatabase().removeTagFromNoteWithGuid(guid, tagId);
    final index = notes.indexWhere((n) => n.guid == guid);

    if (index != -1) {
      final n = notes[index];
      notes[index] = n.copyWith(tagsId: n.tagsId.where((t) => t != tagId).toList());
      notifyListeners();
    }
  }

  /// Recrée une note supprimée (annulation). Retourne null si elle existe déjà.
  Future<Note?> restoreNote(Map<String, dynamic> snapshot) async {
    final created = await UserdataUndoService.restoreNote(snapshot);
    if (!created) return null;

    final guid = (snapshot['Note'] as Map)['Guid'] as String;
    final fetched = (await UserdataDatabase().fetchNotes()).firstWhereOrNull((n) => n.guid == guid);
    if (fetched != null && !notes.any((n) => n.guid == guid)) {
      notes = [...notes, fetched];
      notifyListeners();
    }
    return fetched;
  }

  void clearAll() {
    _generation++;
    _loading = null; // un chargement en cours vise l'ancienne base : on ne l'attend plus
    _isLoaded = false;
    if (notes.isNotEmpty) {
      notes = [];
      notifyListeners();
    }
  }

  List<Note> searchNotes(String query) {
    if (query.isEmpty) {
      return notes;
    }

    // 1. Enlever les diacritiques et mettre en minuscules pour la requête
    final processedQuery = normalize(query);

    return notes.where((note) {
      // 2. Enlever les diacritiques et mettre en minuscules pour la note
      final title = note.title != null
          ? normalize(note.title!)
          : '';
      final content = note.content != null
          ? normalize(note.content!)
          : '';

      // 3. Effectuer la recherche
      return title.contains(processedQuery) || content.contains(processedQuery);
    }).toList();
  }
}