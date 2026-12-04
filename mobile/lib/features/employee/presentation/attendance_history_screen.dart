import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_status_badge.dart';
import 'employee_provider.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});
  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  DateTime _month = DateTime.now();
  String _filter = 'ALL';
  bool _loading = true;
  Map<String, dynamic> _data = {};
  String? _error;

  static const _filters = [('Semua', 'ALL'), ('Tepat waktu', 'ON_TIME'), ('Terlambat', 'LATE'), ('Izin/Cuti', 'IZIN')];

  String get _monthValue => '${_month.year}-${_month.month.toString().padLeft(2, '0')}';
  String get _monthLabel {
    const names = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    return '${names[_month.month - 1]} ${_month.year}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await context.read<EmployeeProvider>().getAttendanceHistory(month: _monthValue, status: _filter);
      if (mounted) setState(() { _data = data; _loading = false; });
    } catch (error) {
      if (mounted) setState(() { _error = error.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(context: context, initialDate: _month, firstDate: DateTime(2024), lastDate: DateTime.now().add(const Duration(days: 365)), helpText: 'Pilih bulan');
    if (picked != null) { setState(() => _month = DateTime(picked.year, picked.month)); await _load(); }
  }

  String _time(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    return date == null ? '--:--' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _duration(int? minutes) {
    if (minutes == null || minutes == 0) return '—';
    return '${minutes ~/ 60}j ${minutes % 60}m';
  }

  @override
  Widget build(BuildContext context) {
    final summary = _data['summary'] as Map<String, dynamic>? ?? {};
    final records = _data['records'] as List<dynamic>? ?? [];
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primaryAction,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
        Text('Riwayat presensi', style: Theme.of(context).textTheme.headlineMedium),
        Text('Pantau kehadiran dan jam kerja', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: AppColors.primaryDark, borderRadius: BorderRadius.circular(AppRadius.card)), child: Column(children: [InkWell(onTap: _pickMonth, child: Row(children: [Text(_monthLabel, style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 16, fontWeight: FontWeight.w700)), const Icon(Icons.keyboard_arrow_down, color: AppColors.surfaceWhite)])), const SizedBox(height: 16), Row(children: [_SummaryValue('${summary['ON_TIME'] ?? 0}', 'Hadir'), _SummaryValue('${summary['LATE'] ?? 0}', 'Terlambat'), _SummaryValue('${summary['LEAVE'] ?? 0}', 'Izin'), _SummaryValue(_duration(summary['totalWorkDurationMinutes'] as int?), 'Jam kerja')])])),
        const SizedBox(height: 14),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: _filters.map((item) { final selected = _filter == item.$2; return Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(item.$1), selected: selected, selectedColor: AppColors.primaryAction, labelStyle: TextStyle(color: selected ? AppColors.surfaceWhite : AppColors.textSecondary, fontWeight: FontWeight.w700), onSelected: (_) async { setState(() => _filter = item.$2); await _load(); })); }).toList())),
        const SizedBox(height: 14),
        if (_loading) const Padding(padding: EdgeInsets.symmetric(vertical: 48), child: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)))
        else if (_error != null) Center(child: Padding(padding: const EdgeInsets.symmetric(vertical: 32), child: Column(children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12), ElevatedButton(onPressed: _load, child: const Text('Coba lagi'))])))
        else if (records.isEmpty) Container(padding: const EdgeInsets.symmetric(vertical: 48), child: const Column(children: [Icon(Icons.event_busy_outlined, size: 44, color: AppColors.textSecondary), SizedBox(height: 10), Text('Tidak ada riwayat presensi', style: TextStyle(fontWeight: FontWeight.w700)), Text('Tidak ada data pada filter ini.', style: TextStyle(color: AppColors.textSecondary))]))
        else ...records.map((item) {
          final record = item as Map<String, dynamic>;
          final status = record['status'] as String?;
          final label = status == 'LATE' ? 'Terlambat' : status == 'LEAVE' ? 'Izin' : status == 'ABSENT' ? 'Alpha' : 'Tepat waktu';
          final date = DateTime.tryParse(record['attendanceDate']?.toString() ?? '')?.toLocal();
          return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(date == null ? '-' : '${date.day} ${_monthLabel.split(' ').first}', style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text('${_time(record['checkInAt'])} – ${_time(record['checkOutAt'])}', style: const TextStyle(color: AppColors.textSecondary)), Text(_duration(record['workDurationMinutes'] as int?), style: const TextStyle(fontSize: 11))])), RawanStatusBadge(label: label)]));
        }),
      ]),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue(this.value, this.label);
  final String value; final String label;
  @override
  Widget build(BuildContext context) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 17, fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text(label.toUpperCase(), style: TextStyle(color: AppColors.surfaceWhite.withValues(alpha: 0.72), fontSize: 9, fontWeight: FontWeight.w700))]));
}
