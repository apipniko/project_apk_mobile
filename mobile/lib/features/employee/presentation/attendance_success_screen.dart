import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_buttons.dart';
import 'employee_provider.dart';

class AttendanceSuccessScreen extends StatelessWidget {
  const AttendanceSuccessScreen({super.key, required this.action, required this.data});
  final String action;
  final Map<String, dynamic> data;

  String _time(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    return parsed == null ? '--:--' : DateFormat('HH:mm').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = data['checkInAt'];
    final checkOut = data['checkOutAt'];
    final status = data['status'] == 'LATE' ? 'Terlambat' : 'Tepat waktu';
    final duration = (data['workDurationMinutes'] as num?)?.toInt();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(width: 92, height: 92, decoration: const BoxDecoration(color: AppColors.statusSuccessSurface, shape: BoxShape.circle), child: const Icon(Icons.check, size: 58, color: AppColors.statusSuccess)),
              const SizedBox(height: 24),
              Text('Presensi $action berhasil', style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(action == 'pulang' ? 'Presensi pulang berhasil dicatat pada pukul ${_time(checkOut)}. Terima kasih atas kerja keras Anda hari ini.' : 'Presensi masuk berhasil dicatat pada pukul ${_time(checkIn)}. Selamat beraktivitas.', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, height: 1.45)),
              const SizedBox(height: 28),
              Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Rincian presensi', style: Theme.of(context).textTheme.titleMedium), Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: AppColors.statusSuccessSurface, borderRadius: BorderRadius.circular(AppRadius.chip)), child: Text(status, style: const TextStyle(color: AppColors.statusSuccess, fontSize: 10, fontWeight: FontWeight.w800)))]), const Divider(height: 24), _Detail(icon: Icons.calendar_today_outlined, label: 'Tanggal', value: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now())), const SizedBox(height: 14), _Detail(icon: Icons.access_time, label: action == 'pulang' ? 'Waktu pulang' : 'Waktu masuk', value: '${_time(action == 'pulang' ? checkOut : checkIn)} WIB'), const SizedBox(height: 14), _Detail(icon: Icons.location_on_outlined, label: 'Lokasi', value: 'Kantor Pusat, Jakarta'), if (action == 'pulang' && duration != null) ...[const SizedBox(height: 14), _Detail(icon: Icons.timer_outlined, label: 'Durasi kerja', value: '$duration menit')]])),
              const Spacer(),
              RawanPrimaryButton(
                label: 'Kembali ke beranda',
                onPressed: () async {
                  await context.read<EmployeeProvider>().loadDashboard();
                  if (context.mounted) {
                    Navigator.popUntil(context, (route) => route.isFirst);
                  }
                },
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: () {}, child: const Text('Bagikan bukti presensi')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: AppColors.primaryAction, size: 19)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)), const SizedBox(height: 2), Text(value, style: const TextStyle(fontWeight: FontWeight.w700))]))]);
}
