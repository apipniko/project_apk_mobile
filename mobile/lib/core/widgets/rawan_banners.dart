import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class RawanInfoBanner extends StatelessWidget {
  const RawanInfoBanner({super.key, required this.title, required this.message, this.warning = false});
  final String title;
  final String message;
  final bool warning;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: warning ? AppColors.statusWarningSurface : AppColors.infoSurface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(warning ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                color: warning ? AppColors.statusWarning : AppColors.primaryAction, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 4),
                  Text(message, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      );
}
