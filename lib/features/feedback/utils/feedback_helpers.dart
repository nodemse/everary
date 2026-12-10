import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';

// =============================================================================
// FORMATAGE
// =============================================================================

String formatRelativeDate(dynamic value) {
  if (value == null) return '';
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return '';

  final diff = DateTime.now().difference(date);
  if (diff.inSeconds < 60) return "à l'instant";
  if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
  if (diff.inDays < 7) return 'il y a ${diff.inDays} j';
  if (diff.inDays < 30) return 'il y a ${diff.inDays ~/ 7} sem';
  if (diff.inDays < 365) return 'il y a ${diff.inDays ~/ 30} mois';
  return formatFullDate(value);
}

String formatFullDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}:${two(date.minute)}';
}

String displayName(Map<String, dynamic> item) {
  final name = '${item['FirstName'] ?? ''} ${item['LastName'] ?? ''}'.trim();
  return name.isEmpty ? 'Utilisateur' : name;
}

String initialsOfName(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts[0][0];
  final second = parts.length > 1 ? parts[1][0] : '';
  return (first + second).toUpperCase();
}

IconData osIcon(String? os) {
  final o = (os ?? '').toLowerCase();
  if (o.contains('android')) return Icons.android;
  if (o.contains('ios')) return Icons.phone_iphone;
  if (o.contains('windows')) return Icons.window;
  if (o.contains('macos')) return Icons.laptop_mac;
  if (o.contains('linux')) return Icons.computer;
  return Icons.devices;
}

int asInt(dynamic v) => v is num ? v.toInt() : 0;

DateTime asDate(dynamic v) =>
    DateTime.tryParse(v?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);

// =============================================================================
// THÈME (même DA que le reste de l'app : cartes carrées, fond sombre #292929)
// =============================================================================

bool isDarkMode(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

Color feedbackCardColor(BuildContext context) =>
    isDarkMode(context) ? AppColors.grey292929 : AppColors.white;

Color feedbackBackgroundColor(BuildContext context) =>
    isDarkMode(context) ? AppColors.grey111111 : Colors.grey.shade100;

Color feedbackIconColor(BuildContext context) =>
    isDarkMode(context) ? AppColors.white : AppColors.grey111111;
