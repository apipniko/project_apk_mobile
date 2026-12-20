import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/rawan_buttons.dart';
import '../../../core/widgets/rawan_status_badge.dart';
import '../data/hr_provider.dart';

class HrLeaveScreen extends StatefulWidget {
  const HrLeaveScreen({super.key});

  @override
  State<HrLeaveScreen> createState() => _HrLeaveScreenState();
}

class _HrLeaveScreenState extends State<HrLeaveScreen> {
  String _status = 'PENDING';
  Map<String, dynamic> _data = {};
  List<dynamic> _history = [];
  bool _loading = true;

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
        provider.getLeaveRequests(status: _status),
        provider.getLeaveRequests(status: 'ALL'),
      ]);
      if (mounted) {
        setState(() {
          _data = results[0];
          final allData = results[1];
          _history = (allData['records'] as List<dynamic>? ?? [])
              .where((item) => (item as Map<String, dynamic>)['status'] != 'PENDING')
              .take(5)
              .toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _label(String? status) => status == 'APPROVED'
      ? 'Disetujui'
      : status == 'REJECTED'
          ? 'Ditolak'
          : 'Menunggu';

  @override
  Widget build(BuildContext context) {
    final records = _data['records'] as List<dynamic>? ?? [];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 24), children: [
        Text('Persetujuan izin & cuti', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _CountCard('Menunggu', _data['pendingCount']?.toString() ?? '0', AppColors.primaryDark, AppColors.surfaceWhite)),
          const SizedBox(width: 10),
          Expanded(child: _CountCard('Selesai', _data['completedCount']?.toString() ?? '0', AppColors.surfaceWhite, AppColors.primaryAction, border: true)),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [('PENDING', 'Menunggu'), ('APPROVED', 'Disetujui'), ('REJECTED', 'Ditolak'), ('ALL', 'Semua')].map((item) {
          final selected = _status == item.$1;
          return ChoiceChip(label: Text(item.$2), selected: selected, selectedColor: AppColors.primaryAction, labelStyle: TextStyle(color: selected ? AppColors.surfaceWhite : AppColors.textSecondary), onSelected: (value) { if (value) { setState(() => _status = item.$1); _load(); } });
        }).toList()),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)))
        else if (records.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('Tidak ada pengajuan pada filter ini.', style: TextStyle(color: AppColors.textSecondary))))
        else
          ...records.map((item) {
            final r = item as Map<String, dynamic>;
            final u = r['user'] as Map<String, dynamic>?;
            final status = r['status']?.toString();
            return InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
              value: context.read<HrProvider>(),
              child: HrLeaveDetailScreen(id: r['id'].toString()),
            ))).then((_) => _load()), child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(u?['fullName']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)), Text(r['category']?.toString() ?? '-', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)), const SizedBox(height: 5), Text('${r['totalDays'] ?? 0} hari kerja', style: const TextStyle(fontSize: 12))])),
              RawanStatusBadge(label: _label(status)),
              const Icon(Icons.chevron_right, size: 18),
            ])));
          }),
        const SizedBox(height: 8),
        if (_history.isNotEmpty) ...[
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Riwayat persetujuan', style: Theme.of(context).textTheme.titleMedium),
            TextButton(onPressed: () { setState(() => _status = 'ALL'); _load(); }, child: const Text('Lihat semua')),
          ]),
          ..._history.map((item) {
            final r = item as Map<String, dynamic>;
            final u = r['user'] as Map<String, dynamic>?;
            final status = r['status']?.toString();
            return InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
              value: context.read<HrProvider>(),
              child: HrLeaveDetailScreen(id: r['id'].toString()),
            ))), child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u?['fullName']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${r['category'] ?? '-'} • ${r['totalDays'] ?? 0} hari', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(height: 8),
              RawanStatusBadge(label: _label(status)),
            ])));
          }),
        ],
      ]),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard(this.label, this.value, this.background, this.foreground, {this.border = false});
  final String label, value;
  final Color background, foreground;
  final bool border;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: border ? Border.all(color: AppColors.borderSubtle) : null,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: foreground)),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: foreground)),
        ]),
      );
}

class HrLeaveDetailScreen extends StatefulWidget {
  const HrLeaveDetailScreen({super.key, required this.id});
  final String id;

  @override
  State<HrLeaveDetailScreen> createState() => _HrLeaveDetailScreenState();
}

