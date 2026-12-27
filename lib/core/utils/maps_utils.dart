import 'package:url_launcher/url_launcher.dart';

/// Itinéraire vers une adresse ou « latitude,longitude » dans l'application de cartes.
Future<void> openDirections(String destination) => launchUrl(
  Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': destination}),
  mode: LaunchMode.externalApplication,
);
