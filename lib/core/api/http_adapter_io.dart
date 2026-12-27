import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:native_dio_adapter/native_dio_adapter.dart';

import 'package:everary/core/logging/app_logger.dart';

/// Pile réseau native (Cronet sur Android, NSURLSession sur iOS/macOS) : HTTP/2, HTTP/3,
/// meilleure gestion du réseau. Windows/Linux ne sont pas supportés : adaptateur Dio par défaut.
HttpClientAdapter createHttpAdapter() {
  if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
    try {
      return NativeAdapter();
    } catch (e) {
      AppLogger.logger.w('NativeAdapter indisponible, adaptateur par défaut : $e');
    }
  }
  if (Platform.isWindows || Platform.isLinux) {
    // HTTP/2 (multiplexage) pour toutes les requêtes API ; repli automatique en HTTP/1.1 si le serveur ne le supporte pas.
    return Http2Adapter(ConnectionManager(idleTimeout: const Duration(seconds: 30)));
  }
  return HttpClientAdapter();
}