class _HrLeaveDetailScreenState extends State<HrLeaveDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      final data = await context.read<HrProvider>().getLeaveDetail(widget.id);
      if (mounted) setState(() { _data = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    return date == null ? '-' : DateFormat('d MMM yyyy', 'id_ID').format(date);
  }

  Future<void> _approve() async {
    try {
      await context.read<HrProvider>().approveLeave(widget.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengajuan berhasil disetujui.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _reject() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(
        value: context.read<HrProvider>(),
        child: HrLeaveRejectScreen(id: widget.id),
      )),
    );
    if (result == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)));
    if (_data == null) return const Scaffold(body: Center(child: Text('Pengajuan tidak ditemukan')));

    final r = _data!;
    final u = r['user'] as Map<String, dynamic>?;
    final pending = r['status'] == 'PENDING';

    return Scaffold(appBar: AppBar(title: const Text('Detail pengajuan')), body: Column(children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(u?['fullName']?.toString() ?? '-', style: Theme.of(context).textTheme.headlineMedium),
        Text('${u?['employeeCode'] ?? '-'} • ${u?['department'] ?? '-'}'),
        const SizedBox(height: 16),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r['category']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 10),
          Text('${_date(r['startDate'])} – ${_date(r['endDate'])}'),
          const SizedBox(height: 8),
          Text('${r['totalDays']} hari kerja'),
          const Divider(height: 24),
          const Text('Alasan', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(r['reason']?.toString() ?? '-'),
          if (r['attachmentUrl'] != null) ...[
            const SizedBox(height: 12),
            const Text('Lampiran pendukung', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.bgCanvas, borderRadius: BorderRadius.circular(12)), child: Row(children: [
              const Icon(Icons.description_outlined, color: AppColors.primaryAction),
              const SizedBox(width: 10),
              Expanded(child: Text(r['attachmentUrl'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis)),
              const Icon(Icons.download_outlined, color: AppColors.primaryAction),
            ])),
          ],
          if (r['category'] == 'CUTI_TAHUNAN') ...[
            const SizedBox(height: 12),
            Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.infoSurface, borderRadius: BorderRadius.circular(12)), child: Text('Persetujuan akan mengurangi kuota cuti tahunan sebesar ${r['totalDays'] ?? 0} hari.', style: const TextStyle(color: AppColors.textPrimary))),
          ],
        ])),
        if (r['rejectionReason'] != null) ...[const SizedBox(height: 12), Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.statusDangerSurface, borderRadius: BorderRadius.circular(12)), child: Text('Alasan penolakan: ${r['rejectionReason']}', style: const TextStyle(color: AppColors.statusDanger)))],
      ])),
      if (pending) SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [Expanded(child: RawanSecondaryButton(label: 'Tolak', onPressed: _reject)), const SizedBox(width: 10), Expanded(child: RawanPrimaryButton(dark: false, label: 'Setujui', onPressed: _approve))]))),
    ]));
  }
}

class HrLeaveListScreen extends StatelessWidget {
  const HrLeaveListScreen({super.key});

  @override
  Widget build(BuildContext context) => const HrLeaveScreen();
}

class HrLeaveRejectScreen extends StatefulWidget {
  const HrLeaveRejectScreen({super.key, required this.id});
  final String id;

  @override
  State<HrLeaveRejectScreen> createState() => _HrLeaveRejectScreenState();
}

class _HrLeaveRejectScreenState extends State<HrLeaveRejectScreen> {
  final TextEditingController _reason = TextEditingController();
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await context.read<HrProvider>().getLeaveDetail(widget.id);
      if (mounted) setState(() { _data = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmReject() async {
    final reason = _reason.text.trim();
    if (reason.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Alasan penolakan minimal 10 karakter.')));
      return;
    }

    setState(() => _saving = true);
    try {
      await context.read<HrProvider>().rejectLeave(widget.id, reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengajuan telah ditolak.')));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryAction)));

    final r = _data ?? {};
    final u = r['user'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: AppBar(title: const Text('Tolak pengajuan')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.surfaceWhite, borderRadius: BorderRadius.circular(AppRadius.card), border: Border.all(color: AppColors.borderSubtle)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(u?['fullName']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 4),
          Text('${u?['employeeCode'] ?? '-'} • ${u?['department'] ?? '-'}', style: const TextStyle(color: AppColors.textSecondary)),
          const Divider(height: 24),
          Text(r['category']?.toString() ?? '-', style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('${r['totalDays'] ?? 0} hari kerja'),
        ])),
        const SizedBox(height: 12),
        const Text('Alasan penolakan *', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        TextField(controller: _reason, maxLines: 5, decoration: const InputDecoration(hintText: 'Jelaskan alasan penolakan minimal 10 karakter')),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.statusWarningSurface, borderRadius: BorderRadius.circular(AppRadius.card)), child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.statusWarning),
          SizedBox(width: 10),
          Expanded(child: Text('Pengajuan akan ditandai Ditolak dan tidak dapat dikembalikan menjadi Menunggu.', style: TextStyle(height: 1.4))),
        ])),
        const SizedBox(height: 16),
        RawanDangerButton(label: 'Konfirmasi tolak pengajuan', loading: _saving, onPressed: _confirmReject),
        const SizedBox(height: 8),
        RawanSecondaryButton(label: 'Batal, kembali ke detail', onPressed: () => Navigator.pop(context, false)),
      ]),
    );
  }
}
