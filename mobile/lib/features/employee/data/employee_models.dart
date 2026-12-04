class EmployeeDashboard {
  const EmployeeDashboard({
    required this.presenceStatus,
    required this.checkInAt,
    required this.checkOutAt,
    required this.monthlySummary,
    required this.schedule,
    required this.officeLocation,
    required this.profile,
  });

  final String presenceStatus;
  final String? checkInAt;
  final String? checkOutAt;
  final Map<String, int> monthlySummary;
  final Map<String, dynamic>? schedule;
  final Map<String, dynamic>? officeLocation;
  final Map<String, dynamic> profile;

  factory EmployeeDashboard.fromJson(Map<String, dynamic> json) => EmployeeDashboard(
        presenceStatus: json['presenceStatus'] as String? ?? 'BELUM_MASUK',
        checkInAt: json['checkInAt'] as String?,
        checkOutAt: json['checkOutAt'] as String?,
        monthlySummary: {
          'hadir': (json['monthlySummary']?['hadir'] as num?)?.toInt() ?? 0,
          'terlambat': (json['monthlySummary']?['terlambat'] as num?)?.toInt() ?? 0,
          'izinCuti': (json['monthlySummary']?['izinCuti'] as num?)?.toInt() ?? 0,
        },
        schedule: json['schedule'] as Map<String, dynamic>?,
        officeLocation: json['officeLocation'] as Map<String, dynamic>?,
        profile: json['profile'] as Map<String, dynamic>? ?? const {},
      );
}
