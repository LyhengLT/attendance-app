/// A user profile row from the `profiles` table.
class Profile {
  final String id;
  final String fullName;
  final String email;
  final String role; // employee | admin
  final String? department;
  final String? position;
  final String? phone;
  final String? avatarUrl;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.department,
    required this.position,
    required this.phone,
    required this.avatarUrl,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (fullName.trim().isEmpty) return email.substring(0, 1).toUpperCase();
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        fullName: (m['full_name'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        role: (m['role'] ?? 'employee') as String,
        department: m['department'] as String?,
        position: m['position'] as String?,
        phone: m['phone'] as String?,
        avatarUrl: m['avatar_url'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
