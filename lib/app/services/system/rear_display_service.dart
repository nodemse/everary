import 'dart:async';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_presentation_display/display.dart';
import 'package:flutter_presentation_display/flutter_presentation_display.dart';

/// Types de contenu affichables sur l'écran arrière
enum RearDisplayContentType {
  /// QR Code (lien, contact, etc.)
  qrCode,

  /// Image personnalisée
  image,

  /// Contrôles média (lecture en cours)
  mediaControls,

  /// Programme de la semaine
  weeklySchedule,

  /// Notes épinglées
  pinnedNotes,

  /// Horloge / Always-on display
  clock,

  /// Carte de visite / Contact
  contactCard,

  /// Widget personnalisé
  custom,
}

/// Contenu à afficher sur l'écran arrière
class RearDisplayContent {
  final RearDisplayContentType type;
  final Map<String, dynamic> data;

  const RearDisplayContent({
    required this.type,
    this.data = const {},
  });

  /// QR Code avec données
  factory RearDisplayContent.qrCode({
    required String data,
    String? label,
    Color? foregroundColor,
    Color? backgroundColor,
  }) {
    return RearDisplayContent(
      type: RearDisplayContentType.qrCode,
      data: {
        'qrData': data,
        'label': label,
        'foregroundColor': foregroundColor?.toARGB32(),
        'backgroundColor': backgroundColor?.toARGB32(),
      },
    );
  }

  /// Image depuis un chemin ou URL
  factory RearDisplayContent.image({
    required String imagePath,
    BoxFit fit = BoxFit.cover,
  }) {
    return RearDisplayContent(
      type: RearDisplayContentType.image,
      data: {
        'imagePath': imagePath,
        'fit': fit.index,
      },
    );
  }

  /// Contrôles média
  factory RearDisplayContent.mediaControls({
    required String title,
    String? artist,
    String? albumArt,
    bool isPlaying = false,
    Duration? position,
    Duration? duration,
  }) {
    return RearDisplayContent(
      type: RearDisplayContentType.mediaControls,
      data: {
        'title': title,
        'artist': artist,
        'albumArt': albumArt,
        'isPlaying': isPlaying,
        'position': position?.inMilliseconds,
        'duration': duration?.inMilliseconds,
      },
    );
  }

  /// Carte de contact
  factory RearDisplayContent.contactCard({
    required String name,
    String? phone,
    String? email,
    String? photoPath,
  }) {
    return RearDisplayContent(
      type: RearDisplayContentType.contactCard,
      data: {
        'name': name,
        'phone': phone,
        'email': email,
        'photoPath': photoPath,
      },
    );
  }

  /// Horloge
  factory RearDisplayContent.clock({
    bool showDate = true,
    bool showSeconds = false,
  }) {
    return RearDisplayContent(
      type: RearDisplayContentType.clock,
      data: {
        'showDate': showDate,
        'showSeconds': showSeconds,
      },
    );
  }
}

/// Service pour gérer l'écran arrière du Xiaomi 18 Pro
///
/// Utilise l'API Android Presentation pour afficher du contenu
/// sur l'écran secondaire (écran arrière = display ID 1, 912x596 pixels)
class RearDisplayService extends ChangeNotifier {
  static RearDisplayService? _instance;
  static RearDisplayService get instance => _instance ??= RearDisplayService._();

  RearDisplayService._();

  final FlutterPresentationDisplay _displayManager = FlutterPresentationDisplay();

  /// ID de l'écran principal par défaut
  static const int _defaultDisplay = 0;
  /// ID d'écran invalide
  static const int _invalidDisplay = -1;

  /// Liste des écrans de présentation disponibles
  List<Display> _availableDisplays = [];
  List<Display> get availableDisplays => _availableDisplays;

  /// Écran arrière détecté
  Display? _rearDisplay;
  Display? get rearDisplay => _rearDisplay;

  /// Contenu actuellement affiché
  RearDisplayContent? _currentContent;
  RearDisplayContent? get currentContent => _currentContent;

  /// État de connexion
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  /// Résolution de l'écran arrière Xiaomi 18 Pro
  static const int rearDisplayWidth = 912;
  static const int rearDisplayHeight = 596;

