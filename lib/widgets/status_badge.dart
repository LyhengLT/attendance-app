import 'package:flutter/material.dart';
import '../core/constants.dart';

/// Small pill badge for attendance/leave/request statuses.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.bg,
    this.icon,
  });

  factory StatusBadge.attendance(String status) => switch (status) {
        'late' => const StatusBadge(
            label: 'Late', color: AppColors.amber, bg: AppColors.amberSoft, icon: Icons.timelapse),
        'absent' => const StatusBadge(
            label: 'Absent', color: AppColors.red, bg: AppColors.redSoft, icon: Icons.cancel_outlined),
        _ => const StatusBadge(
            label: 'On Time', color: AppColors.green, bg: AppColors.greenSoft, icon: Icons.check_circle),
      };

  factory StatusBadge.request(String status) => switch (status) {
        'approved' => const StatusBadge(
            label: 'Approved', color: AppColors.green, bg: AppColors.greenSoft, icon: Icons.verified),
        'rejected' => const StatusBadge(
            label: 'Rejected', color: AppColors.red, bg: AppColors.redSoft, icon: Icons.cancel),
        _ => const StatusBadge(
            label: 'Pending', color: AppColors.amber, bg: AppColors.amberSoft, icon: Icons.hourglass_top),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
        ],
      ),
    );
  }
}
