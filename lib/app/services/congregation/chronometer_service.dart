import 'dart:async';

import 'package:flutter/foundation.dart';

class ChronometerService {
  // Singleton
  static final ChronometerService _instance = ChronometerService._internal();
  factory ChronometerService() => _instance;
  ChronometerService._internal();

  final Stopwatch stopwatch = Stopwatch();
  final List<String> laps = [];
  Timer? _timer;

  // Notifier pour indiquer si le widget flottant est actif
  final ValueNotifier<bool> isFloating = ValueNotifier<bool>(false);

  // Notifier pour la vignette flottante (mm:ss)
  final ValueNotifier<String> formattedTime = ValueNotifier<String>("00:00");

  // Notifier pour la page complète (hh:mm:ss.ms)
  final ValueNotifier<String> formattedTimeFull = ValueNotifier<String>("00:00:00.00");

  void startStop() {
    if (stopwatch.isRunning) {
      stopwatch.stop();
      _timer?.cancel();
    } else {
      stopwatch.start();
      // Un intervalle court (30 ms) permet d'avoir un affichage fluide des millisecondes
      _timer = Timer.periodic(const Duration(milliseconds: 30), (_) {
        formattedTime.value = formatTimeShort();
        formattedTimeFull.value = formatTimeFull();
      });
    }
  }

  void reset() {
    stopwatch.reset();
    laps.clear();
    formattedTime.value = "00:00";
    formattedTimeFull.value = "00:00:00.00";
  }

  void addLap() {
    if (stopwatch.isRunning) {
      laps.add(formatTimeFull());
    }
  }

  // Format court pour la vignette flottante (minutes : secondes)
  String formatTimeShort() {
    final duration = stopwatch.elapsed;
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

  // Format complet pour la page principale (heures : minutes : secondes . millisecondes)
  String formatTimeFull() {
    final duration = stopwatch.elapsed;
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    // Récupération des deux premiers chiffres des millisecondes (00 à 99)
    final milliseconds = twoDigits((duration.inMilliseconds.remainder(1000) / 10).truncate());
    
    return "$hours:$minutes:$seconds.$milliseconds";
  }
}
