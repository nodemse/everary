import 'package:material_ui/material_ui.dart';
import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/i18n/i18n.dart';

/// Bouton pour envoyer du contenu à l'écran arrière
///
/// Affiche une icône d'écran arrière et envoie le contenu configuré
/// quand l'utilisateur appuie dessus (geste similaire au 3-finger swipe de HyperOS)
class RearDisplayButton extends StatelessWidget {
  /// Contenu à envoyer à l'écran arrière
  final RearDisplayContent content;

  /// Icône personnalisée (par défaut: icône d'écran)
  final IconData? icon;

  /// Tooltip affiché au survol
  final String? tooltip;

  /// Callback après envoi réussi
  final VoidCallback? onSent;

  /// Taille de l'icône
  final double iconSize;

  /// Couleur de l'icône
  final Color? iconColor;

  const RearDisplayButton({
    super.key,
    required this.content,
    this.icon,
    this.tooltip,
    this.onSent,
    this.iconSize = 24,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final service = RearDisplayService.instance;

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        // Masquer si pas d'écran arrière disponible
        if (!service.isAvailable) {
          return const SizedBox.shrink();
        }

        return IconButton(
          icon: Icon(
            icon ?? Icons.screen_share_outlined,
            size: iconSize,
            color: iconColor ?? Theme.of(context).colorScheme.primary,
          ),
          tooltip: tooltip ?? i18n().rear_display_tooltip,
          onPressed: () async {
            final success = await service.showContent(content);
            if (success && onSent != null) {
              onSent!();
            }
            if (success && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(i18n().rear_display_sent),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
        );
      },
    );
  }
}

/// Widget pour envoyer un QR Code à l'écran arrière
class SendQrToRearButton extends StatelessWidget {
  final String data;
  final String? label;
  final IconData? icon;
  final String? tooltip;
  final double iconSize;

  const SendQrToRearButton({
    super.key,
    required this.data,
    this.label,
    this.icon,
    this.tooltip,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return RearDisplayButton(
      content: RearDisplayContent.qrCode(data: data, label: label),
      icon: icon ?? Icons.qr_code,
      tooltip: tooltip ?? 'QR Code sur l\'écran arrière',
      iconSize: iconSize,
    );
  }
}

/// Widget pour envoyer une image à l'écran arrière
class SendImageToRearButton extends StatelessWidget {
  final String imagePath;
  final IconData? icon;
  final String? tooltip;
  final double iconSize;

  const SendImageToRearButton({
    super.key,
    required this.imagePath,
    this.icon,
    this.tooltip,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return RearDisplayButton(
      content: RearDisplayContent.image(imagePath: imagePath),
      icon: icon ?? Icons.image,
      tooltip: tooltip ?? 'Image sur l\'écran arrière',
      iconSize: iconSize,
    );
  }
}

/// Widget pour envoyer un contact à l'écran arrière
class SendContactToRearButton extends StatelessWidget {
  final String name;
  final String? phone;
  final String? email;
  final String? photoPath;
  final IconData? icon;
  final String? tooltip;
  final double iconSize;

  const SendContactToRearButton({
    super.key,
    required this.name,
    this.phone,
    this.email,
    this.photoPath,
    this.icon,
    this.tooltip,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return RearDisplayButton(
      content: RearDisplayContent.contactCard(
        name: name,
        phone: phone,
        email: email,
        photoPath: photoPath,
      ),
      icon: icon ?? Icons.contact_page,
      tooltip: tooltip ?? 'Contact sur l\'écran arrière',
      iconSize: iconSize,
    );
  }
}

/// Extension pour ajouter facilement l'envoi à l'écran arrière
extension RearDisplayActions on BuildContext {
  /// Envoie un QR code à l'écran arrière
  Future<bool> sendQrToRear(String data, {String? label}) {
    return RearDisplayService.instance.showQrCode(data, label: label);
  }

  /// Envoie une image à l'écran arrière
  Future<bool> sendImageToRear(String imagePath) {
    return RearDisplayService.instance.showImage(imagePath);
  }

  /// Envoie les contrôles média à l'écran arrière
  Future<bool> sendMediaToRear({
    required String title,
    String? artist,
    String? albumArt,
    bool isPlaying = false,
    Duration? position,
    Duration? duration,
  }) {
    return RearDisplayService.instance.showMediaControls(
      title: title,
      artist: artist,
      albumArt: albumArt,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
    );
  }

  /// Envoie un contact à l'écran arrière
  Future<bool> sendContactToRear({
    required String name,
    String? phone,
    String? email,
    String? photoPath,
  }) {
    return RearDisplayService.instance.showContactCard(
      name: name,
      phone: phone,
      email: email,
      photoPath: photoPath,
    );
  }

  /// Affiche l'horloge sur l'écran arrière
  Future<bool> showClockOnRear() {
    return RearDisplayService.instance.showClock();
  }

  /// Efface l'écran arrière
  Future<bool> clearRearDisplay() {
    return RearDisplayService.instance.clear();
  }
}
