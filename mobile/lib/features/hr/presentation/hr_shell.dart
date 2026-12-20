import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../data/hr_provider.dart';
import 'hr_screens.dart';
import 'hr_employee_screens.dart';
import 'hr_leave_screens.dart';
import 'hr_report_screen.dart';
import 'hr_office_locations_screen.dart';

class HrShell extends StatefulWidget {
  const HrShell({super.key});

  @override
  State<HrShell> createState() => _HrShellState();
}

class _HrShellState extends State<HrShell> {
  int _index = 0;

  static const _labels = ['Beranda', 'Presensi', 'Karyawan', 'Pengajuan', 'Laporan', 'Lokasi'];
  static const _icons = [Icons.dashboard_outlined, Icons.fact_check_outlined, Icons.people_outline, Icons.assignment_outlined, Icons.bar_chart_outlined, Icons.location_on_outlined];

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HrProvider(),
      child: Scaffold(
        backgroundColor: AppColors.bgCanvas,
        body: SafeArea(child: switch (_index) {
          0 => const HrDashboardScreen(),
          1 => const HrAttendanceScreen(),
          2 => const HrEmployeeScreen(),
          3 => const HrLeaveScreen(),
          4 => const HrReportScreen(),
          5 => const HrOfficeLocationsScreen(),
          _ => const HrDashboardScreen(),
        }),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          indicatorColor: AppColors.infoSurface,
          onDestinationSelected: (value) => setState(() => _index = value),
          destinations: List.generate(_labels.length, (index) => NavigationDestination(icon: Icon(_icons[index]), label: _labels[index])),
        ),
      ),
    );
  }
}
