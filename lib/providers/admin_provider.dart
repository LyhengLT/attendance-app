import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import '../models/attendance_log.dart';
import '../models/request.dart';
import '../models/profile.dart';
import 'auth_provider.dart';

/// ----- Employee directory (all profiles) -----
final allProfilesProvider = StreamProvider<List<Profile>>((ref) {
  final client = ref.watch(supabaseProvider);
  return client
      .from(AppConstants.tProfiles)
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(Profile.fromMap).toList());
});

/// ----- All attendance (admin), realtime, enriched with profile names -----
final allAttendanceProvider = StreamProvider<List<AttendanceLog>>((ref) {
  final client = ref.watch(supabaseProvider);
  final byId = {for (final p in ref.watch(allProfilesProvider).valueOrNull ?? const []) p.id: p};
  return client
      .from(AppConstants.tAttendance)
      .stream(primaryKey: ['id'])
      .order('check_in', ascending: false)
      .map((rows) => rows.map((r) {
            final p = byId[r['user_id']];
            return AttendanceLog.fromMap({
              ...r,
              'user_name': p?.fullName,
              'department': p?.department,
              'avatar_url': p?.avatarUrl,
            });
          }).toList());
});

/// ----- All requests (admin), realtime -----
final allRequestsProvider = StreamProvider<List<RequestModel>>((ref) {
  final client = ref.watch(supabaseProvider);
  final byId = {for (final p in ref.watch(allProfilesProvider).valueOrNull ?? const []) p.id: p};
  return client
      .from(AppConstants.tRequests)
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map((r) {
            final p = byId[r['user_id']];
            return RequestModel.fromMap({
              ...r,
              'user_name': p?.fullName,
              'department': p?.department,
              'avatar_url': p?.avatarUrl,
            });
          }).toList());
});

enum EmployeeStatus { active, late, remote, onLeave, absent }

class EmployeeStatusRow {
  final Profile profile;
  final EmployeeStatus status;
  final DateTime? since;
  const EmployeeStatusRow(this.profile, this.status, this.since);

  String get label => switch (status) {
        EmployeeStatus.active => 'Active',
        EmployeeStatus.late => 'Late',
        EmployeeStatus.remote => 'Remote',
        EmployeeStatus.onLeave => 'On Leave',
        EmployeeStatus.absent => 'Absent',
      };
}

/// Per-employee status for today.
final employeeStatusProvider = Provider<List<EmployeeStatusRow>>((ref) {
  final profiles = ref.watch(allProfilesProvider).valueOrNull ?? const [];
  final logs = ref.watch(allAttendanceProvider).valueOrNull ?? const [];
  final requests = ref.watch(allRequestsProvider).valueOrNull ?? const [];
  final now = DateTime.now();
  bool sameDay(DateTime a) => a.year == now.year && a.month == now.month && a.day == now.day;

  final todayByUser = <String, AttendanceLog>{};
  for (final l in logs) {
    if (sameDay(l.checkIn)) todayByUser.putIfAbsent(l.userId, () => l);
  }
  bool onLeave(String uid) => requests.any((r) =>
      r.userId == uid &&
      r.status == 'approved' &&
      (r.type == 'annual' || r.type == 'sick') &&
      r.startDate != null &&
      r.endDate != null &&
      !r.startDate!.isAfter(now) &&
      !r.endDate!.isBefore(DateTime(now.year, now.month, now.day)));

  return profiles.where((p) => p.role == 'employee').map((p) {
    if (onLeave(p.id)) return EmployeeStatusRow(p, EmployeeStatus.onLeave, null);
    final log = todayByUser[p.id];
    if (log == null) return EmployeeStatusRow(p, EmployeeStatus.absent, null);
    if (log.isRemote && log.checkOut == null) return EmployeeStatusRow(p, EmployeeStatus.remote, log.checkIn);
    if (log.isLate) return EmployeeStatusRow(p, EmployeeStatus.late, log.checkIn);
    return EmployeeStatusRow(p, EmployeeStatus.active, log.checkIn);
  }).toList();
});

class AdminSummary {
  final int totalEmployees, present, late, onLeave, pending;
  const AdminSummary(this.totalEmployees, this.present, this.late, this.onLeave, this.pending);
}

final adminSummaryProvider = Provider<AdminSummary>((ref) {
  final rows = ref.watch(employeeStatusProvider);
  final pending = (ref.watch(allRequestsProvider).valueOrNull ?? const []).where((r) => r.isPending).length;
  final total = rows.length;
  final present = rows
      .where((r) => r.status == EmployeeStatus.active || r.status == EmployeeStatus.remote || r.status == EmployeeStatus.late)
      .length;
  final late = rows.where((r) => r.status == EmployeeStatus.late).length;
  final onLeave = rows.where((r) => r.status == EmployeeStatus.onLeave).length;
  return AdminSummary(total, present, late, onLeave, pending);
});

class DayCount {
  final DateTime day;
  final int onTime, late;
  const DayCount(this.day, this.onTime, this.late);
  int get total => onTime + late;
}

/// Attendance counts for the past 7 days (for charts).
final weeklyTrendProvider = Provider<List<DayCount>>((ref) {
  final logs = ref.watch(allAttendanceProvider).valueOrNull ?? const [];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return List.generate(7, (i) {
    final day = today.subtract(Duration(days: 6 - i));
    final dayLogs = logs.where((l) =>
        l.checkIn.year == day.year && l.checkIn.month == day.month && l.checkIn.day == day.day);
    return DayCount(day, dayLogs.where((l) => !l.isLate).length, dayLogs.where((l) => l.isLate).length);
  });
});

/// Operational efficiency = on-time share of this week's check-ins.
final efficiencyProvider = Provider<double>((ref) {
  final trend = ref.watch(weeklyTrendProvider);
  final total = trend.fold<int>(0, (a, d) => a + d.total);
  final onTime = trend.fold<int>(0, (a, d) => a + d.onTime);
  if (total == 0) return 0;
  return onTime / total * 100;
});

/// Admin manual override actions.
class AdminAttendanceController {
  AdminAttendanceController(this._client);
  final SupabaseClient _client;

  Future<void> manualCheckIn(String userId, {String mode = 'office'}) async {
    await _client.from(AppConstants.tAttendance).insert({
      'user_id': userId,
      'check_in': DateTime.now().toIso8601String(),
      'status': 'on_time',
      'mode': mode,
      'location': 'Manual admin override',
    });
  }

  Future<void> manualCheckOut(String logId) async {
    await _client
        .from(AppConstants.tAttendance)
        .update({'check_out': DateTime.now().toIso8601String()}).eq('id', logId);
  }
}

final adminAttendanceControllerProvider =
    Provider<AdminAttendanceController>((ref) => AdminAttendanceController(ref.watch(supabaseProvider)));
