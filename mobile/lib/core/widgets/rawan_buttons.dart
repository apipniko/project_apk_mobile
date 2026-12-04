import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class RawanPrimaryButton extends StatelessWidget {
  const RawanPrimaryButton({super.key, required this.label, this.onPressed, this.loading = false, this.dark = true});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? AppColors.primaryDark : AppColors.primaryAction;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading || onPressed == null ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: AppColors.borderSubtle,
          foregroundColor: AppColors.surfaceWhite,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
        ),
        child: loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.surfaceWhite))
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      ),
    );
  }
}

class RawanSecondaryButton extends StatelessWidget {
  const RawanSecondaryButton({super.key, required this.label, this.onPressed, this.loading = false});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton(
          onPressed: loading || onPressed == null ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryAction,
            side: const BorderSide(color: AppColors.borderSubtle),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
          ),
          child: loading
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primaryAction))
              : Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      );
}

class RawanDangerButton extends StatelessWidget {
  const RawanDangerButton({super.key, required this.label, this.onPressed, this.loading = false});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: loading || onPressed == null ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.statusDanger,
            disabledBackgroundColor: AppColors.statusDangerSurface,
            foregroundColor: AppColors.surfaceWhite,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.input)),
          ),
          child: loading
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.surfaceWhite))
              : Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      );
}
