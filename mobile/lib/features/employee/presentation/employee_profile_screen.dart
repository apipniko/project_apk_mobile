import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_status_badge.dart';
import '../../auth/presentation/auth_provider.dart';
import '../../auth/presentation/login_screen.dart';
import 'employee_provider.dart';
import 'attendance_permission_screen.dart';

class EmployeeProfileScreen extends StatelessWidget {
  const EmployeeProfileScreen({super.key});

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'BX';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  Future<void> _enrollFace(BuildContext context) async {
    final enrolled = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AttendancePermissionScreen(action: 'daftar')),
    );
    if (enrolled != true || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    await auth.refreshCurrentUser();
    if (!context.mounted) return;
    await context.read<EmployeeProvider>().loadDashboard();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pendaftaran wajah berhasil diperbarui.')),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari RAWAN?'),
        content: const Text('Sesi Anda akan diakhiri dan harus masuk kembali untuk menggunakan aplikasi.'),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')), TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Keluar', style: TextStyle(color: AppColors.statusDanger, fontWeight: FontWeight.w700)))],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().logout();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  String _formatFaceEnrolled(String? value) {
    if (value == null || value.isEmpty) return 'Belum terdaftar';
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return 'Terdaftar';
    return 'Terdaftar • ${DateFormat('d MMMM yyyy, HH:mm', 'id_ID').format(date)} WIB';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final dashboard = context.watch<EmployeeProvider>().dashboard;
    if (user == null) return const Center(child: Text('Profil pengguna tidak tersedia.'));

    final name = user.fullName;
    final accountStatus = user.status == 'ACTIVE' ? 'Aktif' : user.status == 'INACTIVE' ? 'Nonaktif' : 'Diundang';
    final schedule = dashboard?.schedule;
    final officeLocation = dashboard?.officeLocation;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        Text('Profil', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(children: [
          Row(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: AppColors.infoSurface, borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(_initials(name), style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w800))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), Text('${user.position} • ${user.employeeCode}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))])),
            RawanStatusBadge(label: accountStatus),
          ]),
          const SizedBox(height: 16),
          _ProfileRow(label: 'Email kerja', value: user.email),
          _ProfileRow(label: 'Departemen', value: user.department),
          _ProfileRow(label: 'Jabatan', value: user.position),
          _ProfileRow(label: 'Status kerja', value: accountStatus),
          _ProfileRow(label: 'NIP', value: user.employeeCode),
        ])),
        const SizedBox(height: 16),
        Text('Jadwal & lokasi kerja', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(children: [
          _ProfileRow(label: 'Nama shift', value: schedule?['name']?.toString() ?? '-'),
          _ProfileRow(label: 'Jam kerja', value: schedule == null ? '-' : '${schedule['startTime']}–${schedule['endTime']} WIB'),
          _ProfileRow(label: 'Lokasi presensi', value: officeLocation?['name']?.toString() ?? '-'),
        ])),
        const SizedBox(height: 16),
        Text('Pengaturan akun', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(children: [
          _ProfileRow(label: 'Aktivasi akun', value: accountStatus),
          _ProfileRow(label: 'Registrasi wajah', value: user.faceRegistered ? _formatFaceEnrolled(user.faceEnrolledAt) : 'Belum terdaftar'),
          ListTile(contentPadding: EdgeInsets.zero, title: const Text('Daftarkan / Perbarui Wajah', style: TextStyle(fontWeight: FontWeight.w700)), trailing: const Icon(Icons.chevron_right), onTap: () => _enrollFace(context)),
        ])),
        const SizedBox(height: 10),
        ListTile(tileColor: AppColors.surfaceWhite, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), leading: const Icon(Icons.logout, color: AppColors.statusDanger), title: const Text('Keluar', style: TextStyle(color: AppColors.statusDanger, fontWeight: FontWeight.w700)), trailing: const Icon(Icons.chevron_right), onTap: () => _logout(context)),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))), const SizedBox(width: 12), Flexible(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)))]));
}
