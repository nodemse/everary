import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/data/models/userdata/note.dart';

class NoteController extends ChangeNotifier {
  static final NoteController _instance = NoteController._internal();
  factory NoteController() => _instance;
  NoteController._internal();

  String? _currentNoteGuid;
  bool _isVisible = false;

  /// Position de scroll mémorisée par note (guid → pixels) : quand on réduit la note (chevron bas) puis qu'on la
  /// rouvre depuis le widget, la page retrouve l'endroit où on en était.
  final Map<String, double> scrollOffsets = {};

  // Getters
  String? get currentNoteguid => _currentNoteGuid;
  bool get isVisible => _isVisible && _currentNoteGuid != null;

  /// Affiche le widget avec une nouvelle note
  void show(Note note) {
    _currentNoteGuid = note.guid;
    _isVisible = true;
    
    // Met à jour la visibilité globale pour le padding
    GlobalKeyService.mainPageKey.currentState?.toggleNoteWidgetVisibility(true);
    
    notifyListeners();
  }

  /// Cache le widget
  void hide() {
    _isVisible = false;
    if (_currentNoteGuid != null) {
      // le widget est fermé : plus besoin de retenir le scroll de cette note
      scrollOffsets.remove(_currentNoteGuid);
    }
    _currentNoteGuid = null;
    
    // Met à jour la visibilité globale pour le padding
    GlobalKeyService.mainPageKey.currentState?.toggleNoteWidgetVisibility(false);
    
    notifyListeners();
  }
}

// Instance globale facile d'accès
final noteController = NoteController();
