import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/rawan_buttons.dart';

class FaceVerificationFailedScreen extends StatelessWidget {
  const FaceVerificationFailedScreen({super.key, required this.errorCode, required this.action, required this.message});
  final String errorCode;
  final String action;
  final String message;

  String get _badgeLabel {
    switch (errorCode) {
      case 'OUT_OF_RADIUS':
        return 'Di luar radius kantor';
      case 'MOCK_LOCATION_DETECTED':
        return 'Lokasi palsu terdeteksi';
      default:
        return 'Wajah tidak cocok';
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Verifikasi wajah'), leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context))),
        body: SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [const SizedBox(height: 18), Container(width: 84, height: 84, decoration: const BoxDecoration(color: AppColors.statusWarningSurface, shape: BoxShape.circle), child: const Icon(Icons.face_retouching_off, size: 42, color: AppColors.statusWarning)), const SizedBox(height: 18), const Text('Verifikasi wajah belum berhasil', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)), const SizedBox(height: 12), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: AppColors.statusWarningSurface, borderRadius: BorderRadius.circular(999)), child: Text(_badgeLabel, style: const TextStyle(color: AppColors.statusWarning, fontSize: 11, fontWeight: FontWeight.w800))), const SizedBox(height: 14), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, height: 1.45)), const SizedBox(height: 20), Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderSubtle)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Sebelum mencoba lagi', style: TextStyle(fontWeight: FontWeight.w800)), SizedBox(height: 10), _Tip(icon: Icons.light_mode_outlined, title: 'Pastikan pencahayaan cukup'), SizedBox(height: 10), _Tip(icon: Icons.face_outlined, title: 'Lepas masker dan kacamata gelap'), SizedBox(height: 10), _Tip(icon: Icons.location_on_outlined, title: 'Pastikan Anda berada di area kantor')])), const Spacer(), RawanPrimaryButton(label: 'Coba lagi', onPressed: () => Navigator.pop(context)), const SizedBox(height: 10), RawanSecondaryButton(label: 'Kembali', onPressed: () => Navigator.popUntil(context, (route) => route.isFirst))]))),
      );
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(children: [Icon(icon, color: AppColors.primaryAction), const SizedBox(width: 10), Expanded(child: Text(title, style: const TextStyle(fontSize: 12, height: 1.35)))]);
}
