import 'package:everary/core/platform/platform.dart';

import 'package:permission_handler/permission_handler.dart';

import 'package:everary/core/utils/platform_utils.dart';

class AppPermissions {
  /// Demande la permission pour la Caméra
  static Future<bool> requestCameraPermission() async {
    if (isWeb()) return false;
    
    var status = await Permission.camera.status;
    if (status.isDenied || status.isLimited) {
      status = await Permission.camera.request();
    }
    return status.isGranted;
  }

  /// Demande les permissions pour le Bluetooth (Scan & Connect)
  static Future<bool> requestBluetoothPermissions() async {
    if (isWeb()) return false;

    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.bluetoothAdvertise,
      ].request();

      return statuses.values.every((status) => status.isGranted);
    }
    
    return true; // Desktop/Web
  }

  /// Demande la permission de Localisation (souvent liée au Bluetooth sur Android)
  static Future<bool> requestLocationPermission() async {
    if (isWeb()) return false;

    var status = await Permission.location.status;
    if (status.isDenied || status.isLimited) {
      status = await Permission.location.request();
    }
    return status.isGranted;
  }

  /// Demande la permission pour les Notifications
  static Future<bool> requestNotificationPermission() async {
    if (isWeb()) return false;

    var status = await Permission.notification.status;
    if (status.isDenied) {
      status = await Permission.notification.request();
    }
    return status.isGranted;
  }

  /// Demande la permission pour les Contacts
  static Future<bool> requestContactsPermission() async {
    if (isWeb()) return false;

    var status = await Permission.contacts.status;
    if (status.isDenied) {
      status = await Permission.contacts.request();
    }
    return status.isGranted;
  }
}
