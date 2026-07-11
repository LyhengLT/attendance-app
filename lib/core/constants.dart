import 'package:flutter/material.dart';

/// App-wide constants and business-logic config.
class AppConstants {
  // Business rule: checking in after 09:00 local time => "late".
  static const int lateHour = 9;
  static const int lateMinute = 0;

  // Table names (single source of truth).
  static const String tProfiles = 'profiles';
  static const String tAttendance = 'attendance_logs';
  static const String tRequests = 'requests';

  // Office geofence for "Verified" check-in.
  // EDIT these to your real office coordinates (right-click a spot in Google
  // Maps -> the numbers are lat, lng).
  // Currently: BELTEI International University, Street 360, BKK3, Phnom Penh.
  static const double officeLat = 11.547706;
  static const double officeLng = 104.916847;
  static const double officeRadiusMeters = 500; // within this = verified
}

/// "Attendance Pro" light design system — iOS-style, blue accent.
class AppColors {
  // Surfaces
  static const Color bg = Color(0xFFF6F7F9); // gray-50 app background
  static const Color surface = Color(0xFFFFFFFF); // white cards
  static const Color border = Color(0xFFEFF1F4); // gray-100 borders

  // Brand
  static const Color primary = Color(0xFF2563EB); // blue-600
  static const Color primarySoft = Color(0xFFEFF4FF); // blue-50

  // Text
  static const Color text = Color(0xFF0F172A); // gray-900
  static const Color textMuted = Color(0xFF94A3B8); // gray-400
  static const Color textSubtle = Color(0xFF64748B); // gray-500

  // Status palette
  static const Color green = Color(0xFF16A34A); // active / on time
  static const Color greenSoft = Color(0xFFE9F9EF);
  static const Color amber = Color(0xFFF59E0B); // late / overtime
  static const Color amberSoft = Color(0xFFFEF3E2);
  static const Color red = Color(0xFFEF4444); // checkout / absent
  static const Color redSoft = Color(0xFFFDECEC);
  static const Color purple = Color(0xFF9333EA); // break
  static const Color purpleSoft = Color(0xFFF5EDFE);
  static const Color indigo = Color(0xFF6366F1);
  static const Color indigoSoft = Color(0xFFEEF0FE);
  static const Color rose = Color(0xFFF43F5E);
  static const Color roseSoft = Color(0xFFFDEAEE);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFFE7F8F1);

  // Soft shadow used across cards
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF1E3A8A).withValues(alpha: 0.05),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ];
}

/// Common corner radii (Figma uses very round corners).
class R {
  static const double sm = 16;
  static const double md = 24;
  static const double lg = 32;
  static const double xl = 40;
}
