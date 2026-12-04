import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class RawanStatusBadge extends StatelessWidget {
  const RawanStatusBadge({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    Color foreground;
    Color background;

    if (normalized.contains('tepat') || normalized.contains('disetujui') || normalized.contains('aktif')) {
      foreground = AppColors.statusSuccess;
      background = AppColors.statusSuccessSurface;
    } else if (normalized.contains('terlambat') || normalized.contains('menunggu')) {
      foreground = AppColors.statusWarning;
      background = AppColors.statusWarningSurface;
    } else if (normalized.contains('ditolak') || normalized.contains('nonaktif') || normalized.contains('alpha')) {
      foreground = AppColors.statusDanger;
      background = AppColors.statusDangerSurface;
    } else {
      foreground = AppColors.textSecondary;
      background = AppColors.bgCanvas;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: TextStyle(color: foreground, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
