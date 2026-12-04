import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'features/auth/presentation/auth_provider.dart';
import 'features/auth/presentation/role_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const RawanApp());
}

class RawanApp extends StatelessWidget {
  const RawanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: MaterialApp(
        title: 'RAWAN',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AuthGate(authenticatedHome: RoleShell()),
      ),
    );
  }
}
