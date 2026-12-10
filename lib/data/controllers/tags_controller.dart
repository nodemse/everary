import 'package:material_ui/material_ui.dart';

import 'package:everary/data/databases/userdata_database.dart';
import 'package:everary/data/models/userdata/playlist_item.dart';
import 'package:everary/data/models/userdata/tag.dart';

class TagsController extends ChangeNotifier {
  List<Tag> tags = [];

  bool _isLoaded = false;

  /// true une fois toutes les catégories lues (sert aux squelettes de chargement).
  bool get isLoaded => _isLoaded;

  Future<void>? _loading;

  /// Incrémenté par [clearAll] (import / suppression de la sauvegarde) : un chargement lancé
  /// sur l'ancienne base ne doit pas écraser les données de la nouvelle.
  int _generation = 0;

  /// Un seul chargement à la fois, même si plusieurs pages l'appellent en même temps.
  Future<void> loadTags() {
    if (_isLoaded) return Future.value();
    final pending = _loading;
    if (pending != null) return pending;
    late final Future<void> loading;
    loading = _fetchTags().whenComplete(() {
      if (identical(_loading, loading)) _loading = null;
    });
    return _loading = loading;
  }

  Future<void> _fetchTags() async {
    final generation = _generation;
    final fetched = await UserdataDatabase().fetchTags();
    if (generation != _generation) return; // base remplacée entre-temps
    tags = fetched;
    _isLoaded = true;
    notifyListeners();
  }

  Future<Tag> renameTag(int tagId, int type, String name) async {
    await UserdataDatabase().renameTag(tagId, type, name);
    final index = tags.indexWhere((n) => n.id == tagId);
    if (index != -1) {
      tags[index].name = name;
    }
    notifyListeners();

    return tags[index];
  }

  Future<Tag> addTag(String name, {int? type}) async {
    Tag? tag = await UserdataDatabase().addTag(name, type);
    if(type == 1 || type == null) {
      if(tag != null) {
        tags.add(tag);
      }
      notifyListeners();
    }

    return tag!;
  }

  Future<void> removeTag(int tagId, {int type = 1, List<PlaylistItem>? items}) async {
    await UserdataDatabase().removeTag(tagId, type, items: items);
    tags.removeWhere((n) => n.id == tagId);
    notifyListeners();
  }

  void clearAll() {
    _generation++;
    _loading = null; // un chargement en cours vise l'ancienne base : on ne l'attend plus
    _isLoaded = false;
    if (tags.isNotEmpty) {
      tags = [];
      notifyListeners();
    }
  }
}
