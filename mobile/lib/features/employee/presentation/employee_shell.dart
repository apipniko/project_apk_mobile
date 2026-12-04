import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import 'employee_home_screen.dart';
import 'employee_provider.dart';
import 'attendance_history_screen.dart';
import 'leave_request_screen.dart';
import 'employee_profile_screen.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _index = 0;

  static const _labels = ['Beranda', 'Riwayat', 'Pengajuan', 'Profil'];
  static const _icons = [Icons.home_outlined, Icons.history_outlined, Icons.assignment_outlined, Icons.person_outline];

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => EmployeeProvider(),
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: SafeArea(
          child: switch (_index) {
            0 => const EmployeeHomeScreen(),
            1 => const AttendanceHistoryScreen(),
            2 => const LeaveRequestScreen(),
            3 => const EmployeeProfileScreen(),
            _ => const EmployeeHomeScreen(),
          },
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          indicatorColor: AppColors.infoSurface,
          onDestinationSelected: (value) => setState(() => _index = value),
          destinations: List.generate(
            _labels.length,
            (index) => NavigationDestination(
              icon: Icon(_icons[index]),
              label: _labels[index],
            ),
          ),
        ),
      ),
    );
  }
}
