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

  factory RawanUser.fromJson(Map<String, dynamic> json) => RawanUser(
        id: json['id'] as String,
        employeeCode: json['employeeCode'] as String,
        fullName: json['fullName'] as String,
        email: json['email'] as String,
        role: json['role'] as String,
        department: json['department'] as String,
        position: json['position'] as String,
        status: json['status'] as String,
        faceRegistered: json['faceRegistered'] as bool? ?? false,
      );
}

class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken, required this.user});
  final String accessToken;
  final String refreshToken;
  final RawanUser user;
}
