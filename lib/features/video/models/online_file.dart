

/// Fichier vidéo disponible en streaming (une résolution).
class OnlineFile {
  final String label;
  final String url;
  final String? title;
  final double? duration;
  final double? bitrateMbps; // débit du fichier (Mbit/s) si l'API le fournit

  const OnlineFile(this.label, this.url, {this.title, this.duration, this.bitrateMbps});

  int get height => int.tryParse(label.replaceAll('p', '')) ?? 0;

  /// Débit nécessaire pour lire ce fichier sans coupure (Mbit/s).
  /// Valeur de l'API si dispo, sinon estimation d'après la hauteur.
  double get requiredMbps {
    if (bitrateMbps != null && bitrateMbps! > 0) return bitrateMbps!;
    final int h = height;
    if (h <= 0) return 0.1; // audio
    if (h <= 240) return 0.5;
    if (h <= 360) return 0.9;
    if (h <= 480) return 1.6;
    if (h <= 720) return 3.2;
    return 6.0;
  }
}
