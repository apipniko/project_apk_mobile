import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_status_badge.dart';
import '../../auth/presentation/auth_provider.dart';
import '../../auth/presentation/login_screen.dart';
import '../data/hr_provider.dart';
import 'hr_leave_screens.dart';

class HrDashboardScreen extends StatefulWidget {
  const HrDashboardScreen({super.key});

  @override
  State<HrDashboardScreen> createState() => _HrDashboardScreenState();
}

class _HrDashboardScreenState extends State<HrDashboardScreen> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<HrProvider>().getDashboard();
      if (mounted) {
        setState(() {
          _data = data;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Tidak dapat memuat dashboard HR.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari RAWAN?'),
        content: const Text('Sesi admin akan diakhiri dan Anda harus masuk kembali untuk menggunakan aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Keluar',
              style: TextStyle(
                color: AppColors.statusDanger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primaryAction));
    }
    if (_error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error!),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: _load, child: const Text('Coba lagi')),
      ]));
    }

    final name = context.watch<AuthProvider>().user?.fullName ?? 'Admin';
    final pending = (_data?['pendingRequests'] as List<dynamic>? ?? []);
    final pendingCount = _asInt(_data?['pendingCount']);
    final terlambat = _asInt(_data?['terlambat']);
    final warningMessage = pendingCount > 0
        ? '$pendingCount pengajuan menunggu persetujuan'
        : '$terlambat karyawan terlambat hari ini';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Halo, $name', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 3),
              Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now()),
                  style: Theme.of(context).textTheme.bodyMedium),
            ])),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: const Icon(
                    Icons.notifications_none_outlined,
                    color: AppColors.primaryAction,
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Keluar',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _logout,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: const Icon(
                        Icons.logout,
                        color: AppColors.statusDanger,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.primaryDark, borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Kehadiran hari ini', style: TextStyle(color: AppColors.surfaceWhite)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: AppColors.statusSuccessSurface, borderRadius: BorderRadius.circular(AppRadius.chip)),
                  child: const Text('Tersinkron', style: TextStyle(color: AppColors.statusSuccess, fontSize: 11, fontWeight: FontWeight.w800)),
                ),
              ]),
              const SizedBox(height: 8),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${_asInt(_data?['hadir']) + terlambat}', style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 38, height: 1, fontWeight: FontWeight.w900)),
                const SizedBox(width: 7),
                Padding(padding: const EdgeInsets.only(bottom: 5), child: Text('/ ${_asInt(_data?['totalActiveEmployees'])} karyawan hadir', style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 12))),
              ]),
              const SizedBox(height: 16),
              ClipRRect(borderRadius: BorderRadius.circular(AppRadius.chip), child: LinearProgressIndicator(
                value: _asInt(_data?['totalActiveEmployees']) == 0 ? 0 : (_asInt(_data?['hadir']) + terlambat) / _asInt(_data?['totalActiveEmployees']),
                minHeight: 6,
                backgroundColor: AppColors.surfaceWhite.withValues(alpha: .18),
                valueColor: const AlwaysStoppedAnimation(AppColors.statusSuccess),
              )),
              const SizedBox(height: 14),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 4,
                childAspectRatio: 1.18,
                crossAxisSpacing: 7,
                children: [
                  _HeroMetric(_asInt(_data?['hadir']), 'Hadir'),
                  _HeroMetric(terlambat, 'Terlambat'),
                  _HeroMetric(_asInt(_data?['izinCuti']), 'Izin/Cuti'),
                  _HeroMetric(_asInt(_data?['belumHadir']), 'Belum hadir'),
                ],
              ),
            ]),
          ),
          const SizedBox(height: 12),
          if (pendingCount > 0 || terlambat > 0)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.statusWarningSurface, borderRadius: BorderRadius.circular(AppRadius.card)),
              child: Row(children: [
                const Icon(Icons.notifications_active_outlined, color: AppColors.statusWarning),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  warningMessage,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                )),
                const Icon(Icons.chevron_right, size: 18),
              ]),
            ),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Perlu persetujuan', style: Theme.of(context).textTheme.titleMedium),
            TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
              value: context.read<HrProvider>(),
              child: const HrLeaveScreen(),
            ))), child: const Text('Lihat semua')),
          ]),
          if (pending.isEmpty)
            const Text('Tidak ada pengajuan aktif.', style: TextStyle(color: AppColors.textSecondary))
          else
            ...pending.take(3).map((item) {
              final x = item as Map<String, dynamic>;
              final user = x['user'] as Map<String, dynamic>?;
              return InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
                  value: context.read<HrProvider>(),
                  child: HrLeaveDetailScreen(id: x['id'].toString()),
                ))),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)),
                  child: Row(children: [
                    CircleAvatar(backgroundColor: AppColors.infoSurface, child: Text(_initials(user?['fullName']?.toString() ?? ''), style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w800))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(user?['fullName']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${x['category'] ?? '-'} • ${x['totalDays'] ?? 0} hari', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ])),
                    const RawanStatusBadge(label: 'Menunggu'),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 18),
                  ]),
                ),
              );
            }),
        ],
      ),
    );
  }

  int _asInt(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
    return parts.isEmpty ? 'A' : parts.map((e) => e[0].toUpperCase()).join();
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric(this.value, this.label);
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.surfaceWhite.withValues(alpha: .10), borderRadius: BorderRadius.circular(10)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$value', style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 9, fontWeight: FontWeight.w700)),
        ]),
      );
}

