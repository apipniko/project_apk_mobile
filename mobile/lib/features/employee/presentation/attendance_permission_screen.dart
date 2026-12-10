import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_buttons.dart';
import 'face_verification_screen.dart';

class AttendancePermissionScreen extends StatefulWidget {
  const AttendancePermissionScreen({super.key, required this.action});
  final String action;

  @override
  State<AttendancePermissionScreen> createState() => _AttendancePermissionScreenState();
}

class _AttendancePermissionScreenState extends State<AttendancePermissionScreen> {
  bool _checking = false;

  Future<void> _requestPermissions() async {
    setState(() => _checking = true);
    await [Permission.camera, Permission.locationWhenInUse].request();
    if (!mounted) return;

    final camera = await Permission.camera.status;
    final location = await Permission.locationWhenInUse.status;
    setState(() => _checking = false);

    if (camera.isGranted && location.isGranted) {
      final serviceStatus = await Geolocator.isLocationServiceEnabled();
      if (serviceStatus) {
        if (!mounted) return;
        await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FaceVerificationScreen(action: widget.action)));
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aktifkan layanan lokasi untuk melanjutkan.')));
      }
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aktifkan izin kamera dan lokasi untuk melanjutkan.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Persiapan presensi'), leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context))),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 24),
                Container(width: 84, height: 84, decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.tune_rounded, size: 38, color: AppColors.primaryDark)),
                const SizedBox(height: 24),
                const Text('Akses kamera dan lokasi diperlukan', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                const Text('Aktifkan kedua akses di pengaturan perangkat sebelum melanjutkan presensi.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.5)),
                const SizedBox(height: 24),
                _PermissionCard(icon: Icons.camera_alt_outlined, title: 'Kamera untuk verifikasi wajah', message: 'Membantu memastikan wajah Anda cocok untuk melakukan presensi.'),
                const SizedBox(height: 12),
                _PermissionCard(icon: Icons.location_on_outlined, title: 'Lokasi untuk area kantor', message: 'Memastikan Anda berada di radius Kantor Pusat saat presensi.'),
                const Spacer(),
                RawanPrimaryButton(label: 'Izinkan akses', loading: _checking, onPressed: _requestPermissions),
                const SizedBox(height: 10),
                RawanSecondaryButton(label: 'Kembali', onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
        ),
      );
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: AppColors.primaryAction), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(message, style: const TextStyle(color: AppColors.textSecondary, height: 1.45, fontSize: 12))]))]),
      );
}
