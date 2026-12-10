class RawanUser {
  const RawanUser({
    required this.id,
    required this.employeeCode,
    required this.fullName,
    required this.email,
    required this.role,
    required this.department,
    required this.position,
    required this.status,
    required this.faceRegistered,
    required this.faceEnrolledAt,
  });

  final String id;
  final String employeeCode;
  final String fullName;
  final String email;
  final String role;
  final String department;
  final String position;
  final String status;
  final bool faceRegistered;
  final String? faceEnrolledAt;

  factory RawanUser.fromJson(Map<String, dynamic> json) => RawanUser(
        id: json['id']?.toString() ?? '',
        employeeCode: json['employeeCode']?.toString() ?? '',
        fullName: json['fullName']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        role: (json['role']?.toString() ?? 'KARYAWAN').trim().toUpperCase(),
        department: json['department']?.toString() ?? '',
        position: json['position']?.toString() ?? '',
        status: json['status']?.toString() ?? 'ACTIVE',
        faceRegistered: json['faceRegistered'] == true,
        faceEnrolledAt: json['faceEnrolledAt']?.toString(),
      );
}

class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken, required this.user});
  final String accessToken;
  final String refreshToken;
  final RawanUser user;
}
