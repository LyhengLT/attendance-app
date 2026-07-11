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

  // Personal information
  final String? gender;
  final DateTime? dateOfBirth;
  final String? address;
  final String? bio;

  // Employment
  final String? employmentType; // Full-time | Part-time | Contract | Intern
  final String? workLocation;
  final String? manager;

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
    this.gender,
    this.dateOfBirth,
    this.address,
    this.bio,
    this.employmentType,
    this.workLocation,
    this.manager,
  });

  bool get isAdmin => role == 'admin';

  /// Short, stable employee id derived from the auth uuid, e.g. EMP-9A3F2C.
  String get employeeId => 'EMP-${id.replaceAll('-', '').substring(0, 6).toUpperCase()}';

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (fullName.trim().isEmpty) return email.isNotEmpty ? email.substring(0, 1).toUpperCase() : '?';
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
        gender: m['gender'] as String?,
        dateOfBirth: m['date_of_birth'] != null ? DateTime.tryParse(m['date_of_birth'] as String) : null,
        address: m['address'] as String?,
        bio: m['bio'] as String?,
        employmentType: m['employment_type'] as String?,
        workLocation: m['work_location'] as String?,
        manager: m['manager'] as String?,
      );
}