class HrAttendanceScreen extends StatefulWidget {
  const HrAttendanceScreen({super.key});

  @override
  State<HrAttendanceScreen> createState() => _HrAttendanceScreenState();
}

class _HrAttendanceScreenState extends State<HrAttendanceScreen> {
  DateTime _date = DateTime.now();
  String _status = 'ALL';
  String _search = '';
  List<dynamic> _records = [];
  bool _loading = true;
  int _totalEmployees = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final provider = context.read<HrProvider>();
      final results = await Future.wait([
        provider.getAttendances(date: _dateKey(), search: _search, status: _status),
        provider.getDashboard(),
      ]);
      if (mounted) {
        setState(() {
          _records = results[0] as List<dynamic>;
          _totalEmployees = (results[1] as Map<String, dynamic>)['totalActiveEmployees'] is int
              ? (results[1] as Map<String, dynamic>)['totalActiveEmployees'] as int
              : int.tryParse((results[1] as Map<String, dynamic>)['totalActiveEmployees']?.toString() ?? '') ?? 0;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _dateKey() => '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final present = _records.where((item) {
      final r = item as Map<String, dynamic>;
      return r['checkInAt'] != null;
    }).length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
        Text('Presensi karyawan', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.primaryDark, borderRadius: BorderRadius.circular(AppRadius.card)), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Total aktif', style: TextStyle(color: AppColors.surfaceWhite, fontSize: 12)),
            Text('$_totalEmployees', style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 24, fontWeight: FontWeight.w900)),
          ])),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Hadir hari ini', style: TextStyle(color: AppColors.surfaceWhite, fontSize: 12)),
            Text('$present', style: const TextStyle(color: AppColors.surfaceWhite, fontSize: 24, fontWeight: FontWeight.w900)),
          ])),
        ])),
        const SizedBox(height: 12),
        TextField(onChanged: (v) => _search = v, onSubmitted: (v) { _search = v; _load(); }, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari nama atau NIP karyawan')),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () async {
          final value = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2024), lastDate: DateTime.now());
          if (value != null) { setState(() => _date = value); await _load(); }
        }, icon: const Icon(Icons.calendar_today_outlined), label: Text(DateFormat('d MMMM yyyy', 'id_ID').format(_date))),
        const SizedBox(height: 10),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final status in [('ALL', 'Semua'), ('ON_TIME', 'Tepat waktu'), ('LATE', 'Terlambat'), ('LEAVE', 'Izin/Cuti'), ('ABSENT', 'Alpha')])
            Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
              label: Text(status.$2), selected: _status == status.$1,
              selectedColor: AppColors.primaryAction,
              labelStyle: TextStyle(color: _status == status.$1 ? AppColors.surfaceWhite : AppColors.textSecondary, fontWeight: FontWeight.w700),
              onSelected: (selected) { if (selected) { setState(() => _status = status.$1); _load(); } },
            )),
        ])),
        const SizedBox(height: 10),
        if (_loading)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)))
        else if (_records.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Tidak ada data presensi.', style: TextStyle(color: AppColors.textSecondary))))
        else
          ..._records.map((item) {
            final r = item as Map<String, dynamic>;
            final u = r['user'] as Map<String, dynamic>?;
            final status = r['status']?.toString() ?? '';
            final label = status == 'LATE' ? 'Terlambat' : status == 'LEAVE' ? 'Izin/Cuti' : status == 'ABSENT' ? 'Alpha' : 'Tepat waktu';
            return InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
              value: context.read<HrProvider>(),
              child: HrAttendanceDetailScreen(id: r['id'].toString()),
            ))), child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [
              CircleAvatar(backgroundColor: AppColors.infoSurface, child: Text(_initials(u?['fullName']?.toString() ?? ''), style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w800))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u?['fullName']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(u?['employeeCode']?.toString() ?? '-', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                Row(children: [const Icon(Icons.schedule, size: 15, color: AppColors.primaryAction), const SizedBox(width: 5), Text('${_time(r['checkInAt'])} – ${_time(r['checkOutAt'])}', style: const TextStyle(fontSize: 12))]),
              ])),
              RawanStatusBadge(label: label),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18),
            ])));
          }),
      ]),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
    return parts.isEmpty ? 'K' : parts.map((e) => e[0].toUpperCase()).join();
  }

  String _time(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    return date == null ? '--:--' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class HrAttendanceDetailScreen extends StatefulWidget {
  const HrAttendanceDetailScreen({super.key, required this.id});
  final String id;

  @override
  State<HrAttendanceDetailScreen> createState() => _HrAttendanceDetailScreenState();
}

class _HrAttendanceDetailScreenState extends State<HrAttendanceDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final data = await context.read<HrProvider>().getAttendanceDetail(widget.id);
        if (mounted) setState(() { _data = data; _loading = false; });
      } catch (_) {
        if (mounted) setState(() => _loading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)));
    if (_data == null) return const Scaffold(body: Center(child: Text('Data presensi tidak ditemukan')));

    final r = _data!['record'] as Map<String, dynamic>? ?? {};
    final u = r['user'] as Map<String, dynamic>?;
    final history = _data!['history'] as List<dynamic>? ?? [];
    final status = r['status']?.toString() ?? '';
    final statusLabel = status == 'LATE' ? 'Terlambat' : status == 'LEAVE' ? 'Izin/Cuti' : status == 'ABSENT' ? 'Alpha' : 'Tepat waktu';

    return Scaffold(appBar: AppBar(title: const Text('Detail presensi')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [
        CircleAvatar(radius: 24, backgroundColor: AppColors.infoSurface, child: Text(_initials(u?['fullName']?.toString() ?? ''), style: const TextStyle(color: AppColors.primaryAction, fontWeight: FontWeight.w900))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(u?['fullName']?.toString() ?? '-', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)), Text(u?['employeeCode']?.toString() ?? '-', style: const TextStyle(color: AppColors.textSecondary))])),
        RawanStatusBadge(label: statusLabel),
      ])),
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(children: [
        _DetailRow('Jadwal kerja', '${u?['shift']?['startTime'] ?? '08:00'}–${u?['shift']?['endTime'] ?? '17:00'}'),
        _DetailRow('Jam masuk', _timeFull(r['checkInAt'])),
        _DetailRow('Jam pulang', _timeFull(r['checkOutAt'])),
        _DetailRow('Durasi tercatat', '${_asInt(r['workDurationMinutes'])} menit'),
      ])),
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Verifikasi & lokasi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        _DetailRow('Skor kecocokan wajah masuk', _score(r['checkInFaceScore'])),
        _DetailRow('Skor kecocokan wajah pulang', _score(r['checkOutFaceScore'])),
        _DetailRow('Koordinat masuk', '${r['checkInLat'] ?? '-'}, ${r['checkInLng'] ?? '-'}'),
        _DetailRow('Koordinat pulang', '${r['checkOutLat'] ?? '-'}, ${r['checkOutLng'] ?? '-'}'),
      ])),
      const SizedBox(height: 16),
      Text('Riwayat singkat', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (history.isEmpty)
        const Text('Belum ada riwayat.', style: TextStyle(color: AppColors.textSecondary))
      else
        ...history.take(5).map((item) {
          final h = item as Map<String, dynamic>;
          final date = DateTime.tryParse(h['attendanceDate']?.toString() ?? '')?.toLocal();
          final label = h['status'] == 'LATE' ? 'Terlambat' : h['status'] == 'LEAVE' ? 'Izin/Cuti' : h['status'] == 'ABSENT' ? 'Alpha' : 'Tepat waktu';
          return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [Expanded(child: Text(date == null ? '-' : DateFormat('d MMM yyyy', 'id_ID').format(date))), RawanStatusBadge(label: label)]));
        }),
    ]));
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
    return parts.isEmpty ? 'K' : parts.map((e) => e[0].toUpperCase()).join();
  }

  int _asInt(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;

  String _score(dynamic value) {
    if (value == null) return '-';
    final score = double.tryParse(value.toString());
    if (score == null) return value.toString();
    return '${(score * (score <= 1 ? 100 : 1)).toStringAsFixed(1)}%';
  }

  String _timeFull(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    return date == null ? '--:-- WIB' : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} WIB';
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Expanded(child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
    const SizedBox(width: 10),
    Flexible(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
  ]));
}
