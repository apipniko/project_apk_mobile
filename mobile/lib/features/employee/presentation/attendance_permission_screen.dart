import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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
    try {
      if (kIsWeb) {
        // Browsers manage camera and location access through their own permission prompts.
        if (widget.action == 'daftar') {
          await Geolocator.requestPermission();
        }
        if (!mounted) return;
        await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FaceVerificationScreen(action: widget.action)));
        return;
      }

      await [Permission.camera, Permission.locationWhenInUse].request();
      if (!mounted) return;
      final camera = await Permission.camera.status;
      final location = await Permission.locationWhenInUse.status;
      if (!mounted) return;

      if (camera.isGranted && location.isGranted) {
        final serviceStatus = await Geolocator.isLocationServiceEnabled();
        if (!mounted) return;
        if (serviceStatus) {
          await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => FaceVerificationScreen(action: widget.action)));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aktifkan layanan lokasi untuk melanjutkan.')));
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aktifkan izin kamera dan lokasi untuk melanjutkan.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Tidak dapat memeriksa izin: $error')));
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.action == 'daftar' ? 'Persiapan pendaftaran wajah' : 'Persiapan presensi'),
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 24),
                Container(width: 84, height: 84, decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.tune_rounded, size: 38, color: AppColors.primaryDark)),
                const SizedBox(height: 24),
                Text(
                  widget.action == 'daftar'
                      ? 'Aktifkan kamera dan lokasi'
                      : 'Akses kamera dan lokasi diperlukan',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(kIsWeb
                    ? widget.action == 'daftar'
                        ? 'Browser akan meminta akses kamera untuk pendaftaran wajah dan lokasi untuk validasi perangkat.'
                        : 'Browser akan meminta akses kamera sekarang dan lokasi saat Anda mengirim presensi.'
                    : widget.action == 'daftar'
                        ? 'Aktifkan kedua akses di awal sebelum melanjutkan pendaftaran atau pembaruan wajah.'
                        : 'Aktifkan kedua akses di pengaturan perangkat sebelum melanjutkan presensi.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary, height: 1.5)),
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
