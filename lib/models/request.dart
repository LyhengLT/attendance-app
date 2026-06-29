/// A row from `requests` — covers all Request Hub types.
class RequestModel {
  final String id;
  final String userId;
  final String type; // overtime | correction | remote | annual | sick
  final String? title; // short label e.g. "2 Hours" or "Jul 15 - Jul 22"
  final String? details;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status; // pending | approved | rejected
  final String? adminNote;
  final DateTime createdAt;

  final String? userName;
  final String? department;
  final String? avatarUrl;

  const RequestModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.details,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.adminNote,
    required this.createdAt,
    this.userName,
    this.department,
    this.avatarUrl,
  });

  bool get isPending => status == 'pending';

  String get typeLabel => switch (type) {
        'overtime' => 'Overtime',
        'correction' => 'Correction',
        'remote' => 'Work Remote',
        'annual' => 'Annual Leave',
        'sick' => 'Sick Leave',
        _ => type,
      };

  factory RequestModel.fromMap(Map<String, dynamic> m) {
    final prof = m['profiles'];
    return RequestModel(
      id: m['id'] as String,
      userId: m['user_id'] as String,
      type: m['type'] as String,
      title: m['title'] as String?,
      details: m['details'] as String?,
      startDate: m['start_date'] == null ? null : DateTime.parse(m['start_date'] as String),
      endDate: m['end_date'] == null ? null : DateTime.parse(m['end_date'] as String),
      status: (m['status'] ?? 'pending') as String,
      adminNote: m['admin_note'] as String?,
      createdAt: DateTime.parse(m['created_at'] as String),
      userName: prof is Map ? prof['full_name'] as String? : m['user_name'] as String?,
      department: prof is Map ? prof['department'] as String? : m['department'] as String?,
      avatarUrl: prof is Map ? prof['avatar_url'] as String? : m['avatar_url'] as String?,
    );
  }
}
