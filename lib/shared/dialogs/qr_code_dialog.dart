import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/app/startup/app_permissions.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

Future<T?> showQrCodeDialog<T>(
  BuildContext context,
  String title,
  String data, {
  String? imagePath,
}) {
  // Envoyer automatiquement le QR code à l'écran arrière (Xiaomi 18 Pro)
  if (isMobile() && RearDisplayService.instance.isAvailable) {
    RearDisplayService.instance.showQrCode(data, label: title);
  }

  return showAppDialog<T>(
    context: context,
    titleText: title,
    maxWidth: kMaxDialogWidth,
    content: QrCodeDialogContent(
      data: data,
      imagePath: imagePath,
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_close_upper,
        closeDialog: true,
        // Effacer l'écran arrière quand on ferme le dialog
        onPressed: (_) {
          if (isMobile() && RearDisplayService.instance.isAvailable) {
            RearDisplayService.instance.showClock();
          }
        },
      ),
    ],
  );
}

class QrCodeDialogContent extends StatefulWidget {
  final String data;
  final String? imagePath;

  const QrCodeDialogContent({super.key, required this.data, this.imagePath});

  @override
  State<QrCodeDialogContent> createState() => _QrCodeDialogContentState();
}

class _QrCodeDialogContentState extends State<QrCodeDialogContent> {
  bool _isGray = true;

  void _toggleBackground() {
    setState(() {
      _isGray = !_isGray;
    });
  }

  @override
  Widget build(BuildContext context) {
    final backgroundColor = _isGray ? Colors.grey[300]! : AppColors.white;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: AppSpacing.s5),
          Center(
            child: GestureDetector(
              onTap: _toggleBackground,
              child: QrImageView(
                data: widget.data,
                backgroundColor: backgroundColor,
                version: QrVersions.auto,
                size: 250,
                //embeddedImage: widget.imagePath != null ? FileImage(File(widget.imagePath!)) : null,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s5),
        ],
      ),
    );
  }
}

Future<Barcode?> showQrCodeScanner(BuildContext context) {
  return showAppDialog<Barcode?>(
    context: context,
    titleText: i18n().action_scan_qr_code,
    maxWidth: kMaxDialogWidth,
    content: const QrCodeScannerDialog(),
    buttons: [
      AppDialogButton(
        label: i18n().action_close_upper,
        closeDialog: true,
      ),
    ],
  );
}

class QrCodeScannerDialog extends StatefulWidget {
  const QrCodeScannerDialog({super.key});

  @override
  State<QrCodeScannerDialog> createState() => _QrCodeScannerDialogState();
}

class _QrCodeScannerDialogState extends State<QrCodeScannerDialog> {
  final MobileScannerController controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
  );

  PermissionStatus _cameraPermissionStatus = PermissionStatus.denied;

  @override
  void initState() {
    super.initState();
    AppPermissions.requestCameraPermission().then((value) {
      if (mounted) {
        setState(() {
          _cameraPermissionStatus = value ? PermissionStatus.granted : PermissionStatus.denied;
        });
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  // Gère la détection du code QR
  void _onDetect(BarcodeCapture capture) {
    final Barcode? barcode = capture.barcodes.firstOrNull;
    if (barcode != null && barcode.rawValue != null) {
      controller.stop();
      Navigator.of(context).pop(barcode);
    }
  }

  // Affiche le contenu principal (Scanner, Refus Permanent, ou Chargement)
  Widget _buildContent() {
    if (_cameraPermissionStatus.isGranted) {
      return MobileScanner(
        controller: controller,
        onDetect: _onDetect,
        overlayBuilder: (context, constraints) {
          const double scanArea = 250;
          return Center(
            child: Container(
              width: scanArea,
              height: scanArea,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.white, width: 3),
                borderRadius: BorderRadius.circular(AppRadius.r10),
              ),
            ),
          );
        },
      );
    } 
    else if (_cameraPermissionStatus.isPermanentlyDenied) {
      return _buildPermissionDeniedMessage();
    }
    else {
      return getLoadingWidget(Theme.of(context).primaryColor);
    }
  }

  // Message d'erreur pour permission refusée
  Widget _buildPermissionDeniedMessage() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.no_photography, size: 40, color: Colors.red),
        const SizedBox(height: AppSpacing.s15),
        const Text(
          "L'accès à la caméra est refusé. Pour scanner, veuillez l'activer dans les paramètres de votre appareil.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14),
        ),
        const SizedBox(height: AppSpacing.s15),
        ElevatedButton.icon(
          onPressed: openAppSettings,
          icon: const Icon(JwIcons.gear),
          label: const Text("Ouvrir les paramètres"),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r10),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Le contenu principal (Scanner ou Message d'Erreur)
              _buildContent(),

              // Bouton de Flash/Torche réactif avec state.torchState
              if (_cameraPermissionStatus.isGranted)
                Positioned(
                  bottom: 25,
                  child: IconButton(
                    color: AppColors.white,
                    iconSize: 30,
                    icon: ValueListenableBuilder<MobileScannerState>(
                      valueListenable: controller,
                      builder: (context, state, child) {
                        final bool isTorchOn = state.torchState == TorchState.on;
                        return Icon(
                          isTorchOn ? JwIcons.lightbulb__fill : JwIcons.lightbulb,
                          color: isTorchOn ? Colors.yellow : AppColors.white,
                        );
                      },
                    ),
                    onPressed: () => controller.toggleTorch(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
