import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter_presentation_display/flutter_presentation_display.dart';
import 'package:everary/app/services/system/rear_display_service.dart';

/// Écran principal affiché sur l'écran arrière du Xiaomi 18 Pro
///
/// Cette classe est le point d'entrée pour le moteur Flutter secondaire
/// qui s'exécute sur l'écran de présentation arrière (912x596 pixels).
class RearDisplayScreen extends StatefulWidget {
  const RearDisplayScreen({super.key});

  @override
  State<RearDisplayScreen> createState() => _RearDisplayScreenState();
}

class _RearDisplayScreenState extends State<RearDisplayScreen> {
  /// Contenu actuellement affiché
  RearDisplayContentType _contentType = RearDisplayContentType.clock;
  Map<String, dynamic> _contentData = {};

  final FlutterPresentationDisplay _presentationDisplay = FlutterPresentationDisplay();

  @override
  void initState() {
    super.initState();
    // Écouter les données envoyées depuis l'écran principal
    _listenForData();
  }

  void _listenForData() {
    debugPrint('[RearScreen] Démarrage écoute des données...');
    _presentationDisplay.listenDataFromMainDisplay(_onDataReceived);
  }

  /// Appelé quand des données sont reçues de l'écran principal
  void _onDataReceived(dynamic data) {
    debugPrint('[RearScreen] === DONNÉES REÇUES ===');
    debugPrint('[RearScreen] Type: ${data.runtimeType}');
    debugPrint('[RearScreen] Contenu: $data');

    // Essayer de convertir en Map si c'est une String JSON
    Map<String, dynamic>? mapData;
    if (data is Map<String, dynamic>) {
      mapData = data;
    } else if (data is Map) {
      mapData = Map<String, dynamic>.from(data);
    } else if (data is String) {
      // Peut-être du JSON encodé
      debugPrint('[RearScreen] Tentative de parse JSON...');
      try {
        final parsed = Map<String, dynamic>.from(data as dynamic);
        mapData = parsed;
      } catch (e) {
        debugPrint('[RearScreen] ❌ Impossible de parser: $e');
      }
    }

    if (mapData == null) {
      debugPrint('[RearScreen] ❌ Format de données non supporté');
      return;
    }

    final typeStr = mapData['type'] as String?;
    debugPrint('[RearScreen] Type de contenu: $typeStr');

    if (typeStr == null) {
      debugPrint('[RearScreen] ❌ Pas de type dans les données');
      return;
    }

    if (typeStr == 'clear') {
      debugPrint('[RearScreen] Clear demandé');
      setState(() {
        _contentType = RearDisplayContentType.clock;
        _contentData = {};
      });
      return;
    }

    final type = RearDisplayContentType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => RearDisplayContentType.clock,
    );

    debugPrint('[RearScreen] ✓ Affichage: $type');
    setState(() {
      _contentType = type;
      _contentData = mapData!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _buildContent(),
    );
  }

  Widget _buildContent() {
    return switch (_contentType) {
      RearDisplayContentType.qrCode => _QrCodeDisplay(data: _contentData),
      RearDisplayContentType.image => _ImageDisplay(data: _contentData),
      RearDisplayContentType.mediaControls => _MediaControlsDisplay(data: _contentData),
      RearDisplayContentType.contactCard => _ContactCardDisplay(data: _contentData),
      RearDisplayContentType.clock => const _ClockDisplay(),
      RearDisplayContentType.weeklySchedule => _ScheduleDisplay(data: _contentData),
      RearDisplayContentType.pinnedNotes => _NotesDisplay(data: _contentData),
      RearDisplayContentType.custom => _CustomDisplay(data: _contentData),
    };
  }
}

/// Affichage QR Code
class _QrCodeDisplay extends StatelessWidget {
  final Map<String, dynamic> data;

  const _QrCodeDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    final qrData = data['qrData'] as String? ?? '';
    final label = data['label'] as String?;
    final fgColor = data['foregroundColor'] != null
        ? Color(data['foregroundColor'] as int)
        : Colors.white;
    final bgColor = data['backgroundColor'] != null
        ? Color(data['backgroundColor'] as int)
        : Colors.black;

    return Container(
      color: bgColor,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // QR Code
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 280,
                backgroundColor: Colors.white,
                eyeStyle: QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            ),
            // Label optionnel
            if (label != null && label.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                label,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Affichage Image
class _ImageDisplay extends StatelessWidget {
  final Map<String, dynamic> data;

  const _ImageDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    final imagePath = data['imagePath'] as String? ?? '';
    final fitIndex = data['fit'] as int? ?? BoxFit.cover.index;
    final fit = BoxFit.values[fitIndex];

    if (imagePath.isEmpty) {
      return const Center(
        child: Icon(Icons.image_not_supported, color: Colors.white54, size: 64),
      );
    }

    // Supporter URL et chemins locaux
    final isUrl = imagePath.startsWith('http');
    return isUrl
        ? Image.network(imagePath, fit: fit, width: double.infinity, height: double.infinity)
        : Image.asset(imagePath, fit: fit, width: double.infinity, height: double.infinity);
  }
}

/// Affichage contrôles média
class _MediaControlsDisplay extends StatelessWidget {
  final Map<String, dynamic> data;

