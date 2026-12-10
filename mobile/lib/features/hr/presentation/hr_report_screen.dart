import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_buttons.dart';
import '../data/hr_provider.dart';

class HrReportScreen extends StatefulWidget {
  const HrReportScreen({super.key});

  @override
  State<HrReportScreen> createState() => _HrReportScreenState();
}

class _HrReportScreenState extends State<HrReportScreen> {
  DateTime _month = DateTime.now();
  String _department = '';
  Map<String, dynamic> _data = {};
  bool _loading = true;
  bool _exporting = false;

  String get _monthValue => '${_month.year}-${_month.month.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await context.read<HrProvider>().getReport(month: _monthValue, department: _department);
      if (mounted) setState(() { _data = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final bytes = await context.read<HrProvider>().exportAttendanceCsv(month: _monthValue, department: _department);
      if (!mounted) return;
      final file = XFile.fromData(
        Uint8List.fromList(bytes),
        name: 'laporan-kehadiran-$_monthValue.csv',
        mimeType: 'text/csv',
      );
      await SharePlus.instance.share(ShareParams(
        text: 'Laporan kehadiran RAWAN periode $_monthValue',
        files: [file],
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Laporan CSV berhasil dibuat (${bytes.length} byte).')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ekspor gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const names = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
    final summary = _data['summary'] as Map<String, dynamic>? ?? {};
    final employees = _data['employees'] as List<dynamic>? ?? [];
    final percentage = (_data['attendancePercentage'] as num?)?.toDouble() ?? 0;

    return RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
      Text('Laporan kehadiran', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: DropdownButtonFormField<String>(
          initialValue: _monthValue,
          decoration: const InputDecoration(labelText: 'Periode laporan'),
          items: List.generate(12, (index) {
            final month = DateTime(DateTime.now().year, index + 1);
            final value = '${month.year}-${month.month.toString().padLeft(2, '0')}';
            return DropdownMenuItem(value: value, child: Text('${names[index]} ${month.year}'));
          }),
          onChanged: (value) {
            if (value == null) return;
            final parts = value.split('-');
            setState(() => _month = DateTime(int.parse(parts[0]), int.parse(parts[1])));
            _load();
          },
        )),
        const SizedBox(width: 8),
        Expanded(child: DropdownButtonFormField<String>(
          initialValue: _department.isEmpty ? 'SEMUA_DIVISI' : _department,
          decoration: const InputDecoration(labelText: 'Departemen'),
          items: const [
            DropdownMenuItem(value: 'SEMUA_DIVISI', child: Text('Semua divisi')),
            DropdownMenuItem(value: 'Sumber Daya Manusia', child: Text('Sumber Daya')),
            DropdownMenuItem(value: 'Teknologi Informasi', child: Text('Teknologi Informasi')),
            DropdownMenuItem(value: 'Keuangan', child: Text('Keuangan')),
            DropdownMenuItem(value: 'Operasional', child: Text('Operasional')),
            DropdownMenuItem(value: 'Pemasaran', child: Text('Pemasaran')),
          ],
          onChanged: (value) {
            setState(() => _department = value == null || value == 'SEMUA_DIVISI' ? '' : value);
            _load();
          },
        )),
      ]),
      const SizedBox(height: 12),
      if (_loading)
        const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)))
      else ...[
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.primaryDark, borderRadius: BorderRadius.circular(AppRadius.card)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Persentase kehadiran', style: TextStyle(color: AppColors.surfaceWhite)),
          const SizedBox(height: 8),
          Text('${percentage.toStringAsFixed(1)}%', style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 28, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(999), child: LinearProgressIndicator(value: percentage / 100, minHeight: 8, backgroundColor: AppColors.surfaceWhite.withValues(alpha: .18), color: AppColors.statusSuccess)),
        ])),
        const SizedBox(height: 12),
        Row(children: [Expanded(child: _Metric('Hadir', summary['hadir']?.toString() ?? '0')), const SizedBox(width: 8), Expanded(child: _Metric('Terlambat', summary['terlambat']?.toString() ?? '0'))]),
        const SizedBox(height: 8),
        Row(children: [Expanded(child: _Metric('Izin/Cuti', summary['izinCuti']?.toString() ?? '0')), const SizedBox(width: 8), Expanded(child: _Metric('Alpha', summary['alpha']?.toString() ?? '0'))]),
        const SizedBox(height: 12),
        ...employees.map((item) {
          final e = item as Map<String, dynamic>;
          return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e['fullName']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)), Text(e['department']?.toString() ?? '-', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))])),
            Text('${e['hadir']} hadir', style: const TextStyle(fontWeight: FontWeight.w700)),
          ]));
        }),
        const SizedBox(height: 8),
        RawanPrimaryButton(dark: false, label: 'Ekspor laporan', loading: _exporting, onPressed: _export),
      ],
    ]));
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))]));
}
