
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/i18n/i18n.dart';

String formatNumber(num number, {String? format, String? localeCode}) {
  final locale = getSafeLocale(localeInput: localeCode);
  return DateFormat.y(locale).format(DateTime(number.toInt()));
}

String formatYear(num number, {Locale? localeCode}) {
  final locale = getSafeLocale(localeInput: localeCode);
  return DateFormat.y(locale).format(DateTime(number.toInt()));
}

String getSafeLocale({dynamic localeInput}) {
  String locale;

  if (localeInput != null) {
    locale = localeInput.toString();
  }
  else {
    final context = GlobalKeyService.mainPageKey.currentContext;
    locale = context != null ? Localizations.localeOf(context).toString() : 'en';
  }

  if (!DateFormat.localeExists(locale)) {
    final languageCode = locale.split('_').first;

    if (DateFormat.localeExists(languageCode)) {
      return languageCode;
    }
    return (languageCode == 'ay') ? 'es' : 'en';
  }

  return locale;
}

String formatDuration(double duration) {
  final String locale = getSafeLocale();
  int totalSeconds = duration.toInt();
  DateTime time = DateTime.utc(0, 1, 1).add(Duration(seconds: totalSeconds));

  int hours = totalSeconds ~/ 3600;

  String formatPattern = (hours > 0) ? 'H:mm:ss' : 'm:ss';

  final formatter = DateFormat(formatPattern, locale);
  return formatter.format(time);
}

int convertDateTimeToIntDate(DateTime dateTime) {
  String formatted = DateFormat('yyyyMMdd').format(dateTime);
  return int.parse(formatted);
}

int durationSecondsToTicks(double seconds) {
  return (seconds * 10000000).round();
}

String formatTick(int ticks) {
  // 1 tick = 100 ns → 10 000 000 ticks = 1 seconde
  double totalSeconds = ticks / 10000000;

  int hours = totalSeconds ~/ 3600;
  int minutes = (totalSeconds % 3600) ~/ 60;
  int seconds = totalSeconds % 60 ~/ 1;

  Duration duration = Duration(hours: hours, minutes: minutes, seconds: seconds);
  String formattedDuration = formatDuration(duration.inSeconds.toDouble());

  return formattedDuration;
}

String formatTs(double position, double duration) {
  DateTime referenceTime = DateTime(0, 0, 0);

  int positionSeconds = position.toInt();
  DateTime timePosition = referenceTime.add(Duration(seconds: positionSeconds));

  int totalSeconds = duration.toInt();
  DateTime timeDuration = referenceTime.add(Duration(seconds: totalSeconds));

  // Définir le format en fonction de la durée totale.
  String formatPattern = 'H:mm:ss';

  // Utiliser DateFormat pour localiser le format
  final locale = getSafeLocale();
  final formatter = DateFormat(formatPattern, locale);

  String formattedTime = '${formatter.format(timePosition)} - ${formatter.format(timeDuration)}';

  return formattedTime;
}

DateTime formatDateTime(String isoString) {
  // Convertir la chaîne ISO 8601 en objet DateTime
  DateTime dateTime = DateTime.parse(isoString).toLocal();
  return dateTime;
}

Duration parseDuration(String startTime) {
  // Vérifiez que la chaîne est au bon format
  final RegExp regExp = RegExp(r'(\d{2}):(\d{2}):(\d{2})\.(\d{3})');
  final match = regExp.firstMatch(startTime);

  if (match != null) {
    // Extraire les heures, minutes, secondes et millisecondes
    final int hours = int.parse(match.group(1)!);
    final int minutes = int.parse(match.group(2)!);
    final int seconds = int.parse(match.group(3)!);
    final int milliseconds = int.parse(match.group(4)!);

    // Retourner la durée en secondes et millisecondes
    return Duration(hours: hours, minutes: minutes, seconds: seconds, milliseconds: milliseconds);
  }

  // Si la chaîne ne correspond pas au format, retourner une durée nulle
  return Duration.zero;
}