  const _MediaControlsDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    final title = data['title'] as String? ?? 'Sans titre';
    final artist = data['artist'] as String?;
    final albumArt = data['albumArt'] as String?;
    final isPlaying = data['isPlaying'] as bool? ?? false;
    final positionMs = data['position'] as int?;
    final durationMs = data['duration'] as int?;

    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          // Album art
          Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(12),
              image: albumArt != null
                  ? DecorationImage(
                      image: NetworkImage(albumArt),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: albumArt == null
                ? const Icon(Icons.music_note, color: Colors.white38, size: 64)
                : null,
          ),
          const SizedBox(width: 24),
          // Infos + contrôles
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                // Artiste
                if (artist != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    artist,
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 20,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                // Barre de progression
                if (positionMs != null && durationMs != null && durationMs > 0)
                  Column(
                    children: [
                      LinearProgressIndicator(
                        value: positionMs / durationMs,
                        backgroundColor: Colors.grey[800],
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(Duration(milliseconds: positionMs)),
                            style: TextStyle(color: Colors.grey[500], fontSize: 14),
                          ),
                          Text(
                            _formatDuration(Duration(milliseconds: durationMs)),
                            style: TextStyle(color: Colors.grey[500], fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                const SizedBox(height: 20),
                // Icône état lecture
                Icon(
                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                  color: Colors.white,
                  size: 56,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

/// Affichage carte de contact
class _ContactCardDisplay extends StatelessWidget {
  final Map<String, dynamic> data;

  const _ContactCardDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String? ?? '';
    final phone = data['phone'] as String?;
    final email = data['email'] as String?;
    final photoPath = data['photoPath'] as String?;

    return Container(
      color: Colors.grey[900],
      padding: const EdgeInsets.all(32),
      child: Row(
        children: [
          // Photo
          CircleAvatar(
            radius: 80,
            backgroundColor: Colors.grey[800],
            backgroundImage: photoPath != null ? NetworkImage(photoPath) : null,
            child: photoPath == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 56, color: Colors.white70),
                  )
                : null,
          ),
          const SizedBox(width: 32),
          // Infos
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (phone != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.phone, color: Colors.white54, size: 24),
                      const SizedBox(width: 12),
                      Text(
                        phone,
                        style: const TextStyle(color: Colors.white70, fontSize: 20),
                      ),
                    ],
                  ),
                ],
                if (email != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.email, color: Colors.white54, size: 24),
                      const SizedBox(width: 12),
                      Text(
                        email,
                        style: const TextStyle(color: Colors.white70, fontSize: 18),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Affichage horloge (Always-On)
class _ClockDisplay extends StatefulWidget {
  const _ClockDisplay();

  @override
  State<_ClockDisplay> createState() => _ClockDisplayState();
}

class _ClockDisplayState extends State<_ClockDisplay> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    final weekdays = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final months = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
      'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
    ];

    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Heure
            Text(
              '$hour:$minute',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 120,
                fontWeight: FontWeight.w200,
                letterSpacing: 8,
              ),
            ),
            const SizedBox(height: 16),
            // Date
            Text(
              '${weekdays[_now.weekday - 1]} ${_now.day} ${months[_now.month - 1]}',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 24,
                fontWeight: FontWeight.w300,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Affichage programme (placeholder)
class _ScheduleDisplay extends StatelessWidget {
  final Map<String, dynamic> data;

  const _ScheduleDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[900],
      padding: const EdgeInsets.all(24),
      child: const Center(
        child: Text(
          'Programme à venir...',
          style: TextStyle(color: Colors.white54, fontSize: 24),
        ),
      ),
    );
  }
}

/// Affichage notes (placeholder)
class _NotesDisplay extends StatelessWidget {
  final Map<String, dynamic> data;

  const _NotesDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[900],
      padding: const EdgeInsets.all(24),
      child: const Center(
        child: Text(
          'Notes épinglées...',
          style: TextStyle(color: Colors.white54, fontSize: 24),
        ),
      ),
    );
  }
}

/// Affichage personnalisé
class _CustomDisplay extends StatelessWidget {
  final Map<String, dynamic> data;

  const _CustomDisplay({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Text(
          'Contenu personnalisé',
          style: TextStyle(color: Colors.white54, fontSize: 24),
        ),
      ),
    );
  }
}
