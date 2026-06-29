/// A row from `attendance_logs`. Optionally joins the owner's profile.
class AttendanceLog {
  final String id;
  final String userId;
  final DateTime checkIn;
  final DateTime? checkOut;
  final String status; // on_time | late
  final String mode; // office | remote
  final String? location;
  final String? lateReason;
  final DateTime? breakStart; // non-null => currently on break
  final int breakSeconds; // accumulated break time
  final DateTime createdAt;

  final String? userName;
  final String? department;
  final String? avatarUrl;

  const AttendanceLog({
    required this.id,
    required this.userId,
    required this.checkIn,
    required this.checkOut,
    required this.status,
    required this.mode,
    required this.location,
    required this.lateReason,
    required this.breakStart,
    required this.breakSeconds,
    required this.createdAt,
    this.userName,
    this.department,
    this.avatarUrl,
  });

  bool get isLate => status == 'late';
  bool get isCheckedOut => checkOut != null;
  bool get isRemote => mode == 'remote';
  bool get onBreak => breakStart != null;

  /// Worked duration (excludes break time).
  Duration get worked {
    final end = checkOut ?? DateTime.now();
    return end.difference(checkIn) - Duration(seconds: breakSeconds);
  }

  factory AttendanceLog.fromMap(Map<String, dynamic> m) {
    final prof = m['profiles'];
    return AttendanceLog(
      id: m['id'] as String,
      userId: m['user_id'] as String,
      checkIn: DateTime.parse(m['check_in'] as String),
      checkOut: m['check_out'] == null ? null : DateTime.parse(m['check_out'] as String),
      status: (m['status'] ?? 'on_time') as String,
      mode: (m['mode'] ?? 'office') as String,
      location: m['location'] as String?,
      lateReason: m['late_reason'] as String?,
      breakStart: m['break_start'] == null ? null : DateTime.parse(m['break_start'] as String),
      breakSeconds: (m['break_seconds'] ?? 0) as int,
      createdAt: DateTime.parse(m['created_at'] as String),
      userName: prof is Map ? prof['full_name'] as String? : m['user_name'] as String?,
      department: prof is Map ? prof['department'] as String? : m['department'] as String?,
      avatarUrl: prof is Map ? prof['avatar_url'] as String? : m['avatar_url'] as String?,
    );
  }
}
