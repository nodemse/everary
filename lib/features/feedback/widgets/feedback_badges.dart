import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/features/feedback/models/feedback_info.dart';
import 'package:everary/features/feedback/utils/feedback_helpers.dart';

// =============================================================================
// PETITS WIDGETS
// =============================================================================

class FeedbackBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final double fontSize;
  final VoidCallback? onTap;

  const FeedbackBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.fontSize = 9,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s6, vertical: AppSpacing.s2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadius.r4),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 3, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return GestureDetector(onTap: onTap, child: badge);
  }
}

class StatusBadge extends StatelessWidget {
  final String? status;
  final double fontSize;
  final VoidCallback? onTap;

  const StatusBadge({super.key, required this.status, this.fontSize = 9, this.onTap});

  @override
  Widget build(BuildContext context) {
    final info = statusInfo(status);
    return FeedbackBadge(
      label: info.label.toUpperCase(),
      color: info.color,
      icon: info.icon,
      fontSize: fontSize,
      onTap: onTap,
    );
  }
}

class PriorityBadge extends StatelessWidget {
  final String? priority;
  final double fontSize;

  const PriorityBadge({super.key, required this.priority, this.fontSize = 9});

  @override
  Widget build(BuildContext context) {
    final info = priorityInfo(priority);
    return FeedbackBadge(
      label: info.label.toUpperCase(),
      color: info.color,
      icon: info.icon,
      fontSize: fontSize,
    );
  }
}

class AdminBadge extends StatelessWidget {
  final double fontSize;

  const AdminBadge({super.key, this.fontSize = 8});

  @override
  Widget build(BuildContext context) {
    return FeedbackBadge(
      label: 'ADMIN',
      color: Colors.amber.shade800,
      icon: Icons.shield,
      fontSize: fontSize,
    );
  }
}

class FeedbackAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final bool isAdmin;

  const FeedbackAvatar({super.key, required this.name, this.radius = 18, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: isAdmin ? Colors.amber : Colors.grey[300],
      child: Text(
        initialsOfName(name),
        style: TextStyle(
          fontSize: radius * 0.7,
          fontWeight: FontWeight.bold,
          color: AppColors.grey111111,
        ),
      ),
    );
  }
}
