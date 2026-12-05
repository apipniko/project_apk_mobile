import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_buttons.dart';
import '../../../core/widgets/rawan_banners.dart';
import '../../../core/widgets/rawan_text_field.dart';
import 'auth_provider.dart';
import 'role_shell.dart';
import 'auth_gate.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _remember = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.login(email: _emailController.text, password: _passwordController.text, remember: _remember);
    if (!success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auth.errorMessage ?? 'Gagal masuk.')),
        );
      }
      return;
    }

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const AuthGate(authenticatedHome: RoleShell()),
      ),
      (route) => false,
    );
  }

  Future<void> _forgotPassword() async {
    final emailController = TextEditingController(text: _emailController.text);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lupa kata sandi?', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('Masukkan email kerja untuk menerima petunjuk pemulihan akses.', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            RawanTextField(label: 'Email kerja', hint: 'nama@perusahaan.id', controller: emailController, prefixIcon: Icons.email_outlined),
            const SizedBox(height: 16),
            RawanPrimaryButton(
              label: 'Kirim pemulihan',
              onPressed: () async {
                final message = await context.read<AuthProvider>().forgotPassword(emailController.text);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message ?? 'Permintaan berhasil diproses.')));
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 292),
              padding: const EdgeInsets.fromLTRB(20, 76, 20, 32),
              decoration: const BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.only(bottomLeft: Radius.circular(32), bottomRight: Radius.circular(32)),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('RAWAN', style: TextStyle(fontSize: 30, height: 1.2, fontWeight: FontWeight.w800, color: AppColors.surfaceWhite)),
                  SizedBox(height: 22),
                  Text(
                    'Rekam Wajah Karyawan (RAWAN), aplikasi absensi kerja berbasis pengenalan wajah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.surfaceWhite),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, 0),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 34, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Masuk ke RAWAN', style: Theme.of(context).textTheme.headlineLarge),
                      const SizedBox(height: 10),
                      Text('Gunakan email kerja dan kata sandi untuk mengakses aplikasi absensi kerja.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.45)),
                      const SizedBox(height: 24),
                      RawanTextField(
                        label: 'Email Kerja',
                        hint: 'nama@perusahaan.id',
                        controller: _emailController,
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return 'Email kerja wajib diisi.';
                          if (!value.contains('@')) return 'Format email kerja tidak valid.';
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      RawanTextField(
                        label: 'Kata Sandi',
                        hint: 'Masukkan kata sandi',
                        controller: _passwordController,
                        prefixIcon: Icons.lock_outline,
                        obscureText: true,
                        validator: (value) => value == null || value.isEmpty ? 'Kata sandi wajib diisi.' : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Checkbox(
                            value: _remember,
                            activeColor: AppColors.primaryAction,
                            side: const BorderSide(color: AppColors.borderSubtle),
                            onChanged: (value) => setState(() => _remember = value ?? false),
                          ),
                          const Text('Ingat saya'),
                          const Spacer(),
                          TextButton(onPressed: _forgotPassword, child: const Text('Lupa kata sandi?')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      RawanPrimaryButton(label: 'Masuk ->', onPressed: _login, loading: auth.isLoading),
                      const SizedBox(height: 18),
                      const RawanInfoBanner(
                        title: 'Butuh bantuan?',
                        message: 'Akun belum aktif? Hubungi HR untuk aktivasi atau reset akses.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