  /// Initialise le service et détecte l'écran arrière
  Future<bool> initialize() async {
    try {
      // Essayer d'abord SANS filtre de catégorie (Xiaomi n'expose pas l'écran arrière
      // comme PRESENTATION display standard)
      _availableDisplays = await _displayManager.getDisplays() ?? [];

      debugPrint('[RearDisplay] === TOUS LES ÉCRANS ===');
      debugPrint('[RearDisplay] Nombre total: ${_availableDisplays.length}');
      for (final display in _availableDisplays) {
        debugPrint('[RearDisplay] - ID: ${display.displayId}, '
            'Nom: "${display.name}", '
            'Rotation: ${display.rotation}, '
            'Flag: ${display.flag}');
      }

      // Si aucun écran trouvé, essayer avec la catégorie PRESENTATION
      if (_availableDisplays.length <= 1) {
        debugPrint('[RearDisplay] Tentative avec catégorie PRESENTATION...');
        final presentationDisplays = await _displayManager.getDisplays(
          category: DISPLAY_CATEGORY_PRESENTATION,
        ) ?? [];
        debugPrint('[RearDisplay] Écrans PRESENTATION: ${presentationDisplays.length}');
        for (final display in presentationDisplays) {
          debugPrint('[RearDisplay] - ID: ${display.displayId}, Nom: "${display.name}"');
        }
        // Ajouter ceux qu'on n'a pas déjà
        for (final d in presentationDisplays) {
          if (!_availableDisplays.any((e) => e.displayId == d.displayId)) {
            _availableDisplays.add(d);
          }
        }
      }

      // Chercher l'écran arrière Xiaomi : n'importe quel écran avec ID != 0
      // L'écran arrière Xiaomi est généralement ID 1 avec résolution ~976x596
      _rearDisplay = _availableDisplays.firstWhere(
        (d) => d.displayId != null && d.displayId != _defaultDisplay && d.displayId! > 0,
        orElse: () => Display(displayId: _invalidDisplay, name: null),
      );

      // Vérifier si on a trouvé un écran valide
      if (_rearDisplay?.displayId == _invalidDisplay || _rearDisplay?.displayId == null) {
        _rearDisplay = null;
        debugPrint('[RearDisplay] ❌ Aucun écran secondaire trouvé');
      } else {
        debugPrint('[RearDisplay] ✓ Écran arrière trouvé: ID=${_rearDisplay!.displayId}, Nom="${_rearDisplay!.name}"');
      }

      _isConnected = _rearDisplay != null;

      // Afficher l'écran de présentation si trouvé
      if (_isConnected && _rearDisplay != null) {
        debugPrint('[RearDisplay] Ouverture de l\'écran arrière...');
        await _displayManager.showSecondaryDisplay(
          displayId: _rearDisplay!.displayId!,
          routerName: 'rearDisplay',
          fullscreen: true, // Plein écran pour l'écran arrière
        );
      }

      notifyListeners();
      return _isConnected;
    } catch (e, stack) {
      debugPrint('[RearDisplay] ❌ Erreur d\'initialisation: $e');
      debugPrint('[RearDisplay] Stack: $stack');
      _isConnected = false;
      notifyListeners();
      return false;
    }
  }

  /// Affiche du contenu sur l'écran arrière
  Future<bool> showContent(RearDisplayContent content) async {
    debugPrint('[RearDisplay] === showContent appelé ===');
    debugPrint('[RearDisplay] Type: ${content.type.name}');
    debugPrint('[RearDisplay] Data: ${content.data}');
    debugPrint('[RearDisplay] isConnected: $_isConnected, rearDisplay: ${_rearDisplay?.displayId}');

    if (!_isConnected || _rearDisplay == null) {
      debugPrint('[RearDisplay] ❌ Écran arrière non disponible');
      return false;
    }

    try {
      // Transférer les données au moteur Flutter secondaire via JSON
      final jsonData = <String, dynamic>{
        'type': content.type.name,
        ...content.data,
      };

      debugPrint('[RearDisplay] Envoi des données: $jsonData');

      final result = await _displayManager.transferDataToPresentation(jsonData);

      debugPrint('[RearDisplay] Résultat transfert: $result');

      if (result == true) {
        _currentContent = content;
        notifyListeners();
        debugPrint('[RearDisplay] ✓ Contenu transféré avec succès');
        return true;
      } else {
        debugPrint('[RearDisplay] ❌ Échec du transfert (result=$result)');
        return false;
      }
    } catch (e, stack) {
      debugPrint('[RearDisplay] ❌ Erreur d\'affichage: $e');
      debugPrint('[RearDisplay] Stack: $stack');
      return false;
    }
  }

  /// Affiche un QR code sur l'écran arrière
  Future<bool> showQrCode(String data, {String? label}) async {
    return showContent(RearDisplayContent.qrCode(data: data, label: label));
  }

  /// Affiche une image sur l'écran arrière
  Future<bool> showImage(String imagePath) async {
    return showContent(RearDisplayContent.image(imagePath: imagePath));
  }

  /// Affiche les contrôles média
  Future<bool> showMediaControls({
    required String title,
    String? artist,
    String? albumArt,
    bool isPlaying = false,
    Duration? position,
    Duration? duration,
  }) async {
    return showContent(RearDisplayContent.mediaControls(
      title: title,
      artist: artist,
      albumArt: albumArt,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
    ));
  }

  /// Affiche une carte de contact
  Future<bool> showContactCard({
    required String name,
    String? phone,
    String? email,
    String? photoPath,
  }) async {
    return showContent(RearDisplayContent.contactCard(
      name: name,
      phone: phone,
      email: email,
      photoPath: photoPath,
    ));
  }

  /// Affiche l'horloge
  Future<bool> showClock({bool showDate = true, bool showSeconds = false}) async {
    return showContent(RearDisplayContent.clock(
      showDate: showDate,
      showSeconds: showSeconds,
    ));
  }

  /// Efface l'écran arrière
  Future<bool> clear() async {
    if (!_isConnected) return false;

    try {
      final result = await _displayManager.transferDataToPresentation(<String, dynamic>{'type': 'clear'});
      if (result == true) {
        _currentContent = null;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[RearDisplay] Erreur clear: $e');
      return false;
    }
  }

  /// Cache l'écran de présentation
  Future<bool> hide() async {
    if (!_isConnected || _rearDisplay == null) return false;

    try {
      final result = await _displayManager.hideSecondaryDisplay(
        displayId: _rearDisplay!.displayId!,
      );
      return result == true;
    } catch (e) {
      debugPrint('[RearDisplay] Erreur hide: $e');
      return false;
    }
  }

  /// Vérifie si l'écran arrière est disponible
  bool get isAvailable => _isConnected && _rearDisplay != null;

  /// Libère les ressources
  @override
  void dispose() {
    _instance = null;
    super.dispose();
  }
}
