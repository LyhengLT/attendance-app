import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants.dart';
import '../models/attendance_log.dart';
import 'auth_provider.dart';
import 'request_provider.dart';

/// The current user's OPEN attendance log (checked in, not out), realtime.
final activeAttendanceProvider = StreamProvider<AttendanceLog?>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(null);
  final client = ref.watch(supabaseProvider);

  return client
      .from(AppConstants.tAttendance)
      .stream(primaryKey: ['id'])
      .eq('user_id', session.user.id)
      .order('check_in')
      .map((rows) {
        final open = rows.where((r) => r['check_out'] == null).map(AttendanceLog.fromMap).toList();
        return open.isEmpty ? null : open.last;
      });
});

/// The current user's full attendance history (most recent first), realtime.
final attendanceHistoryProvider = StreamProvider<List<AttendanceLog>>((ref) {
  final session = ref.watch(sessionProvider);
  if (session == null) return Stream.value(const []);
  final client = ref.watch(supabaseProvider);

  return client
      .from(AppConstants.tAttendance)
      .stream(primaryKey: ['id'])
      .eq('user_id', session.user.id)
      .order('check_in', ascending: false)
      .map((rows) => rows.map(AttendanceLog.fromMap).toList());
});

class AttendanceController {
  AttendanceController(this._ref);
  final Ref _ref;
  SupabaseClient get _client => _ref.read(supabaseProvider);

  /// Business rule: after 09:00 local time => 'late'.
  static String statusForNow([DateTime? now]) {
    final t = now ?? DateTime.now();
    final threshold = DateTime(t.year, t.month, t.day, AppConstants.lateHour, AppConstants.lateMinute);
    return t.isAfter(threshold) ? 'late' : 'on_time';
  }

  static bool get isLateNow => statusForNow() == 'late';

  /// Check in as office/remote. [lateReason] required if late.
  Future<void> checkIn({required String mode, String? lateReason, String? location}) async {
    final uid = _client.auth.currentUser!.id;
    if (await _ref.read(requestControllerProvider).hasApprovedLeaveToday(uid)) {
      throw 'You are on approved leave today — check-in is disabled.';
    }
    final status = statusForNow();
    await _client.from(AppConstants.tAttendance).insert({
      'user_id': uid,
      'check_in': DateTime.now().toIso8601String(),
      'status': status,
      'mode': mode,
      'location': location,
      'late_reason': status == 'late' ? lateReason : null,
    });
  }

  Future<void> checkOut(AttendanceLog log) async {
    // Fold any in-progress break into break_seconds before closing.
    var seconds = log.breakSeconds;
    if (log.breakStart != null) {
      seconds += DateTime.now().difference(log.breakStart!).inSeconds;
    }
    await _client.from(AppConstants.tAttendance).update({
      'check_out': DateTime.now().toIso8601String(),
      'break_start': null,
      'break_seconds': seconds,
    }).eq('id', log.id);
  }

  Future<void> startBreak(String logId) async {
    await _client
        .from(AppConstants.tAttendance)
        .update({'break_start': DateTime.now().toIso8601String()}).eq('id', logId);
  }

  Future<void> endBreak(AttendanceLog log) async {
    final extra = log.breakStart == null ? 0 : DateTime.now().difference(log.breakStart!).inSeconds;
    await _client.from(AppConstants.tAttendance).update({
      'break_start': null,
      'break_seconds': log.breakSeconds + extra,
    }).eq('id', log.id);
  }
}

final attendanceControllerProvider = Provider<AttendanceController>((ref) => AttendanceController(ref));
