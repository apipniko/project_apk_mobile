import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_hero_card.dart';
import '../../auth/presentation/auth_provider.dart';
import 'employee_provider.dart';
import 'attendance_permission_screen.dart';
import 'face_verification_screen.dart';

class EmployeeHomeScreen extends StatefulWidget {
  const EmployeeHomeScreen({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<EmployeeProvider>().loadDashboard();
    });
  }

  Future<void> _startAttendance(String action) async {
    final auth = context.read<AuthProvider>();
    var faceRegistered = auth.user?.faceRegistered == true;

    if (!faceRegistered) {
      final refreshed = await auth.refreshCurrentUser();
      if (!mounted) return;
      if (!refreshed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status pendaftaran wajah belum dapat diperiksa. Periksa koneksi lalu coba lagi.')),
        );
        return;
      }
      faceRegistered = auth.user?.faceRegistered == true;
    }

    if (!faceRegistered) {
      final shouldEnroll = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Wajah belum terdaftar'),
          content: const Text('Daftarkan wajah terlebih dahulu sebelum melakukan presensi.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Nanti')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Daftarkan')),
          ],
        ),
      );
      if (!mounted || shouldEnroll != true) return;

      final enrolled = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const FaceVerificationScreen(action: 'daftar')),
      );
      if (!mounted || enrolled != true) return;

      final refreshed = await auth.refreshCurrentUser();
      if (!mounted) return;
      if (!refreshed || auth.user?.faceRegistered != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pendaftaran wajah berhasil, tetapi statusnya belum dapat diperbarui. Tekan presensi lagi untuk mencoba kembali.')),
        );
        return;
      }
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AttendancePermissionScreen(action: action)),
    );
  }

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    final period = hour < 11 ? 'pagi' : hour < 15 ? 'siang' : 'sore';
    return 'Selamat $period, ${name.isEmpty ? 'Karyawan' : name}';
  }

  String _formatTime(dynamic value) {
    if (value == null) return '--:--';
    final date = DateTime.tryParse(value.toString())?.toLocal();
    return date == null ? '--:--' : DateFormat('HH:mm').format(date);
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'SEDANG_BEKERJA':
        return 'Sedang bekerja';
      case 'SUDAH_PULANG':
        return 'Shift selesai';
      default:
        return 'Belum presensi';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmployeeProvider>();
    final dashboard = provider.dashboard;

    if (provider.isLoading && dashboard == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primaryAction));
    }

    if (provider.errorMessage != null && dashboard == null) {
      return Center(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(provider.errorMessage!, textAlign: TextAlign.center), const SizedBox(height: 12), ElevatedButton(onPressed: provider.loadDashboard, child: const Text('Coba lagi'))])));
    }

    final data = dashboard!;

    final name = data.profile['fullName'] as String? ?? '';
    final hasCheckedIn = data.checkInAt != null;
    final hasCheckedOut = data.checkOutAt != null;

    return RefreshIndicator(
      color: AppColors.primaryAction,
      onRefresh: provider.loadDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          Text(_greeting(name), style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()), style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          RawanHeroCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Status hari ini',
                      style: TextStyle(color: AppColors.surfaceWhite.withValues(alpha: 0.75), fontSize: 12),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.statusSuccessSurface,
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: const Text(
                        'Aktif',
                        style: TextStyle(color: AppColors.statusSuccess, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _statusLabel(data.presenceStatus),
                  style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 21, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasCheckedIn ? 'MASUK' : 'JAM BERKUNJUNG',
                            style: TextStyle(color: AppColors.surfaceWhite.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(_formatTime(data.checkInAt), style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 20, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasCheckedOut ? 'PULANG' : 'STATUS',
                            style: TextStyle(color: AppColors.surfaceWhite.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasCheckedOut ? _formatTime(data.checkOutAt) : 'Hari ini',
                            style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!hasCheckedOut)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      child: InkWell(
                        onTap: () => _startAttendance(hasCheckedIn ? 'pulang' : 'masuk'),
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(hasCheckedIn ? Icons.logout : Icons.face_retouching_natural, color: AppColors.primaryDark, size: 18),
                              const SizedBox(width: 8),
                              Text(hasCheckedIn ? 'Presensi pulang' : 'Presensi masuk', style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Ringkasan bulan ini', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Row(children: [Expanded(child: _MetricCard(icon: Icons.calendar_today_outlined, value: data.monthlySummary['hadir']!, label: 'Hadir')), const SizedBox(width: 10), Expanded(child: _MetricCard(icon: Icons.schedule_outlined, value: data.monthlySummary['terlambat']!, label: 'Terlambat')), const SizedBox(width: 10), Expanded(child: _MetricCard(icon: Icons.beach_access_outlined, value: data.monthlySummary['izinCuti']!, label: 'Izin/Cuti'))]),
          const SizedBox(height: 18),
          Text('Jadwal hari ini', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                const Icon(Icons.work_outline, color: AppColors.primaryAction),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Jadwal Kerja', style: TextStyle(fontSize: 12)),
                      Text(
                        '${data.schedule?['startTime'] ?? '08:00'}–${data.schedule?['endTime'] ?? '17:00'} WIB',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        data.officeLocation?['name'] as String? ?? 'Kantor Pusat',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.icon, required this.value, required this.label});
  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(vertical: 16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(children: [Container(width: 38, height: 38, decoration: const BoxDecoration(color: AppColors.primaryAction, shape: BoxShape.circle), child: Icon(icon, color: AppColors.surfaceWhite, size: 18)), const SizedBox(height: 8), Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(fontSize: 11))]));
}