String formatFileSize(int bytes, {String? localeCode}) {
  const int KB = 1024;
  const int MB = 1024 * KB;
  const int GB = 1024 * MB;
  const int TB = 1024 * GB;

  // Format '0' assure qu'il n'y a pas de virgule affichée
  const String integerFormat = '0';

  if (bytes < KB) {
    return i18n().label_units_storage_bytes(formatNumber(bytes, format: integerFormat, localeCode: localeCode));
  } else if (bytes < MB) {
    // .round() transforme 8.9 en 9 et 8.4 en 8
    final int roundedKb = (bytes / KB).round();
    return i18n().label_units_storage_kb(formatNumber(roundedKb, format: integerFormat, localeCode: localeCode));
  } else if (bytes < GB) {
    final int roundedMb = (bytes / MB).round();
    return i18n().label_units_storage_mb(formatNumber(roundedMb, format: integerFormat, localeCode: localeCode));
  } else if (bytes < TB) {
    final int roundedGb = (bytes / GB).round();
    return i18n().label_units_storage_gb(formatNumber(roundedGb, format: integerFormat, localeCode: localeCode));
  } else {
    final int roundedTb = (bytes / TB).round();
    return i18n().label_units_storage_tb(formatNumber(roundedTb, format: integerFormat, localeCode: localeCode));
  }
}

String formatFilesLength(int count) {
  if (count == 1) {
    return i18n().label_download_all_one_file;
  }
  else {
    return i18n().label_download_all_files(count);
  }
}

String timeAgo(DateTime dateTime, {DateTime? dateTimeCompare}) {
  final DateTime nowDateTime = dateTimeCompare ?? DateTime.now();
  final Duration diff = nowDateTime.difference(dateTime);

  // Nous utiliserons ce format pour les nombres entiers (ex: 5 minutes)
  const String integerFormat = '0';

  // Si futur
  if (diff.isNegative) return i18n().label_whats_new_multiple_seconds_ago;

  if (diff.inSeconds < 60) {
    return i18n().label_whats_new_multiple_seconds_ago;
  } else if (diff.inMinutes < 60) {
    final minutes = diff.inMinutes;
    if (minutes == 1) return i18n().label_whats_new_1_minute_ago;
    // Utilisation de formatNumber
    final String formattedMinutes = formatNumber(minutes, format: integerFormat);
    return i18n().label_whats_new_multiple_minutes_ago(formattedMinutes);
  } else if (diff.inHours < 24) {
    final hours = diff.inHours;
    if (hours == 1) return i18n().label_whats_new_1_hour_ago;
    // Utilisation de formatNumber
    final String formattedHours = formatNumber(hours, format: integerFormat);
    return i18n().label_whats_new_multiple_hours_ago(formattedHours);
  }
  // Si il y a moins de 60 jours, afficher le nombre de jours
  else if (diff.inDays < 60) {
    final days = diff.inDays;
    if (days == 0) return i18n().label_whats_new_today;
    if (days == 1) return i18n().label_whats_new_1_day_ago;
    // Utilisation de formatNumber
    final String formattedDays = formatNumber(days, format: integerFormat);
    return i18n().label_whats_new_multiple_days_ago(formattedDays);
  } else if (diff.inDays < 365) {
    final months = (diff.inDays / 30).floor();
    if (months == 1) return i18n().label_whats_new_1_month_ago;
    // Utilisation de formatNumber
    final String formattedMonths = formatNumber(months, format: integerFormat);
    return i18n().label_whats_new_multiple_months_ago(formattedMonths);
  } else {
    final years = (diff.inDays / 365).floor();
    if (years == 1) return i18n().label_whats_new_1_year_ago;
    // Utilisation de formatNumber
    final String formattedYears = formatNumber(years, format: integerFormat);
    return i18n().label_whats_new_multiple_year_ago(formattedYears);
  }
}
