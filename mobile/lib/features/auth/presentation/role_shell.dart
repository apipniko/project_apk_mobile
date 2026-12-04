import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../employee/presentation/employee_shell.dart';
import '../../hr/presentation/hr_shell.dart';
import 'auth_provider.dart';

class RoleShell extends StatelessWidget {
  const RoleShell({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().user?.role;
    if (role == 'HR_ADMIN') return const HrShell();
    return const EmployeeShell();
  }
}
