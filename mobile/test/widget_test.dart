import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:apps_rawan/core/theme/app_theme.dart';
import 'package:apps_rawan/features/auth/presentation/auth_provider.dart';
import 'package:apps_rawan/features/auth/presentation/login_screen.dart';

void main() {
  testWidgets('Layar masuk RAWAN dapat dimuat', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('RAWAN'), findsOneWidget);
    expect(find.text('Masuk ke RAWAN'), findsOneWidget);
    expect(find.text('EMAIL KERJA'), findsOneWidget);
    expect(find.text('KATA SANDI'), findsOneWidget);
  });
}
