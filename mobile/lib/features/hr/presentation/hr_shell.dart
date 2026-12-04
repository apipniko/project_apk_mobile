import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class HrShell extends StatefulWidget {
  const HrShell({super.key});

  @override
  State<HrShell> createState() => _HrShellState();
}

class _HrShellState extends State<HrShell> {
  int _index = 0;

  static const _labels = ['Beranda', 'Presensi', 'Karyawan', 'Pengajuan', 'Laporan'];
  static const _icons = [Icons.dashboard_outlined, Icons.fact_check_outlined, Icons.people_outline, Icons.assignment_outlined, Icons.bar_chart_outlined];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_labels[_index])),
      body: Center(child: Text('HALAMAN ${_labels[_index].toUpperCase()} — HR', style: Theme.of(context).textTheme.titleMedium)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        indicatorColor: AppColors.infoSurface,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: List.generate(_labels.length, (index) => NavigationDestination(icon: Icon(_icons[index]), label: _labels[index])),
      ),
    );
  }
}
