/// Support de l'écran arrière pour Xiaomi 18 Pro
///
/// Ce module permet d'afficher du contenu sur l'écran arrière du téléphone :
/// - QR codes
/// - Images
/// - Contrôles média
/// - Cartes de contact
/// - Horloge (Always-On Display)
///
/// ## Utilisation rapide
///
/// ```dart
/// // Initialiser le service au démarrage
/// await RearDisplayService.instance.initialize();
///
/// // Envoyer un QR code
/// await context.sendQrToRear('https://jw.org', label: 'Site JW');
///
/// // Ou utiliser un bouton
/// SendQrToRearButton(data: 'https://jw.org', label: 'JW.ORG')
/// ```
/// Support de l'écran arrière pour téléphones Xiaomi avec écran arrière
/// (Xiaomi 17 Pro, 18 Pro, 18 Pro Max, etc.)
///
/// ## Utilisation
/// ```dart
/// import 'package:everary/features/rear_display/rear_display.dart';
///
/// // Envoyer un QR code
/// await context.sendQrToRear('https://jw.org', label: 'JW.ORG');
///
/// // Ou utiliser un bouton
/// SendQrToRearButton(data: 'https://jw.org', label: 'JW.ORG')
/// ```

export 'package:everary/app/services/system/rear_display_service.dart';
export 'rear_display_screen.dart';
export 'rear_display_button.dart';
export 'rear_display_app.dart';
